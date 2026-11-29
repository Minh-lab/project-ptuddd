import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/database/app_database.dart';
import 'package:smart_note/features/summary/data/repositories/saved_summary_repository_impl.dart';
import 'package:smart_note/features/summary/domain/entities/note_summary.dart';
import 'package:smart_note/features/summary/domain/entities/summary_mode.dart';

void main() {
  test('nâng cấp schema 5 giữ lại ghi chú đã có', () async {
    final database = AppDatabase(
      NativeDatabase.memory(
        setup: (sqlite) {
          sqlite.execute('CREATE TABLE notes (id TEXT PRIMARY KEY)');
          sqlite.execute("INSERT INTO notes (id) VALUES ('existing-note')");
          sqlite.execute('PRAGMA user_version = 5');
        },
      ),
    );
    addTearDown(database.close);
    final repository = SavedSummaryRepositoryImpl(database);
    final summary = NoteSummary(
      noteId: 'existing-note',
      mode: SummaryMode.long,
      content: 'Tóm tắt ghi chú đã có.',
      createdAt: DateTime(2026, 11, 29),
    );
    await repository.save(summary);
    expect(await repository.watchForNote('existing-note').first, [summary]);
  });

  test('lưu qua lần mở lại, lọc đúng ghi chú và bỏ qua lưu trùng', () async {
    final folder = await Directory.systemTemp.createTemp('saved_summary_test');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/notes.sqlite');
    final database = AppDatabase(NativeDatabase(file));
    await database
        .into(database.notes)
        .insert(NotesCompanion.insert(id: 'note-1'));
    final repository = SavedSummaryRepositoryImpl(database);
    final summary = NoteSummary(
      noteId: 'note-1',
      mode: SummaryMode.short,
      content: 'Đạo hàm và tích phân.',
      createdAt: DateTime(2026, 11, 29, 8),
    );
    await repository.save(summary);
    await repository.save(summary);
    await database.close();

    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final saved = SavedSummaryRepositoryImpl(reopened);
    expect(await saved.watchForNote('note-1').first, [summary]);
    expect(await saved.watchForNote('note-2').first, isEmpty);
  });
}
