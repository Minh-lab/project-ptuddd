import '../models/backup_remote_data.dart';

abstract interface class BackupRemoteDataSource {
  Future<BackupRemoteData> fetchUserData(String userId);

  Future<BackupRemoteRestoreResult> restoreUserData(
    String userId,
    BackupRemoteData data,
  );
}
