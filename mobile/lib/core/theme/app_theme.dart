import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'app_typography.dart';

/// `ThemeData` claro e escuro (Material 3) construídos só a partir dos
/// tokens. Os temas de componente fazem o trabalho visual, para que os
/// ecrãs usem widgets Material simples e herdem a identidade do web.
abstract final class AppTheme {
  static final ThemeData dark = _build(AppColors.dark, Brightness.dark);
  static final ThemeData light = _build(AppColors.light, Brightness.light);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.toneBackground(AppTone.accent),
      onPrimaryContainer: c.toneText(AppTone.accent),
      secondary: AppPalette.signal500,
      onSecondary: AppPalette.navy950,
      secondaryContainer: c.toneBackground(AppTone.signal),
      onSecondaryContainer: c.toneText(AppTone.signal),
      tertiary: AppPalette.success,
      onTertiary: AppPalette.navy950,
      error: c.isDark ? AppPalette.orange400 : AppPalette.orange600,
      onError: AppPalette.navy950,
      errorContainer: c.toneBackground(AppTone.warning),
      onErrorContainer: c.toneText(AppTone.warning),
      surface: c.surface,
      onSurface: c.foreground,
      onSurfaceVariant: c.muted,
      surfaceContainerLowest: c.background,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface2,
      surfaceContainerHighest: c.surface2,
      outline: c.isDark ? AppPalette.navy700 : AppPalette.mist200,
      outlineVariant: c.line,
      shadow: AppPalette.navy950,
      scrim: AppPalette.scrim,
      inverseSurface: c.foreground,
      onInverseSurface: c.background,
      inversePrimary: AppPalette.orange600,
      surfaceTint: AppPalette.transparent,
    );

    final text = AppTypography.textTheme(c.foreground, c.muted);
    const stadium = StadiumBorder();
    final buttonText = text.labelLarge;
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    const buttonSize = Size(AppSizes.touchTarget, AppSizes.touchTarget);
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: AppRadii.mdAll,
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      fontFamily: AppFonts.sans,
      textTheme: text,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,
      extensions: [c],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: AppPalette.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          disabledBackgroundColor: c.surface2,
          disabledForegroundColor: c.muted,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: stadium,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.foreground,
          side: BorderSide(color: scheme.outline),
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: stadium,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.foreground,
          minimumSize: buttonSize,
          shape: stadium,
          textStyle: buttonText,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.foreground,
          minimumSize: buttonSize,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: stadium,
        extendedTextStyle: buttonText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: text.bodyLarge?.copyWith(color: c.muted),
        labelStyle: text.bodyLarge?.copyWith(color: c.muted),
        floatingLabelStyle: text.labelMedium?.copyWith(color: c.foreground),
        helperStyle: text.bodySmall,
        errorStyle: text.bodySmall?.copyWith(
          color: c.errorText,
          fontWeight: FontWeight.w500,
        ),
        prefixStyle: text.bodyLarge?.copyWith(color: c.muted),
        border: inputBorder(scheme.outline),
        enabledBorder: inputBorder(scheme.outline),
        focusedBorder: inputBorder(c.accent, AppSizes.focusWidth),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, AppSizes.focusWidth),
        disabledBorder: inputBorder(c.line),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: AppPalette.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.lgAll,
          side: BorderSide(color: c.line),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.toneBackground(AppTone.accent),
        disabledColor: c.surface2,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? c.accent
                : scheme.outline,
          ),
        ),
        shape: stadium,
        showCheckmark: false,
        labelStyle: text.labelMedium?.copyWith(color: c.foreground),
        secondaryLabelStyle: text.labelMedium?.copyWith(
          color: c.toneText(AppTone.accent),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: AppPalette.transparent,
        elevation: 0,
        indicatorColor: c.toneBackground(AppTone.accent),
        indicatorShape: stadium,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? c.toneText(AppTone.accent)
                : c.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected)
                ? c.foreground
                : c.muted,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        surfaceTintColor: AppPalette.transparent,
        modalBarrierColor: AppPalette.scrim,
        showDragHandle: true,
        dragHandleColor: c.muted,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.xlTop),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: AppPalette.transparent,
        barrierColor: AppPalette.scrim,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.lgAll),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.muted),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.foreground,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.background),
        // Laranja sobre o fundo invertido não chega a AA: ação na cor do texto.
        actionTextColor: c.background,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.surface2,
        circularTrackColor: AppPalette.transparent,
      ),
      dividerTheme: DividerThemeData(
        color: c.line,
        thickness: AppSizes.lineWidth,
        space: AppSizes.lineWidth,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.muted,
        textColor: c.foreground,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
        minTileHeight: AppSizes.touchTarget,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.accent.withValues(alpha: 0.3),
        selectionHandleColor: c.accent,
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.accent : c.muted,
        ),
      ),
    );
  }
}
