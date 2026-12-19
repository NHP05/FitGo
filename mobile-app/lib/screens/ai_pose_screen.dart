import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../ai/exercise_analyzers.dart';
import '../ai/pose_bridge.dart';
import '../ai/pose_landmark.dart';
import '../ai/workout_session_tracker.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/demo_video_player.dart';
import '../widgets/wireframe_primitives.dart';

class AiPoseScreen extends StatefulWidget {
  const AiPoseScreen({
    super.key,
    required this.store,
    required this.isActive,
    required this.onClose,
    required this.onOpenUpgrade,
  });

  final FitGoStateStore store;
  final bool isActive;
  final VoidCallback onClose;
  final VoidCallback onOpenUpgrade;

  @override
  State<AiPoseScreen> createState() => _AiPoseScreenState();
}

class _AiPoseScreenState extends State<AiPoseScreen> {
  late final FitGoPosePlatformBridge _poseBridge;
  late ExercisePoseAnalyzer _analyzer;
  late WorkoutSessionTracker _tracker;

  double _splitRatio = 0.50;
  bool _sessionActive = false;
  String _engineStatus = 'idle';
  String _statusMessage =
      'Nhấn Bắt đầu để kích hoạt Camera AI nhận diện 33 điểm khớp trực tiếp trên thiết bị.';
  int _fps = 0;
  int _avgInferenceMs = 0;
  String _delegate = 'EDGE';

  @override
  void initState() {
    super.initState();
    _poseBridge = createPosePlatformBridge();
    _initEngineForExercise(widget.store.selectedExercise);
  }

  void _initEngineForExercise(ExerciseItem exercise) {
    final code = PoseExerciseCode.fromApiCode(exercise.exerciseCode);
    _analyzer = createAnalyzerFor(code);
    _tracker = WorkoutSessionTracker(
      exerciseCode: code,
      clientPlatform: kIsWeb ? 'flutter-web' : 'flutter-mobile',
      isSamplePlan: widget.store.isSamplePlan,
    );
  }

