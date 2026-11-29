import 'dart:typed_data';

class BackupSubject {
  const BackupSubject({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.color,
    this.deletedAt,
  });

  final String id;
  final String name;
  final String? color;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
}

class BackupNote {
  const BackupNote({
    required this.id,
    required this.title,
    required this.content,
    required this.kind,
    required this.createdAt,
    required this.updatedAt,
    required this.tags,
    this.subjectId,
    this.deletedAt,
  });

  final String id;
  final String title;
  final String content;
  final String kind;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? subjectId;
  final List<String> tags;
  final DateTime? deletedAt;
}

class BackupAttachment {
  const BackupAttachment({
    required this.id,
    required this.noteId,
    required this.pageOrder,
    required this.createdAt,
    required this.fileExtension,
    required this.bytes,
    this.ocrText,
  });

  final String id;
  final String noteId;
  final int pageOrder;
  final DateTime createdAt;
  final String fileExtension;
  final Uint8List bytes;
  final String? ocrText;
}

class BackupSnapshot {
  const BackupSnapshot({
    required this.userId,
    required this.exportedAt,
    required this.subjects,
    required this.remoteNotes,
    required this.localNotes,
    required this.attachments,
  });

  final String userId;
  final DateTime exportedAt;
  final List<BackupSubject> subjects;
  final List<BackupNote> remoteNotes;
  final List<BackupNote> localNotes;
  final List<BackupAttachment> attachments;
}

class BackupPreview {
  const BackupPreview({
    required this.subjectCount,
    required this.remoteNoteCount,
    required this.localNoteCount,
    required this.attachmentCount,
  });

  final int subjectCount;
  final int remoteNoteCount;
  final int localNoteCount;
  final int attachmentCount;

  int get totalCount =>
      subjectCount + remoteNoteCount + localNoteCount + attachmentCount;
}

class BackupExport {
  const BackupExport({required this.bytes, required this.preview});

  final Uint8List bytes;
  final BackupPreview preview;
}

class BackupRestoreResult {
  const BackupRestoreResult({
    required this.insertedSubjects,
    required this.insertedRemoteNotes,
    required this.insertedLocalNotes,
    required this.insertedAttachments,
    required this.skippedExisting,
  });

  final int insertedSubjects;
  final int insertedRemoteNotes;
  final int insertedLocalNotes;
  final int insertedAttachments;
  final int skippedExisting;

  bool get isComplete => skippedExisting == 0;
}
