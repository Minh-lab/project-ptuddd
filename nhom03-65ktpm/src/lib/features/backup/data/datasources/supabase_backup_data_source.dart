import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/backup_data.dart';
import '../models/backup_remote_data.dart';
import '../services/backup_archive_codec.dart';
import 'backup_remote_data_source.dart';

class SupabaseBackupDataSource implements BackupRemoteDataSource {
  SupabaseBackupDataSource(this._client);

  static const String _bucket = 'note-images';
  static const int _pageSize = 500;

  final SupabaseClient _client;

  @override
  Future<BackupRemoteData> fetchUserData(String userId) async {
    _requireAccount(userId);
    try {
      final subjects = await _fetchRows(
        'subjects',
        'id, user_id, name, color, created_at, updated_at, deleted_at',
        userId,
      );
      final sharedSnapshotIds = await _fetchSharedSnapshotIds(userId);
      final noteRows = await _fetchRows(
        'notes',
        'id, user_id, title, content, subject_id, tags, kind, created_at, '
            'updated_at, deleted_at',
        userId,
      );
      final notes = noteRows
          .where((Map<String, dynamic> row) {
            _ensureOwner(row, userId);
            return !sharedSnapshotIds.contains(_string(row, 'id'));
          })
          .map(_noteFromRow)
          .toList();
      final noteIds = notes.map((BackupNote note) => note.id).toSet();
      final attachmentRows = noteIds.isEmpty
          ? <Map<String, dynamic>>[]
          : await _fetchRows(
              'note_attachments',
              'id, note_id, user_id, storage_path, page_order, ocr_text, created_at',
              userId,
            );
      final attachments = <BackupAttachment>[];
      var attachmentBytes = 0;
      for (final row in attachmentRows) {
        _ensureOwner(row, userId);
        final noteId = _string(row, 'note_id');
        if (!noteIds.contains(noteId)) continue;
        final path = _string(row, 'storage_path');
        _ensureStoragePathOwned(path, userId);
        final bytes = await _client.storage.from(_bucket).download(path);
        attachmentBytes += bytes.length;
        if (attachmentBytes > BackupArchiveCodec.maxArchiveBytes) {
          throw const DatabaseFailure(
            'Tổng dung lượng tệp đính kèm vượt quá 100 MB. Bản sao lưu chưa hoàn tất.',
          );
        }
        attachments.add(
          BackupAttachment(
            id: _string(row, 'id'),
            noteId: noteId,
            pageOrder: _int(row, 'page_order'),
            createdAt: _dateTime(row, 'created_at'),
            fileExtension: _extensionFromPath(path),
            bytes: bytes,
            ocrText: _optionalString(row, 'ocr_text'),
          ),
        );
      }

      for (final row in subjects) {
        _ensureOwner(row, userId);
      }
      return BackupRemoteData(
        subjects: subjects.map(_subjectFromRow).toList(),
        notes: notes,
        attachments: attachments,
        excludedSharedNoteIds: sharedSnapshotIds,
      );
    } on Failure {
      rethrow;
    } on PostgrestException catch (error) {
      throw _mapPostgrestException(error);
    } on SocketException {
      throw const DatabaseFailure('Không có kết nối Internet để sao lưu.');
    } on TimeoutException {
      throw const DatabaseFailure('Supabase không phản hồi kịp thời.');
    } on StorageException {
      throw const DatabaseFailure(
        'Không tải được tệp đính kèm từ Supabase Storage. Bản sao lưu chưa hoàn tất.',
      );
    } on Object {
      throw const DatabaseFailure(
        'Không thể đọc đầy đủ dữ liệu từ Supabase. Bản sao lưu chưa hoàn tất.',
      );
    }
  }

