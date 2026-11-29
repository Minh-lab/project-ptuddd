import '../../domain/entities/backup_data.dart';

class BackupRemoteData {
  const BackupRemoteData({
    required this.subjects,
    required this.notes,
    required this.attachments,
    this.excludedSharedNoteIds = const <String>{},
  });

  final List<BackupSubject> subjects;
  final List<BackupNote> notes;
  final List<BackupAttachment> attachments;
  final Set<String> excludedSharedNoteIds;
}

class BackupRemoteRestoreResult {
  const BackupRemoteRestoreResult({
    required this.insertedSubjects,
    required this.insertedNotes,
    required this.insertedAttachments,
    required this.insertedNoteIds,
    required this.skippedIds,
  });

  final int insertedSubjects;
  final int insertedNotes;
  final int insertedAttachments;
  final List<String> insertedNoteIds;
  final List<String> skippedIds;
}
