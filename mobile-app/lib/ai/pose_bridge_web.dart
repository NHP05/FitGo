import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'pose_bridge.dart';

@JS('FitGoPoseBridge')
external _JsPoseBridge? get _jsBridge;

extension type _JsPoseBridge(JSObject _) implements JSObject {
  external void mount(web.HTMLElement container);
  external void startCamera(JSObject callbacks);
  external void pickVideoFile(JSObject callbacks);
  external void setOverlayFeedback(
    JSBoolean isFormCorrect,
    JSString errorSegmentsJson,
  );
  external void playRepBeep();
  external void stop();
  external void dispose();
}

extension type _JsBridgeCallbacks._(JSObject _) implements JSObject {
  external factory _JsBridgeCallbacks({
    JSFunction onLandmarks,
    JSFunction onStatus,
    JSFunction onError,
  });
}

class _WebPoseBridge implements FitGoPosePlatformBridge {
  static const String _viewType = 'fitgo-mediapipe-pose-surface';
  static bool _factoryRegistered = false;
  static web.HTMLDivElement? _sharedContainer;

  void _ensureRegistered() {
    if (_factoryRegistered) return;
    _factoryRegistered = true;
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final div = web.document.createElement('div') as web.HTMLDivElement;
      div.style.width = '100%';
      div.style.height = '100%';
      div.style.pointerEvents = 'none';
      _sharedContainer = div;
      _jsBridge?.mount(div);
      return div;
    });
  }

  JSObject _buildCallbacks({
    required void Function(PoseTelemetryFrameEvent event) onFrame,
    required void Function(String state, String message) onStatus,
    required void Function(String message) onError,
  }) {
    return _JsBridgeCallbacks(
      onLandmarks: ((JSString jsonPayload) {
        try {
          final decoded =
              jsonDecode(jsonPayload.toDart) as Map<String, dynamic>;
          final rawLandmarks =
              (decoded['landmarks'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .toList();
          onFrame(
            PoseTelemetryFrameEvent(
              landmarks: rawLandmarks,
              timestampMs: (decoded['timestampMs'] as num?)?.toInt() ?? 0,
              inferenceMs: (decoded['inferenceMs'] as num?)?.toInt() ?? 24,
              fps: (decoded['fps'] as num?)?.toInt() ?? 0,
              avgInferenceMs:
                  (decoded['avgInferenceMs'] as num?)?.toInt() ?? 24,
              delegate: (decoded['delegate'] as String?) ?? 'CPU',
            ),
          );
        } catch (_) {
          // Ignore malformed JS frame payload
        }
      }).toJS,
      onStatus: ((JSString state, JSString message) {
        onStatus(state.toDart, message.toDart);
      }).toJS,
      onError: ((JSString message) {
        onError(message.toDart);
      }).toJS,
    );
  }

  @override
  bool get isSupported => _jsBridge != null;

  @override
  Widget buildCameraSurface({Key? key}) {
    _ensureRegistered();
    return HtmlElementView(key: key, viewType: _viewType);
  }

  @override
  Future<void> startCamera({
    required void Function(PoseTelemetryFrameEvent event) onFrame,
    required void Function(String state, String message) onStatus,
    required void Function(String message) onError,
  }) async {
    final bridge = _jsBridge;
    if (bridge == null) {
      onError('MediaPipe Pose Bridge chưa sẵn sàng trên trình duyệt.');
      return;
    }
    if (_sharedContainer != null) {
      bridge.mount(_sharedContainer!);
    }
    bridge.startCamera(
      _buildCallbacks(onFrame: onFrame, onStatus: onStatus, onError: onError),
    );
  }

  @override
  void pickVideoFile({
    required void Function(PoseTelemetryFrameEvent event) onFrame,
    required void Function(String state, String message) onStatus,
    required void Function(String message) onError,
  }) {
    final bridge = _jsBridge;
    if (bridge == null) {
      onError('MediaPipe Pose Bridge chưa sẵn sàng trên trình duyệt.');
      return;
    }
    if (_sharedContainer != null) {
      bridge.mount(_sharedContainer!);
    }
    bridge.pickVideoFile(
      _buildCallbacks(onFrame: onFrame, onStatus: onStatus, onError: onError),
    );
  }

  @override
  void setOverlayFeedback({
    required bool isFormCorrect,
    required List<List<int>> errorSegments,
  }) {
    _jsBridge?.setOverlayFeedback(
      isFormCorrect.toJS,
      jsonEncode(errorSegments).toJS,
    );
  }

  @override
  void playRepBeep() {
    _jsBridge?.playRepBeep();
  }

  @override
  void stop() {
    _jsBridge?.stop();
  }

  @override
  void dispose() {
    _jsBridge?.dispose();
  }
}

FitGoPosePlatformBridge createPlatformPoseBridge() => _WebPoseBridge();