  @override
  Future<BackupRemoteRestoreResult> restoreUserData(
    String userId,
    BackupRemoteData data,
  ) async {
    _requireAccount(userId);
    if (data.subjects.isEmpty &&
        data.notes.isEmpty &&
        data.attachments.isEmpty) {
      return const BackupRemoteRestoreResult(
        insertedSubjects: 0,
        insertedNotes: 0,
        insertedAttachments: 0,
        insertedNoteIds: <String>[],
        skippedIds: <String>[],
      );
    }

    final uploadedPaths = <String>[];
    final uploadPathByAttachmentId = <String, String>{};
    try {
      for (final attachment in data.attachments) {
        final path = _restoredStoragePath(userId, attachment);
        uploadedPaths.add(path);
        uploadPathByAttachmentId[attachment.id] = path;
        await _client.storage
            .from(_bucket)
            .uploadBinary(
              path,
              attachment.bytes,
              fileOptions: FileOptions(
                upsert: false,
                contentType: _contentTypeForExtension(attachment.fileExtension),
              ),
            );
      }
    } on Object catch (error) {
      await _removeUploadedOrThrow(uploadedPaths, error);
      throw _mapRestoreError(error, 'Không tải được tệp đính kèm lên Storage.');
    }

    final rpcAttachments = data.attachments
        .map(
          (BackupAttachment attachment) => <String, Object?>{
            'id': attachment.id,
            'note_id': attachment.noteId,
            'storage_path': uploadPathByAttachmentId[attachment.id],
            'page_order': attachment.pageOrder,
            'ocr_text': attachment.ocrText,
            'created_at': attachment.createdAt.toUtc().toIso8601String(),
          },
        )
        .toList();

    late final Map<String, dynamic> response;
    try {
      _requireAccount(userId);
      final raw = await _client.rpc(
        'restore_backup_data',
        params: <String, Object?>{
          'p_subjects': data.subjects.map(_subjectToRow).toList(),
          'p_notes': data.notes.map(_noteToRow).toList(),
          'p_attachments': rpcAttachments,
        },
      );
      response = _asMap(raw);
    } on Object catch (error) {
      await _cleanupAfterRpcFailure(userId, uploadPathByAttachmentId, error);
      throw _mapRestoreError(
        error,
        'Không thể khôi phục dữ liệu trên Supabase.',
      );
    }

    final insertedSubjectIds = _stringList(response, 'inserted_subject_ids');
    final insertedNoteIds = _stringList(response, 'inserted_note_ids');
    final insertedAttachmentIds = _stringList(
      response,
      'inserted_attachment_ids',
    );
    final insertedAttachmentSet = insertedAttachmentIds.toSet();
    final unusedPaths = data.attachments
        .where(
          (BackupAttachment attachment) =>
              !insertedAttachmentSet.contains(attachment.id),
        )
        .map(
          (BackupAttachment attachment) =>
              uploadPathByAttachmentId[attachment.id]!,
        )
        .toList();
    await _removeUploadedOrThrow(unusedPaths, null);

    final insertedSubjectSet = insertedSubjectIds.toSet();
    final insertedNoteSet = insertedNoteIds.toSet();
    return BackupRemoteRestoreResult(
      insertedSubjects: insertedSubjectIds.length,
      insertedNotes: insertedNoteIds.length,
      insertedAttachments: insertedAttachmentIds.length,
      insertedNoteIds: insertedNoteIds,
      skippedIds: <String>[
        ...data.subjects
            .where((BackupSubject row) => !insertedSubjectSet.contains(row.id))
            .map((BackupSubject row) => row.id),
        ...data.notes
            .where((BackupNote row) => !insertedNoteSet.contains(row.id))
            .map((BackupNote row) => row.id),
        ...data.attachments
            .where(
              (BackupAttachment row) => !insertedAttachmentSet.contains(row.id),
            )
            .map((BackupAttachment row) => row.id),
      ],
    );
  }

