import '../models/question.dart';

import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  static const Color seed = Color(0xFFC62828);
  static const Color amber = Color(0xFFF59E0B);
  static const Color successLight = Color(0xFF166534);
  static const Color successDark = Color(0xFF4ADE80);
  static const Color errorLight = Color(0xFFB91C1C);
  static const Color errorDark = Color(0xFFFCA5A5);

  static Color success(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? successDark : successLight;
  static Color error(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? errorDark : errorLight;

  static const Color trafik = Color(0xFF1D4ED8);
  static const Color ilkyardim = Color(0xFFB91C1C);
  static const Color aracteknigi = Color(0xFF047857);
  static const Color adap = Color(0xFF7E22CE);
  static Color subjectColor(BuildContext c, Subject s) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    switch (s) {
      case Subject.trafik:
        return dark ? const Color(0xFF93B4FF) : trafik;
      case Subject.ilkyardim:
        return dark ? const Color(0xFFFCA5A5) : ilkyardim;
      case Subject.aracteknigi:
        return dark ? const Color(0xFF6EE7B7) : aracteknigi;
      case Subject.adap:
        return dark ? const Color(0xFFD8B4FE) : adap;
    }
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Barlow',
      fontFamilyFallback: const ['Almarai'],
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: TextStyle(
            fontFamily: 'Barlow',
            fontFamilyFallback: ['Almarai'],
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
