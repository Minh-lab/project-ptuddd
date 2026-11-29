import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Khung màn dùng chung với header phân tầng (tham chiếu mockup
/// `02_notes_google_keep_inspired.png`): dòng chào nhỏ, tiêu đề lớn cố định vị
/// trí, phụ đề, vùng toolbar cho tìm kiếm/bộ lọc, rồi tới nội dung.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.title,
    required this.body,
    this.eyebrow,
    this.subtitle,
    this.actions = const <Widget>[],
    this.toolbar,
    this.scrollingFooter,
    this.floatingActionButton,
    super.key,
  });

  final String title;

  /// Dòng nhỏ phía trên tiêu đề (ví dụ lời chào theo buổi).
  final String? eyebrow;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? toolbar;
  final Widget body;
  final Widget? floatingActionButton;

  /// Cho phần đầu và nội dung cuộn cùng nhau, ghim các nút ở màn hình đủ cao.
  /// Khi chiều cao hạn chế hoặc chữ lớn, các nút cuộn theo nội dung.
  final Widget? scrollingFooter;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final header = _header(context);
    final footer = scrollingFooter;

    return Scaffold(
      appBar: AppBar(
        actions: actions,
        backgroundColor: scheme.surface,
        titleSpacing: 0,
      ),
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        top: false,
        child: footer == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(child: body),
                ],
              )
            : _scrollingLayout(context, header, footer),
      ),
    );
  }

  Widget _scrollingLayout(BuildContext context, Widget header, Widget footer) {
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final pinFooter =
            constraints.maxHeight >= 480 && textScaler.scale(16) <= 22.4;
        final footerContent = _readingWidth(footer);
        return Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _readingWidth(header)),
                  SliverToBoxAdapter(child: _readingWidth(body)),
                  if (!pinFooter)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: footerContent,
                      ),
                    ),
                ],
              ),
            ),
            if (pinFooter) footerContent,
          ],
        );
      },
    );
  }

  Widget _readingWidth(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSizes.readingMaxWidth),
      child: child,
    ),
  );

  Widget _header(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              Text(title, style: theme.textTheme.displaySmall),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (toolbar != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: toolbar,
          ),
      ],
    );
  }
}