  void _requireAccount(String userId) {
    if (_client.auth.currentUser?.id != userId) {
      throw const DatabaseFailure(
        'Tài khoản đã thay đổi. Hãy mở lại màn hình sao lưu rồi thử lại.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> _fetchRows(
    String table,
    String columns,
    String userId,
  ) async {
    final allRows = <Map<String, dynamic>>[];
    var offset = 0;
    while (true) {
      final rows = await _client
          .from(table)
          .select(columns)
          .eq('user_id', userId)
          .order('id')
          .range(offset, offset + _pageSize - 1);
      for (final Map<String, dynamic> row in rows) {
        allRows.add(row);
      }
      if (rows.length < _pageSize) return allRows;
      offset += _pageSize;
    }
  }

  Future<Set<String>> _fetchSharedSnapshotIds(String userId) async {
    final result = <String>{};
    var offset = 0;
    while (true) {
      final rows = await _client
          .from('note_shares')
          .select('id, note_id, owner_id')
          .eq('owner_id', userId)
          .order('id')
          .range(offset, offset + _pageSize - 1);
      for (final Map<String, dynamic> row in rows) {
        if (row['owner_id'] != userId) {
          throw const DatabaseFailure(
            'Supabase trả về liên kết chia sẻ không thuộc tài khoản hiện tại.',
          );
        }
        result.add(_string(row, 'note_id'));
      }
      if (rows.length < _pageSize) return result;
      offset += _pageSize;
    }
  }

  BackupSubject _subjectFromRow(Map<String, dynamic> row) {
    return BackupSubject(
      id: _string(row, 'id'),
      name: _string(row, 'name'),
      color: _optionalString(row, 'color'),
      createdAt: _dateTime(row, 'created_at'),
      updatedAt: _dateTime(row, 'updated_at'),
      deletedAt: _optionalDateTime(row, 'deleted_at'),
    );
  }

  BackupNote _noteFromRow(Map<String, dynamic> row) {
    final rawTags = row['tags'];
    if (rawTags is! List || rawTags.any((Object? tag) => tag is! String)) {
      throw const FormatException('Supabase trả về tags không hợp lệ.');
    }
    return BackupNote(
      id: _string(row, 'id'),
      title: _string(row, 'title'),
      content: _string(row, 'content'),
      kind: _string(row, 'kind'),
      subjectId: _optionalString(row, 'subject_id'),
      tags: rawTags.cast<String>(),
      createdAt: _dateTime(row, 'created_at'),
      updatedAt: _dateTime(row, 'updated_at'),
      deletedAt: _optionalDateTime(row, 'deleted_at'),
    );
  }

  Map<String, Object?> _subjectToRow(BackupSubject subject) =>
      <String, Object?>{
        'id': subject.id,
        'name': subject.name,
        'color': subject.color,
        'created_at': subject.createdAt.toUtc().toIso8601String(),
        'updated_at': subject.updatedAt.toUtc().toIso8601String(),
        'deleted_at': subject.deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, Object?> _noteToRow(BackupNote note) => <String, Object?>{
    'id': note.id,
    'title': note.title,
    'content': note.content,
    'subject_id': note.subjectId,
    'tags': note.tags,
    'kind': note.kind,
    'created_at': note.createdAt.toUtc().toIso8601String(),
    'updated_at': note.updatedAt.toUtc().toIso8601String(),
    'deleted_at': note.deletedAt?.toUtc().toIso8601String(),
  };

  void _ensureOwner(Map<String, dynamic> row, String userId) {
    if (row['user_id'] != userId) {
      throw const DatabaseFailure(
        'Supabase trả về dữ liệu không thuộc tài khoản hiện tại.',
      );
    }
  }

  void _ensureStoragePathOwned(String path, String userId) {
    final segments = path.split('/');
    if (segments.length < 3 ||
        segments.first != userId ||
        segments.any((String segment) => segment.isEmpty || segment == '..')) {
      throw const DatabaseFailure(
        'Đường dẫn tệp đính kèm không thuộc tài khoản hiện tại.',
      );
    }
  }

  String _restoredStoragePath(String userId, BackupAttachment attachment) {
    if (userId.contains('/') || userId.contains('\\')) {
      throw const DatabaseFailure('mã tài khoản Supabase không hợp lệ.');
    }
    final nonce = List<int>.generate(
      12,
      (_) => Random.secure().nextInt(256),
    ).map((int value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '$userId/${attachment.noteId}/backup_${nonce}_${attachment.id}'
        '${attachment.fileExtension}';
  }

  Future<void> _removeUploadedOrThrow(
    List<String> paths,
    Object? previousError,
  ) async {
    if (paths.isEmpty) return;
    try {
      await _client.storage.from(_bucket).remove(paths);
    } on Object {
      if (previousError == null) {
        throw const DatabaseFailure(
          'Dữ liệu đã được khôi phục nhưng không xóa được tệp tạm trên Storage.',
        );
      }
      throw const DatabaseFailure(
        'Thao tác khôi phục thất bại và không dọn được tệp tải lên tạm. Hãy kiểm tra Supabase Storage.',
      );
    }
  }

  Future<void> _cleanupAfterRpcFailure(
    String userId,
    Map<String, String> uploadedPathByAttachmentId,
    Object error,
  ) async {
    if (uploadedPathByAttachmentId.isEmpty) return;
    final referencedPaths = <String>{};
    var offset = 0;
    try {
      while (true) {
        final rows = await _client
            .from('note_attachments')
            .select('id, user_id, storage_path')
            .eq('user_id', userId)
            .order('id')
            .range(offset, offset + _pageSize - 1);
        for (final Map<String, dynamic> row in rows) {
          _ensureOwner(row, userId);
          final path = _string(row, 'storage_path');
          if (uploadedPathByAttachmentId[row['id']] == path) {
            referencedPaths.add(path);
          }
        }
        if (rows.length < _pageSize) break;
        offset += _pageSize;
      }
    } on Object {
      throw const DatabaseFailure(
        'Không xác định được khôi phục đã ghi lên Supabase hay chưa. Để tránh làm hỏng tệp đính kèm, tệp tạm được giữ lại; hãy kiểm tra dữ liệu rồi thử lại.',
      );
    }

    final unreferencedPaths = uploadedPathByAttachmentId.values
        .where((String path) => !referencedPaths.contains(path))
        .toList();
    await _removeUploadedOrThrow(unreferencedPaths, error);
  }

  DatabaseFailure _mapRestoreError(Object error, String fallback) {
    if (error is PostgrestException) return _mapPostgrestException(error);
    if (error is StorageException) {
      return const DatabaseFailure(
        'Không thể xử lý tệp trong Supabase Storage. Khôi phục chưa hoàn tất.',
      );
    }
    if (error is SocketException) {
      return const DatabaseFailure(
        'Mất kết nối Internet trong khi khôi phục. Hãy thử lại.',
      );
    }
    if (error is TimeoutException) {
      return const DatabaseFailure(
        'Supabase không phản hồi kịp thời. Hãy thử lại.',
      );
    }
    return DatabaseFailure(fallback);
  }

  DatabaseFailure _mapPostgrestException(PostgrestException error) {
    if (error.code == '42501' || error.code == 'PGRST301') {
      return const DatabaseFailure(
        'Supabase từ chối quyền truy cập. Hãy đăng nhập lại và thử lại.',
      );
    }
    if (error.code == '42883' || error.code == 'PGRST202') {
      return const DatabaseFailure(
        'Supabase chưa cài migration khôi phục dữ liệu. Hãy chạy migration Issue #16 rồi thử lại.',
      );
    }
    if (error.code == '23505' ||
        error.code == '23503' ||
        error.code == '23514') {
      return const DatabaseFailure(
        'Dữ liệu backup xung đột với ràng buộc hiện tại. Không có dữ liệu nào bị ghi đè.',
      );
    }
    return const DatabaseFailure(
      'Supabase gặp lỗi khi xử lý dữ liệu. Khôi phục chưa hoàn tất.',
    );
  }

  String _string(Map<String, dynamic> row, String name) {
    final value = row[name];
    if (value is String) return value;
    throw FormatException('Supabase thiếu trường "$name".');
  }

  String? _optionalString(Map<String, dynamic> row, String name) {
    final value = row[name];
    if (value == null || value is String) return value as String?;
    throw FormatException('Supabase trả về trường "$name" không hợp lệ.');
  }

  int _int(Map<String, dynamic> row, String name) {
    final value = row[name];
    if (value is int) return value;
    throw FormatException('Supabase trả về trường "$name" không hợp lệ.');
  }

  DateTime _dateTime(Map<String, dynamic> row, String name) {
    final value = row[name];
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Supabase trả về thời gian "$name" không hợp lệ.');
  }

  DateTime? _optionalDateTime(Map<String, dynamic> row, String name) {
    final value = row[name];
    if (value == null) return null;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Supabase trả về thời gian "$name" không hợp lệ.');
  }

  String _extensionFromPath(String path) {
    final name = path.split('/').last;
    final dot = name.lastIndexOf('.');
    if (dot < 0) return '.bin';
    final extension = name.substring(dot);
    if (!RegExp(r'^\.[a-zA-Z0-9]{1,8}$').hasMatch(extension)) {
      return '.bin';
    }
    return extension.toLowerCase();
  }

  String _contentTypeForExtension(String extension) {
    switch (extension) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.heic':
        return 'image/heic';
      case '.pdf':
        return 'application/pdf';
      default:
        return 'application/octet-stream';
    }
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const FormatException(
      'Supabase trả về kết quả khôi phục không hợp lệ.',
    );
  }

  List<String> _stringList(Map<String, dynamic> response, String name) {
    final value = response[name];
    if (value is! List || value.any((Object? id) => id is! String)) {
      throw FormatException('Supabase thiếu danh sách "$name".');
    }
    return value.cast<String>();
  }
}
