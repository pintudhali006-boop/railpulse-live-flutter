import 'package:flutter/material.dart';

class RadarColors {
  static const Color bg = Color(0xFF0A0F1C);
  static const Color surface = Color(0xFF111A2E);
  static const Color surfaceElevated = Color(0xFF18243E);
  static const Color border = Color(0xFF233252);
  static const Color primary = Color(0xFF22D3EE);
  static const Color secondary = Color(0xFF60A5FA);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color onTime = Color(0xFF10B981);
  static const Color minorDelay = Color(0xFFF59E0B);
  static const Color delayed = Color(0xFFEF4444);
  static const Color vandeBharat = Color(0xFF38BDF8);

  static Color forDelay(int delayMinutes) {
    if (delayMinutes <= 5) return onTime;
    if (delayMinutes <= 20) return minorDelay;
    return delayed;
  }
}

class RadarTheme {
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: RadarColors.primary,
      brightness: Brightness.dark,
      surface: RadarColors.surface,
      primary: RadarColors.primary,
      secondary: RadarColors.secondary,
      error: RadarColors.delayed,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: RadarColors.bg,
      appBarTheme: const AppBarTheme(
        backgroundColor: RadarColors.bg,
        foregroundColor: RadarColors.textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: RadarColors.textPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: RadarColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: RadarColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RadarColors.surfaceElevated,
        hintStyle: const TextStyle(color: RadarColors.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RadarColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RadarColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RadarColors.primary, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: RadarColors.surface,
        indicatorColor: RadarColors.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? RadarColors.primary : RadarColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? RadarColors.primary : RadarColors.textSecondary,
            size: 22,
          );
        }),
      ),
    );
  }
}
