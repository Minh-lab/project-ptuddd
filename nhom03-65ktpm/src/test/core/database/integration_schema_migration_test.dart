import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/database/app_database.dart';

void main() {
  test('schema 5 adds attachments and preserves the version 4 notes', () async {
    final database = AppDatabase(
      NativeDatabase.memory(
        setup: (sqlite) {
          sqlite.execute('CREATE TABLE notes (id TEXT PRIMARY KEY)');
          sqlite.execute("INSERT INTO notes (id) VALUES ('existing-note')");
          sqlite.execute('PRAGMA user_version = 4');
        },
      ),
    );
    addTearDown(database.close);

    expect(await database.select(database.noteAttachments).get(), isEmpty);
    final oldNote = await database
        .customSelect('SELECT id FROM notes')
        .getSingle();
    expect(oldNote.read<String>('id'), 'existing-note');
  });

  for (final table in ['reminders', 'subjects']) {
    test(
      'schema 4 adds the other feature table and keeps existing $table data',
      () async {
        final database = AppDatabase(
          NativeDatabase.memory(
            setup: (sqlite) {
              sqlite.execute('CREATE TABLE $table (id TEXT PRIMARY KEY)');
              sqlite.execute(
                "INSERT INTO $table (id) VALUES ('already-local')",
              );
              sqlite.execute('PRAGMA user_version = 3');
            },
          ),
        );
        addTearDown(database.close);

        final tables = await database
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
            .get();
        expect(
          tables.map((row) => row.read<String>('name')),
          containsAll(['reminders', 'subjects']),
        );

        final oldRow = await database
            .customSelect('SELECT id FROM $table')
            .getSingle();
        expect(oldRow.read<String>('id'), 'already-local');
      },
    );
  }
}
