import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/notes_dao.dart';
import '../../../../core/error/failure.dart';
import '../../../notes/data/models/note_mapper.dart';
import '../../../notes/domain/entities/note.dart';
import '../../domain/entities/backup_data.dart';
import '../../domain/repositories/backup_repository.dart';
import '../datasources/backup_auth_provider.dart';
import '../datasources/backup_remote_data_source.dart';
import '../models/backup_remote_data.dart';
import '../services/backup_archive_codec.dart';

class SupabaseBackupRepository implements BackupRepository {
  SupabaseBackupRepository({
    required this._authProvider,
    required this._remoteDataSource,
    required this._notesDao,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final BackupAuthProvider _authProvider;
  final BackupRemoteDataSource _remoteDataSource;
  final NotesDao _notesDao;
  final DateTime Function() _clock;

  @override
  Future<BackupExport> createBackup() async {
    final userId = await _authProvider.currentUserId();
    final remoteData = await _remoteDataSource.fetchUserData(userId);
    late final List<NoteRow> localRows;
    try {
      localRows = await _notesDao.getAllForBackup(userId);
    } on Object {
      throw const DatabaseFailure(
        'Không đọc được ghi chú trong bộ nhớ thiết bị. Bản sao lưu chưa hoàn tất.',
      );
    }

    final remoteNoteById = <String, BackupNote>{
      for (final note in remoteData.notes) note.id: note,
    };
    final localNotes = localRows
        .map((NoteRow row) => _localNoteFromRow(row, userId))
        .where(
          (BackupNote note) =>
              !remoteData.excludedSharedNoteIds.contains(note.id) &&
              !_sameNote(note, remoteNoteById[note.id]),
        )
        .toList();
    final snapshot = BackupSnapshot(
      userId: userId,
      exportedAt: _clock().toUtc(),
      subjects: remoteData.subjects,
      remoteNotes: remoteData.notes,
      localNotes: localNotes,
      attachments: remoteData.attachments,
    );
    try {
      final bytes = await compute(
        BackupArchiveCodec.encodeInWorker,
        snapshot,
        debugLabel: 'encode-smartnote-backup',
      );
      return BackupExport(
        bytes: bytes,
        preview: BackupArchiveCodec.preview(snapshot),
      );
    } on FormatException catch (error) {
      throw DatabaseFailure('Không tạo được bản sao lưu: ${error.message}');
    } on Object {
      throw const DatabaseFailure(
        'Không thể tạo tệp sao lưu. Kiểm tra dung lượng trống trên thiết bị rồi thử lại.',
      );
    }
  }

  @override
  Future<BackupPreview> inspectBackup(Uint8List bytes) async {
    final userId = await _authProvider.currentUserId();
    final snapshot = await _decode(bytes);
    _ensureOwner(snapshot, userId);
    return BackupArchiveCodec.preview(snapshot);
  }

  @override
  Future<BackupRestoreResult> restoreBackup(Uint8List bytes) async {
    final userId = await _authProvider.currentUserId();
    final snapshot = await _decode(bytes);
    _ensureOwner(snapshot, userId);
    final preview = BackupArchiveCodec.preview(snapshot);
    if (preview.totalCount == 0) {
      throw const DatabaseFailure('Bản sao lưu không có dữ liệu để khôi phục.');
    }

    final remoteResult = await _remoteDataSource.restoreUserData(
      userId,
      BackupRemoteData(
        subjects: snapshot.subjects,
        notes: snapshot.remoteNotes,
        attachments: snapshot.attachments,
      ),
    );

    final uniqueLocalNotes = <String, BackupNote>{};
    final skippedIds = <String>{...remoteResult.skippedIds};
    final remoteNotesById = <String, BackupNote>{
      for (final note in snapshot.remoteNotes) note.id: note,
    };
    for (final note in snapshot.localNotes) {
      final remoteVersion = remoteNotesById[note.id];
      if (remoteVersion == null) {
        uniqueLocalNotes[note.id] = note;
      } else if (!_sameNote(note, remoteVersion)) {
        skippedIds.add(note.id);
      }
    }
    for (final note in snapshot.remoteNotes) {
      uniqueLocalNotes.putIfAbsent(note.id, () => note);
    }

    late final List<String> skippedLocalIds;
    try {
      skippedLocalIds = await _notesDao.insertBackupNotesIfMissing(
        uniqueLocalNotes.values
            .map((BackupNote note) => _toCompanion(note, userId))
            .toList(),
      );
    } on Object {
      throw const DatabaseFailure(
        'Dữ liệu đã được khôi phục trên Supabase nhưng không cập nhật được cache trên thiết bị. Hãy mở lại ứng dụng để đồng bộ.',
      );
    }

    skippedIds.addAll(skippedLocalIds);
    final insertedLocalNotes = uniqueLocalNotes.length - skippedLocalIds.length;
    return BackupRestoreResult(
      insertedSubjects: remoteResult.insertedSubjects,
      insertedRemoteNotes: remoteResult.insertedNotes,
      insertedLocalNotes: insertedLocalNotes,
      insertedAttachments: remoteResult.insertedAttachments,
      skippedExisting: skippedIds.length,
    );
  }

  Future<BackupSnapshot> _decode(Uint8List bytes) async {
    try {
      return await compute(
        BackupArchiveCodec.decodeInWorker,
        bytes,
        debugLabel: 'decode-smartnote-backup',
      );
    } on FormatException catch (error) {
      throw DatabaseFailure('Tệp sao lưu không hợp lệ: ${error.message}');
    } on Object {
      throw const DatabaseFailure(
        'Không đọc được tệp sao lưu. Hãy chọn tệp ZIP SmartNote hợp lệ.',
      );
    }
  }

  void _ensureOwner(BackupSnapshot snapshot, String userId) {
    if (snapshot.userId != userId) {
      throw const DatabaseFailure(
        'Bản sao lưu thuộc tài khoản khác. Chỉ có thể khôi phục dữ liệu của tài khoản đang đăng nhập.',
      );
    }
  }

  BackupNote _localNoteFromRow(NoteRow row, String userId) {
    if (row.userId != userId) {
      throw const DatabaseFailure(
        'Không thể sao lưu ghi chú không thuộc tài khoản hiện tại.',
      );
    }
    return BackupNote(
      id: row.id,
      title: row.title,
      content: row.content,
      kind: row.kind,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      subjectId: row.subjectId,
      tags: row.tags.isEmpty
          ? const <String>[]
          : row.tags
                .split(',')
                .map((String tag) => tag.trim())
                .where((String tag) => tag.isNotEmpty)
                .toList(),
      deletedAt: row.deletedAt,
    );
  }

  NotesCompanion _toCompanion(BackupNote note, String userId) {
    final entity = Note(
      id: note.id,
      title: note.title,
      content: note.content,
      kind: NoteKind.fromStorage(note.kind),
      createdAt: note.createdAt,
      updatedAt: note.updatedAt,
      subjectId: note.subjectId,
      tags: note.tags,
    );
    return entity.toCompanion().copyWith(
      userId: Value<String?>(userId),
      deletedAt: Value<DateTime?>(note.deletedAt),
    );
  }

  bool _sameNote(BackupNote left, BackupNote? right) =>
      right != null &&
      left.title == right.title &&
      left.content == right.content &&
      left.kind == right.kind &&
      left.subjectId == right.subjectId &&
      listEquals(left.tags, right.tags) &&
      _sameInstant(left.createdAt, right.createdAt) &&
      _sameInstant(left.updatedAt, right.updatedAt) &&
      (left.deletedAt == null
          ? right.deletedAt == null
          : right.deletedAt != null &&
                _sameInstant(left.deletedAt!, right.deletedAt!));

  bool _sameInstant(DateTime left, DateTime right) =>
      left.millisecondsSinceEpoch == right.millisecondsSinceEpoch;
}
