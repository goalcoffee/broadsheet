import 'package:flutter/material.dart';

enum TypographyTheme { cozy, literature, space }

enum AppColorTheme { espresso, leaf, parchment, slate, terracotta, printingPress }

class AppTheme {
  // --- 1. Espresso (Rich Roast Brown & Warm Cream) ---
  static const ColorScheme _espressoLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF5A3825),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFEEDFD4),
    onPrimaryContainer: Color(0xFF221107),
    secondary: Color(0xFF8A5A44),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFF2E6E0),
    onSecondaryContainer: Color(0xFF331D12),
    surface: Color(0xFFFAF6F0),
    onSurface: Color(0xFF1D1714),
    surfaceContainerHighest: Color(0xFFEBE0D8),
    outline: Color(0xFF8C756B),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
  );

  static const ColorScheme _espressoDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE4B59D),
    onPrimary: Color(0xFF331709),
    primaryContainer: Color(0xFF4C2A1A),
    onPrimaryContainer: Color(0xFFF9EAE1),
    secondary: Color(0xFFD49E82),
    onSecondary: Color(0xFF331709),
    surface: Color(0xFF14100E),
    onSurface: Color(0xFFF0E6E1),
    surfaceContainerHighest: Color(0xFF261D19),
    outline: Color(0xFFA18578),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  // --- 2. Leaf (Vibrant Herbal Sage & Forest Green) ---
  static const ColorScheme _leafLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2E5A36),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFD4E7D6),
    onPrimaryContainer: Color(0xFF091C0E),
    secondary: Color(0xFF507B59),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE1EFE3),
    onSecondaryContainer: Color(0xFF102114),
    surface: Color(0xFFF4F7F4),
    onSurface: Color(0xFF131A15),
    surfaceContainerHighest: Color(0xFFE2EBE4),
    outline: Color(0xFF6B8470),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
  );

  static const ColorScheme _leafDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF8CD498),
    onPrimary: Color(0xFF0A2610),
    primaryContainer: Color(0xFF1B3F21),
    onPrimaryContainer: Color(0xFFDAF4DF),
    secondary: Color(0xFF9CCAA4),
    onSecondary: Color(0xFF0A2610),
    surface: Color(0xFF0B120E),
    onSurface: Color(0xFFE2EBE5),
    surfaceContainerHighest: Color(0xFF18261D),
    outline: Color(0xFF809B85),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  // --- 3. Parchment (Golden Amber & Vintage Paper) ---
  static const ColorScheme _parchmentLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF7C4700),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFFFEED6),
    onPrimaryContainer: Color(0xFF281500),
    secondary: Color(0xFF9E692B),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFFFE4C7),
    onSecondaryContainer: Color(0xFF331F05),
    surface: Color(0xFFFAF4EA),
    onSurface: Color(0xFF211A10),
    surfaceContainerHighest: Color(0xFFEFE2D0),
    outline: Color(0xFF9E8770),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
  );

  static const ColorScheme _parchmentDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFFB86C),
    onPrimary: Color(0xFF3D2300),
    primaryContainer: Color(0xFF5C3500),
    onPrimaryContainer: Color(0xFFFFDCB8),
    secondary: Color(0xFFE5B079),
    onSecondary: Color(0xFF3D2300),
    surface: Color(0xFF17130D),
    onSurface: Color(0xFFF2EADF),
    surfaceContainerHighest: Color(0xFF2B2217),
    outline: Color(0xFFA6907A),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  // --- 4. Slate (Steel Blue & Modern Cool Grey) ---
  static const ColorScheme _slateLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1F4A6F),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFD3E4F6),
    onPrimaryContainer: Color(0xFF041424),
    secondary: Color(0xFF4A6B8A),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE1EDFC),
    onSecondaryContainer: Color(0xFF0B1D2E),
    surface: Color(0xFFF2F6FA),
    onSurface: Color(0xFF10171D),
    surfaceContainerHighest: Color(0xFFE1EAF3),
    outline: Color(0xFF6B8094),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
  );

  static const ColorScheme _slateDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF8EC4F8),
    onPrimary: Color(0xFF0A233B),
    primaryContainer: Color(0xFF193652),
    onPrimaryContainer: Color(0xFFD6E9FF),
    secondary: Color(0xFF9FBCE0),
    onSecondary: Color(0xFF0A233B),
    surface: Color(0xFF0A1017),
    onSurface: Color(0xFFE2EAF2),
    surfaceContainerHighest: Color(0xFF162330),
    outline: Color(0xFF7A93AD),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  // --- 5. Terracotta (Vibrant Rust Red & Clay) ---
  static const ColorScheme _terracottaLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF9E3623),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFFFDAD3),
    onPrimaryContainer: Color(0xFF3B0902),
    secondary: Color(0xFFB45340),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFFFDBD4),
    onSecondaryContainer: Color(0xFF3F130B),
    surface: Color(0xFFFCF5F4),
    onSurface: Color(0xFF221615),
    surfaceContainerHighest: Color(0xFFF4E2E0),
    outline: Color(0xFF9E7C76),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
  );

  static const ColorScheme _terracottaDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFFB4A4),
    onPrimary: Color(0xFF421006),
    primaryContainer: Color(0xFF632014),
    onPrimaryContainer: Color(0xFFFFDAD3),
    secondary: Color(0xFFE7B1A6),
    onSecondary: Color(0xFF421006),
    surface: Color(0xFF17100F),
    onSurface: Color(0xFFF2E3E1),
    surfaceContainerHighest: Color(0xFF2C1E1C),
    outline: Color(0xFFA68782),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  // --- 6. Print (Pure Newsprint Black & White) ---
  static const ColorScheme _printingPressLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF000000),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFE5E5E5),
    onPrimaryContainer: Color(0xFF000000),
    secondary: Color(0xFF333333),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFEFEFEF),
    onSecondaryContainer: Color(0xFF111111),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF000000),
    surfaceContainerHighest: Color(0xFFEFEFEF),
    outline: Color(0xFF666666),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
  );

  static const ColorScheme _printingPressDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF000000),
    primaryContainer: Color(0xFF262626),
    onPrimaryContainer: Color(0xFFFFFFFF),
    secondary: Color(0xFFCCCCCC),
    onSecondary: Color(0xFF000000),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFFFFFFF),
    surfaceContainerHighest: Color(0xFF1A1A1A),
    outline: Color(0xFF888888),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
  );

  // --- Theme Generator ---

  static ThemeData getTheme(
    Brightness brightness,
    TypographyTheme typoTheme, {
    AppColorTheme colorTheme = AppColorTheme.espresso,
  }) {
    final isDark = brightness == Brightness.dark;

    ColorScheme colorScheme;
    switch (colorTheme) {
      case AppColorTheme.espresso:
        colorScheme = isDark ? _espressoDark : _espressoLight;
        break;
      case AppColorTheme.leaf:
        colorScheme = isDark ? _leafDark : _leafLight;
        break;
      case AppColorTheme.parchment:
        colorScheme = isDark ? _parchmentDark : _parchmentLight;
        break;
      case AppColorTheme.slate:
        colorScheme = isDark ? _slateDark : _slateLight;
        break;
      case AppColorTheme.terracotta:
        colorScheme = isDark ? _terracottaDark : _terracottaLight;
        break;
      case AppColorTheme.printingPress:
        colorScheme = isDark ? _printingPressDark : _printingPressLight;
        break;
    }

    TextTheme textTheme;

    switch (typoTheme) {
      case TypographyTheme.cozy:
        textTheme = const TextTheme(
          displayLarge: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
          displayMedium: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
          displaySmall: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w600),
          headlineLarge: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w600),
          headlineMedium: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w600),
          headlineSmall: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w500),
          titleLarge: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w600),
          titleMedium: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w500),
          titleSmall: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w500),
          bodyLarge: TextStyle(fontFamily: 'Literata'),
          bodyMedium: TextStyle(fontFamily: 'Literata'),
          bodySmall: TextStyle(fontFamily: 'Literata'),
          labelLarge: TextStyle(fontFamily: 'Literata', fontWeight: FontWeight.w600),
        );
        break;

      case TypographyTheme.literature:
        textTheme = const TextTheme(
          displayLarge: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
          displayMedium: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
          displaySmall: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
          headlineLarge: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, fontWeight: FontWeight.bold),
          headlineMedium: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, fontWeight: FontWeight.w600),
          headlineSmall: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, fontWeight: FontWeight.w600),
          titleLarge: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic, fontWeight: FontWeight.w600),
          titleMedium: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic),
          titleSmall: TextStyle(fontFamily: 'PlayfairDisplay', fontStyle: FontStyle.italic),
          bodyLarge: TextStyle(fontFamily: 'Merriweather'),
          bodyMedium: TextStyle(fontFamily: 'Merriweather'),
          bodySmall: TextStyle(fontFamily: 'Merriweather'),
          labelLarge: TextStyle(fontFamily: 'Merriweather', fontWeight: FontWeight.w600),
        );
        break;

      case TypographyTheme.space:
        textTheme = const TextTheme(
          displayLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.bold),
          displayMedium: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.bold),
          displaySmall: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.bold),
          headlineLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.bold),
          headlineMedium: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
          headlineSmall: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w600),
          titleLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w600),
          titleMedium: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w500),
          titleSmall: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w500),
          bodyLarge: TextStyle(fontFamily: 'Newsreader'),
          bodyMedium: TextStyle(fontFamily: 'Newsreader'),
          bodySmall: TextStyle(fontFamily: 'Newsreader'),
          labelLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w600),
        );
        break;
    }

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: colorScheme.outline.withValues(alpha: 0.3),
        thickness: 1,
      ),
    );
  }

  static ThemeData get lightTheme => getTheme(Brightness.light, TypographyTheme.cozy, colorTheme: AppColorTheme.espresso);
  static ThemeData get darkTheme => getTheme(Brightness.dark, TypographyTheme.cozy, colorTheme: AppColorTheme.espresso);
}