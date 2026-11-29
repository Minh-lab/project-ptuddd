import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/reminder_note_source.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../bloc/reminders_cubit.dart';
import '../pages/reminders_page.dart';

/// Nút mở màn "Nhắc nhở học tập".
///
/// Nơi điều hướng truyền nút này vào màn hình chính, nhờ vậy feature notes
/// không phải import feature reminders.
class OpenRemindersButton extends StatelessWidget {
  const OpenRemindersButton({
    required this.reminderRepository,
    required this.reminderNotes,
    this.asListTile = false,
    super.key,
  });

  final ReminderRepository reminderRepository;
  final ReminderNoteSource reminderNotes;
  final bool asListTile;

  @override
  Widget build(BuildContext context) {
    void open() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<RemindersCubit>(
          create: (_) =>
              RemindersCubit(reminderRepository, reminderNotes)..load(),
          child: const RemindersPage(),
        ),
      ),
    );
    if (asListTile) {
      return ListTile(
        key: const ValueKey<String>('open-reminders'),
        leading: const Icon(Icons.notifications_none),
        title: const Text('Nhắc nhở'),
        subtitle: const Text('Quản lý lịch học'),
        trailing: const Icon(Icons.chevron_right),
        onTap: open,
      );
    }
    return IconButton(
      key: const ValueKey<String>('open-reminders'),
      tooltip: 'Nhắc nhở học tập',
      icon: const Icon(Icons.alarm_outlined),
      onPressed: open,
    );
  }
}
