import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color sidebar;
  final Color primary;
  final Color onPrimary;
  final Color primaryText;
  final Color secondaryText;
  final Color tertiaryText;
  final Color border;
  final Color divider;
  final Color focus;
  final Color disabled;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.sidebar,
    required this.primary,
    required this.onPrimary,
    required this.primaryText,
    required this.secondaryText,
    required this.tertiaryText,
    required this.border,
    required this.divider,
    required this.focus,
    required this.disabled,
  });

  static const light = AppColors(
    background: Color(0xFFEEF1EF),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF4F6F5),
    sidebar: Color(0xFFF8FAF9),
    primary: Color(0xFF6076E9),
    onPrimary: Color(0xFFFFFFFF),
    primaryText: Color(0xFF252B32),
    secondaryText: Color(0xFF7B8287),
    tertiaryText: Color(0xFFA2A7A9),
    border: Color(0xFFDDE4E1),
    divider: Color(0xFFE3E8E6),
    focus: Color(0xFF6076E9),
    disabled: Color(0xFFD0D5D2),
  );

  static const dark = AppColors(
    background: Color(0xFF10131C),
    surface: Color(0xFF1D2332),
    surfaceSubtle: Color(0xFF252D3F),
    sidebar: Color(0xFF171B27),
    primary: Color(0xFF7C9CFF),
    onPrimary: Color(0xFFFFFFFF),
    primaryText: Color(0xFFF5F5F7),
    secondaryText: Color(0xFFADB5C5),
    tertiaryText: Color(0xFF929BB0),
    border: Color(0xFF293143),
    divider: Color(0xFF303748),
    focus: Color(0xFF7C9CFF),
    disabled: Color(0xFF596174),
  );

  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? sidebar,
    Color? primary,
    Color? onPrimary,
    Color? primaryText,
    Color? secondaryText,
    Color? tertiaryText,
    Color? border,
    Color? divider,
    Color? focus,
    Color? disabled,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      sidebar: sidebar ?? this.sidebar,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      tertiaryText: tertiaryText ?? this.tertiaryText,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      focus: focus ?? this.focus,
      disabled: disabled ?? this.disabled,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) {
      return this;
    }
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      sidebar: Color.lerp(sidebar, other.sidebar, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      tertiaryText: Color.lerp(tertiaryText, other.tertiaryText, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      disabled: Color.lerp(disabled, other.disabled, t)!,
    );
  }
}
