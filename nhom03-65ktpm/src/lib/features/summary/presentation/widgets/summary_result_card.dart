import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/note_summary.dart';
import '../../domain/repositories/saved_summary_repository.dart';
import 'summary_mode_labels.dart';

/// Khối kết quả tóm tắt: nội dung, số từ, thời gian chờ và nút sao chép.
class SummaryResultCard extends StatelessWidget {
  const SummaryResultCard({required this.summary, this.elapsed, super.key});

  final NoteSummary summary;

  /// Thời gian từ lúc gọi đến lúc có kết quả (tiêu chí ~15 giây của #12).
  final Duration? elapsed;

  String get _meta {
    final parts = <String>['${summary.wordCount} từ', summary.mode.label];
    if (elapsed != null) {
      final seconds = (elapsed!.inMilliseconds / 1000)
          .toStringAsFixed(1)
          .replaceAll('.', ',');
      parts.add('xong trong $seconds giây');
    }
    return parts.join(' · ');
  }

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: summary.content));
    if (!context.mounted) {
      return;
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Đã sao chép bản tóm tắt.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome, size: 18, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Kết quả tóm tắt',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Sao chép',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () => _copy(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(summary.content, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.md),
          Text(
            _meta,
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class SaveSummaryButton extends StatefulWidget {
  const SaveSummaryButton({
    required this.summary,
    required this.repository,
    super.key,
  });

  final NoteSummary summary;
  final SavedSummaryRepository repository;

  @override
  State<SaveSummaryButton> createState() => _SaveSummaryButtonState();
}

class _SaveSummaryButtonState extends State<SaveSummaryButton> {
  late final _savedSummaries = widget.repository.watchForNote(
    widget.summary.noteId,
  );
  bool _saving = false;
  bool _saved = false;

  Future<void> _save() async {
    if (_saving || _saved) return;
    setState(() => _saving = true);
    try {
      await widget.repository.save(widget.summary);
      if (mounted) setState(() => _saved = true);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không lưu được bản tóm tắt. Hãy thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<NoteSummary>>(
      stream: _savedSummaries,
      builder: (context, snapshot) {
        final alreadySaved =
            _saved ||
            (snapshot.data?.any(
                  (item) =>
                      item.mode == widget.summary.mode &&
                      item.content == widget.summary.content,
                ) ??
                false);
        return FilledButton.tonalIcon(
          onPressed: alreadySaved || _saving ? null : _save,
          icon: Icon(
            alreadySaved
                ? Icons.check_circle_outline
                : Icons.bookmark_add_outlined,
          ),
          label: Text(
            alreadySaved
                ? 'Đã lưu bản tóm tắt'
                : _saving
                ? 'Đang lưu…'
                : 'Lưu bản tóm tắt',
          ),
        );
      },
    );
  }
}
