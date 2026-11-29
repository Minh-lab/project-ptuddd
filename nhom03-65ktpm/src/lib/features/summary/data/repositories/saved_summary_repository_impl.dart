import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/note_summary.dart';
import '../../domain/entities/summary_mode.dart';
import '../../domain/repositories/saved_summary_repository.dart';

class SavedSummaryRepositoryImpl implements SavedSummaryRepository {
  const SavedSummaryRepositoryImpl(this._database);

  final AppDatabase _database;

  @override
  Stream<List<NoteSummary>> watchForNote(String noteId) {
    final table = _database.savedSummaries;
    final query = _database.select(table)
      ..where((row) => row.noteId.equals(noteId))
      ..orderBy([(row) => OrderingTerm.desc(row.createdAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          NoteSummary(
            noteId: row.noteId,
            mode: SummaryMode.fromApiValue(row.mode),
            content: row.content,
            createdAt: row.createdAt,
            model: row.model,
          ),
      ],
    );
  }

  @override
  Future<void> save(NoteSummary summary) async {
    try {
      await _database
          .into(_database.savedSummaries)
          .insert(
            SavedSummariesCompanion.insert(
              noteId: summary.noteId,
              mode: summary.mode.apiValue,
              content: summary.content,
              createdAt: summary.createdAt,
              model: Value(summary.model),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    } on Object {
      throw const DatabaseFailure('Không lưu được bản tóm tắt trên thiết bị.');
    }
  }
}
