import 'package:flutter/material.dart';

enum TypographyTheme { literature, cozy, modernSans, clarity, space }

enum AppColorTheme {
  espresso,
  parchment,
  leaf,
  slate,
  nordMist,
  dusk,
  terracotta,
  printingPress,
  oledNight,
}

enum ReaderTextSize { small, medium, large, extraLarge }

enum ReaderLineSpacing { compact, comfortable, relaxed }

extension TypographyThemeInfo on TypographyTheme {
  String get label => switch (this) {
    TypographyTheme.literature => 'Literature',
    TypographyTheme.cozy => 'Cozy',
    TypographyTheme.modernSans => 'Modern Sans',
    TypographyTheme.clarity => 'Clarity',
    TypographyTheme.space => 'Space',
  };

  String get subtitle => switch (this) {
    TypographyTheme.literature => 'Playfair & Merriweather',
    TypographyTheme.cozy => 'Fraunces & Literata',
    TypographyTheme.modernSans => 'Plus Jakarta & Source Sans',
    TypographyTheme.clarity => 'Atkinson Hyperlegible',
    TypographyTheme.space => 'Syne & Newsreader',
  };

  String get headingFontFamily => switch (this) {
    TypographyTheme.literature => 'PlayfairDisplay',
    TypographyTheme.cozy => 'Fraunces',
    TypographyTheme.modernSans => 'PlusJakartaSans',
    TypographyTheme.clarity => 'AtkinsonHyperlegible',
    TypographyTheme.space => 'Syne',
  };

  String get bodyFontFamily => switch (this) {
    TypographyTheme.literature => 'Merriweather',
    TypographyTheme.cozy => 'Literata',
    TypographyTheme.modernSans => 'SourceSans3',
    TypographyTheme.clarity => 'AtkinsonHyperlegible',
    TypographyTheme.space => 'Newsreader',
  };

  /// Serif body fonts look cleanest at natural kerning (`0.0`); humanist sans
  /// benefits from a subtle tracking lift (`0.1`).
  double get bodyLetterSpacing => switch (this) {
    TypographyTheme.modernSans || TypographyTheme.clarity => 0.1,
    TypographyTheme.literature ||
    TypographyTheme.cozy ||
    TypographyTheme.space => 0.0,
  };
}

extension AppColorThemeInfo on AppColorTheme {
  String get label => switch (this) {
    AppColorTheme.espresso => 'Espresso',
    AppColorTheme.parchment => 'Parchment',
    AppColorTheme.leaf => 'Leaf',
    AppColorTheme.slate => 'Slate',
    AppColorTheme.nordMist => 'Nord Mist',
    AppColorTheme.dusk => 'Dusk',
    AppColorTheme.terracotta => 'Terracotta',
    AppColorTheme.printingPress => 'Printing Press',
    AppColorTheme.oledNight => 'OLED Night',
  };

  String get mood => switch (this) {
    AppColorTheme.espresso => 'Warm cream & roast brown',
    AppColorTheme.parchment => 'Soft book-paper sepia',
    AppColorTheme.leaf => 'Calm sage & forest green',
    AppColorTheme.slate => 'Cool steel blue & stone',
    AppColorTheme.nordMist => 'Serene Nordic fog & teal',
    AppColorTheme.dusk => 'Gentle twilight lavender',
    AppColorTheme.terracotta => 'Muted clay & warm earth',
    AppColorTheme.printingPress => 'Classic soft newsprint',
    AppColorTheme.oledNight => 'True black low-glare night',
  };
}

extension ReaderTextSizeInfo on ReaderTextSize {
  String get label => switch (this) {
    ReaderTextSize.small => 'Small',
    ReaderTextSize.medium => 'Medium',
    ReaderTextSize.large => 'Large',
    ReaderTextSize.extraLarge => 'XL',
  };

  double get fontSize => switch (this) {
    ReaderTextSize.small => 15.0,
    ReaderTextSize.medium => 17.0,
    ReaderTextSize.large => 19.0,
    ReaderTextSize.extraLarge => 21.0,
  };
}

extension ReaderLineSpacingInfo on ReaderLineSpacing {
  String get label => switch (this) {
    ReaderLineSpacing.compact => 'Compact',
    ReaderLineSpacing.comfortable => 'Comfortable',
    ReaderLineSpacing.relaxed => 'Relaxed',
  };

