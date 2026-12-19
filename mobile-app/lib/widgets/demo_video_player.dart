import 'package:material_ui/material_ui.dart';
import 'demo_video_player_stub.dart'
    if (dart.library.js_interop) 'demo_video_player_web.dart' as impl;

/// Displays the real exercise demo video (e.g. `assets/videos/squat.mp4`) on Web,
/// and seamlessly renders a live animated biomechanical skeleton guide when
/// an exercise does not yet have an `.mp4` clip or on non-web targets.
class ExerciseDemoVideoPane extends StatelessWidget {
  const ExerciseDemoVideoPane({
    super.key,
    required this.exerciseCode,
    required this.exerciseName,
    required this.prescription,
    required this.guideSummary,
    this.videoUrl,
    this.isWireframe = false,
  });

  final String exerciseCode;
  final String exerciseName;
  final String prescription;
  final String guideSummary;
  final String? videoUrl;
  final bool isWireframe;

  @override
  Widget build(BuildContext context) {
    return impl.buildExerciseDemoVideoPane(
      exerciseCode: exerciseCode,
      exerciseName: exerciseName,
      prescription: prescription,
      guideSummary: guideSummary,
      videoUrl: videoUrl,
      isWireframe: isWireframe,
    );
  }
}
