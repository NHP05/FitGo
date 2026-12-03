import 'package:material_ui/material_ui.dart';

/// FitGo Brand Guidelines & Design System (SV4)
class FitGoColors {
  static const Color emeraldFit = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color emeraldSoft = Color(0xFFECFDF5);

  static const Color navyFit = Color(0xFF0F172A);
  static const Color navySurface = Color(0xFF1E293B);

  static const Color orangeFit = Color(0xFFF97316);
  static const Color orangeSoft = Color(0xFFFFF7ED);

  static const Color slateBg = Color(0xFFF8FAFC);
  static const Color slateText = Color(0xFF1E293B);
  static const Color slateMuted = Color(0xFF64748B);
  static const Color slateBorder = Color(0xFFE2E8F0);
}

class FitGoTheme {
  static ThemeData build() {
    const baseScheme = ColorScheme.light(
      primary: FitGoColors.emeraldFit,
      secondary: FitGoColors.orangeFit,
      surface: FitGoColors.slateBg,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: FitGoColors.slateText,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: FitGoColors.slateBg,
      fontFamily: 'Inter',
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w800,
          color: FitGoColors.navyFit,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w700,
          color: FitGoColors.navyFit,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w700,
          color: FitGoColors.navyFit,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          height: 1.4,
          color: FitGoColors.slateText,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          height: 1.4,
          color: FitGoColors.slateMuted,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: FitGoColors.emeraldFit,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
