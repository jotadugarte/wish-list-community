import 'package:flutter/material.dart';
import 'package:wish_list_mobile/core/theme/design_tokens.dart';

// Builds a Material 3 ThemeData directly from the centralized DesignTokens.
// Traceability: [REQ-ARCH-001] [REQ-MOB-001]
class AppTheme {
  // [REQ-ARCH-001] [REQ-MOB-001] Converts DesignTokens into ThemeData with bundled brand fonts (O9A/FC3).
  static ThemeData build(DesignTokens tokens) {
    final brightness = tokens.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = _colorSchemeFor(tokens, brightness);
    final headingStyle = headingStyleFor(tokens);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.bg,
      fontFamily: tokens.bodyFontFamily,
      textTheme: ThemeData(brightness: brightness).textTheme.apply(
        fontFamily: tokens.bodyFontFamily,
        bodyColor: tokens.text,
        displayColor: tokens.text,
      ),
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
      inputDecorationTheme: _inputDecorationTheme(tokens),
      elevatedButtonTheme: _elevatedButtonTheme(tokens),
    );
  }

  static ColorScheme _colorSchemeFor(DesignTokens tokens, Brightness brightness) {
    return ColorScheme(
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
  }

  static InputDecorationTheme _inputDecorationTheme(DesignTokens tokens) {
    OutlineInputBorder borderFor(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecorationTheme(
      filled: true,
      fillColor: tokens.surface,
      border: borderFor(tokens.border),
      enabledBorder: borderFor(tokens.border),
      focusedBorder: borderFor(tokens.primary, width: 1.5),
    );
  }

  static ElevatedButtonThemeData _elevatedButtonTheme(DesignTokens tokens) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: tokens.primary,
        foregroundColor: tokens.primaryFg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  // [REQ-MOB-001] Heading TextStyle from bundled Fredoka (O9A/FC3).
  static TextStyle headingStyleFor(DesignTokens tokens, {double fontSize = 20}) {
    return TextStyle(
      fontFamily: tokens.headingFontFamily,
      fontWeight: tokens.headingWeight,
      fontSize: fontSize,
      color: tokens.text,
    );
  }

  // Back-compat alias used by auth screens.
  static TextStyle headingStyle(DesignTokens tokens, {double fontSize = 20}) {
    return headingStyleFor(tokens, fontSize: fontSize);
  }

  // [REQ-MOB-001] Body TextStyle from bundled Plus Jakarta Sans (O9A/FC3).
  static TextStyle bodyStyle(DesignTokens tokens, {double fontSize = 14}) {
    return TextStyle(
      fontFamily: tokens.bodyFontFamily,
      fontSize: fontSize,
      color: tokens.text,
    );
  }
}
