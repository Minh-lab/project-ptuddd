import 'dart:typed_data';

import '../entities/backup_data.dart';

abstract interface class BackupRepository {
  Future<BackupExport> createBackup();

  Future<BackupPreview> inspectBackup(Uint8List bytes);

  Future<BackupRestoreResult> restoreBackup(Uint8List bytes);
}
