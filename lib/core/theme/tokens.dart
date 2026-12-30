import 'package:material_ui/material_ui.dart';

/// Interface colours. Learning materials use [MaterialColors] and never follow the theme.
abstract final class LrColors {
  static const cream = Color(0xFFFAF6ED);
  static const linen = Color(0xFFF3ECDD);
  static const wood = Color(0xFFC6A17D);
  static const woodDark = Color(0xFFA57F5B);
  static const woodLight = Color(0xFFDFC5A5);
  static const sage = Color(0xFFA8B89A);
  static const forest = Color(0xFF526D50);
  static const terracotta = Color(0xFFD6A08C);
  static const mustard = Color(0xFFE7CB83);
  static const dustyBlue = Color(0xFFA5BCCB);
  static const lavender = Color(0xFFC7BDD9);
  static const ink = Color(0xFF343B32);
  static const inkSoft = Color(0xFF5F665B);
  static const white = Color(0xFFFFFFFF);

  static const area = <String, Color>{
    'practical_life': terracotta,
    'sensorial': Color(0xFFE3B9B4),
    'language': dustyBlue,
    'mathematics': mustard,
    'geography': Color(0xFFA9C6B8),
    'science': sage,
    'art_music': lavender,
    'grace_courtesy': Color(0xFFE6C7A6),
  };
}

/// Authentic colours of Montessori-style materials.
abstract final class MaterialColors {
  static const pinkTower = Color(0xFFE58FA5);
  static const brownStair = Color(0xFF7A4A2B);
  static const redRod = Color(0xFFC2322D);
  static const blueRod = Color(0xFF2B5EA6);
  static const golden = Color(0xFFD9A528);
  static const counter = Color(0xFFC2322D);
}

abstract final class Space {
  static const xs = 4.0, s = 8.0, m = 16.0, l = 24.0, xl = 32.0;
  static const childTarget = 64.0, parentTarget = 48.0;
}

ThemeData buildTheme({bool highContrast = false}) {
  final ink = highContrast ? Colors.black : LrColors.ink;
  final soft = highContrast ? const Color(0xFF33382F) : LrColors.inkSoft;
  const fallback = ['NotoSansTamil', 'NotoSansDevanagari'];
  TextStyle t(double s, {FontWeight w = FontWeight.w400, Color? c, double h = 1.35}) =>
      TextStyle(fontFamily: 'Andika', fontFamilyFallback: fallback, fontSize: s, fontWeight: w, color: c ?? ink, height: h);
  final scheme = ColorScheme.fromSeed(seedColor: LrColors.forest).copyWith(
    primary: highContrast ? const Color(0xFF2F4A2E) : LrColors.forest,
    onPrimary: Colors.white,
    surface: LrColors.cream,
    onSurface: ink,
    onSurfaceVariant: soft,
    secondaryContainer: const Color(0xFFE2E9DA),
    onSecondaryContainer: ink,
    outline: highContrast ? ink : const Color(0xFF8B8571),
    outlineVariant: highContrast ? ink : const Color(0xFFDDD3BF),
    error: const Color(0xFF9A4632),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: LrColors.cream,
    fontFamily: 'Andika',
    fontFamilyFallback: fallback,
    splashFactory: InkRipple.splashFactory,
    focusColor: LrColors.forest.withValues(alpha: .18),
    textTheme: TextTheme(
      displaySmall: t(40, w: FontWeight.w700, h: 1.2),
      headlineMedium: t(28, w: FontWeight.w700, h: 1.25),
      titleLarge: t(22, w: FontWeight.w700, h: 1.3),
      titleMedium: t(18, w: FontWeight.w700),
      bodyLarge: t(18),
      bodyMedium: t(16),
      bodySmall: t(15, c: soft),
      labelLarge: t(16, w: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(backgroundColor: LrColors.cream, surfaceTintColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, titleTextStyle: t(22, w: FontWeight.w700), foregroundColor: ink),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: LrColors.forest, foregroundColor: Colors.white, elevation: 2),
    cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: shape.copyWith(side: BorderSide(color: scheme.outlineVariant)), margin: EdgeInsets.zero),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(64, 52), textStyle: t(17, w: FontWeight.w700), shape: shape)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52), foregroundColor: ink, textStyle: t(17, w: FontWeight.w700), shape: shape, side: BorderSide(color: scheme.outline))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48), textStyle: t(16, w: FontWeight.w700))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.outline))),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: LrColors.linen, indicatorColor: LrColors.sage.withValues(alpha: .55), height: 76, labelTextStyle: WidgetStatePropertyAll(t(13, w: FontWeight.w700, h: 1.15))),
    navigationRailTheme: NavigationRailThemeData(backgroundColor: LrColors.linen, indicatorColor: LrColors.sage.withValues(alpha: .55), selectedLabelTextStyle: t(14, w: FontWeight.w700), unselectedLabelTextStyle: t(14)),
  );
}
