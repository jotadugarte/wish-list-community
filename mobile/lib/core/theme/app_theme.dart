import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';

// Builds a Material 3 ThemeData directly from the centralized DesignTokens.
// Traceability: [REQ-ARCH-001] [REQ-MOB-001]
class AppTheme {
  // [REQ-ARCH-001] [REQ-MOB-001] Converts DesignTokens into ThemeData with loaded brand fonts (O9A).
  static ThemeData build(DesignTokens tokens) {
    final brightness = tokens.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.primary,
      onPrimary: tokens.primaryFg,
      secondary: tokens.accent,
      onSecondary: tokens.primaryFg,
      error: const Color(0xFFD9383A),
      onError: Colors.white,
      surface: tokens.surface,
      onSurface: tokens.text,
    );

    final bodyFamily = GoogleFonts.plusJakartaSans().fontFamily;
    final headingStyle = headingStyleFor(tokens);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.bg,
      fontFamily: bodyFamily,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.surface,
        foregroundColor: tokens.text,
        elevation: 0,
        titleTextStyle: headingStyle,
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: tokens.primaryFg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  // [REQ-MOB-001] Heading TextStyle from google_fonts Fredoka (O9A).
  static TextStyle headingStyleFor(DesignTokens tokens, {double fontSize = 20}) {
    return GoogleFonts.fredoka(
      fontWeight: tokens.headingWeight,
      fontSize: fontSize,
      color: tokens.text,
    );
  }

  // Back-compat alias used by auth screens.
  static TextStyle headingStyle(DesignTokens tokens, {double fontSize = 20}) {
    return headingStyleFor(tokens, fontSize: fontSize);
  }

  // [REQ-MOB-001] Body TextStyle from google_fonts Plus Jakarta Sans (O9A).
  static TextStyle bodyStyle(DesignTokens tokens, {double fontSize = 14}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      color: tokens.text,
    );
  }
}
