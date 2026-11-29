import 'package:flutter/material.dart';

import '../../../../core/di/app_dependencies.dart';
import '../../../../core/sync/sync_status.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../backup/presentation/pages/backup_restore_page.dart';
import '../../../reminders/presentation/widgets/open_reminders_button.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.dependencies,
    required this.themeMode,
    this.onThemeSelected,
    this.accountName,
    this.accountEmail,
    this.logoutAction,
    super.key,
  });

  final AppDependencies dependencies;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeSelected;
  final String? accountName;
  final String? accountEmail;
  final Widget? logoutAction;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.notes(Theme.of(context)),
      child: Builder(builder: _buildPage),
    );
  }

  Widget _buildPage(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final backup = dependencies.backupRepository;

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSizes.settingsMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            children: [
              Text('Cài đặt', style: theme.textTheme.headlineLarge),
              const SizedBox(height: 18),
              _profile(context),
              const SizedBox(height: 23),
              Text('Giao diện', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Row(
                    children: [
                      _ThemeChoice(
                        label: 'Theo hệ thống',
                        icon: Icons.brightness_auto_outlined,
                        selected: themeMode == ThemeMode.system,
                        onTap: onThemeSelected == null
                            ? null
                            : () => onThemeSelected!(ThemeMode.system),
                      ),
                      _ThemeChoice(
                        label: 'Sáng',
                        icon: Icons.light_mode_outlined,
                        selected: themeMode == ThemeMode.light,
                        onTap: onThemeSelected == null
                            ? null
                            : () => onThemeSelected!(ThemeMode.light),
                      ),
                      _ThemeChoice(
                        label: 'Tối',
                        icon: Icons.dark_mode_outlined,
                        selected: themeMode == ThemeMode.dark,
                        onTap: onThemeSelected == null
                            ? null
                            : () => onThemeSelected!(ThemeMode.dark),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 23),
              Text('Dữ liệu và học tập', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              _box(context, [
                OpenRemindersButton(
                  reminderRepository: dependencies.reminderRepository,
                  reminderNotes: dependencies.reminderNotes,
                  asListTile: true,
                ),
                const Divider(height: 1),
                StreamBuilder<SyncStatus>(
                  stream: dependencies.syncMonitor.stream,
                  initialData: dependencies.syncMonitor.status,
                  builder: (context, snapshot) {
                    final status = _syncLabel(snapshot.data);
                    return ListTile(
                      leading: const Icon(Icons.sync),
                      title: const Text('Đồng bộ'),
                      subtitle: Text(status),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showDetails(
                        context,
                        'Đồng bộ',
                        dependencies.syncMonitor.lastMessage ?? status,
                      ),
                    );
                  },
                ),
                if (backup != null) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined),
                    title: const Text('Sao lưu và khôi phục'),
                    subtitle: const Text('Xuất hoặc nhập tệp ZIP'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => BackupRestorePage(
                          repository: backup,
                          fileGateway: dependencies.backupFileGateway,
                        ),
                      ),
                    ),
                  ),
                ],
              ]),
              if (logoutAction case final action?) ...[
                const SizedBox(height: 23),
                Text('Tài khoản', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                _box(context, [action]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _profile(BuildContext context) {
    final theme = Theme.of(context);
    final name = accountName?.trim() ?? '';
    final email = accountEmail?.trim() ?? '';
    final identity = name.isNotEmpty ? name : email;
    final dark = theme.brightness == Brightness.dark;
    return Card.filled(
      color: dark ? NotesColors.surface : NotesColors.blue50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: NotesColors.cobalt,
          foregroundColor: Colors.white,
          child: identity.isEmpty
              ? const Icon(Icons.person_outline)
              : Text(identity.characters.first.toUpperCase()),
        ),
        title: Text(
          name.isEmpty ? 'Tài khoản' : name,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: email.isEmpty ? null : Text(email),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showDetails(
          context,
          'Tài khoản',
          [name, email].where((value) => value.isNotEmpty).join('\n'),
        ),
      ),
    );
  }

  Widget _box(BuildContext context, List<Widget> children) {
    final theme = Theme.of(context);
    return Card.filled(
      color: theme.brightness == Brightness.dark
          ? NotesColors.surface
          : NotesColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(children: children),
    );
  }

  void _showDetails(BuildContext context, String title, String content) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  String _syncLabel(SyncStatus? syncStatus) => switch (syncStatus) {
    SyncStatus.syncing => 'Đang đồng bộ',
    SyncStatus.synced => 'Đã đồng bộ',
    SyncStatus.error => 'Lỗi đồng bộ',
    _ => 'Đang lưu trên thiết bị',
  };
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(11),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
              child: Column(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
