import 'package:flutter/material.dart';

class AppTheme {
  static const Color backgroundColor = Color(0xFF10131C);
  static const Color sidebarColor = Color(0xFF171B27);
  static const Color cardColor = Color(0xFF1D2332);
  static const Color accentColor = Color(0xFF7C9CFF);
  static const Color mutedColor = Color(0xFF929BB0);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundColor,
      fontFamily: 'Segoe UI',
      colorScheme: const ColorScheme.dark(
        primary: accentColor,
        surface: cardColor,
      ),
    );
  }
}
