import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// FitGo Brand Guidelines & Design System Tokens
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
  static const Color slateInputBorder = Color(0xFFCBD5E1);

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];
}

/// Formats integer FitPoints with Vietnamese thousands separator (e.g. 1.250).
String formatPoints(int value) {
  final str = value.abs().toString();
  final buf = StringBuffer();
  for (int i = 0; i < str.length; i++) {
    final posFromRight = str.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write('.');
    }
    buf.write(str[i]);
  }
  return value < 0 ? '-$buf' : buf.toString();
}

/// Clean mobile scroll behavior on Flutter Web (no bulky desktop scrollbar).
class FitGoScrollBehavior extends MaterialScrollBehavior {
  const FitGoScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class FitGoTheme {
  static ThemeData build() => lightTheme;

  static final ThemeData lightTheme = _buildLightTheme();
  static final ThemeData wireframeTheme = _buildWireframeTheme();

  static ThemeData _buildLightTheme() {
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
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FitGoColors.navyFit,
          side: const BorderSide(color: FitGoColors.slateBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: FitGoColors.slateInputBorder,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: FitGoColors.emeraldFit,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: FitGoColors.slateInputBorder,
            width: 1,
          ),
        ),
      ),
    );
  }

  static ThemeData _buildWireframeTheme() {
    const wireInk = Color(0xFF0F172A);
    const wireMuted = Color(0xFF334155);
    const wireSurface = Color(0xFFF1F5F9);
    const wireBorder = Color(0xFF64748B);
    const monoFont = kIsWeb ? 'Roboto Mono' : 'Courier New';
    const fallbackFonts = ['Courier New', 'monospace'];

    const wireScheme = ColorScheme.light(
      primary: wireInk,
      secondary: wireMuted,
      surface: Colors.white,
      onPrimary: Colors.white,
      onSecondary: wireInk,
      onSurface: wireInk,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: wireScheme,
      scaffoldBackgroundColor: FitGoColors.slateBg,
      fontFamily: monoFont,
      fontFamilyFallback: fallbackFonts,
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontWeight: FontWeight.w800,
          color: wireInk,
        ),
        titleLarge: TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontWeight: FontWeight.w700,
          color: wireInk,
        ),
        titleMedium: TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontWeight: FontWeight.w700,
          color: wireInk,
        ),
        bodyLarge: TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 13.5,
          height: 1.4,
          color: wireInk,
        ),
        bodyMedium: TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 12.5,
          height: 1.4,
          color: wireInk,
        ),
        bodySmall: TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 11,
          height: 1.4,
          color: wireMuted,
        ),
        labelLarge: TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontWeight: FontWeight.w700,
          color: wireInk,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: wireBorder, width: 1.5),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: wireBorder, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: wireSurface,
          foregroundColor: wireInk,
          elevation: 0,
          shadowColor: Colors.transparent,
          side: const BorderSide(color: wireBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: monoFont,
            fontFamilyFallback: fallbackFonts,
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: wireInk,
          side: const BorderSide(color: wireBorder, width: 1.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: monoFont,
            fontFamilyFallback: fallbackFonts,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: wireInk,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: wireSurface,
        selectedColor: const Color(0xFFE2E8F0),
        labelStyle: const TextStyle(
          fontFamily: monoFont,
          fontFamilyFallback: fallbackFonts,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: wireInk,
        ),
        side: const BorderSide(color: wireBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: wireBorder,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: wireInk,
            width: 1.5,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: wireBorder,
            width: 1,
          ),
        ),
      ),
    );
  }
}
