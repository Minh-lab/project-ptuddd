import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../bloc/auth_cubit.dart';

/// Nút đăng xuất đặt trên AppBar; hỏi xác nhận trước khi đăng xuất.
class LogoutButton extends StatelessWidget {
  const LogoutButton({
    this.closeParentRoute = false,
    this.asListTile = false,
    super.key,
  });

  final bool closeParentRoute;
  final bool asListTile;

  Future<void> _confirmAndSignOut(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<AuthCubit>();
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Đăng xuất?',
      message: 'Bạn sẽ cần đăng nhập lại để tiếp tục sử dụng SmartNote.',
      confirmLabel: 'Đăng xuất',
      isDestructive: true,
    );

    if (!confirmed) {
      return;
    }
    if (closeParentRoute && context.mounted) {
      Navigator.of(context).pop();
    }
    await cubit.signOut();
    messenger.showSnackBar(const SnackBar(content: Text('Đã đăng xuất.')));
  }

  @override
  Widget build(BuildContext context) {
    if (asListTile) {
      final color = Theme.of(context).brightness == Brightness.dark
          ? NotesColors.logoutDark
          : NotesColors.logoutLight;
      return ListTile(
        textColor: color,
        iconColor: color,
        leading: const Icon(Icons.logout_rounded),
        title: const Text('Đăng xuất'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _confirmAndSignOut(context),
      );
    }
    return IconButton(
      tooltip: 'Đăng xuất',
      icon: const Icon(Icons.logout_rounded),
      onPressed: () => _confirmAndSignOut(context),
    );
  }
}
