import 'package:flutter/material.dart';

class AppTheme {
  static const primary = Color(0xFFFFDB50);
  static const accentSoft = Color(0xFFFFF4A8);
  static const graphite = Color(0xFF2B1711);
  static const secondaryText = Color(0xFF444444);
  static const chocolate = Color(0xFF230E09);
  static const background = Color(0xFFF8F3EC);
  static const border = Color(0xFFCCBBAA);

  // Both themes must supply the same text-style shape during interpolation.
  static final _filledButtonTheme = FilledButtonThemeData(
    style: FilledButton.styleFrom(
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
  );

  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: primary,
          onPrimary: graphite,
          surface: chocolate,
          surfaceContainerLowest: const Color(0xFF1A0905),
          surfaceContainerLow: const Color(0xFF351B14),
          surfaceContainer: const Color(0xFF301610),
          surfaceContainerHigh: const Color(0xFF40231B),
          surfaceContainerHighest: const Color(0xFF503129),
          onSurface: const Color(0xFFFFF3E5),
          onSurfaceVariant: const Color(0xFFE7CCBC),
          secondaryContainer: const Color(0xFF71421B),
          onSecondaryContainer: accentSoft,
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      filledButtonTheme: _filledButtonTheme,
      scaffoldBackgroundColor: chocolate,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: scheme.brightness == Brightness.dark
                ? const Color(0xFF634036)
                : const Color(0xFFE1D5C8),
          ),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      surface: background,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme.copyWith(
        primary: primary,
        onPrimary: graphite,
        secondary: graphite,
        onSecondary: Colors.white,
        surface: Colors.white,
        onSurface: graphite,
        outline: border,
      ),
      scaffoldBackgroundColor: background,
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xFFFFFBF6),
        indicatorColor: primary,
      ),
      chipTheme: const ChipThemeData(
        shape: StadiumBorder(),
        backgroundColor: Colors.white,
        selectedColor: primary,
        showCheckmark: false,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: secondaryText),
        bodyMedium: TextStyle(color: secondaryText),
        titleLarge: TextStyle(color: graphite),
        titleMedium: TextStyle(color: graphite),
        headlineSmall: TextStyle(color: graphite),
        headlineMedium: TextStyle(color: graphite),
      ),
      filledButtonTheme: _filledButtonTheme,
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: graphite),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(foregroundColor: graphite),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        shadowColor: const Color(0x44311B10),
        elevation: 1,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: scheme.brightness == Brightness.dark
                ? const Color(0xFF634036)
                : const Color(0xFFE1D5C8),
          ),
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }
}
