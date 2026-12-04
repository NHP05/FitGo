import 'package:material_ui/material_ui.dart';

import 'pose_bridge.dart';

class _StubPoseBridge implements FitGoPosePlatformBridge {
  @override
  bool get isSupported => false;

  @override
  Widget buildCameraSurface({Key? key}) => const SizedBox.shrink();

  @override
  Future<void> startCamera({
    required void Function(PoseTelemetryFrameEvent event) onFrame,
    required void Function(String state, String message) onStatus,
    required void Function(String message) onError,
  }) async {
    onError(
      'Camera trực tiếp trên trình duyệt chỉ khả dụng khi chạy bản Web.',
    );
  }

  @override
  void pickVideoFile({
    required void Function(PoseTelemetryFrameEvent event) onFrame,
    required void Function(String state, String message) onStatus,
    required void Function(String message) onError,
  }) {
    onError('Chọn video chỉ khả dụng trên trình duyệt Web.');
  }

  @override
  void setOverlayFeedback({
    required bool isFormCorrect,
    required List<List<int>> errorSegments,
  }) {}

  @override
  void playRepBeep() {}

  @override
  void stop() {}

  @override
  void dispose() {}
}

FitGoPosePlatformBridge createPlatformPoseBridge() => _StubPoseBridge();
