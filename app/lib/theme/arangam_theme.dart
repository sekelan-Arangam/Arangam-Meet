import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Arangam visual identity:
/// - Deep Maroon (#5A1A26)
/// - Temple Gold (#D4A24C)
/// - Warm Cream  (#F6EBD9)
class ArangamColors {
  static const Color deepMaroon = Color(0xFF5A1A26);
  static const Color maroonDark = Color(0xFF3A0E17);
  static const Color maroonSurface = Color(0xFF230B10);
  static const Color obsidianMaroon = Color(0xFF16070A);
  static const Color templeGold = Color(0xFFD4A24C);
  static const Color goldBright = Color(0xFFF0C674);
  static const Color cream = Color(0xFFF6EBD9);
  static const Color creamSoft = Color(0xFFFBF5EB);
  static const Color inkDark = Color(0xFF281116);
  static const Color danger = Color(0xFFD94B4B);
  static const Color success = Color(0xFF4CA978);
}

class ArangamTheme {
  static TextTheme _buildTextTheme(TextTheme base, Color onSurface) {
    final body = GoogleFonts.plusJakartaSansTextTheme(base).apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );
    final display = GoogleFonts.cormorantGaramondTextTheme(base).apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );
    return body.copyWith(
      displayLarge: display.displayLarge?.copyWith(fontWeight: FontWeight.w700),
      displayMedium: display.displayMedium?.copyWith(fontWeight: FontWeight.w700),
      headlineLarge: display.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
      headlineMedium: display.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: display.titleLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: ArangamColors.templeGold,
      onPrimary: ArangamColors.obsidianMaroon,
      secondary: ArangamColors.deepMaroon,
      onSecondary: ArangamColors.cream,
      surface: ArangamColors.maroonSurface,
      onSurface: ArangamColors.cream,
      error: ArangamColors.danger,
      onError: Colors.white,
    );

    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: ArangamColors.obsidianMaroon,
      textTheme: _buildTextTheme(base.textTheme, ArangamColors.cream),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: ArangamColors.cream,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ArangamColors.maroonDark.withValues(alpha: 0.65),
        labelStyle: TextStyle(color: ArangamColors.cream.withValues(alpha: 0.8)),
        hintStyle: TextStyle(color: ArangamColors.cream.withValues(alpha: 0.45)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: ArangamColors.templeGold.withValues(alpha: 0.35),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: ArangamColors.templeGold.withValues(alpha: 0.28),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: ArangamColors.templeGold,
            width: 1.6,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ArangamColors.templeGold,
          foregroundColor: ArangamColors.obsidianMaroon,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ArangamColors.cream,
          side: BorderSide(
            color: ArangamColors.templeGold.withValues(alpha: 0.55),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: ArangamColors.deepMaroon,
      onPrimary: ArangamColors.cream,
      secondary: ArangamColors.templeGold,
      onSecondary: ArangamColors.inkDark,
      surface: ArangamColors.creamSoft,
      onSurface: ArangamColors.inkDark,
      error: ArangamColors.danger,
      onError: Colors.white,
    );

    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: ArangamColors.cream,
      textTheme: _buildTextTheme(base.textTheme, ArangamColors.inkDark),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: ArangamColors.inkDark,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.75),
        labelStyle: TextStyle(color: ArangamColors.inkDark.withValues(alpha: 0.78)),
        hintStyle: TextStyle(color: ArangamColors.inkDark.withValues(alpha: 0.42)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: ArangamColors.deepMaroon.withValues(alpha: 0.28),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: ArangamColors.deepMaroon.withValues(alpha: 0.24),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: ArangamColors.deepMaroon,
            width: 1.6,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ArangamColors.deepMaroon,
          foregroundColor: ArangamColors.cream,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ArangamColors.deepMaroon,
          side: BorderSide(
            color: ArangamColors.deepMaroon.withValues(alpha: 0.45),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}
