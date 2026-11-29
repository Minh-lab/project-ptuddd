import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/database/app_database.dart';
import 'package:smart_note/core/database/notes_dao.dart';
import 'package:smart_note/core/error/failure.dart';
import 'package:smart_note/features/backup/data/datasources/backup_auth_provider.dart';
import 'package:smart_note/features/backup/data/datasources/backup_remote_data_source.dart';
import 'package:smart_note/features/backup/data/models/backup_remote_data.dart';
import 'package:smart_note/features/backup/data/repositories/supabase_backup_repository.dart';
import 'package:smart_note/features/backup/data/services/backup_archive_codec.dart';
import 'package:smart_note/features/backup/domain/entities/backup_data.dart';
import 'package:smart_note/features/notes/data/models/note_mapper.dart';
import 'package:smart_note/features/notes/domain/entities/note.dart';

void main() {
  late AppDatabase database;
  late NotesDao notesDao;
  late _FakeBackupAuthProvider authProvider;
  late _FakeBackupRemoteDataSource remoteDataSource;
  late SupabaseBackupRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    notesDao = NotesDao(database);
    authProvider = _FakeBackupAuthProvider('firebase-user-1');
    remoteDataSource = _FakeBackupRemoteDataSource();
    repository = SupabaseBackupRepository(
      authProvider: authProvider,
      remoteDataSource: remoteDataSource,
      notesDao: notesDao,
      clock: () => DateTime.utc(2026, 11, 28),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('backup chứa dữ liệu remote, local và bytes attachment', () async {
    remoteDataSource.data = _remoteData(withAttachment: true);
    await notesDao.insertNote(
      _localNote(
        'local-note-1',
        'Bản local',
      ).toCompanion().copyWith(userId: const Value<String?>('firebase-user-1')),
    );
    await notesDao.insertNote(
      _localNote(
        'another-user-note',
        'Không thuộc tài khoản',
      ).toCompanion().copyWith(userId: const Value<String?>('firebase-user-2')),
    );

    final result = await repository.createBackup();
    final snapshot = BackupArchiveCodec.decode(result.bytes);

    expect(remoteDataSource.requestedUserId, 'firebase-user-1');
    expect(result.preview.subjectCount, 1);
    expect(result.preview.remoteNoteCount, 1);
    expect(result.preview.localNoteCount, 1);
    expect(result.preview.attachmentCount, 1);
    expect(snapshot.attachments.single.bytes, <int>[1, 2, 3, 4]);
    expect(snapshot.localNotes.single.id, 'local-note-1');
  });

  test('backup rỗng vẫn tạo được file có version', () async {
    remoteDataSource.data = const BackupRemoteData(
      subjects: <BackupSubject>[],
      notes: <BackupNote>[],
      attachments: <BackupAttachment>[],
    );

    final result = await repository.createBackup();
    final snapshot = BackupArchiveCodec.decode(result.bytes);

    expect(result.preview.totalCount, 0);
    expect(snapshot.userId, 'firebase-user-1');
  });

  test('backup không tính lại bản cache trùng dữ liệu remote', () async {
    remoteDataSource.data = _remoteData();
    await notesDao.insertNote(
      Note(
        id: _remoteNoteId,
        title: 'Tiêu đề',
        content: 'Ghi chú khôi phục',
        kind: NoteKind.note,
        createdAt: _exportedAt,
        updatedAt: _exportedAt,
        tags: const <String>['ôn tập'],
      ).toCompanion().copyWith(userId: const Value<String?>('firebase-user-1')),
    );

    final result = await repository.createBackup();
    final snapshot = BackupArchiveCodec.decode(result.bytes);

    expect(result.preview.localNoteCount, 0);
    expect(snapshot.localNotes, isEmpty);
  });

  test('backup bỏ qua cache của bản chụp chia sẻ', () async {
    remoteDataSource.data = const BackupRemoteData(
      subjects: <BackupSubject>[],
      notes: <BackupNote>[],
      attachments: <BackupAttachment>[],
      excludedSharedNoteIds: <String>{'shared-snapshot'},
    );
    await notesDao.insertNote(
      _localNote(
        'shared-snapshot',
        'Bản chụp',
      ).toCompanion().copyWith(userId: const Value<String?>('firebase-user-1')),
    );

    final result = await repository.createBackup();

    expect(result.preview.localNoteCount, 0);
  });

  test('backup dừng khi chưa đăng nhập', () async {
    authProvider.error = const DatabaseFailure(
      'Vui lòng đăng nhập trước khi sao lưu.',
    );

    await expectLater(
      repository.createBackup(),
      throwsA(isA<DatabaseFailure>()),
    );
    expect(remoteDataSource.requestedUserId, isNull);
  });

  test('lỗi mạng, máy chủ và RLS không thành backup thành công', () async {
    for (final message in <String>[
      'Không có kết nối Internet.',
      'Supabase gặp lỗi máy chủ.',
      'Supabase từ chối quyền truy cập theo RLS.',
    ]) {
      remoteDataSource.fetchError = DatabaseFailure(message);

      await expectLater(
        repository.createBackup(),
        throwsA(
          isA<DatabaseFailure>().having(
            (DatabaseFailure error) => error.message,
            'message',
            message,
          ),
        ),
      );
    }
  });

  test('restore thêm dữ liệu và ghi vào cache nếu ID chưa tồn tại', () async {
    remoteDataSource.restoreResult = const BackupRemoteRestoreResult(
      insertedSubjects: 1,
      insertedNotes: 1,
      insertedAttachments: 1,
      insertedNoteIds: <String>[_remoteNoteId],
      skippedIds: <String>[],
    );

    final result = await repository.restoreBackup(
      BackupArchiveCodec.encode(_snapshot(withAttachment: true)),
    );
    final cached = await notesDao.findById(_remoteNoteId, 'firebase-user-1');

    expect(remoteDataSource.restoreUserId, 'firebase-user-1');
    expect(result.isComplete, isTrue);
    expect(result.insertedRemoteNotes, 1);
    expect(result.insertedAttachments, 1);
    expect(cached?.content, 'Ghi chú khôi phục');
  });

  test('restore báo rõ backup rỗng và không ghi dữ liệu', () async {
    final bytes = BackupArchiveCodec.encode(
      BackupSnapshot(
        userId: 'firebase-user-1',
        exportedAt: _exportedAt,
        subjects: <BackupSubject>[],
        remoteNotes: <BackupNote>[],
        localNotes: <BackupNote>[],
        attachments: <BackupAttachment>[],
      ),
    );

    expect((await repository.inspectBackup(bytes)).totalCount, 0);
    await expectLater(
      repository.restoreBackup(bytes),
      throwsA(isA<DatabaseFailure>()),
    );
    expect(remoteDataSource.restoreUserId, isNull);
  });

  test('không khôi phục file thuộc UID khác', () async {
    final bytes = BackupArchiveCodec.encode(
      _snapshot(userId: 'firebase-user-2'),
    );

    await expectLater(
      repository.restoreBackup(bytes),
      throwsA(isA<DatabaseFailure>()),
    );
    expect(remoteDataSource.restoreUserId, isNull);
  });

  test(
    'ID xung đột local được giữ nguyên và báo khôi phục chưa hoàn tất',
    () async {
      await notesDao.insertNote(
        _localNote(_remoteNoteId, 'Nội dung mới trên máy')
            .toCompanion()
            .copyWith(userId: const Value<String?>('firebase-user-1')),
      );
      remoteDataSource.restoreResult = const BackupRemoteRestoreResult(
        insertedSubjects: 0,
        insertedNotes: 0,
        insertedAttachments: 0,
        insertedNoteIds: <String>[],
        skippedIds: <String>[_remoteNoteId],
      );

      final result = await repository.restoreBackup(
        BackupArchiveCodec.encode(
          _snapshot(
            localNotes: <BackupNote>[_backupNote(_remoteNoteId, 'Bản cũ')],
          ),
        ),
      );
      final local = await notesDao.findById(_remoteNoteId, 'firebase-user-1');

      expect(local?.content, 'Nội dung mới trên máy');
      expect(result.isComplete, isFalse);
      expect(result.skippedExisting, greaterThan(0));
    },
  );

  test('restore lỗi từ Supabase không sửa cache local', () async {
    remoteDataSource.restoreError = const DatabaseFailure(
      'Supabase từ chối ghi theo RLS.',
    );

    await expectLater(
      repository.restoreBackup(BackupArchiveCodec.encode(_snapshot())),
      throwsA(isA<DatabaseFailure>()),
    );
    expect(await notesDao.findById(_remoteNoteId, 'firebase-user-1'), isNull);
  });

  test('không đọc ZIP hỏng hoặc phiên bản schema không hỗ trợ', () {
    expect(
      () => BackupArchiveCodec.decode(Uint8List.fromList(<int>[1, 2, 3])),
      throwsA(anything),
    );

    final manifest = utf8.encode(
      jsonEncode(<String, Object?>{
        'formatVersion': 999,
        'userId': 'firebase-user-1',
        'exportedAt': _exportedAt.toIso8601String(),
        'subjects': <Object?>[],
        'remoteNotes': <Object?>[],
        'localNotes': <Object?>[],
        'attachments': <Object?>[],
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile('manifest.json', manifest.length, manifest));
    final bytes = Uint8List.fromList(ZipEncoder().encode(archive));

    expect(
      () => BackupArchiveCodec.decode(bytes),
      throwsA(isA<FormatException>()),
    );
  });
}

const String _remoteNoteId = 'e1111111-1111-4111-8111-111111111111';
final DateTime _exportedAt = DateTime.utc(2026, 11, 28);

BackupRemoteData _remoteData({bool withAttachment = false}) {
  return BackupRemoteData(
    subjects: <BackupSubject>[
      BackupSubject(
        id: 'a1111111-1111-4111-8111-111111111111',
        name: 'Toán',
        createdAt: _exportedAt,
        updatedAt: _exportedAt,
      ),
    ],
    notes: <BackupNote>[_backupNote(_remoteNoteId, 'Ghi chú khôi phục')],
    attachments: withAttachment
        ? <BackupAttachment>[
            BackupAttachment(
              id: 'b1111111-1111-4111-8111-111111111111',
              noteId: _remoteNoteId,
              pageOrder: 0,
              createdAt: _exportedAt,
              fileExtension: '.jpg',
              bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
            ),
          ]
        : const <BackupAttachment>[],
  );
}

BackupSnapshot _snapshot({
  String userId = 'firebase-user-1',
  bool withAttachment = false,
  List<BackupNote> localNotes = const <BackupNote>[],
}) {
  final data = _remoteData(withAttachment: withAttachment);
  return BackupSnapshot(
    userId: userId,
    exportedAt: _exportedAt,
    subjects: data.subjects,
    remoteNotes: data.notes,
    localNotes: localNotes,
    attachments: data.attachments,
  );
}

BackupNote _backupNote(String id, String content) => BackupNote(
  id: id,
  title: 'Tiêu đề',
  content: content,
  kind: 'note',
  createdAt: _exportedAt,
  updatedAt: _exportedAt,
  tags: const <String>['ôn tập'],
);

Note _localNote(String id, String content) => Note(
  id: id,
  title: 'Ghi chú local',
  content: content,
  kind: NoteKind.note,
  createdAt: _exportedAt,
  updatedAt: _exportedAt,
);

class _FakeBackupAuthProvider implements BackupAuthProvider {
  _FakeBackupAuthProvider(this.userId);

  final String userId;
  Object? error;

  @override
  Future<String> currentUserId() async {
    if (error case final Object value) throw value;
    return userId;
  }
}

class _FakeBackupRemoteDataSource implements BackupRemoteDataSource {
  BackupRemoteData data = const BackupRemoteData(
    subjects: <BackupSubject>[],
    notes: <BackupNote>[],
    attachments: <BackupAttachment>[],
  );
  BackupRemoteRestoreResult restoreResult = const BackupRemoteRestoreResult(
    insertedSubjects: 0,
    insertedNotes: 0,
    insertedAttachments: 0,
    insertedNoteIds: <String>[],
    skippedIds: <String>[],
  );
  Object? fetchError;
  Object? restoreError;
  String? requestedUserId;
  String? restoreUserId;

  @override
  Future<BackupRemoteData> fetchUserData(String userId) async {
    requestedUserId = userId;
    if (fetchError case final Object error) throw error;
    return data;
  }

  @override
  Future<BackupRemoteRestoreResult> restoreUserData(
    String userId,
    BackupRemoteData data,
  ) async {
    restoreUserId = userId;
    if (restoreError case final Object error) throw error;
    return restoreResult;
  }
}
