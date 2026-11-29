import 'package:supabase_flutter/supabase_flutter.dart';

import 'shared_client_config.dart';

abstract final class SupabaseBootstrap {
  static const bool enableSync = bool.fromEnvironment('SMARTNOTE_ENABLE_SYNC');

  static Future<SupabaseClient> initialize(SharedClientConfig config) async {
    final supabase = await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
    );
    return supabase.client;
  }
}
