import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/app_user.dart';

extension UserMapper on User {
  AppUser toAppUser() {
    final displayName = userMetadata?['display_name'];
    return AppUser(
      id: id,
      email: email ?? '',
      displayName: displayName is String ? displayName : null,
      emailVerified: emailConfirmedAt != null,
    );
  }
}

AppUser? mapUserOrNull(User? user) => user?.toAppUser();
