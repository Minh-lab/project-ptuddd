import '../entities/note_summary.dart';

abstract interface class SavedSummaryRepository {
  Stream<List<NoteSummary>> watchForNote(String noteId);
  Future<void> save(NoteSummary summary);
}
