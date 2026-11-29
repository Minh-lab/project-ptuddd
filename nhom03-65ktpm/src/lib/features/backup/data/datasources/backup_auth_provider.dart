import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/error/failure.dart';

abstract interface class BackupAuthProvider {
  Future<String> currentUserId();
}

class FirebaseBackupAuthProvider implements BackupAuthProvider {
  FirebaseBackupAuthProvider(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<String> currentUserId() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const DatabaseFailure('Vui lòng đăng nhập trước khi sao lưu.');
    }

    try {
      final token = await user.getIdTokenResult(true);
      if (token.claims?['sub'] != user.uid) {
        throw const DatabaseFailure(
          'Phiên Firebase không hợp lệ. Vui lòng đăng xuất rồi đăng nhập lại.',
        );
      }
      if (token.claims?['role'] != 'authenticated') {
        throw const DatabaseFailure(
          'Tài khoản chưa được cấp quyền Supabase. Kiểm tra cấu hình Firebase third-party auth và claim role=authenticated.',
        );
      }
      return user.uid;
    } on DatabaseFailure {
      rethrow;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'network-request-failed') {
        throw const DatabaseFailure(
          'Không thể xác thực với Firebase do mất kết nối mạng.',
        );
      }
      throw const DatabaseFailure(
        'Không làm mới được phiên Firebase. Vui lòng đăng nhập lại.',
      );
    } on Object {
      throw const DatabaseFailure(
        'Không xác thực được tài khoản Firebase. Hãy kiểm tra mạng và đăng nhập lại.',
      );
    }
  }
}
