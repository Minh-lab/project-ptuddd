import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/error/failure.dart';
import 'package:smart_note/features/auth/data/datasources/remote/auth_failure_mapper.dart';

void main() {
  AuthFailure mapCode(String code) {
    return mapSupabaseAuthFailure(AuthException('Error', code: code));
  }

  test('sai email hoặc mật khẩu', () {
    expect(
      mapCode('invalid_credentials').message,
      'Email hoặc mật khẩu không đúng.',
    );
    expect(mapCode('email_not_confirmed').message, contains('xác nhận email'));
  });

  test('email đã được đăng ký', () {
    expect(
      mapCode('email_exists').message,
      'Email này đã được đăng ký. Hãy đăng nhập hoặc dùng email khác.',
    );
  });

  test('mật khẩu quá yếu', () {
    expect(
      mapCode('weak_password').message,
      'Mật khẩu quá yếu. Hãy dùng ít nhất 6 ký tự.',
    );
  });

  test('mất mạng được nhận diện là lỗi mạng', () {
    final failure = mapSupabaseAuthFailure(
      AuthRetryableFetchException(message: 'Offline'),
    );

    expect(failure.isNetworkError, isTrue);
    expect(failure.message, contains('kết nối mạng'));
    expect(mapCode('invalid_credentials').isNetworkError, isFalse);
  });

  test('mã lỗi lạ vẫn trả thông báo tiếng Việt kèm mã gốc', () {
    final failure = mapCode('some-new-code');

    expect(failure.message, 'Không thể xác thực. Vui lòng thử lại.');
    expect(failure.code, 'some-new-code');
  });

  test('lỗi không phải AuthException cũng được bọc thành AuthFailure', () {
    final failure = mapSupabaseAuthFailure(StateError('boom'));

    expect(failure, isA<AuthFailure>());
    expect(failure.code, isNull);
  });
}
