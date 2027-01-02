import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central design tokens for the NOOK product ecosystem.
abstract final class NookColors {
  static const orange = Color(0xFFF07832);
  static const cream = Color(0xFFFFF8EF);
  static const charcoal = Color(0xFF292521);
  static const beige = Color(0xFFE8DFD3);
  static const white = Color(0xFFFFFFFF);
  static const mutedBrown = Color(0xFF81766C);
  static const border = Color(0xFFECE3D9);
  static const surface = Color(0xFFFFFFFF);
  static const softOrange = Color(0xFFFFF0E5);
  static const success = Color(0xFF287A55);
  static const warning = Color(0xFFB7791F);
  static const danger = Color(0xFFB5473C);
}

abstract final class NookSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double section = 40;
}

abstract final class NookRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 26;
  static const double pill = 999;
}

abstract final class NookTheme {
  static ThemeData get light {
    final base = GoogleFonts.interTextTheme();
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: NookColors.cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: NookColors.orange,
        brightness: Brightness.light,
        primary: NookColors.orange,
        onPrimary: NookColors.white,
        surface: NookColors.surface,
        onSurface: NookColors.charcoal,
      ),
      textTheme: base.copyWith(
        displayLarge: GoogleFonts.manrope(
          fontSize: 36, fontWeight: FontWeight.w800,
          letterSpacing: -1.4, color: NookColors.charcoal),
        displayMedium: GoogleFonts.manrope(
          fontSize: 30, fontWeight: FontWeight.w800,
          letterSpacing: -1.0, color: NookColors.charcoal),
        headlineLarge: GoogleFonts.manrope(
          fontSize: 26, fontWeight: FontWeight.w800,
          letterSpacing: -.7, color: NookColors.charcoal),
        headlineMedium: GoogleFonts.manrope(
          fontSize: 22, fontWeight: FontWeight.w700,
          letterSpacing: -.4, color: NookColors.charcoal),
        titleLarge: GoogleFonts.manrope(
          fontSize: 18, fontWeight: FontWeight.w700,
          color: NookColors.charcoal),
        bodyLarge: GoogleFonts.inter(
          fontSize: 15, height: 1.5, color: NookColors.charcoal),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14, height: 1.45, color: NookColors.charcoal),
        bodySmall: GoogleFonts.inter(
          fontSize: 12, height: 1.4, color: NookColors.mutedBrown),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: NookColors.cream,
        foregroundColor: NookColors.charcoal,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: NookColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NookRadii.lg),
          side: const BorderSide(color: NookColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NookColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: NookSpacing.md, vertical: NookSpacing.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NookRadii.md),
          borderSide: const BorderSide(color: NookColors.border)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NookRadii.md),
          borderSide: const BorderSide(color: NookColors.border)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NookRadii.md),
          borderSide: const BorderSide(color: NookColors.orange, width: 1.5)),
      ),
      visualDensity: VisualDensity.standard,
    );
  }
}
