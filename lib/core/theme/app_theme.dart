import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_layout_tokens.dart';
import 'app_semantic_colors.dart';
import 'app_typography.dart';

class AppTheme {
  AppTheme._();

  // Legacy aliases remain for the current feature widgets until their visual
  // migration. New UI should resolve AppColors from ThemeExtension.
  static const Color backgroundColor = Color(0xFF10131C);
  static const Color sidebarColor = Color(0xFF171B27);
  static const Color cardColor = Color(0xFF1D2332);
  static const Color accentColor = Color(0xFF7C9CFF);
  static const Color mutedColor = Color(0xFF929BB0);

  static ThemeData get lightTheme => _buildTheme(
    brightness: Brightness.light,
    colors: AppColors.light,
    semantics: AppSemanticColors.light,
  );

  static ThemeData get darkTheme => _buildTheme(
    brightness: Brightness.dark,
    colors: AppColors.dark,
    semantics: AppSemanticColors.dark,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AppColors colors,
    required AppSemanticColors semantics,
  }) {
    final textTheme = brightness == Brightness.light
        ? AppTypography.light(colors.primaryText, colors.secondaryText)
        : AppTypography.dark(colors.primaryText, colors.secondaryText);
    final colorScheme = ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: colors.primary,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      surface: colors.surface,
      onSurface: colors.primaryText,
      error: semantics.danger,
      onError: semantics.onDanger,
    );
    final roundedBorder = RoundedRectangleBorder(
      borderRadius: AppRadii.cardRadius,
      side: BorderSide(color: colors.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.background,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[colors, semantics],
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: colors.primaryText.withValues(alpha: 0.08),
        elevation: 1,
        margin: EdgeInsets.zero,
        shape: roundedBorder,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shadowColor: colors.primaryText.withValues(alpha: 0.18),
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.largeRadius),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.background,
        foregroundColor: colors.primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surface,
        labelStyle: textTheme.bodyMedium?.copyWith(color: colors.secondaryText),
        floatingLabelStyle: textTheme.bodyMedium?.copyWith(
          color: colors.primary,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: colors.tertiaryText),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: BorderSide(color: colors.focus, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: BorderSide(color: semantics.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadii.controlRadius,
          borderSide: BorderSide(color: semantics.danger, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.disabled,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.controlRadius,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          side: BorderSide(color: colors.border),
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.controlRadius,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadii.smallRadius,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceSubtle,
        selectedColor: colors.primary.withValues(alpha: 0.14),
        disabledColor: colors.disabled.withValues(alpha: 0.2),
        deleteIconColor: colors.secondaryText,
        labelStyle: textTheme.labelMedium!,
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: colors.primary,
        ),
        side: BorderSide(color: colors.border),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.pill)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.divider,
        thickness: 1,
        space: 1,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: colors.primaryText.withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.mediumRadius,
          side: BorderSide.none,
        ),
        textStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: brightness == Brightness.light
            ? const Color(0xFF2C2C2E)
            : colors.surfaceSubtle,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: brightness == Brightness.light
              ? Colors.white
              : colors.primaryText,
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 3,
        showCloseIcon: true,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadii.controlRadius,
        ),
        insetPadding: const EdgeInsets.all(AppSpacing.md),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceSubtle,
        linearMinHeight: 6,
        circularTrackColor: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
    );
  }
}
