import 'dart:typed_data';

import '../../../../core/error/failure.dart';
import '../../domain/entities/backup_data.dart';
import '../../domain/repositories/backup_repository.dart';

class UnavailableBackupRepository implements BackupRepository {
  const UnavailableBackupRepository();

  Never _throwUnavailable() => throw const DatabaseFailure(
    'Chưa cấu hình Supabase. Hãy điền SUPABASE_URL và SUPABASE_PUBLISHABLE_KEY trong src/.env.',
  );

  @override
  Future<BackupExport> createBackup() async {
    _throwUnavailable();
  }

  @override
  Future<BackupPreview> inspectBackup(Uint8List bytes) async {
    _throwUnavailable();
  }

  @override
  Future<BackupRestoreResult> restoreBackup(Uint8List bytes) async {
    _throwUnavailable();
  }
}
