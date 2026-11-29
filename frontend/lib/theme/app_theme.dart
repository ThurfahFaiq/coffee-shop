import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class CafeColors {
  static const canvas = Color(0xFFF7F4EE);
  static const surface = Color(0xFFFFFEFC);
  static const espresso = Color(0xFF2E241F);
  static const coffee = Color(0xFF654832);
  static const caramel = Color(0xFFB9744B);
  static const muted = Color(0xFF887C70);
  static const line = Color(0xFFE7E0D6);
  static const soft = Color(0xFFEFE9DF);
}

abstract final class AppTheme {
  static ThemeData light() {
    final textTheme = GoogleFonts.dmSansTextTheme();
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: CafeColors.coffee,
        surface: CafeColors.canvas,
        primary: CafeColors.espresso,
        secondary: CafeColors.caramel,
      ),
      scaffoldBackgroundColor: CafeColors.canvas,
      textTheme: textTheme.copyWith(
        displaySmall: GoogleFonts.playfairDisplay(
          fontSize: 34,
          height: 1.08,
          fontWeight: FontWeight.w600,
          color: CafeColors.espresso,
        ),
        headlineSmall: GoogleFonts.playfairDisplay(
          fontSize: 25,
          height: 1.15,
          fontWeight: FontWeight.w600,
          color: CafeColors.espresso,
        ),
        titleLarge: textTheme.titleLarge?.copyWith(
          color: CafeColors.espresso,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: textTheme.bodyMedium?.copyWith(
          color: CafeColors.espresso,
          height: 1.4,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CafeColors.canvas,
        foregroundColor: CafeColors.espresso,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CafeColors.surface,
        labelStyle: const TextStyle(color: CafeColors.muted),
        prefixIconColor: CafeColors.muted,
        suffixIconColor: CafeColors.muted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: CafeColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: CafeColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: CafeColors.coffee, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CafeColors.espresso,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CafeColors.coffee,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      dividerColor: CafeColors.line,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
