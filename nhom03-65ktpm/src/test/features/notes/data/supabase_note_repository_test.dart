import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/database/app_database.dart';
import 'package:smart_note/core/database/notes_dao.dart';
import 'package:smart_note/features/notes/data/datasources/remote/note_remote_data_source.dart';
import 'package:smart_note/features/notes/data/models/note_mapper.dart';
import 'package:smart_note/features/notes/data/repositories/note_repository_impl.dart';
import 'package:smart_note/features/notes/data/repositories/supabase_note_repository.dart';
import 'package:smart_note/features/notes/domain/entities/note.dart';

void main() {
  late AppDatabase database;
  late NotesDao notesDao;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    notesDao = NotesDao(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('watchNotes tải ghi chú theo UID rồi lưu vào Drift', () async {
    final remoteDataSource = _FakeNoteRemoteDataSource(<Note>[_remoteNote]);
    final repository = SupabaseNoteRepository(
      NoteRepositoryImpl(notesDao, 'firebase-user-1'),
      notesDao,
      remoteDataSource,
      () => 'firebase-user-1',
    );
    final loaded = Completer<void>();
    final subscription = repository.watchNotes().listen((notes) {
      if (notes.any((note) => note.id == _remoteNote.id) &&
          !loaded.isCompleted) {
        loaded.complete();
      }
    }, onError: loaded.completeError);

    try {
      await loaded.future.timeout(const Duration(seconds: 2));

      expect(remoteDataSource.requestedUserId, 'firebase-user-1');
      final cached = await notesDao.findById(_remoteNote.id, 'firebase-user-1');
      expect(cached, isNotNull);
      expect(cached!.title, _remoteNote.title);
      expect(cached.content, _remoteNote.content);
      expect(await notesDao.getAll('another-user'), isEmpty);
    } finally {
      await subscription.cancel();
    }
  });

  test(
    'giữ bản local mới hơn để đồng bộ không làm mất chỉnh sửa offline',
    () async {
      final remoteNote = _remoteNote.copyWith(
        title: 'Tiêu đề remote cũ',
        updatedAt: DateTime.utc(2026, 11, 25),
      );
      final localNote = _remoteNote.copyWith(
        title: 'Tiêu đề local mới',
        updatedAt: DateTime.utc(2026, 11, 26),
      );
      await notesDao.insertNote(
        localNote.toCompanion().copyWith(
          userId: const Value<String?>('firebase-user-1'),
        ),
      );
      final remoteDataSource = _FakeNoteRemoteDataSource(<Note>[remoteNote]);
      final repository = SupabaseNoteRepository(
        NoteRepositoryImpl(notesDao, 'firebase-user-1'),
        notesDao,
        remoteDataSource,
        () => 'firebase-user-1',
      );
      final subscription = repository.watchNotes().listen((_) {});

      try {
        await remoteDataSource.fetchCompleted.future.timeout(
          const Duration(seconds: 2),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final cached = await notesDao.findById(localNote.id, 'firebase-user-1');
        expect(cached?.title, 'Tiêu đề local mới');
      } finally {
        await subscription.cancel();
      }
    },
  );
}

final Note _remoteNote = Note(
  id: 'e1111111-1111-4111-8111-111111111111',
  title: 'Ghi chú trên Supabase',
  content: 'Nội dung tải về',
  kind: NoteKind.note,
  createdAt: DateTime.utc(2026, 11, 25),
  updatedAt: DateTime.utc(2026, 11, 26),
  tags: const <String>['nhóm'],
);

class _FakeNoteRemoteDataSource implements NoteRemoteDataSource {
  _FakeNoteRemoteDataSource(this.notes);

  final List<Note> notes;
  String? requestedUserId;
  final Completer<void> fetchCompleted = Completer<void>();

  @override
  Future<List<Note>> fetchNotes(String userId) async {
    requestedUserId = userId;
    if (!fetchCompleted.isCompleted) fetchCompleted.complete();
    return notes;
  }
}
