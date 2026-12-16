import 'package:flutter/material.dart';

abstract final class AppTheme {
  // Paleta Oficial Banco Smart: Azul Marinho Profundo + Laranja Vibrante
  static const primaryNavy = Color(0xFF0B1F3A);
  static const deepNavy = Color(0xFF061325);
  static const royalNavy = Color(0xFF153462);
  static const brandOrange = Color(0xFFFF6B00);
  static const brandOrangeLight = Color(0xFFFF922B);
  static const brandOrangeDark = Color(0xFFD95600);
  static const orangeSoft = Color(0xFFFFF3E6);
  static const surfaceBg = Color(0xFFF4F6FA);
  static const darkText = Color(0xFF0F172A);

  static const orangeGradient = LinearGradient(
    colors: [brandOrange, brandOrangeLight],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const navyOrangeGradient = LinearGradient(
    colors: [deepNavy, primaryNavy, Color(0xFF2B2A4C), Color(0xFF9A3E12)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: brandOrange,
      primary: brandOrange,
      secondary: primaryNavy,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: primaryNavy,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: primaryNavy,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFE5EAF2)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD5DCE6)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD5DCE6)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: brandOrange, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brandOrange,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryNavy,
          side: const BorderSide(color: brandOrange, width: 1.5),
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
