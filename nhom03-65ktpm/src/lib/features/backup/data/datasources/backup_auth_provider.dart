import '../../../../core/error/failure.dart';
import '../../../auth/domain/repositories/auth_repository.dart';

abstract interface class BackupAuthProvider {
  Future<String> currentUserId();
}

class AccountBackupAuthProvider implements BackupAuthProvider {
  const AccountBackupAuthProvider(this._auth);

  final AuthRepository _auth;

  @override
  Future<String> currentUserId() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DatabaseFailure('Vui lòng đăng nhập trước khi sao lưu.');
    }
    return user.id;
  }
}
