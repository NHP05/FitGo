import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/fitgo_theme.dart';
import 'wireframe_primitives.dart';

Widget buildExerciseDemoVideoPane({
  required String exerciseCode,
  required String exerciseName,
  required String prescription,
  required String guideSummary,
  String? videoUrl,
  bool isWireframe = false,
}) {
  return AnimatedExerciseGuidePane(
    exerciseCode: exerciseCode,
    exerciseName: exerciseName,
    prescription: prescription,
    guideSummary: guideSummary,
    isWireframe: isWireframe,
  );
}

class AnimatedExerciseGuidePane extends StatefulWidget {
  const AnimatedExerciseGuidePane({
    super.key,
    required this.exerciseCode,
    required this.exerciseName,
    required this.prescription,
    required this.guideSummary,
    this.isWireframe = false,
  });

  final String exerciseCode;
  final String exerciseName;
  final String prescription;
  final String guideSummary;
  final bool isWireframe;

  @override
  State<AnimatedExerciseGuidePane> createState() =>
      _AnimatedExerciseGuidePaneState();
}

class _AnimatedExerciseGuidePaneState extends State<AnimatedExerciseGuidePane>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWf = widget.isWireframe;
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: isWf ? WireframeColors.surface : const Color(0xFF0B1220),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final phase =
                    0.5 - 0.5 * math.cos(_controller.value * 2 * math.pi);
                return CustomPaint(
                  painter: _ExerciseSkeletonGuidePainter(
                    exerciseCode: widget.exerciseCode,
                    phase: phase,
                    isWireframe: isWf,
                  ),
                );
              },
            ),
          ),
          Positioned(
            top: 8,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isWf
                    ? Colors.white.withValues(alpha: 0.92)
                    : const Color(0xCC0F172A),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isWf
                      ? WireframeColors.dashedBorder
                      : FitGoColors.emeraldFit.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.play_circle_outline_rounded,
                    size: 13,
                    color:
                        isWf ? WireframeColors.ink : FitGoColors.emeraldFit,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Mô phỏng tư thế chuẩn · ${widget.prescription}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isWf ? WireframeColors.ink : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isWf
                    ? Colors.white.withValues(alpha: 0.92)
                    : const Color(0xCC0F172A),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isWf
                      ? WireframeColors.dashedBorder
                      : const Color(0xFF334155),
                ),
              ),
              child: Text(
                widget.guideSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.35,
                  color: isWf
                      ? WireframeColors.ink
                      : const Color(0xFFE2E8F0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseSkeletonGuidePainter extends CustomPainter {
  const _ExerciseSkeletonGuidePainter({
    required this.exerciseCode,
    required this.phase,
    required this.isWireframe,
  });

  final String exerciseCode;
  final double phase;
  final bool isWireframe;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = isWireframe
          ? const Color(0x2264748B)
          : const Color(0x1810B981)
      ..strokeWidth = 1;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final bonePaint = Paint()
      ..color = isWireframe ? WireframeColors.ink : FitGoColors.emeraldFit
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final jointPaint = Paint()
      ..color = isWireframe ? WireframeColors.shellBorder : FitGoColors.orangeFit
      ..style = PaintingStyle.fill;

    final cx = size.width * 0.5;
    final cy = size.height * 0.50;
    final unit = math.min(size.width, size.height) * 0.28;

    late Offset head;
    late Offset shoulder;
    late Offset elbow;
    late Offset wrist;
    late Offset hip;
    late Offset knee;
    late Offset ankle;

    final code = exerciseCode.toUpperCase();
    if (code == 'PUSHUP' ||
        code == 'INCLINE_PUSHUP' ||
        code == 'WIDE_PUSHUP' ||
        code == 'SHOULDER_TAP') {
      final drop = phase * unit * 0.32;
      final inclineLift = code == 'INCLINE_PUSHUP' ? -unit * 0.25 : 0.0;
      ankle = Offset(cx + unit * 1.15, cy + unit * 0.42);
      hip = Offset(cx + unit * 0.22, cy + unit * 0.14 + drop * 0.55 + inclineLift * 0.4);
      shoulder = Offset(cx - unit * 0.65, cy - unit * 0.08 + drop + inclineLift);
      head = Offset(shoulder.dx - unit * 0.28, shoulder.dy - unit * 0.12);
      wrist = Offset(cx - unit * 0.65, cy + unit * 0.42 + inclineLift * 0.7);
      elbow = Offset(
        (shoulder.dx + wrist.dx) / 2 + unit * 0.16 * phase,
        (shoulder.dy + wrist.dy) / 2,
      );
      knee = Offset((hip.dx + ankle.dx) / 2, (hip.dy + ankle.dy) / 2);
    } else if (code == 'PLANK') {
      final breath = math.sin(phase * math.pi) * unit * 0.04;
      ankle = Offset(cx + unit * 1.15, cy + unit * 0.36);
      hip = Offset(cx + unit * 0.18, cy + unit * 0.06 + breath);
      shoulder = Offset(cx - unit * 0.68, cy - unit * 0.04 + breath);
      head = Offset(shoulder.dx - unit * 0.28, shoulder.dy - unit * 0.06);
      elbow = Offset(cx - unit * 0.66, cy + unit * 0.36);
      wrist = Offset(cx - unit * 0.96, cy + unit * 0.36);
      knee = Offset((hip.dx + ankle.dx) / 2, (hip.dy + ankle.dy) / 2);
    } else if (code == 'PIKE_PUSHUP') {
      final dip = phase * unit * 0.28;
      ankle = Offset(cx + unit * 0.95, cy + unit * 0.42);
      hip = Offset(cx + unit * 0.12, cy - unit * 0.52);
      shoulder = Offset(cx - unit * 0.52, cy - unit * 0.02 + dip);
      head = Offset(shoulder.dx - unit * 0.12, shoulder.dy + unit * 0.20);
      wrist = Offset(cx - unit * 0.68, cy + unit * 0.42);
      elbow = Offset(
        (shoulder.dx + wrist.dx) / 2 + unit * 0.18 * phase,
        (shoulder.dy + wrist.dy) / 2,
      );
      knee = Offset((hip.dx + ankle.dx) / 2, (hip.dy + ankle.dy) / 2);
    } else if (code == 'GLUTE_BRIDGE') {
      final lift = phase * unit * 0.42;
      shoulder = Offset(cx - unit * 0.85, cy + unit * 0.34);
      head = Offset(shoulder.dx - unit * 0.26, shoulder.dy - unit * 0.04);
      hip = Offset(cx - unit * 0.05, cy + unit * 0.34 - lift);
      knee = Offset(cx + unit * 0.55, cy - unit * 0.12);
      ankle = Offset(cx + unit * 0.72, cy + unit * 0.40);
      elbow = Offset(cx - unit * 0.42, cy + unit * 0.38);
      wrist = Offset(cx - unit * 0.02, cy + unit * 0.40);
    } else if (code == 'CRUNCH') {
      final curl = phase * unit * 0.45;
      hip = Offset(cx - unit * 0.05, cy + unit * 0.36);
      shoulder = Offset(cx - unit * 0.75 + curl * 0.55, cy + unit * 0.32 - curl);
      head = Offset(shoulder.dx - unit * 0.22, shoulder.dy - unit * 0.16);
      knee = Offset(cx + unit * 0.52, cy - unit * 0.12);
      ankle = Offset(cx + unit * 0.80, cy + unit * 0.38);
      elbow = Offset(shoulder.dx + unit * 0.12, shoulder.dy - unit * 0.20);
      wrist = Offset(head.dx + unit * 0.10, head.dy);
    } else if (code == 'LEG_RAISE') {
      final angle = (1 - phase) * 0.15 + phase * (math.pi * 0.46);
      shoulder = Offset(cx - unit * 0.85, cy + unit * 0.36);
      head = Offset(shoulder.dx - unit * 0.25, shoulder.dy - unit * 0.04);
      hip = Offset(cx - unit * 0.05, cy + unit * 0.36);
      final legLen = unit * 1.05;
      ankle = Offset(
        hip.dx + math.cos(angle) * legLen,
        hip.dy - math.sin(angle) * legLen,
      );
      knee = Offset((hip.dx + ankle.dx) / 2, (hip.dy + ankle.dy) / 2);
      elbow = Offset(cx - unit * 0.45, cy + unit * 0.40);
      wrist = Offset(cx - unit * 0.08, cy + unit * 0.40);
    } else if (code == 'ARM_CIRCLES') {
      final rad = phase * 2 * math.pi;
      ankle = Offset(cx, cy + unit * 0.65);
      knee = Offset(cx, cy + unit * 0.25);
      hip = Offset(cx, cy - unit * 0.12);
      shoulder = Offset(cx, cy - unit * 0.62);
      head = Offset(cx, cy - unit * 0.90);
      elbow = Offset(
        shoulder.dx + unit * 0.55,
        shoulder.dy + math.sin(rad) * unit * 0.14,
      );
      wrist = Offset(
        shoulder.dx + unit * 0.98,
        shoulder.dy + math.sin(rad) * unit * 0.24,
      );
    } else {
      // SQUAT / LUNGE standing profile
      final drop = phase * unit * 0.44;
      ankle = Offset(cx + unit * 0.08, cy + unit * 0.62);
      knee = Offset(cx - unit * 0.24 * phase, cy + unit * 0.16 + drop * 0.22);
      hip = Offset(cx + unit * 0.34 * phase, cy - unit * 0.18 + drop);
      shoulder = Offset(cx + unit * 0.12 * phase, cy - unit * 0.68 + drop);
      head = Offset(shoulder.dx - unit * 0.04, shoulder.dy - unit * 0.26);
      elbow = Offset(shoulder.dx - unit * 0.34 * phase, shoulder.dy + unit * 0.20);
      wrist = Offset(elbow.dx - unit * 0.28 * phase, elbow.dy + unit * 0.08);
    }

    void drawBone(Offset a, Offset b) => canvas.drawLine(a, b, bonePaint);

    drawBone(head, shoulder);
    drawBone(shoulder, elbow);
    drawBone(elbow, wrist);
    drawBone(shoulder, hip);
    drawBone(hip, knee);
    drawBone(knee, ankle);

    canvas.drawCircle(head, 9, bonePaint);
    for (final pt in [shoulder, elbow, wrist, hip, knee, ankle]) {
      canvas.drawCircle(pt, 4.5, jointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ExerciseSkeletonGuidePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.exerciseCode != exerciseCode ||
      oldDelegate.isWireframe != isWireframe;
}
