import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/fitgo_theme.dart';

/// Monochrome Wireframe design tokens ensuring WCAG >= 4.5:1 contrast.
class WireframeColors {
  static const Color canvas = Color(0xFFE2E8F0);
  static const Color surface = Color(0xFFF1F5F9);
  static const Color card = Colors.white;
  static const Color cardBorder = Color(0xFFCBD5E1);
  static const Color ink = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF334155);
  static const Color dashedBorder = Color(0xFF64748B);
  static const Color shellBorder = Color(0xFF475569);
}

/// Renders either a standard decorated container (High-Fi) or a flat
/// wireframe surface with a crisp dashed rounded border (Low-Fi).
class WireframeDashedBox extends StatelessWidget {
  const WireframeDashedBox({
    super.key,
    required this.enabled,
    this.borderRadius = 16,
    this.backgroundColor = WireframeColors.surface,
    this.borderColor = WireframeColors.dashedBorder,
    this.strokeWidth = 1.6,
    this.dashLength = 6,
    this.gapLength = 4,
    this.padding,
    this.highFiDecoration,
    this.clipBehavior = Clip.none,
    required this.child,
  });

  final bool enabled;
  final double borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;
  final EdgeInsetsGeometry? padding;
  final BoxDecoration? highFiDecoration;
  final Clip clipBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return Container(
        padding: padding,
        decoration: highFiDecoration,
        clipBehavior: clipBehavior,
        child: child,
      );
    }

    return CustomPaint(
      foregroundPainter: _DashedRRectPainter(
        borderRadius: borderRadius,
        color: borderColor,
        strokeWidth: strokeWidth,
        dashLength: dashLength,
        gapLength: gapLength,
      ),
      child: Container(
        padding: padding,
        clipBehavior: clipBehavior,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: child,
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({
    required this.borderRadius,
    required this.color,
    required this.strokeWidth,
    required this.dashLength,
    required this.gapLength,
  });

  final double borderRadius;
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      (size.width - strokeWidth).clamp(0.0, double.infinity),
      (size.height - strokeWidth).clamp(0.0, double.infinity),
    );
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(borderRadius),
    );
    final path = ui.Path()..addRRect(rrect);

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength;
  }
}

/// Concise style helper so screens switch cleanly between High-Fi and Low-Fi.
class WireframeStyle {
  const WireframeStyle(this.enabled);

  final bool enabled;

  static const String wireframeMonoFont = kIsWeb ? 'Roboto Mono' : 'Courier New';
  static const List<String> wireframeFallbackFonts = [
    'Courier New',
    'monospace',
  ];

  String get headingFont => enabled ? wireframeMonoFont : 'Montserrat';
  String get bodyFont => enabled ? wireframeMonoFont : 'Inter';
  List<String>? get fallback => enabled ? wireframeFallbackFonts : null;

  Color ink(Color highFi) => enabled ? WireframeColors.ink : highFi;
  Color muted(Color highFi) => enabled ? WireframeColors.inkMuted : highFi;
  Color accent(Color highFi) => enabled ? WireframeColors.ink : highFi;
  Color softSurface(Color highFi) => enabled ? WireframeColors.surface : highFi;
  Color cardBg([Color highFi = Colors.white]) =>
      enabled ? WireframeColors.card : highFi;
  Color border(Color highFi) => enabled ? WireframeColors.cardBorder : highFi;

  BoxDecoration cardDecoration({
    double radius = 16,
    Color highFiBg = Colors.white,
    Color highFiBorder = FitGoColors.slateBorder,
    double highFiBorderWidth = 1,
    List<BoxShadow>? highFiShadow = FitGoColors.cardShadow,
  }) {
    if (enabled) {
      return BoxDecoration(
        color: WireframeColors.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: WireframeColors.cardBorder, width: 1),
      );
    }
    return BoxDecoration(
      color: highFiBg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: highFiBorder, width: highFiBorderWidth),
      boxShadow: highFiShadow,
    );
  }

  ButtonStyle primaryButtonStyle({
    required Color highFiBg,
    Color highFiFg = Colors.white,
    EdgeInsetsGeometry? padding,
    Size? minimumSize,
    double radius = 12,
    Color? disabledBg,
    Color? disabledFg,
  }) {
    if (enabled) {
      return ElevatedButton.styleFrom(
        backgroundColor: WireframeColors.surface,
        foregroundColor: WireframeColors.ink,
        disabledBackgroundColor: const Color(0xFFE2E8F0),
        disabledForegroundColor: WireframeColors.dashedBorder,
        elevation: 0,
        padding: padding,
        minimumSize: minimumSize,
        side: const BorderSide(color: WireframeColors.dashedBorder, width: 1.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }
    return ElevatedButton.styleFrom(
      backgroundColor: highFiBg,
      foregroundColor: highFiFg,
      disabledBackgroundColor: disabledBg,
      disabledForegroundColor: disabledFg,
      elevation: 0,
      padding: padding,
      minimumSize: minimumSize,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  ButtonStyle secondaryButtonStyle({
    required Color highFiBg,
    required Color highFiFg,
    Color? highFiBorder,
    EdgeInsetsGeometry? padding,
    Size? minimumSize,
    double radius = 12,
  }) {
    if (enabled) {
      return OutlinedButton.styleFrom(
        backgroundColor: WireframeColors.card,
        foregroundColor: WireframeColors.ink,
        padding: padding,
        minimumSize: minimumSize,
        side: const BorderSide(color: WireframeColors.dashedBorder, width: 1.3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }
    return OutlinedButton.styleFrom(
      backgroundColor: highFiBg,
      foregroundColor: highFiFg,
      padding: padding,
      minimumSize: minimumSize,
      side: highFiBorder != null ? BorderSide(color: highFiBorder) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  SnackBar snackBar(
    String message, {
    required Color highFiBg,
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!enabled) {
      return SnackBar(
        content: Text(message),
        backgroundColor: highFiBg,
        duration: duration,
      );
    }
    return SnackBar(
      content: Text(
        message,
        style: const TextStyle(
          fontFamily: 'Courier New',
          fontFamilyFallback: ['monospace'],
          color: WireframeColors.ink,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
      backgroundColor: Colors.white,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(
          color: WireframeColors.dashedBorder,
          width: 1.5,
        ),
      ),
      duration: duration,
    );
  }
}
