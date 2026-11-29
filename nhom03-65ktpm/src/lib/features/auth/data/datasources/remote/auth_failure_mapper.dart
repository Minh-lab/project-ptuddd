import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/error/failure.dart';

AuthFailure mapSupabaseAuthFailure(Object error) {
  if (error is AuthRetryableFetchException) {
    if (error.statusCode == null) {
      return const AuthFailure(
        'Không có kết nối mạng. Kiểm tra Wi-Fi/4G rồi thử lại.',
        code: 'network-request-failed',
      );
    }
    return const AuthFailure('Máy chủ xác thực tạm thời chưa phản hồi.');
  }
  final code = error is AuthException ? error.code : null;
  final message = switch (code) {
    'invalid_credentials' => 'Email hoặc mật khẩu không đúng.',
    'email_not_confirmed' => 'Hãy xác nhận email trước khi đăng nhập.',
    'email_address_not_authorized' => 'Máy chủ chưa thể gửi thư xác nhận đến địa chỉ này. Liên hệ quản trị viên.',
    'email_address_invalid' => 'Email không hợp lệ.',
    'user_banned' =>
      'Tài khoản này đã bị khoá. Vui lòng liên hệ quản trị viên.',
    'user_already_exists' || 'email_exists' =>
      'Email này đã được đăng ký. Hãy đăng nhập hoặc dùng email khác.',
    'weak_password' => 'Mật khẩu quá yếu. Hãy dùng ít nhất 6 ký tự.',
    'over_request_rate_limit' || 'over_email_send_rate_limit' =>
      'Bạn đã thử quá nhiều lần. Vui lòng đợi vài phút rồi thử lại.',
    'signup_disabled' ||
    'email_provider_disabled' => 'Máy chủ chưa bật đăng ký tài khoản email.',
    _ => 'Không thể xác thực. Vui lòng thử lại.',
  };
  return AuthFailure(message, code: code);
}
