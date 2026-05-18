import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AppColorScheme { blue, green, purple }

class AppThemes {
  static const _seeds = {
    AppColorScheme.blue: Color(0xFF4A90E2),
    AppColorScheme.green: Color(0xFF2E7D32),
    AppColorScheme.purple: Color(0xFF6A1B9A),
  };

  static ThemeData light(AppColorScheme scheme, double fontScale) {
    final seed = _seeds[scheme]!;
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
      textTheme: _scaledTextTheme(GoogleFonts.notoSansTextTheme(), fontScale),
    );
  }

  static ThemeData dark(AppColorScheme scheme, double fontScale) {
    final seed = _seeds[scheme]!;
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
      textTheme: _scaledTextTheme(
          GoogleFonts.notoSansTextTheme(ThemeData.dark().textTheme), fontScale),
    );
  }

  static TextTheme _scaledTextTheme(TextTheme base, double scale) {
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(fontSize: (57 * scale).clamp(32, 80)),
      displayMedium: base.displayMedium?.copyWith(fontSize: (45 * scale).clamp(28, 64)),
      displaySmall: base.displaySmall?.copyWith(fontSize: (36 * scale).clamp(22, 52)),
      headlineMedium: base.headlineMedium?.copyWith(fontSize: (28 * scale).clamp(18, 40)),
      titleLarge: base.titleLarge?.copyWith(fontSize: (22 * scale).clamp(14, 32)),
      bodyLarge: base.bodyLarge?.copyWith(fontSize: (16 * scale).clamp(12, 22)),
      bodyMedium: base.bodyMedium?.copyWith(fontSize: (14 * scale).clamp(11, 20)),
    );
  }
}
