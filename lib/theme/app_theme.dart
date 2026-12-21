import 'package:flutter/material.dart';

class AppTheme {
  static const ocean = Color(0xFF2563EB);
  static const sunset = Color(0xFFF59E0B);
  static const midnight = Color(0xFF0F172A);
  static const daylight = Color(0xFFF8FAFC);

  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);
  static ThemeData _theme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colors =
        ColorScheme.fromSeed(seedColor: ocean, brightness: brightness).copyWith(
          primary: isDark ? const Color(0xFF93C5FD) : ocean,
          onPrimary: isDark ? midnight : Colors.white,
          primaryContainer: isDark
              ? const Color(0xFF1E3A5F)
              : const Color(0xFFDCEBFF),
          onPrimaryContainer: isDark
              ? const Color(0xFFDBEAFE)
              : const Color(0xFF142B57),
          secondary: sunset,
          onSecondary: midnight,
          secondaryContainer: isDark
              ? const Color(0xFF6B410B)
              : const Color(0xFFFFE4B5),
          onSecondaryContainer: isDark
              ? const Color(0xFFFFDEA1)
              : const Color(0xFF713B08),
          surface: isDark ? const Color(0xFF182338) : Colors.white,
          onSurface: isDark ? const Color(0xFFE2E8F0) : midnight,
        );
    return ThemeData(
      colorScheme: colors,
      useMaterial3: true,
      scaffoldBackgroundColor: isDark ? midnight : daylight,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? midnight : daylight,
        foregroundColor: colors.onSurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.primaryContainer,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? colors.onPrimary : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? colors.primary : null,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
