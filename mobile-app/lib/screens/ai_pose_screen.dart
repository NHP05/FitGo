import 'package:material_ui/material_ui.dart';
import '../data/seed_data.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';

class AiPoseScreen extends StatelessWidget {
  const AiPoseScreen({super.key, required this.store});

  final FitGoStateStore store;

  @override
  Widget build(BuildContext context) {
    final feedback = store.aiFeedback;
    final exercise = store.selectedExercise;
    final statusColor =
        feedback.isFormCorrect ? FitGoColors.emeraldFit : FitGoColors.orangeFit;

    return Container(
      color: FitGoColors.navyFit,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Transparent Mode Label (T3) + Exercise Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: store.isSimulationMode
                            ? FitGoColors.orangeFit.withValues(alpha: 0.2)
                            : FitGoColors.emeraldFit.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: store.isSimulationMode
                              ? FitGoColors.orangeFit
                              : FitGoColors.emeraldFit,
                        ),
                      ),
                      child: Text(
                        store.isSimulationMode
                            ? 'Chế độ Mô phỏng (Chờ gắn MediaPipe CV10)'
                            : 'Camera AI Thực (MediaPipe CV10 Ready)',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: store.isSimulationMode
                              ? const Color(0xFFFDBA74)
                              : const Color(0xFF6EE7B7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      exercise.name,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: FitGoColors.navySurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<ExerciseItem>(
                    value: exercise,
                    dropdownColor: FitGoColors.navySurface,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    items: FitGoSeedData.exercises
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item.name.split(' ').last),
                          ),
                        )
                        .toList(),
                    onChanged: (item) {
                      if (item != null) store.selectExercise(item);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // T3: Pre-workout Camera Setup Guide
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: FitGoColors.navySurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.camera_alt_outlined,
                  size: 18,
                  color: FitGoColors.emeraldFit,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Hướng dẫn góc máy: ${exercise.guideSummary} Video xử lý cục bộ trên máy.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFE2E8F0),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // T3: Friendly Brand Voice Feedback ABOVE Numeric Joint Angles
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: statusColor),
            ),
            child: Row(
              children: [
                Icon(
                  feedback.isFormCorrect
                      ? Icons.smart_toy_outlined
                      : Icons.warning_amber_rounded,
                  color: statusColor,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    feedback.coachingMessage,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Simulated Skeleton Canvas + Angle Telemetry Overlay
          Container(
            height: 215,
            decoration: BoxDecoration(
              color: const Color(0xFF020617),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF334155), width: 1.5),
            ),
            child: Stack(
              children: [
                Center(
                  child: CustomPaint(
                    size: const Size(150, 175),
                    painter: _PoseSkeletonPainter(
                      isCorrect: feedback.isFormCorrect,
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: FitGoColors.navyFit.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Góc gối: ${feedback.kneeAngleLabel}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                        Text(
                          'Góc lưng: ${feedback.backAngleLabel}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: statusColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'ĐỘ CHUẨN',
                          style: TextStyle(
                            fontSize: 9,
                            color: Colors.white70,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${feedback.accuracyPercent}%',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: statusColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Rep Counter & Session Points
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: FitGoColors.navySurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'SỐ REP HOÀN THÀNH',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${store.repCount} / ${exercise.targetReps}',
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: FitGoColors.emeraldFit,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: FitGoColors.navySurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'ĐIỂM BUỔI TẬP',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '+${store.sessionPoints} FitPoints',
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: FitGoColors.orangeFit,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Simulation Actions + Retry Button (T3)
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final capMsg = store.simulateGoodRep();
                    if (capMsg != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(capMsg),
                          backgroundColor: FitGoColors.orangeFit,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitGoColors.emeraldFit,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 17),
                  label: const Text(
                    'Rep chuẩn (+25đ)',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: store.simulateBadPosture,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: FitGoColors.orangeFit,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.report_problem_outlined, size: 17),
                  label: const Text(
                    'Sai góc lưng',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: store.retryAiSet,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF475569)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.replay, size: 16),
                  label: const Text('Thử lại', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => store.toggleAiMode(!store.isSimulationMode),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF94A3B8),
                  side: const BorderSide(color: Color(0xFF475569)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  store.isSimulationMode ? 'Xem nhãn CV10' : 'Về Mô phỏng',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PoseSkeletonPainter extends CustomPainter {
  const _PoseSkeletonPainter({required this.isCorrect});

  final bool isCorrect;

  @override
  void paint(Canvas canvas, Size size) {
    final lineColor =
        isCorrect ? FitGoColors.emeraldFit : FitGoColors.orangeFit;
    final bonePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final jointPaint = Paint()
      ..color = isCorrect ? FitGoColors.orangeFit : Colors.redAccent
      ..style = PaintingStyle.fill;

    final headCenter = Offset(size.width * 0.5, 24);
    canvas.drawCircle(headCenter, 13, bonePaint);

    final neck = Offset(size.width * 0.5, 37);
    final shoulderMid = Offset(size.width * 0.5, 52);
    final leftShoulder = Offset(size.width * 0.30, 52);
    final rightShoulder = Offset(size.width * 0.70, 52);
    final hipMid = Offset(size.width * (isCorrect ? 0.5 : 0.42), 100);
    final leftHip = Offset(hipMid.dx - 16, 100);
    final rightHip = Offset(hipMid.dx + 16, 100);

    // Spine & Shoulders
    canvas.drawLine(neck, shoulderMid, bonePaint);
    canvas.drawLine(leftShoulder, rightShoulder, bonePaint);
    canvas.drawLine(shoulderMid, hipMid, bonePaint);
    canvas.drawLine(leftHip, rightHip, bonePaint);

    // Arms
    canvas.drawLine(leftShoulder, Offset(size.width * 0.16, 80), bonePaint);
    canvas.drawLine(
        Offset(size.width * 0.16, 80), Offset(size.width * 0.28, 98), bonePaint);
    canvas.drawLine(rightShoulder, Offset(size.width * 0.84, 80), bonePaint);
    canvas.drawLine(
        Offset(size.width * 0.84, 80), Offset(size.width * 0.72, 98), bonePaint);

    // Legs
    final leftKnee = Offset(size.width * 0.30, 136);
    final rightKnee = Offset(size.width * 0.70, 136);
    canvas.drawLine(leftHip, leftKnee, bonePaint);
    canvas.drawLine(leftKnee, Offset(size.width * 0.34, 168), bonePaint);
    canvas.drawLine(rightHip, rightKnee, bonePaint);
    canvas.drawLine(rightKnee, Offset(size.width * 0.66, 168), bonePaint);

    for (final pt in [
      leftShoulder,
      rightShoulder,
      hipMid,
      leftKnee,
      rightKnee,
    ]) {
      canvas.drawCircle(pt, 5, jointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PoseSkeletonPainter oldDelegate) =>
      oldDelegate.isCorrect != isCorrect;
}
