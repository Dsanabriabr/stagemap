import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const Color ink = Color(0xFF12151A);
  static const Color stage = Color(0xFF1C2430);
  static const Color accent = Color(0xFFE8A838);
  static const Color surface = Color(0xFF243041);
  static const Color muted = Color(0xFF9AA6B2);

  static ThemeData dark() {
    final base = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
      surface: stage,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: base.copyWith(
        primary: accent,
        onPrimary: ink,
        surface: stage,
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: ink,
      appBarTheme: const AppBarTheme(
        backgroundColor: ink,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: ink,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: muted,
        textColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: muted),
      ),
    );
  }
}
