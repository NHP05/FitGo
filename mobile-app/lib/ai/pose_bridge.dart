import 'package:material_ui/material_ui.dart';

import 'pose_bridge_stub.dart'
    if (dart.library.js_interop) 'pose_bridge_web.dart';

class PoseTelemetryFrameEvent {
  const PoseTelemetryFrameEvent({
    required this.landmarks,
    required this.timestampMs,
    required this.inferenceMs,
    required this.fps,
    required this.avgInferenceMs,
    required this.delegate,
  });

  final List<Map<String, dynamic>> landmarks;
  final int timestampMs;
  final int inferenceMs;
  final int fps;
  final int avgInferenceMs;
  final String delegate;
}

abstract class FitGoPosePlatformBridge {
  bool get isSupported;
  Widget buildCameraSurface({Key? key});
  Future<void> startCamera({
    required void Function(PoseTelemetryFrameEvent event) onFrame,
    required void Function(String state, String message) onStatus,
    required void Function(String message) onError,
  });
  void pickVideoFile({
    required void Function(PoseTelemetryFrameEvent event) onFrame,
    required void Function(String state, String message) onStatus,
    required void Function(String message) onError,
  });
  void setOverlayFeedback({
    required bool isFormCorrect,
    required List<List<int>> errorSegments,
  });
  void playRepBeep();
  void stop();
  void dispose();
}

FitGoPosePlatformBridge createPosePlatformBridge() =>
    createPlatformPoseBridge();
