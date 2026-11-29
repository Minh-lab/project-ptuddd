import 'package:flutter_test/flutter_test.dart';
import 'package:smart_note/core/services/shared_client_config.dart';

void main() {
  test('cấu hình mặc định cho phép chạy với dự án nhóm ngay khi clone', () {
    const config = SharedClientConfig();
    expect(Uri.parse(config.supabaseUrl).scheme, 'https');
    expect(config.supabasePublishableKey, startsWith('sb_publishable_'));
    final endpoint = Uri.parse(config.aiEndpoint);
    expect(endpoint.origin, Uri.parse(config.supabaseUrl).origin);
    expect(endpoint.path, '/functions/v1/summarize-note-supabase');
  });
}
