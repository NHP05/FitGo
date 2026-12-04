import 'package:material_ui/material_ui.dart';
import '../theme/fitgo_theme.dart';
import 'wireframe_primitives.dart';

/// Vector FitGo emblem (Deep Navy in High-Fi, grayscale dashed box in Low-Fi).
class FitGoLogoMark extends StatelessWidget {
  const FitGoLogoMark({
    super.key,
    this.size = 40,
    this.wireframe = false,
  });

  final double size;
  final bool wireframe;

  @override
  Widget build(BuildContext context) {
    final svgSize = size * 0.65;
    return WireframeDashedBox(
      enabled: wireframe,
      borderRadius: 12,
      backgroundColor: Colors.white,
      strokeWidth: 1.5,
      dashLength: 4,
      gapLength: 3,
      child: Container(
        width: size,
        height: size,
        decoration: wireframe
            ? null
            : BoxDecoration(
                color: const Color(0xFF0B1220),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF334155),
                  width: 1,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
        alignment: Alignment.center,
        child: CustomPaint(
          size: Size(svgSize, svgSize),
          painter: _FitGoVectorPainter(wireframe: wireframe),
        ),
      ),
    );
  }
}

class FitGoBrandWordmark extends StatelessWidget {
  const FitGoBrandWordmark({
    super.key,
    this.fontSize = 18,
    this.wireframe = false,
  });

  final double fontSize;
  final bool wireframe;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: wireframe
              ? WireframeStyle.wireframeMonoFont
              : 'Montserrat',
          fontFamilyFallback:
              wireframe ? WireframeStyle.wireframeFallbackFonts : null,
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
          letterSpacing: -0.4,
          height: 1.0,
        ),
        children: [
          TextSpan(
            text: 'Fit',
            style: TextStyle(
              color: wireframe ? WireframeColors.ink : Colors.white,
            ),
          ),
          TextSpan(
            text: 'Go',
            style: TextStyle(
              color: wireframe ? WireframeColors.inkMuted : FitGoColors.emeraldFit,
            ),
          ),
        ],
      ),
    );
  }
}

class _FitGoVectorPainter extends CustomPainter {
  const _FitGoVectorPainter({this.wireframe = false});

  final bool wireframe;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 120.0;
    final sy = size.height / 120.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Path 1: Stylized emerald "F"
    final fPath = Path()
      ..moveTo(32, 94)
      ..lineTo(32, 34)
      ..cubicTo(32, 26.268, 38.268, 20, 46, 20)
      ..lineTo(88, 20)
      ..lineTo(78, 36)
      ..lineTo(50, 36)
      ..lineTo(50, 52)
      ..lineTo(76, 52)
      ..lineTo(66, 68)
      ..lineTo(50, 68)
      ..lineTo(50, 94)
      ..close();

    canvas.drawPath(
      fPath,
      Paint()
        ..color = wireframe ? const Color(0xFF334155) : FitGoColors.emeraldFit
        ..style = PaintingStyle.fill,
    );

    // Path 2: Energetic orange checkmark arrow
    final checkPath = Path()
      ..moveTo(64, 78)
      ..lineTo(78, 92)
      ..lineTo(106, 54)
      ..lineTo(93, 45)
      ..lineTo(76, 69)
      ..lineTo(71, 64)
      ..close();

    canvas.drawPath(
      checkPath,
      Paint()
        ..color = wireframe ? const Color(0xFF64748B) : FitGoColors.orangeFit
        ..style = PaintingStyle.fill,
    );

    // Circle: AI joint highlight dot (cx=98, cy=28, r=7)
    canvas.drawCircle(
      const Offset(98, 28),
      7,
      Paint()
        ..color = wireframe ? const Color(0xFF94A3B8) : const Color(0xFF34D399)
        ..style = PaintingStyle.fill,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FitGoVectorPainter oldDelegate) =>
      oldDelegate.wireframe != wireframe;
}
