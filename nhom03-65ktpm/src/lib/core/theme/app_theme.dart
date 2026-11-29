import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Theme dùng chung cho toàn app (Material 3, hỗ trợ sáng/tối).
///
/// Token ở đây là nguồn sự thật duy nhất cho màu, typography, khoảng cách và
/// hình dạng — xem `docs/ui_ux.md`. Widget không được tự đặt màu/cỡ chữ.
///
/// Palette lấy từ bộ tham chiếu `docs/SmartNote_UI_Reference_Assets`:
/// `13_design_system.png` (Primary blue, Background xanh rất nhạt, Surface
/// trắng, Success/Warning/Error) và `02_notes_google_keep_inspired.png` (thẻ
/// pastel, chip lọc, bo góc lớn).
abstract final class AppTheme {
  /// Màu thương hiệu gốc — cũng là `primary` của bảng sáng.
  static const Color seed = Color(0xFF2F6BFF);

  static ThemeData get light => _build(_lightScheme, Brightness.light);

  static ThemeData get dark => _build(_darkScheme, Brightness.dark);

  /// Theme dành cho thư viện Ghi chú và thanh điều hướng của tab này.
  static ThemeData notes(ThemeData base) {
    final dark = base.brightness == Brightness.dark;
    final scheme = base.colorScheme.copyWith(
      primary: dark ? NotesColors.cobaltLight : NotesColors.cobalt,
      onPrimary: NotesColors.white,
      surface: dark ? NotesColors.background : NotesColors.white,
      onSurface: dark ? NotesColors.text : NotesColors.slate900,
      onSurfaceVariant: dark ? NotesColors.muted : NotesColors.slate500,
      surfaceContainerHigh: dark ? NotesColors.surface : NotesColors.slate100,
      outlineVariant: dark ? NotesColors.border : NotesColors.slate200,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(NotesLayout.searchRadius),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    final typography = base.textTheme.apply(fontFamily: 'Inter');
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: typography.copyWith(
        headlineLarge: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 34,
          fontWeight: FontWeight.w800,
          height: 1.15,
        ).copyWith(color: scheme.onSurface),
        headlineSmall: typography.headlineSmall?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: typography.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          height: 1.25,
        ),
        titleSmall: typography.titleSmall?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.22,
          letterSpacing: 0,
        ),
        bodySmall: typography.bodySmall?.copyWith(
          fontSize: 13,
          height: 1.35,
          letterSpacing: 0,
          color: scheme.onSurfaceVariant,
        ),
        labelLarge: typography.labelLarge?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          height: 1.2,
          letterSpacing: 0,
        ),
        labelMedium: typography.labelMedium?.copyWith(
          fontSize: 12,
          height: 1.2,
          letterSpacing: 0,
        ),
        labelSmall: typography.labelSmall?.copyWith(
          fontSize: 11,
          height: 1.2,
          letterSpacing: 0,
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: NotesColors.accent(base.brightness)),
        ),
        hintStyle: typography.bodyMedium?.copyWith(
          fontSize: 15,
          color: scheme.onSurfaceVariant,
        ),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
      ),
    );
  }

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2F6BFF),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE3ECFF),
    onPrimaryContainer: Color(0xFF0B2B6B),
    secondary: Color(0xFF0E9F7E),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFDCF6EC),
    onSecondaryContainer: Color(0xFF075443),
    tertiary: Color(0xFF7C5CFF),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFEDE7FF),
    onTertiaryContainer: Color(0xFF2E1B6B),
    error: Color(0xFFD92D36),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDE7E8),
    onErrorContainer: Color(0xFF7A1216),
    surface: Color(0xFFF8FAFC),
    onSurface: Color(0xFF0F172A),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFF0F3FB),
    surfaceContainerHighest: Color(0xFFE8EDF7),
    onSurfaceVariant: Color(0xFF64748B),
    outline: Color(0xFF98A2B3),
    outlineVariant: Color(0xFFE2E8F0),
    shadow: Color(0xFF0B1220),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF1D2939),
    onInverseSurface: Color(0xFFF2F4F7),
    inversePrimary: Color(0xFF9DBAFF),
    surfaceTint: Color(0xFF2F6BFF),
  );

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF3B82F6),
    onPrimary: Color(0xFF062045),
    primaryContainer: Color(0xFF1C3566),
    onPrimaryContainer: Color(0xFFD7E3FF),
    secondary: Color(0xFF4FD1B0),
    onSecondary: Color(0xFF04291F),
    secondaryContainer: Color(0xFF0E4538),
    onSecondaryContainer: Color(0xFFB7F5E4),
    tertiary: Color(0xFFB39CFF),
    onTertiary: Color(0xFF241156),
    tertiaryContainer: Color(0xFF362769),
    onTertiaryContainer: Color(0xFFE3DAFF),
    error: Color(0xFFF87171),
    onError: Color(0xFF4A0A0C),
    errorContainer: Color(0xFF5A1A1D),
    onErrorContainer: Color(0xFFFFD9DA),
    surface: Color(0xFF0F172A),
    onSurface: Color(0xFFF8FAFC),
    surfaceContainerLowest: Color(0xFF0F172A),
    surfaceContainerLow: Color(0xFF172033),
    surfaceContainer: Color(0xFF1E293B),
    surfaceContainerHigh: Color(0xFF1E293B),
    surfaceContainerHighest: Color(0xFF334155),
    onSurfaceVariant: Color(0xFF94A3B8),
    outline: Color(0xFF6C7A91),
    outlineVariant: Color(0xFF334155),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFF2F4F7),
    onInverseSurface: Color(0xFF1D2939),
    inversePrimary: Color(0xFF2F6BFF),
    surfaceTint: Color(0xFF3B82F6),
  );

  static ThemeData _build(ColorScheme scheme, Brightness brightness) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final textTheme = _textTheme(base.textTheme, scheme);

    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: scheme.onSurface),
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLowest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 1.8),
        ),
        hintStyle: textTheme.bodyLarge?.copyWith(color: scheme.outline),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        errorMaxLines: 2,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: textTheme.titleMedium?.copyWith(color: scheme.onPrimary),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          foregroundColor: scheme.onSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          side: BorderSide(color: scheme.outlineVariant, width: 1.2),
          textStyle: textTheme.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        elevation: 0,
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
        checkmarkColor: scheme.primary,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      extensions: <ThemeExtension<dynamic>>[
        brightness == Brightness.light
            ? AppSemanticColors.light
            : AppSemanticColors.dark,
        brightness == Brightness.light ? AppNoteTones.light : AppNoteTones.dark,
      ],
    );
  }

  /// Thang chữ theo `14_ui_style_guide.png`: 32 / 24 / 16 / 14 / 12.
  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    TextStyle? style(
      TextStyle? source, {
      required double size,
      required FontWeight weight,
      double? height,
      double? letterSpacing,
    }) {
      return source?.copyWith(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: scheme.onSurface,
      );
    }

    return base.copyWith(
      displaySmall: style(
        base.displaySmall,
        size: 32,
        weight: FontWeight.w800,
        height: 1.18,
        letterSpacing: -0.8,
      ),
      headlineMedium: style(
        base.headlineMedium,
        size: 26,
        weight: FontWeight.w800,
        height: 1.2,
        letterSpacing: -0.6,
      ),
      headlineSmall: style(
        base.headlineSmall,
        size: 22,
        weight: FontWeight.w800,
        height: 1.25,
        letterSpacing: -0.3,
      ),
      titleLarge: style(
        base.titleLarge,
        size: 20,
        weight: FontWeight.w700,
        height: 1.25,
      ),
      titleMedium: style(
        base.titleMedium,
        size: 16,
        weight: FontWeight.w700,
        height: 1.3,
      ),
      bodyLarge: style(
        base.bodyLarge,
        size: 16,
        weight: FontWeight.w400,
        height: 1.45,
      ),
      bodyMedium: style(
        base.bodyMedium,
        size: 14,
        weight: FontWeight.w400,
        height: 1.45,
      ),
      labelLarge: style(
        base.labelLarge,
        size: 14,
        weight: FontWeight.w700,
        height: 1.2,
      ),
      labelMedium: style(
        base.labelMedium,
        size: 12,
        weight: FontWeight.w600,
        height: 1.2,
      ),
      labelSmall: style(
        base.labelSmall,
        size: 11,
        weight: FontWeight.w500,
        height: 1.2,
      ),
    );
  }
}
