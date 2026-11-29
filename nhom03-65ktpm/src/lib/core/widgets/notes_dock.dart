import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class NotesDock extends StatelessWidget {
  const NotesDock({
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _tabs = [
    ('Ghi chú', Icons.description, Icons.description_outlined),
    ('Nhật ký', Icons.menu_book, Icons.menu_book_outlined),
    ('Thống kê', Icons.show_chart, Icons.insights_outlined),
    ('Cài đặt', Icons.settings, Icons.settings_outlined),
  ];
  static const double _indicatorHeight = 26;

  TextStyle? _labelStyle(BuildContext context, bool selected) {
    final theme = Theme.of(context);
    return theme.textTheme.labelSmall?.copyWith(
      color: selected
          ? NotesColors.accent(theme.brightness)
          : theme.colorScheme.onSurfaceVariant,
      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
    );
  }

  Widget _tab(BuildContext context, int index) {
    final (label, active, inactive) = _tabs[index];
    final theme = Theme.of(context);
    final selected = selectedIndex == index;
    final foreground = selected
        ? NotesColors.accent(theme.brightness)
        : theme.colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: () => onSelected(index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: _indicatorHeight,
                decoration: BoxDecoration(
                  color: selected
                      ? theme.colorScheme.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  selected ? active : inactive,
                  size: 21,
                  color: foreground,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                style: _labelStyle(context, selected),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildBar(context, theme, constraints.maxWidth / _tabs.length),
    );
  }

  Widget _buildBar(BuildContext context, ThemeData theme, double tabWidth) {
    final labelHeight = _tabs.indexed.fold<double>(0, (height, item) {
      final (index, (label, _, _)) = item;
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: _labelStyle(context, index == selectedIndex),
        ),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
      )..layout(maxWidth: tabWidth);
      final result = math.max(height, painter.height);
      painter.dispose();
      return result;
    });
    return BottomAppBar(
      color: NotesColors.navigation(theme.brightness),
      surfaceTintColor: theme.colorScheme.surface.withValues(alpha: 0),
      elevation: 0,
      height: math.max(
        NotesLayout.navigationHeight,
        _indicatorHeight + AppSpacing.md + labelHeight,
      ),
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: theme.brightness == Brightness.dark
                  ? NotesColors.navBorder
                  : theme.colorScheme.outlineVariant,
            ),
          ),
        ),
        child: Row(
          children: [
            _tab(context, 0),
            _tab(context, 1),
            _tab(context, 2),
            _tab(context, 3),
          ],
        ),
      ),
    );
  }
}