  @override
  void didUpdateWidget(covariant AiPoseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive && !widget.isActive) {
      _stopCameraAndReset(resetSession: true);
    }
    final currentCode =
        PoseExerciseCode.fromApiCode(widget.store.selectedExercise.exerciseCode);
    if (_analyzer.exerciseCode != currentCode) {
      _stopCameraAndReset(resetSession: true);
      _initEngineForExercise(widget.store.selectedExercise);
    }
  }

  @override
  void dispose() {
    _poseBridge.dispose();
    super.dispose();
  }

  void _stopCameraAndReset({bool resetSession = false}) {
    _poseBridge.stop();
    if (!mounted) return;
    setState(() {
      if (resetSession) {
        _sessionActive = false;
      }
      _engineStatus = 'idle';
      _fps = 0;
      _avgInferenceMs = 0;
    });
  }

  void _handleSelectGroup(ExerciseGroupCode group) {
    final groupExercises = widget.store.exercisesForGroup(group);
    if (groupExercises.isEmpty) return;
    _handleSelectExercise(groupExercises.first);
  }

  void _handleSelectExercise(ExerciseItem exercise) {
    if (_sessionActive) {
      _stopCameraAndReset(resetSession: true);
    }
    widget.store.selectExercise(exercise);
    _initEngineForExercise(exercise);
    setState(() {
      _statusMessage =
          'Sẵn sàng cho ${exercise.name} (${exercise.prescription}).';
    });
  }

  void _onPoseFrame(PoseTelemetryFrameEvent event) {
    if (!mounted || !_sessionActive) return;
    final landmarks =
        event.landmarks.map(PoseLandmark.fromJson).toList(growable: false);
    if (landmarks.length < 33) return;

    final result = _analyzer.analyze(
      PoseFrame(
        landmarks: landmarks,
        timestampMs: event.timestampMs,
        inferenceMs: event.inferenceMs,
      ),
    );

    _tracker.recordAnalysis(
      result,
      inferenceMs: event.inferenceMs,
      timestampMs: event.timestampMs,
    );
    widget.store.applyLivePoseAnalysis(result);
    _poseBridge.setOverlayFeedback(
      isFormCorrect: result.isFormCorrect,
      errorSegments: result.errorSegments,
    );
    if (result.repCompletedThisFrame && widget.store.soundEnabled) {
      _poseBridge.playRepBeep();
    }

    setState(() {
      _fps = event.fps;
      _avgInferenceMs = event.avgInferenceMs;
      _delegate = event.delegate;
    });
  }

  Future<void> _startSession({bool useLocalVideo = false}) async {
    if (_sessionActive || widget.store.isStartingAiSession) return;
    final store = widget.store;
    final exercise = store.selectedExercise;
    final wf = WireframeStyle(store.isWireframeMode);

    if (!store.isPremium && store.aiTurnsRemaining <= 0) {
      widget.onOpenUpgrade();
      return;
    }

    final startRes = await store.startAiWorkoutSessionRemote(exercise);
    if (!mounted) return;

    if (!startRes.success) {
      if (startRes.errorCode == 'AI_QUOTA_EXCEEDED') {
        setState(() {});
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(
          startRes.errorMessage ?? 'Không thể khởi tạo phiên tập AI.',
          highFiBg: FitGoColors.orangeFit,
        ),
      );
      return;
    }

    final sessionId = startRes.data?.sessionId;
    _analyzer.reset();
    _tracker.reset(newSessionId: sessionId);
    store.resetAiSession();

    setState(() {
      _sessionActive = true;
      _engineStatus = 'starting';
      _statusMessage = useLocalVideo
          ? 'Chọn tệp video (.mp4/.webm) để phân tích MediaPipe 33 điểm khớp…'
          : 'Đang khởi động Camera & mô hình MediaPipe Pose 33 điểm khớp…';
    });

    if (useLocalVideo) {
      _poseBridge.pickVideoFile(
        onFrame: _onPoseFrame,
        onStatus: (state, msg) {
          if (!mounted) return;
          setState(() {
            _engineStatus = state;
            _statusMessage = msg;
          });
        },
        onError: (msg) {
          if (!mounted) return;
          setState(() {
            _engineStatus = 'error';
            _statusMessage = msg;
          });
        },
      );
    } else {
      await _poseBridge.startCamera(
        onFrame: _onPoseFrame,
        onStatus: (state, msg) {
          if (!mounted) return;
          setState(() {
            _engineStatus = state;
            _statusMessage = msg;
          });
        },
        onError: (msg) {
          if (!mounted) return;
          setState(() {
            _engineStatus = 'error';
            _statusMessage = msg;
          });
        },
      );
    }
  }

  Future<void> _finishSession() async {
    final store = widget.store;
    final exercise = store.selectedExercise;
    final wf = WireframeStyle(store.isWireframeMode);

    _poseBridge.stop();
    setState(() {
      _sessionActive = false;
      _engineStatus = 'idle';
      _fps = 0;
    });

    final payload = _tracker.buildPayload(
      title: '${exercise.name} · AI Pose',
    );
    final result = await store.submitRealWorkoutSession(payload);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: wf.enabled
              ? const BorderSide(color: WireframeColors.dashedBorder, width: 1.5)
              : BorderSide.none,
        ),
        title: Row(
          children: [
            Icon(
              result.syncedToBackend
                  ? Icons.check_circle_rounded
                  : Icons.info_outline_rounded,
              color: wf.ink(
                result.syncedToBackend
                    ? FitGoColors.emeraldFit
                    : FitGoColors.orangeFit,
              ),
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tổng kết buổi tập AI',
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SummaryRow(
              label: 'Bài tập',
              value: exercise.name,
            ),
            _SummaryRow(
              label: exercise.isHoldExercise ? 'Thời gian giữ chuẩn' : 'Số rep hợp lệ',
              value: exercise.isHoldExercise
                  ? '${result.repCount} giây'
                  : '${result.repCount} rep',
            ),
            _SummaryRow(
              label: 'Độ chuẩn xác AI',
              value: '${result.accuracyScore.toStringAsFixed(1)}%',
            ),
            _SummaryRow(
              label: 'Điểm thưởng cộng ví',
              value:
                  '+${formatPoints(result.pointsAwarded)} FitPoints (x${result.multiplier})',
              highlight: true,
            ),
            _SummaryRow(
              label: 'Số dư ví FitPoints',
              value: '${formatPoints(result.walletBalance)} FitPoints',
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: FitGoColors.slateBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: FitGoColors.slateBorder),
              ),
              child: Text(
                'Bảo mật Edge AI: 0 KB video rời khỏi thiết bị · Đã gửi ${result.payloadByteSize} bytes telemetry JSON.',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: FitGoColors.slateMuted,
                ),
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onClose();
            },
            style: wf.primaryButtonStyle(highFiBg: FitGoColors.emeraldFit),
            child: const Text('Quay về Home'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final isWf = store.isWireframeMode;
        final wf = WireframeStyle(isWf);

        // Lock screen when Free user has 0 AI turns and no active session
        if (!store.isPremium && store.aiTurnsRemaining <= 0 && !_sessionActive) {
          return _AiQuotaLockedView(
            isWireframe: isWf,
            onClose: widget.onClose,
            onOpenUpgrade: widget.onOpenUpgrade,
          );
        }

        final exercise = store.selectedExercise;
        final groupExercises = store.exercisesForGroup(exercise.groupCode);
        final bg = isWf ? FitGoColors.slateBg : FitGoColors.navyFit;
        final fg = isWf ? WireframeColors.ink : Colors.white;
        final subFg = isWf ? WireframeColors.inkMuted : const Color(0xFF94A3B8);

        return Container(
          color: bg,
          child: Column(
            children: [
              // 1. Compact Header Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Quay về Home',
                      onPressed: () {
                        _stopCameraAndReset(resetSession: true);
                        widget.onClose();
                      },
                      icon: Icon(Icons.close_rounded, color: fg, size: 20),
                      style: IconButton.styleFrom(
                        backgroundColor: isWf
                            ? Colors.white
                            : const Color(0xFF1E293B),
                        minimumSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${exercise.name} · AI Pose',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontFamilyFallback: wf.fallback,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    WireframeDashedBox(
                      enabled: isWf,
                      borderRadius: 999,
                      backgroundColor: Colors.white,
                      strokeWidth: 1.3,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      highFiDecoration: BoxDecoration(
                        color: store.isPremium
                            ? FitGoColors.emeraldFit.withValues(alpha: 0.2)
                            : FitGoColors.orangeFit.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: store.isPremium
                              ? FitGoColors.emeraldFit.withValues(alpha: 0.5)
                              : FitGoColors.orangeFit.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        store.isPremium
                            ? 'Không giới hạn'
                            : 'Còn ${store.aiTurnsRemaining}/10 lượt',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isWf
                              ? WireframeColors.ink
                              : (store.isPremium
                                  ? FitGoColors.emeraldFit
                                  : FitGoColors.orangeFit),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Two-Column Group & Exercise Selectors
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: _CompactDarkDropdown<ExerciseGroupCode>(
                        isWireframe: isWf,
                        value: exercise.groupCode,
                        items: ExerciseGroupCode.values
                            .map(
                              (g) => DropdownMenuItem(
                                value: g,
                                child: Text(
                                  g.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) _handleSelectGroup(val);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 6,
                      child: _CompactDarkDropdown<String>(
                        isWireframe: isWf,
                        value: exercise.exerciseCode,
                        items: groupExercises
                            .map(
                              (ex) => DropdownMenuItem(
                                value: ex.exerciseCode,
                                child: Text(
                                  '${ex.name} (${ex.prescription})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (code) {
                          if (code == null) return;
                          final found = groupExercises.where(
                            (e) => e.exerciseCode == code,
                          );
                          if (found.isNotEmpty) {
                            _handleSelectExercise(found.first);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Draggable Split-Screen Area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isWf
                              ? WireframeColors.dashedBorder
                              : const Color(0xFF334155),
                          width: isWf ? 1.5 : 1,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          const handleHeight = 18.0;
                          final usableHeight =
                              (constraints.maxHeight - handleHeight)
                                  .clamp(80.0, 2000.0);
                          final topHeight = usableHeight * _splitRatio;
                          final bottomHeight = usableHeight - topHeight;

                          return Column(
                            children: [
                              // Top Pane: Real Demo Video (.mp4) or Animated Skeleton Guide
                              if (topHeight > 1)
                                SizedBox(
                                  height: topHeight,
                                  width: double.infinity,
                                  child: ExerciseDemoVideoPane(
                                    exerciseCode: exercise.exerciseCode,
                                    exerciseName: exercise.name,
                                    prescription: exercise.prescription,
                                    guideSummary: exercise.guideSummary,
                                    videoUrl: exercise.videoUrl,
                                    isWireframe: isWf,
                                  ),
                                ),

                              // Draggable Split Handle
                              MouseRegion(
                                cursor: SystemMouseCursors.resizeRow,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onVerticalDragUpdate: (details) {
                                    setState(() {
                                      _splitRatio = (_splitRatio +
                                              details.delta.dy / usableHeight)
                                          .clamp(0.0, 1.0);
                                    });
                                  },
                                  child: Container(
                                    height: handleHeight,
                                    width: double.infinity,
                                    color: isWf
                                        ? WireframeColors.canvas
                                        : FitGoColors.emeraldFit,
                                    alignment: Alignment.center,
                                    child: Container(
                                      width: 44,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: isWf
                                            ? WireframeColors.ink
                                            : Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Bottom Pane: Live Camera + MediaPipe 33-Landmark Overlay
                              if (bottomHeight > 1)
                                SizedBox(
                                  height: bottomHeight,
                                  width: double.infinity,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      _poseBridge.buildCameraSurface(
                                        key: const ValueKey(
                                          'fitgo-mediapipe-split-camera',
                                        ),
                                      ),
                                      if (!_sessionActive)
                                        Container(
                                          color: isWf
                                              ? WireframeColors.surface
                                              : const Color(0xDD020617),
                                          padding: const EdgeInsets.all(14),
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.videocam_outlined,
                                                  size: 28,
                                                  color: isWf
                                                      ? WireframeColors.ink
                                                      : FitGoColors.emeraldFit,
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  'Camera AI · MediaPipe 33 điểm khớp',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: fg,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _statusMessage,
                                                  textAlign: TextAlign.center,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: subFg,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),

                                      // Rep / Hold Counter Pill (Top-Left)
                                      Positioned(
                                        top: 8,
                                        left: 8,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isWf
                                                ? Colors.white
                                                    .withValues(alpha: 0.94)
                                                : const Color(0xCC0F172A),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: isWf
                                                  ? WireframeColors.dashedBorder
                                                  : FitGoColors.emeraldFit,
                                            ),
                                          ),
                                          child: Text(
                                            exercise.isHoldExercise
                                                ? '${store.repCount}s / ${exercise.targetReps}s'
                                                : 'Rep ${store.repCount}/${exercise.targetReps}',
                                            style: TextStyle(
                                              fontFamily: wf.headingFont,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: isWf
                                                  ? WireframeColors.ink
                                                  : Colors.white,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),

                                      // Top-Right Compact Telemetry + Video File Picker + Sound Toggle
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (_sessionActive && _fps > 0)
                                              Container(
                                                margin: const EdgeInsets.only(
                                                  right: 5,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xCC0F172A),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  '$_fps fps · ${_avgInferenceMs}ms · $_delegate',
                                                  style: const TextStyle(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF94A3B8),
                                                  ),
                                                ),
                                              ),
                                            if (!_sessionActive)
                                              _MiniOverlayIconButton(
                                                icon: Icons
                                                    .video_file_outlined,
                                                tooltip:
                                                    'Phân tích từ video có sẵn',
                                                isWireframe: isWf,
                                                onTap: () => _startSession(
                                                  useLocalVideo: true,
                                                ),
                                              ),
                                            const SizedBox(width: 4),
                                            _MiniOverlayIconButton(
                                              icon: store.soundEnabled
                                                  ? Icons.volume_up_outlined
                                                  : Icons.volume_off_outlined,
                                              tooltip: store.soundEnabled
                                                  ? 'Tắt âm báo rep'
                                                  : 'Bật âm báo rep',
                                              isWireframe: isWf,
                                              onTap: store.toggleSound,
                                            ),
                                          ],
                                        ),
                                      ),

                                      if (_engineStatus == 'error')
                                        Positioned(
                                          left: 8,
                                          right: 8,
                                          bottom: 8,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xEE7C2D12),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              _statusMessage,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              // 4. Bottom Control Dock (Coaching + 4 Split Presets + Main CTA)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Coaching Brand Voice Box
                    WireframeDashedBox(
                      enabled: isWf,
                      borderRadius: 12,
                      backgroundColor: Colors.white,
                      strokeWidth: 1.4,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      highFiDecoration: BoxDecoration(
                        color: store.aiFeedback.isFormCorrect
                            ? const Color(0xFF064E3B)
                            : const Color(0xFF7C2D12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: store.aiFeedback.isFormCorrect
                              ? FitGoColors.emeraldFit.withValues(alpha: 0.6)
                              : FitGoColors.orangeFit.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            store.aiFeedback.isFormCorrect
                                ? Icons.auto_awesome_rounded
                                : Icons.warning_amber_rounded,
                            size: 16,
                            color: isWf
                                ? WireframeColors.ink
                                : (store.aiFeedback.isFormCorrect
                                    ? FitGoColors.emeraldFit
                                    : FitGoColors.orangeFit),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              store.aiFeedback.coachingMessage,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                                color: fg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 4 Split Preset Buttons
                    Row(
                      children: [
                        _SplitPresetButton(
                          label: 'Video (100%)',
                          active: (_splitRatio - 1.0).abs() < 0.05,
                          isWireframe: isWf,
                          onTap: () => setState(() => _splitRatio = 1.0),
                        ),
                        const SizedBox(width: 5),
                        _SplitPresetButton(
                          label: '70:30',
                          active: (_splitRatio - 0.7).abs() < 0.05,
                          isWireframe: isWf,
                          onTap: () => setState(() => _splitRatio = 0.7),
                        ),
                        const SizedBox(width: 5),
                        _SplitPresetButton(
                          label: '50:50',
                          active: (_splitRatio - 0.5).abs() < 0.05,
                          isWireframe: isWf,
                          onTap: () => setState(() => _splitRatio = 0.5),
                        ),
                        const SizedBox(width: 5),
                        _SplitPresetButton(
                          label: 'Camera (0%)',
                          active: _splitRatio.abs() < 0.05,
                          isWireframe: isWf,
                          onTap: () => setState(() => _splitRatio = 0.0),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Primary Start / Finish Session CTA
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed: store.isStartingAiSession ||
                                store.isSubmittingWorkout
                            ? null
                            : (_sessionActive
                                ? _finishSession
                                : () => _startSession()),
                        style: wf.primaryButtonStyle(
                          highFiBg: _sessionActive
                              ? FitGoColors.orangeFit
                              : FitGoColors.emeraldFit,
                        ),
                        icon: Icon(
                          _sessionActive
                              ? Icons.stop_circle_outlined
                              : Icons.play_arrow_rounded,
                          size: 19,
                        ),
                        label: Text(
                          store.isStartingAiSession
                              ? 'Đang khởi tạo phiên AI…'
                              : store.isSubmittingWorkout
                                  ? 'Đang lưu kết quả…'
                                  : _sessionActive
                                      ? 'Kết thúc buổi tập'
                                      : (store.isPremium
                                          ? 'Bắt đầu, AI tự chấm rep'
                                          : 'Bắt đầu (trừ 1 lượt AI)'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AiQuotaLockedView extends StatelessWidget {
  const _AiQuotaLockedView({
    required this.isWireframe,
    required this.onClose,
    required this.onOpenUpgrade,
  });

  final bool isWireframe;
  final VoidCallback onClose;
  final VoidCallback onOpenUpgrade;

  @override
  Widget build(BuildContext context) {
    final wf = WireframeStyle(isWireframe);
    return Container(
      color: FitGoColors.slateBg,
      padding: const EdgeInsets.all(20),
      child: Center(
        child: WireframeDashedBox(
          enabled: isWireframe,
          borderRadius: 20,
          backgroundColor: Colors.white,
          strokeWidth: 1.5,
          padding: const EdgeInsets.all(22),
          highFiDecoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: FitGoColors.slateBorder),
            boxShadow: FitGoColors.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: wf.softSurface(FitGoColors.orangeSoft),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 28,
                  color: wf.ink(FitGoColors.orangeFit),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Bạn đã dùng hết 10 lượt AI',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: wf.ink(FitGoColors.navyFit),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Nâng cấp FitGo Premium (79.000đ/tháng) để tập AI Pose không giới hạn 12 bài tập, mở khóa Dinh dưỡng theo hồ sơ và nhân đôi FitPoints.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: wf.muted(FitGoColors.slateMuted),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: onOpenUpgrade,
                  style: wf.primaryButtonStyle(highFiBg: FitGoColors.orangeFit),
                  child: const Text('Xem gói Premium'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onClose,
                child: const Text('Quay lại Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactDarkDropdown<T> extends StatelessWidget {
  const _CompactDarkDropdown({
    required this.isWireframe,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final bool isWireframe;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isWireframe ? Colors.white : const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isWireframe
              ? WireframeColors.dashedBorder
              : const Color(0xFF334155),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: isWireframe ? Colors.white : const Color(0xFF1E293B),
          iconEnabledColor:
              isWireframe ? WireframeColors.ink : const Color(0xFF94A3B8),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isWireframe ? WireframeColors.ink : Colors.white,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _SplitPresetButton extends StatelessWidget {
  const _SplitPresetButton({
    required this.label,
    required this.active,
    required this.isWireframe,
    required this.onTap,
  });

  final String label;
  final bool active;
  final bool isWireframe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isWireframe
                ? (active ? WireframeColors.canvas : Colors.white)
                : (active
                    ? FitGoColors.emeraldFit.withValues(alpha: 0.25)
                    : const Color(0xFF1E293B)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isWireframe
                  ? (active
                      ? WireframeColors.ink
                      : WireframeColors.dashedBorder)
                  : (active
                      ? FitGoColors.emeraldFit
                      : const Color(0xFF334155)),
              width: active ? 1.4 : 1,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: isWireframe
                  ? WireframeColors.ink
                  : (active ? FitGoColors.emeraldFit : const Color(0xFFCBD5E1)),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniOverlayIconButton extends StatelessWidget {
  const _MiniOverlayIconButton({
    required this.icon,
    required this.tooltip,
    required this.isWireframe,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool isWireframe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: isWireframe
                ? Colors.white.withValues(alpha: 0.94)
                : const Color(0xCC0F172A),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isWireframe
                  ? WireframeColors.dashedBorder
                  : const Color(0xFF475569),
            ),
          ),
          child: Icon(
            icon,
            size: 15,
            color: isWireframe ? WireframeColors.ink : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: FitGoColors.slateMuted,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: highlight ? FitGoColors.emeraldDark : FitGoColors.navyFit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
