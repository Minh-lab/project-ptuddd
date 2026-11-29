import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_note/features/auth/data/datasources/remote/supabase_auth_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const user = {'id': 'supabase-user', 'email': 'test@example.com'};
  const jsonHeaders = {'Content-Type': 'application/json'};

  GoTrueClient authFor(Future<http.Response> Function(http.Request) handler) {
    final auth = GoTrueClient(
      url: 'https://project.example/auth/v1',
      autoRefreshToken: false,
      flowType: AuthFlowType.implicit,
      httpClient: MockClient(handler),
    );
    addTearDown(auth.dispose);
    return auth;
  }

  test(
    'uses a password session and clears the local session on logout',
    () async {
      final auth = authFor((request) async {
        if (request.url.path.endsWith('/token')) {
          expect(request.url.queryParameters['grant_type'], 'password');
          expect(jsonDecode(request.body)['email'], user['email']);
          return http.Response(
            jsonEncode({
              'access_token': 'example.session.token',
              'refresh_token': 'example-refresh',
              'token_type': 'bearer',
              'user': user,
            }),
            200,
            headers: jsonHeaders,
          );
        }
        expect(request.url.path, '/auth/v1/logout');
        expect(request.url.queryParameters['scope'], 'local');
        return http.Response('', 204);
      });
      final source = SupabaseAuthDataSource(auth);
      final events = source
          .authStateChanges()
          .map((user) => user?.id)
          .take(3)
          .toList();
      expect(
        (await source.signIn(
          email: ' test@example.com ',
          password: 'test-pass',
        )).id,
        user['id'],
      );
      expect(source.currentUser?.id, user['id']);
      await source.signOut();
      expect(await events, [null, user['id'], null]);
      expect(source.currentUser, isNull);
    },
  );

  test(
    'does not create a local session while email confirmation is pending',
    () async {
      final auth = authFor((request) async {
        expect(request.url.path, '/auth/v1/signup');
        expect(jsonDecode(request.body)['data'], {'display_name': 'Test'});
        return http.Response(jsonEncode(user), 200, headers: jsonHeaders);
      });
      final source = SupabaseAuthDataSource(auth);
      expect(
        await source.signUp(
          email: 'test@example.com',
          password: 'test-pass',
          displayName: ' Test ',
        ),
        isNull,
      );
      expect(source.currentUser, isNull);
    },
  );
}
