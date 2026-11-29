import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/error/failure.dart';
import 'auth_failure_mapper.dart';

class SupabaseAuthDataSource {
  SupabaseAuthDataSource(this._auth);

  final GoTrueClient _auth;

  User? get currentUser => _auth.currentSession?.user;

  Stream<User?> authStateChanges() =>
      Stream<User?>.multi((controller) {
        final subscription = _auth.onAuthStateChange.listen(
          (event) => controller.add(event.session?.user),
          onError: (Object error, StackTrace stackTrace) {
            // Keep the restored session if a background refresh fails offline.
            controller.add(currentUser);
          },
        );
        controller.add(currentUser);
        controller.onCancel = subscription.cancel;
      }).distinct(
        (previous, next) =>
            previous?.id == next?.id &&
            previous?.updatedAt == next?.updatedAt &&
            previous?.emailConfirmedAt == next?.emailConfirmedAt,
      );

  Future<User> signIn({required String email, required String password}) async {
    final response = await _run(
      () => _auth.signInWithPassword(email: email.trim(), password: password),
    );
    final user = response.session?.user;
    if (user == null) {
      throw const AuthFailure('Không thể đăng nhập. Vui lòng thử lại.');
    }
    return user;
  }

  Future<User?> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final name = displayName?.trim();
    final response = await _run(
      () => _auth.signUp(
        email: email.trim(),
        password: password,
        data: name == null || name.isEmpty ? null : {'display_name': name},
      ),
    );
    if (response.user == null) {
      throw const AuthFailure('Không thể tạo tài khoản. Vui lòng thử lại.');
    }
    return response.session?.user;
  }

  Future<void> signOut() =>
      _run(() => _auth.signOut(scope: SignOutScope.local));

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception catch (error) {
      throw mapSupabaseAuthFailure(error);
    }
  }
}
