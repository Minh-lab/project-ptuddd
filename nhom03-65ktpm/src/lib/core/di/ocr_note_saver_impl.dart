import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../features/notes/data/repositories/note_repository_impl.dart';
import '../../features/notes/data/repositories/synced_note_repository.dart';
import '../../features/notes/domain/entities/note.dart';
import '../../features/scan/domain/repositories/ocr_note_saver.dart';
import '../database/app_database.dart';
import '../database/note_attachments_dao.dart';
import '../database/notes_dao.dart';

/// Cầu nối lưu kết quả OCR thành ghi chú mới kèm bản đính kèm ảnh gốc trong Drift.
class OcrNoteSaverImpl implements OcrNoteSaver {
  const OcrNoteSaverImpl({required this.currentDatabase, this.syncedNotes});

  final AppDatabase Function() currentDatabase;
  final SyncedNoteRepository? syncedNotes;

  @override
  Future<String> saveAsNote({
    required String title,
    required String content,
    required String originalImagePath,
    String? croppedImagePath,
    String? ocrRawText,
  }) async {
    final now = DateTime.now();
    final noteId = const Uuid().v4();
    final resolvedTitle = title.trim().isEmpty
        ? 'Ghi chú quét vở'
        : title.trim();

    final note = Note(
      id: noteId,
      title: resolvedTitle,
      content: content,
      kind: NoteKind.note,
      createdAt: now,
      updatedAt: now,
    );
    final attachment = NoteAttachmentsCompanion.insert(
      id: const Uuid().v4(),
      noteId: noteId,
      storagePath: originalImagePath,
      croppedPath: Value(croppedImagePath),
      ocrText: Value(ocrRawText ?? content),
      createdAt: Value(now),
    );
    Future<void> writeAttachment(AppDatabase database) =>
        NoteAttachmentsDao(database).insertAttachment(attachment);

    final syncRepository = syncedNotes;
    if (syncRepository != null) {
      await syncRepository.createNoteWithLocalChanges(
        note,
        writeLocalChanges: writeAttachment,
      );
    } else {
      final database = currentDatabase();
      await database.transaction(() async {
        await NoteRepositoryImpl(NotesDao(database)).createNote(note);
        await writeAttachment(database);
      });
    }

    return noteId;
  }
}
