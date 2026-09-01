import 'package:flutter/material.dart';

class AppTheme {
  // ============================================================
  // COULEURS PRINCIPALES GOCAMPUS
  // ============================================================

  // Bleu : couleur principale
  static const Color blue = Color(0xFF2563EB);
  static const Color blueLight = Color(0xFF60A5FA);
  static const Color blueDark = Color(0xFF1D4ED8);

  // Vert : mobilité / validation / succès
  static const Color green = Color(0xFF16A34A);
  static const Color greenLight = Color(0xFF4ADE80);
  static const Color greenDark = Color(0xFF15803D);

  // Orange : action / réservation / énergie
  static const Color orange = Color(0xFFFF6500);
  static const Color orangeLight = Color(0xFFFF9A5C);
  static const Color orangeDark = Color(0xFFE64A00);

  // ============================================================
  // NEUTRES - MODE CLAIR
  // ============================================================

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Colors.white;
  static const Color lightCard = Colors.white;
  static const Color lightInput = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);

  static const Color lightText = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);

  // ============================================================
  // NEUTRES - MODE SOMBRE
  // ============================================================

  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkCard = Color(0xFF1E293B);
  static const Color darkInput = Color(0xFF0F172A);
  static const Color darkBorder = Color(0xFF334155);

  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // ============================================================
  // THÈME CLAIR
  // ============================================================

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,

    scaffoldBackgroundColor: lightBackground,

    colorScheme: const ColorScheme.light(
      primary: blue,
      onPrimary: Colors.white,

      secondary: orange,
      onSecondary: Colors.white,

      tertiary: green,
      onTertiary: Colors.white,

      surface: lightSurface,
      onSurface: lightText,

      surfaceContainerHighest: lightInput,

      outline: lightBorder,
    ),

    // ==========================================================
    // APP BAR
    // ==========================================================

    appBarTheme: const AppBarTheme(
      backgroundColor: lightSurface,
      foregroundColor: lightText,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,

      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: lightText,
      ),
    ),

    // ==========================================================
    // CARTES
    // ==========================================================

    cardTheme: CardThemeData(
      color: lightCard,
      elevation: 0,
      margin: EdgeInsets.zero,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),

        side: const BorderSide(
          color: lightBorder,
          width: 1,
        ),
      ),
    ),

    // ==========================================================
    // CHAMPS
    // ==========================================================

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: lightInput,

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),

      hintStyle: const TextStyle(
        color: lightTextSecondary,
        fontSize: 14,
      ),

      labelStyle: const TextStyle(
        color: lightTextSecondary,
        fontSize: 14,
      ),

      prefixIconColor: lightTextSecondary,
      suffixIconColor: lightTextSecondary,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: lightBorder,
        ),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: lightBorder,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: blue,
          width: 2,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
          width: 2,
        ),
      ),
    ),

    // ==========================================================
    // BOUTON PRINCIPAL
    // ==========================================================

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: orange,
        foregroundColor: Colors.white,

        elevation: 0,

        minimumSize: const Size(
          double.infinity,
          54,
        ),

        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),

    // ==========================================================
    // BOUTON OUTLINE
    // ==========================================================

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: blue,

        minimumSize: const Size(
          double.infinity,
          54,
        ),

        side: const BorderSide(
          color: blue,
          width: 1.5,
        ),

        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),

    // ==========================================================
    // TEXT BUTTON
    // ==========================================================

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: blue,

        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    // ==========================================================
    // DIVIDER
    // ==========================================================

    dividerTheme: const DividerThemeData(
      color: lightBorder,
      thickness: 1,
      space: 1,
    ),

    // ==========================================================
    // PROGRESS INDICATOR
    // ==========================================================

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: blue,
    ),
  );

  // ============================================================
  // THÈME SOMBRE
  // ============================================================

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,

    scaffoldBackgroundColor: darkBackground,

    colorScheme: const ColorScheme.dark(
      primary: blueLight,
      onPrimary: Colors.white,

      secondary: orangeLight,
      onSecondary: Colors.white,

      tertiary: greenLight,
      onTertiary: Colors.white,

      surface: darkSurface,
      onSurface: darkText,

      surfaceContainerHighest: darkInput,

      outline: darkBorder,
    ),

    // ==========================================================
    // APP BAR
    // ==========================================================

    appBarTheme: const AppBarTheme(
      backgroundColor: darkSurface,
      foregroundColor: darkText,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,

      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: darkText,
      ),
    ),

    // ==========================================================
    // CARTES
    // ==========================================================

    cardTheme: CardThemeData(
      color: darkCard,
      elevation: 0,
      margin: EdgeInsets.zero,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),

        side: const BorderSide(
          color: darkBorder,
          width: 1,
        ),
      ),
    ),

    // ==========================================================
    // CHAMPS
    // ==========================================================

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkInput,

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ),

      hintStyle: const TextStyle(
        color: darkTextSecondary,
        fontSize: 14,
      ),

      labelStyle: const TextStyle(
        color: darkTextSecondary,
        fontSize: 14,
      ),

      prefixIconColor: darkTextSecondary,
      suffixIconColor: darkTextSecondary,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: darkBorder,
        ),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: darkBorder,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: blueLight,
          width: 2,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
          width: 2,
        ),
      ),
    ),

    // ==========================================================
    // BOUTON PRINCIPAL
    // ==========================================================

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: orange,
        foregroundColor: Colors.white,

        elevation: 0,

        minimumSize: const Size(
          double.infinity,
          54,
        ),

        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),

    // ==========================================================
    // BOUTON OUTLINE
    // ==========================================================

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: blueLight,

        minimumSize: const Size(
          double.infinity,
          54,
        ),

        side: const BorderSide(
          color: blueLight,
          width: 1.5,
        ),

        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    ),

    // ==========================================================
    // TEXT BUTTON
    // ==========================================================

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: blueLight,

        textStyle: const TextStyle(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    // ==========================================================
    // DIVIDER
    // ==========================================================

    dividerTheme: const DividerThemeData(
      color: darkBorder,
      thickness: 1,
      space: 1,
    ),

    // ==========================================================
    // PROGRESS INDICATOR
    // ==========================================================

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: blueLight,
    ),
  );
}