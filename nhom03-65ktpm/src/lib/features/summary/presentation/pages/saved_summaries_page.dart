import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../domain/entities/note_summary.dart';
import '../../domain/repositories/saved_summary_repository.dart';
import '../widgets/summary_mode_labels.dart';
import '../widgets/summary_result_card.dart';

class SavedSummariesPage extends StatelessWidget {
  const SavedSummariesPage({
    required this.noteTitle,
    required this.summaries,
    super.key,
  });

  final String noteTitle;
  final Stream<List<NoteSummary>> summaries;

  static Route<void> route({
    required String noteId,
    required String noteTitle,
    required SavedSummaryRepository repository,
  }) {
    final summaries = repository.watchForNote(noteId);
    return MaterialPageRoute<void>(
      builder: (_) =>
          SavedSummariesPage(noteTitle: noteTitle, summaries: summaries),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bản tóm tắt đã lưu')),
    body: StreamBuilder<List<NoteSummary>>(
      stream: summaries,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const EmptyState(
            icon: Icons.error_outline,
            title: 'Không đọc được bản đã lưu',
            message: 'Quay lại và mở danh sách lần nữa.',
          );
        }
        final items = snapshot.data;
        if (items == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.bookmark_border,
            title: 'Chưa có bản tóm tắt đã lưu',
            message: 'Sau khi tóm tắt ghi chú, bấm Lưu bản tóm tắt để xem lại tại đây.',
          );
        }

        final localizations = MaterialLocalizations.of(context);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.readingMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(noteTitle, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                for (final summary in items)
                  Card(
                    child: ExpansionTile(
                      leading: const Icon(Icons.bookmark_outline),
                      title: Text(summary.mode.label),
                      subtitle: Text(
                        localizations.formatShortDate(
                          summary.createdAt.toLocal(),
                        ),
                      ),
                      children: [SummaryResultCard(summary: summary)],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