  double get height => switch (this) {
    ReaderLineSpacing.compact => 1.5,
    ReaderLineSpacing.comfortable => 1.68,
    ReaderLineSpacing.relaxed => 1.85,
  };
}

class AppTheme {
  // --- 1. Espresso (Warm Cream & Roast Brown) ---
  static const ColorScheme _espressoLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF5A3825),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFEEDFD4),
    onPrimaryContainer: Color(0xFF221107),
    secondary: Color(0xFF7D523E),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFF2E6E0),
    onSecondaryContainer: Color(0xFF331D12),
    surface: Color(0xFFFAF7F2),
    onSurface: Color(0xFF1F1916),
    onSurfaceVariant: Color(0xFF574A43),
    surfaceContainerLowest: Color(0xFFFFFDF9),
    surfaceContainerLow: Color(0xFFF5EFE7),
    surfaceContainer: Color(0xFFEFE7DD),
    surfaceContainerHigh: Color(0xFFE9DFD3),
    surfaceContainerHighest: Color(0xFFE3D7C9),
    outline: Color(0xFF736259),
    outlineVariant: Color(0xFFD6C8BC),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _espressoDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFDFB29A),
    onPrimary: Color(0xFF331709),
    primaryContainer: Color(0xFF4A2B1C),
    onPrimaryContainer: Color(0xFFF7E7DE),
    secondary: Color(0xFFCDA088),
    onSecondary: Color(0xFF331709),
    secondaryContainer: Color(0xFF3A271E),
    onSecondaryContainer: Color(0xFFECD9CE),
    surface: Color(0xFF181412),
    onSurface: Color(0xFFE8DFDA),
    onSurfaceVariant: Color(0xFFB5A79F),
    surfaceContainerLowest: Color(0xFF120F0D),
    surfaceContainerLow: Color(0xFF1E1916),
    surfaceContainer: Color(0xFF241E1A),
    surfaceContainerHigh: Color(0xFF2C2520),
    surfaceContainerHighest: Color(0xFF342C26),
    outline: Color(0xFF9C8B82),
    outlineVariant: Color(0xFF433832),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 2. Parchment (Warm Book-Paper Sepia — distinctly warmer than Espresso) ---
  static const ColorScheme _parchmentLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF764508),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFFAE4C4),
    onPrimaryContainer: Color(0xFF291600),
    secondary: Color(0xFF8C5F29),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFF2DFC4),
    onSecondaryContainer: Color(0xFF321E06),
    surface: Color(0xFFF3EAD6),
    onSurface: Color(0xFF241C12),
    onSurfaceVariant: Color(0xFF5A4C3A),
    surfaceContainerLowest: Color(0xFFF9F2E2),
    surfaceContainerLow: Color(0xFFEDE2CB),
    surfaceContainer: Color(0xFFE7DAC0),
    surfaceContainerHigh: Color(0xFFE0D1B4),
    surfaceContainerHighest: Color(0xFFD9C8A8),
    outline: Color(0xFF6F5E48),
    outlineVariant: Color(0xFFCBBBA0),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _parchmentDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFEAB472),
    onPrimary: Color(0xFF3B2200),
    primaryContainer: Color(0xFF553408),
    onPrimaryContainer: Color(0xFFFBDFBC),
    secondary: Color(0xFFD7AD7B),
    onSecondary: Color(0xFF3B2200),
    secondaryContainer: Color(0xFF3E2E19),
    onSecondaryContainer: Color(0xFFF0DCC2),
    surface: Color(0xFF1C1812),
    onSurface: Color(0xFFEBE2D3),
    onSurfaceVariant: Color(0xFFB8AA95),
    surfaceContainerLowest: Color(0xFF15120D),
    surfaceContainerLow: Color(0xFF221D16),
    surfaceContainer: Color(0xFF28221A),
    surfaceContainerHigh: Color(0xFF30291F),
    surfaceContainerHighest: Color(0xFF383025),
    outline: Color(0xFF9F907B),
    outlineVariant: Color(0xFF483E30),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 3. Leaf (Calm Herbal Sage & Forest Green) ---
  static const ColorScheme _leafLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2D5935),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFD5E7D7),
    onPrimaryContainer: Color(0xFF0A1D0E),
    secondary: Color(0xFF4B7353),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE0EDE2),
    onSecondaryContainer: Color(0xFF112215),
    surface: Color(0xFFF4F7F4),
    onSurface: Color(0xFF161E18),
    onSurfaceVariant: Color(0xFF48594C),
    surfaceContainerLowest: Color(0xFFFAFCFA),
    surfaceContainerLow: Color(0xFFEDF2EE),
    surfaceContainer: Color(0xFFE6EDE7),
    surfaceContainerHigh: Color(0xFFDFE7E0),
    surfaceContainerHighest: Color(0xFFD8E2D9),
    outline: Color(0xFF5D7061),
    outlineVariant: Color(0xFFC3D1C6),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _leafDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF91CE9B),
    onPrimary: Color(0xFF0C2611),
    primaryContainer: Color(0xFF1F4025),
    onPrimaryContainer: Color(0xFFD8F0DC),
    secondary: Color(0xFF9EC4A5),
    onSecondary: Color(0xFF0C2611),
    secondaryContainer: Color(0xFF233627),
    onSecondaryContainer: Color(0xFFD4E6D8),
    surface: Color(0xFF121915),
    onSurface: Color(0xFFE0E8E2),
    onSurfaceVariant: Color(0xFFA2B3A7),
    surfaceContainerLowest: Color(0xFF0D1310),
    surfaceContainerLow: Color(0xFF18201B),
    surfaceContainer: Color(0xFF1D2620),
    surfaceContainerHigh: Color(0xFF242E28),
    surfaceContainerHighest: Color(0xFF2B3630),
    outline: Color(0xFF889C8E),
    outlineVariant: Color(0xFF344238),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 4. Slate (Steel Blue & Modern Cool Stone) ---
  static const ColorScheme _slateLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1F4A6F),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFD4E5F6),
    onPrimaryContainer: Color(0xFF061626),
    secondary: Color(0xFF486885),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE1ECF8),
    onSecondaryContainer: Color(0xFF0C1D2E),
    surface: Color(0xFFF3F6FA),
    onSurface: Color(0xFF141B22),
    onSurfaceVariant: Color(0xFF4A5866),
    surfaceContainerLowest: Color(0xFFFAFBFD),
    surfaceContainerLow: Color(0xFFECF1F6),
    surfaceContainer: Color(0xFFE5ECF3),
    surfaceContainerHigh: Color(0xFFDEE6EF),
    surfaceContainerHighest: Color(0xFFD7E1EB),
    outline: Color(0xFF5D6D7D),
    outlineVariant: Color(0xFFC2CDD8),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _slateDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF93C3EF),
    onPrimary: Color(0xFF0B233A),
    primaryContainer: Color(0xFF1B3752),
    onPrimaryContainer: Color(0xFFD7E8FA),
    secondary: Color(0xFFA2BAD6),
    onSecondary: Color(0xFF0B233A),
    secondaryContainer: Color(0xFF213142),
    onSecondaryContainer: Color(0xFFD5E2F0),
    surface: Color(0xFF12171D),
    onSurface: Color(0xFFE0E7EE),
    onSurfaceVariant: Color(0xFFA2B0BE),
    surfaceContainerLowest: Color(0xFF0D1116),
    surfaceContainerLow: Color(0xFF171D25),
    surfaceContainer: Color(0xFF1C232C),
    surfaceContainerHigh: Color(0xFF232B36),
    surfaceContainerHighest: Color(0xFF2B3440),
    outline: Color(0xFF8898A8),
    outlineVariant: Color(0xFF34404E),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 5. Nord Mist (Serene Scandinavian Fog & Muted Fjord Teal) ---
  static const ColorScheme _nordMistLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF2B5B66),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFD3E7EC),
    onPrimaryContainer: Color(0xFF082026),
    secondary: Color(0xFF4C6E78),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE0EEF1),
    onSecondaryContainer: Color(0xFF10242A),
    surface: Color(0xFFF3F6F7),
    onSurface: Color(0xFF182024),
    onSurfaceVariant: Color(0xFF4C5B61),
    surfaceContainerLowest: Color(0xFFFAFDFD),
    surfaceContainerLow: Color(0xFFECF1F3),
    surfaceContainer: Color(0xFFE5ECEE),
    surfaceContainerHigh: Color(0xFFDEE6E9),
    surfaceContainerHighest: Color(0xFFD6E0E4),
    outline: Color(0xFF5D6E75),
    outlineVariant: Color(0xFFC3CFD4),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _nordMistDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF8FBDC9),
    onPrimary: Color(0xFF0A252C),
    primaryContainer: Color(0xFF1F3E47),
    onPrimaryContainer: Color(0xFFD3EBF1),
    secondary: Color(0xFFA0BEC7),
    onSecondary: Color(0xFF0A252C),
    secondaryContainer: Color(0xFF22343A),
    onSecondaryContainer: Color(0xFFD4E4E9),
    surface: Color(0xFF151B20),
    onSurface: Color(0xFFE2E8EC),
    onSurfaceVariant: Color(0xFFA4B3BC),
    surfaceContainerLowest: Color(0xFF101519),
    surfaceContainerLow: Color(0xFF1A2228),
    surfaceContainer: Color(0xFF202930),
    surfaceContainerHigh: Color(0xFF27323A),
    surfaceContainerHighest: Color(0xFF2F3B45),
    outline: Color(0xFF8B9CA6),
    outlineVariant: Color(0xFF37454F),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 6. Dusk (Gentle Evening Lavender & Dusty Indigo) ---
  static const ColorScheme _duskLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF4B4372),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFE5E0F5),
    onPrimaryContainer: Color(0xFF161130),
    secondary: Color(0xFF676085),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFECE9F6),
    onSecondaryContainer: Color(0xFF1E1A33),
    surface: Color(0xFFF6F4F9),
    onSurface: Color(0xFF1C1924),
    onSurfaceVariant: Color(0xFF534E63),
    surfaceContainerLowest: Color(0xFFFCFBFE),
    surfaceContainerLow: Color(0xFFEFEBF5),
    surfaceContainer: Color(0xFFE9E4F0),
    surfaceContainerHigh: Color(0xFFE2DCEA),
    surfaceContainerHighest: Color(0xFFDBD4E5),
    outline: Color(0xFF666078),
    outlineVariant: Color(0xFFCBC4D9),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _duskDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFBEB7E3),
    onPrimary: Color(0xFF211B40),
    primaryContainer: Color(0xFF363058),
    onPrimaryContainer: Color(0xFFE8E3FA),
    secondary: Color(0xFFBDB8D4),
    onSecondary: Color(0xFF211B40),
    secondaryContainer: Color(0xFF2F2C42),
    onSecondaryContainer: Color(0xFFE2DFF0),
    surface: Color(0xFF16151E),
    onSurface: Color(0xFFE6E3EE),
    onSurfaceVariant: Color(0xFFADA8BD),
    surfaceContainerLowest: Color(0xFF100F17),
    surfaceContainerLow: Color(0xFF1C1B26),
    surfaceContainer: Color(0xFF22202E),
    surfaceContainerHigh: Color(0xFF2A2838),
    surfaceContainerHighest: Color(0xFF323042),
    outline: Color(0xFF948EA8),
    outlineVariant: Color(0xFF3E3B4F),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 7. Terracotta (Muted Rust Clay & Warm Earth) ---
  static const ColorScheme _terracottaLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF963826),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFFBDCD6),
    onPrimaryContainer: Color(0xFF380C04),
    secondary: Color(0xFFA65242),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFF7E1DC),
    onSecondaryContainer: Color(0xFF3D140C),
    surface: Color(0xFFFAF5F3),
    onSurface: Color(0xFF221816),
    onSurfaceVariant: Color(0xFF5D4B47),
    surfaceContainerLowest: Color(0xFFFFFBFA),
    surfaceContainerLow: Color(0xFFF4ECE9),
    surfaceContainer: Color(0xFFEEE4E0),
    surfaceContainerHigh: Color(0xFFE7DBD6),
    surfaceContainerHighest: Color(0xFFE0D2CC),
    outline: Color(0xFF75605B),
    outlineVariant: Color(0xFFD6C4BE),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _terracottaDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF2B0A2),
    onPrimary: Color(0xFF401208),
    primaryContainer: Color(0xFF5E2419),
    onPrimaryContainer: Color(0xFFFCDCD5),
    secondary: Color(0xFFDFB0A6),
    onSecondary: Color(0xFF401208),
    secondaryContainer: Color(0xFF422823),
    onSecondaryContainer: Color(0xFFF2DCD7),
    surface: Color(0xFF191312),
    onSurface: Color(0xFFECE0DE),
    onSurfaceVariant: Color(0xFFBAABA8),
    surfaceContainerLowest: Color(0xFF130E0D),
    surfaceContainerLow: Color(0xFF201817),
    surfaceContainer: Color(0xFF261E1C),
    surfaceContainerHigh: Color(0xFF2F2523),
    surfaceContainerHighest: Color(0xFF372C2A),
    outline: Color(0xFFA08D89),
    outlineVariant: Color(0xFF483B38),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 8. Printing Press (Classic Soft Newsprint, low-glare editorial B&W) ---
  static const ColorScheme _printingPressLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF1C1C1B),
    onPrimary: Color(0xFFFCFCFA),
    primaryContainer: Color(0xFFE6E6E2),
    onPrimaryContainer: Color(0xFF121211),
    secondary: Color(0xFF424240),
    onSecondary: Color(0xFFFCFCFA),
    secondaryContainer: Color(0xFFECECE8),
    onSecondaryContainer: Color(0xFF1A1A18),
    surface: Color(0xFFFCFCFA),
    onSurface: Color(0xFF161615),
    onSurfaceVariant: Color(0xFF52524F),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF4F4F0),
    surfaceContainer: Color(0xFFEEEEEC),
    surfaceContainerHigh: Color(0xFFE7E7E3),
    surfaceContainerHighest: Color(0xFFE0E0DC),
    outline: Color(0xFF696965),
    outlineVariant: Color(0xFFCECECA),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _printingPressDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE6E6E2),
    onPrimary: Color(0xFF121211),
    primaryContainer: Color(0xFF2D2D2B),
    onPrimaryContainer: Color(0xFFF2F2EE),
    secondary: Color(0xFFC4C4C0),
    onSecondary: Color(0xFF121211),
    secondaryContainer: Color(0xFF292927),
    onSecondaryContainer: Color(0xFFE4E4E0),
    surface: Color(0xFF141413),
    onSurface: Color(0xFFE6E6E2),
    onSurfaceVariant: Color(0xFFA8A8A3),
    surfaceContainerLowest: Color(0xFF0E0E0D),
    surfaceContainerLow: Color(0xFF1B1B19),
    surfaceContainer: Color(0xFF21211F),
    surfaceContainerHigh: Color(0xFF292927),
    surfaceContainerHighest: Color(0xFF31312E),
    outline: Color(0xFF90908B),
    outlineVariant: Color(0xFF3D3D39),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  // --- 9. OLED Night (True Pitch-Black OLED dark with low-glare dimmed ink) ---
  static const ColorScheme _oledNightLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF222224),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFE3E4E8),
    onPrimaryContainer: Color(0xFF111113),
    secondary: Color(0xFF494A50),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFECECF0),
    onSecondaryContainer: Color(0xFF1A1B1E),
    surface: Color(0xFFF7F7F5),
    onSurface: Color(0xFF1A1A1C),
    onSurfaceVariant: Color(0xFF535459),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF0F0EE),
    surfaceContainer: Color(0xFFE9E9E7),
    surfaceContainerHigh: Color(0xFFE2E2DF),
    surfaceContainerHighest: Color(0xFFDADAD7),
    outline: Color(0xFF67686D),
    outlineVariant: Color(0xFFCBCBCE),
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
  );

  static const ColorScheme _oledNightDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFD2D2CE),
    onPrimary: Color(0xFF000000),
    primaryContainer: Color(0xFF1E1E1E),
    onPrimaryContainer: Color(0xFFE0E0DC),
    secondary: Color(0xFFAEAEA8),
    onSecondary: Color(0xFF000000),
    secondaryContainer: Color(0xFF1A1A1A),
    onSecondaryContainer: Color(0xFFD0D0CC),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFCECECA),
    onSurfaceVariant: Color(0xFF949490),
    surfaceContainerLowest: Color(0xFF000000),
    surfaceContainerLow: Color(0xFF0D0D0D),
    surfaceContainer: Color(0xFF141414),
    surfaceContainerHigh: Color(0xFF1C1C1C),
    surfaceContainerHighest: Color(0xFF242424),
    outline: Color(0xFF7E7E7A),
    outlineVariant: Color(0xFF2E2E2C),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
  );

  /// Returns the [ColorScheme] for a given [colorTheme] and [brightness].
  static ColorScheme getColorScheme(
    Brightness brightness,
    AppColorTheme colorTheme,
  ) {
    final isDark = brightness == Brightness.dark;
    return switch (colorTheme) {
      AppColorTheme.espresso => isDark ? _espressoDark : _espressoLight,
      AppColorTheme.parchment => isDark ? _parchmentDark : _parchmentLight,
      AppColorTheme.leaf => isDark ? _leafDark : _leafLight,
      AppColorTheme.slate => isDark ? _slateDark : _slateLight,
      AppColorTheme.nordMist => isDark ? _nordMistDark : _nordMistLight,
      AppColorTheme.dusk => isDark ? _duskDark : _duskLight,
      AppColorTheme.terracotta => isDark ? _terracottaDark : _terracottaLight,
      AppColorTheme.printingPress =>
        isDark ? _printingPressDark : _printingPressLight,
      AppColorTheme.oledNight => isDark ? _oledNightDark : _oledNightLight,
    };
  }

  /// Generates the full [ThemeData] combining color palette and typography.
  static ThemeData getTheme(
    Brightness brightness,
    TypographyTheme typoTheme, {
    AppColorTheme colorTheme = AppColorTheme.espresso,
  }) {
    final colorScheme = getColorScheme(brightness, colorTheme);
    final textTheme = _buildTextTheme(typoTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
      ),
    );
  }

  static TextTheme _buildTextTheme(TypographyTheme typoTheme) {
    return switch (typoTheme) {
      TypographyTheme.cozy => const TextTheme(
        displayLarge: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
        displayMedium: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w600),
        titleSmall: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(fontFamily: 'Literata'),
        bodyMedium: TextStyle(fontFamily: 'Literata'),
        bodySmall: TextStyle(fontFamily: 'Literata'),
        labelLarge: TextStyle(fontFamily: 'Literata', fontWeight: FontWeight.w700),
      ),
      // Literature keeps classic Playfair Italic for large display mastheads/section
      // headers, while using upright Playfair SemiBold/Bold for crisp headline scanning.
      TypographyTheme.literature => const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'PlayfairDisplay',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w700,
        ),
        displayMedium: TextStyle(
          fontFamily: 'PlayfairDisplay',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w700,
        ),
        displaySmall: TextStyle(
          fontFamily: 'PlayfairDisplay',
          fontStyle: FontStyle.italic,
          fontWeight: FontWeight.w700,
        ),
        headlineLarge: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w600),
        titleSmall: TextStyle(fontFamily: 'PlayfairDisplay', fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(fontFamily: 'Merriweather'),
        bodyMedium: TextStyle(fontFamily: 'Merriweather'),
        bodySmall: TextStyle(fontFamily: 'Merriweather'),
        labelLarge: TextStyle(fontFamily: 'Merriweather', fontWeight: FontWeight.w700),
      ),
      TypographyTheme.modernSans => const TextTheme(
        displayLarge: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700),
        displayMedium: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600),
        titleSmall: TextStyle(fontFamily: 'PlusJakartaSans', fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(fontFamily: 'SourceSans3'),
        bodyMedium: TextStyle(fontFamily: 'SourceSans3'),
        bodySmall: TextStyle(fontFamily: 'SourceSans3'),
        labelLarge: TextStyle(fontFamily: 'SourceSans3', fontWeight: FontWeight.w600),
      ),
      TypographyTheme.clarity => const TextTheme(
        displayLarge: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        displayMedium: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        titleSmall: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(fontFamily: 'AtkinsonHyperlegible'),
        bodyMedium: TextStyle(fontFamily: 'AtkinsonHyperlegible'),
        bodySmall: TextStyle(fontFamily: 'AtkinsonHyperlegible'),
        labelLarge: TextStyle(fontFamily: 'AtkinsonHyperlegible', fontWeight: FontWeight.w700),
      ),
      TypographyTheme.space => const TextTheme(
        displayLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        displayMedium: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        titleSmall: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(fontFamily: 'Newsreader'),
        bodyMedium: TextStyle(fontFamily: 'Newsreader'),
        bodySmall: TextStyle(fontFamily: 'Newsreader'),
        labelLarge: TextStyle(fontFamily: 'Syne', fontWeight: FontWeight.w700),
      ),
    };
  }
}