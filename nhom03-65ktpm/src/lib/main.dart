import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/di/app_dependencies.dart';
import 'core/services/shared_client_config.dart';
import 'core/services/supabase_bootstrap.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/error_view.dart';
import 'features/auth/data/datasources/remote/supabase_auth_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _startApp();
}

Future<void> _startApp() async {
  const config = SharedClientConfig();
  final SupabaseClient supabase;
  try {
    supabase = await SupabaseBootstrap.initialize(config);
  } on Exception {
    runApp(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SafeArea(
            child: ErrorView(
              message:
                  'Không thể khởi tạo Supabase. Kiểm tra cấu hình và thử lại.',
              onRetry: _startApp,
            ),
          ),
        ),
      ),
    );
    return;
  }

  final dependencies = AppDependencies.create(
    databaseName: 'smart_note_supabase',
    isolateLocalData: true,
    authRepository: AuthRepositoryImpl(SupabaseAuthDataSource(supabase.auth)),
    accountClient: supabase,
    supabaseClient: SupabaseBootstrap.enableSync ? supabase : null,
    defaultAiEndpoint: config.aiEndpoint,
    aiPublishableKey: config.supabasePublishableKey,
    sessionTokenProvider: () async => supabase.auth.currentSession?.accessToken,
  );
  runApp(
    SmartNoteApp(
      dependencies: dependencies,
      linkStream: AppLinks().uriLinkStream,
    ),
  );
}
