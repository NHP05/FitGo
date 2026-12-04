import 'package:material_ui/material_ui.dart';
import '../theme/fitgo_theme.dart';

/// Vector FitGo emblem on Deep Navy surface (exact 120x120 vector coordinates).
class FitGoLogoMark extends StatelessWidget {
  const FitGoLogoMark({
    super.key,
    this.size = 40,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final svgSize = size * 0.65;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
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
        painter: _FitGoVectorPainter(),
      ),
    );
  }
}

class FitGoBrandWordmark extends StatelessWidget {
  const FitGoBrandWordmark({
    super.key,
    this.fontSize = 18,
  });

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontWeight: FontWeight.w800,
          fontSize: fontSize,
          letterSpacing: -0.4,
          height: 1.0,
        ),
        children: const [
          TextSpan(
            text: 'Fit',
            style: TextStyle(color: Colors.white),
          ),
          TextSpan(
            text: 'Go',
            style: TextStyle(color: FitGoColors.emeraldFit),
          ),
        ],
      ),
    );
  }
}

class _FitGoVectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 120.0;
    final sy = size.height / 120.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Path 1: Stylized emerald "F"
    // M32 94V34C32 26.268 38.268 20 46 20H88L78 36H50V52H76L66 68H50V94H32Z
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
        ..color = FitGoColors.emeraldFit
        ..style = PaintingStyle.fill,
    );

    // Path 2: Energetic orange checkmark arrow
    // M64 78L78 92L106 54L93 45L76 69L71 64L64 78Z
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
        ..color = FitGoColors.orangeFit
        ..style = PaintingStyle.fill,
    );

    // Circle: AI joint highlight dot (cx=98, cy=28, r=7)
    canvas.drawCircle(
      const Offset(98, 28),
      7,
      Paint()
        ..color = const Color(0xFF34D399)
        ..style = PaintingStyle.fill,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
