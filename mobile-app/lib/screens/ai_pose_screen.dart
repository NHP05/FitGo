import 'package:material_ui/material_ui.dart';

import '../ai/exercise_analyzers.dart';
import '../ai/pose_bridge.dart';
import '../ai/pose_landmark.dart';
import '../ai/workout_session_tracker.dart';
import '../models/fitgo_models.dart';
import '../services/fitgo_state_store.dart';
import '../theme/fitgo_theme.dart';
import '../widgets/wireframe_primitives.dart';

class AiPoseScreen extends StatefulWidget {
  const AiPoseScreen({
    super.key,
    required this.store,
    this.isActive = true,
  });

  final FitGoStateStore store;
  final bool isActive;

  @override
  State<AiPoseScreen> createState() => _AiPoseScreenState();
}

class _AiPoseScreenState extends State<AiPoseScreen> {
  late final FitGoPosePlatformBridge _bridge;
  late ExercisePoseAnalyzer _analyzer;
  late WorkoutSessionTracker _tracker;
  late String _trackedExerciseCode;

  bool _isStreamLoading = false;
  bool _isStreamRunning = false;
  String _bridgeStatusText = '';
  String? _bridgeErrorText;
  int _fps = 0;
  int _avgInferenceMs = 0;
  String _delegate = 'GPU';
  bool _autoCompletedCurrentSet = false;

  @override
  void initState() {
    super.initState();
    _bridge = createPosePlatformBridge();
    _trackedExerciseCode = widget.store.selectedExercise.exerciseCode;
    _initEngineForCurrentExercise();
  }

  void _initEngineForCurrentExercise() {
    final ex = widget.store.selectedExercise;
    final poseCode = PoseExerciseCode.fromApiCode(ex.exerciseCode);
    _analyzer = createAnalyzerFor(poseCode);
    _tracker = WorkoutSessionTracker(
      exerciseCode: poseCode,
      clientPlatform:
          widget.store.aiMode == AiPoseMode.simulation ? 'simulation' : 'flutter-web',
      isSamplePlan: !widget.store.profile.profileCompleted,
    );
    _autoCompletedCurrentSet = false;
  }

  @override
  void didUpdateWidget(covariant AiPoseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.isActive && !widget.isActive) {
      _stopLiveStream();
    }

    final latestCode = widget.store.selectedExercise.exerciseCode;
    if (latestCode != _trackedExerciseCode) {
      _trackedExerciseCode = latestCode;
      _stopLiveStream();
      _initEngineForCurrentExercise();
    }
  }

  @override
  void dispose() {
    _bridge.dispose();
    super.dispose();
  }

  void _stopLiveStream() {
    _bridge.stop();
    if (mounted) {
      setState(() {
        _isStreamLoading = false;
        _isStreamRunning = false;
        _fps = 0;
        _avgInferenceMs = 0;
      });
    } else {
      _isStreamLoading = false;
      _isStreamRunning = false;
    }
  }

  void _handleExerciseChanged(ExerciseItem item) {
    _stopLiveStream();
    widget.store.selectExercise(item);
    _trackedExerciseCode = item.exerciseCode;
    _initEngineForCurrentExercise();
  }

  void _handleModeChanged(AiPoseMode mode) {
    _stopLiveStream();
    widget.store.setAiMode(mode);
    _initEngineForCurrentExercise();
    setState(() {
      _bridgeStatusText = '';
      _bridgeErrorText = null;
    });
  }

  void _handleRetrySet() {
    _analyzer.reset();
    _tracker.reset();
    _autoCompletedCurrentSet = false;
    _bridge.setOverlayFeedback(isFormCorrect: true, errorSegments: const []);
    widget.store.retryAiSet();
    setState(() {
      _bridgeErrorText = null;
    });
  }

  Future<void> _startCameraAi() async {
    _analyzer.reset();
    _tracker.reset();
    _autoCompletedCurrentSet = false;
    widget.store.retryAiSet();

    setState(() {
      _isStreamLoading = true;
      _isStreamRunning = false;
      _bridgeErrorText = null;
      _bridgeStatusText = 'Đang khởi động Camera AI...';
    });

    await _bridge.startCamera(
      onFrame: _onPoseFrame,
      onStatus: _onBridgeStatus,
      onError: _onBridgeError,
    );
  }

  void _pickVideoAi() {
    _analyzer.reset();
    _tracker.reset();
    _autoCompletedCurrentSet = false;
    widget.store.retryAiSet();

    setState(() {
      _bridgeErrorText = null;
    });

    _bridge.pickVideoFile(
      onFrame: _onPoseFrame,
      onStatus: _onBridgeStatus,
      onError: _onBridgeError,
    );
  }

  void _onBridgeStatus(String state, String message) {
    if (!mounted) return;
    setState(() {
      _bridgeStatusText = message;
      _bridgeErrorText = null;
      if (state == 'running') {
        _isStreamLoading = false;
        _isStreamRunning = true;
      } else {
        _isStreamLoading = true;
      }
    });
  }

  void _onBridgeError(String message) {
    if (!mounted) return;
    setState(() {
      _isStreamLoading = false;
      _isStreamRunning = false;
      _bridgeErrorText = message;
    });
  }

  void _onPoseFrame(PoseTelemetryFrameEvent event) {
    if (!mounted || !widget.isActive || widget.store.isSimulationMode) {
      return;
    }
    if (event.landmarks.length < 33) return;

    final landmarks = event.landmarks
        .map((m) => PoseLandmark.fromJson(m))
        .toList(growable: false);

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

    _bridge.setOverlayFeedback(
      isFormCorrect: result.isFormCorrect,
      errorSegments: result.errorSegments,
    );

    if (result.repCompletedThisFrame && widget.store.soundEnabled) {
      _bridge.playRepBeep();
    }

    widget.store.updateLivePoseAnalysis(result);

    if (_fps != event.fps ||
        _avgInferenceMs != event.avgInferenceMs ||
        _delegate != event.delegate) {
      setState(() {
        _fps = event.fps;
        _avgInferenceMs = event.avgInferenceMs;
        _delegate = event.delegate;
      });
    }

    final target = widget.store.selectedExercise.targetReps;
    if (!_autoCompletedCurrentSet &&
        result.repCount >= target &&
        !widget.store.isSubmittingWorkout) {
      _autoCompletedCurrentSet = true;
      _submitCurrentWorkout();
    }
  }

  void _handleSimulatedGoodRep() {
    final ex = widget.store.selectedExercise;
    final increment = ex.isHoldExercise ? 5 : 1;
    _tracker.recordSimulatedGoodRep(
      repIncrement: increment,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (widget.store.soundEnabled) {
      _bridge.playRepBeep();
    }
    final capMsg = widget.store.simulateGoodRep();
    if (capMsg != null && mounted) {
      final wf = WireframeStyle(widget.store.isWireframeMode);
      ScaffoldMessenger.of(context).showSnackBar(
        wf.snackBar(capMsg, highFiBg: FitGoColors.orangeFit),
      );
    }
  }

  void _handleSimulatedBadPosture() {
    final ex = widget.store.selectedExercise;
    final errorCode = switch (ex.exerciseCode) {
      'SQUAT' => 'BACK_LEAN_FORWARD',
      'PUSHUP' || 'PLANK' => 'HIP_SAG_OR_PIKE',
      'LUNGE' => 'TORSO_LEAN_FORWARD',
      _ => 'POSTURE_MISALIGNMENT',
    };
    _tracker.recordSimulatedPostureError(
      errorCode,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    widget.store.simulateBadPosture();
  }

  Future<void> _submitCurrentWorkout() async {
    if (widget.store.isSubmittingWorkout) return;

    final ex = widget.store.selectedExercise;
    if (_tracker.repCount == 0 && widget.store.repCount > 0) {
      _tracker.recordSimulatedGoodRep(
        repIncrement: widget.store.repCount,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );
    }

    if (_tracker.repCount <= 0) return;

    _stopLiveStream();

    final payload = _tracker.buildPayload(
      title: 'Buổi tập ${ex.name} cùng AI Pose',
    );
    final result = await widget.store.completeWorkoutSession(payload);

    _analyzer.reset();
    _tracker.reset();
    _autoCompletedCurrentSet = false;

    if (!mounted) return;
    await _showWorkoutSummaryDialog(result);
  }

  Future<void> _showWorkoutSummaryDialog(WorkoutSubmissionResult result) async {
    final ex = widget.store.selectedExercise;
    final unitText =
        ex.isHoldExercise ? '${result.repCount} giây chuẩn' : '${result.repCount} rep';
    final wf = WireframeStyle(widget.store.isWireframeMode);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: wf.enabled ? Colors.white : FitGoColors.navySurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: wf.enabled
              ? const BorderSide(color: WireframeColors.dashedBorder, width: 1.5)
              : BorderSide.none,
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: wf.enabled
                    ? WireframeColors.surface
                    : FitGoColors.emeraldFit.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: wf.enabled
                    ? Border.all(color: WireframeColors.dashedBorder)
                    : null,
              ),
              child: Icon(
                Icons.emoji_events_rounded,
                color: wf.accent(FitGoColors.emeraldFit),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tổng kết buổi tập AI Pose',
                style: TextStyle(
                  fontFamily: wf.headingFont,
                  fontFamilyFallback: wf.fallback,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  color: wf.ink(Colors.white),
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WireframeDashedBox(
                enabled: wf.enabled,
                borderRadius: 14,
                strokeWidth: 1.5,
                padding: const EdgeInsets.all(12),
                highFiDecoration: BoxDecoration(
                  color: FitGoColors.navyFit,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: FitGoColors.emeraldFit),
                ),
                child: Column(
                  children: [
                    Text(
                      '+${result.pointsAwarded} FitPoints',
                      style: TextStyle(
                        fontFamily: wf.headingFont,
                        fontFamilyFallback: wf.fallback,
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                        color: wf.ink(FitGoColors.emeraldFit),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Số dư ví hiện tại: ${formatPoints(result.walletBalance)} FitPoints',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: wf.ink(Colors.white),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (result.capped) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Đã chạm trần ${result.dailyCap} FitPoints/ngày để đảm bảo tập luyện lành mạnh.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: wf.muted(const Color(0xFFFDBA74)),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                label: 'Bài tập',
                value: '${ex.name} ($unitText)',
                wf: wf,
              ),
              _SummaryRow(
                label: 'Độ chuẩn xác',
                value: '${result.accuracyScore.toStringAsFixed(1)}%',
                wf: wf,
              ),
              _SummaryRow(
                label: 'Hạn mức hôm nay',
                value: '${result.dailyEarned} / ${result.dailyCap} FitPoints',
                wf: wf,
              ),
              _SummaryRow(
                label: 'Chuỗi kỷ luật',
                value: '${result.streakDays} ngày liên tiếp',
                wf: wf,
              ),
              const SizedBox(height: 8),
              Text(
                'Lỗi tư thế ghi nhận:',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: wf.muted(const Color(0xFF94A3B8)),
                ),
              ),
              const SizedBox(height: 4),
              if (result.postureErrors.isEmpty)
                Text(
                  'Không phát hiện lỗi tư thế đáng kể.',
                  style: TextStyle(
                    fontSize: 12,
                    color: wf.ink(const Color(0xFF6EE7B7)),
                  ),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: result.postureErrors
                      .map(
                        (e) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: wf.enabled
                                ? WireframeColors.surface
                                : FitGoColors.orangeFit.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: wf.enabled
                                  ? WireframeColors.dashedBorder
                                  : FitGoColors.orangeFit,
                            ),
                          ),
                          child: Text(
                            e,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: wf.ink(const Color(0xFFFDBA74)),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: wf.enabled
                      ? WireframeColors.surface
                      : (result.syncedToBackend
                          ? FitGoColors.emeraldFit.withValues(alpha: 0.14)
                          : FitGoColors.orangeFit.withValues(alpha: 0.14)),
                  borderRadius: BorderRadius.circular(10),
                  border: wf.enabled
                      ? Border.all(color: WireframeColors.cardBorder)
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.statusMessage,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(
                          result.syncedToBackend
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFFFDBA74),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '0 KB video tải lên • Telemetry JSON (${result.payloadByteSize} bytes)',
                      style: TextStyle(
                        fontSize: 11,
                        color: wf.muted(const Color(0xFFE2E8F0)),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: wf.primaryButtonStyle(highFiBg: FitGoColors.emeraldFit),
            child: const Text('Tuyệt vời'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final feedback = store.aiFeedback;
    final exercise = store.selectedExercise;
    final wf = WireframeStyle(store.isWireframeMode);
    final statusColor = wf.enabled
        ? WireframeColors.ink
        : (feedback.isFormCorrect
            ? FitGoColors.emeraldFit
            : FitGoColors.orangeFit);

    final canComplete = !store.isSubmittingWorkout &&
        (exercise.isHoldExercise ? store.repCount >= 5 : store.repCount >= 1);

    final dailyRatio = store.dailyCap > 0
        ? (store.dailyEarnedPoints / store.dailyCap).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      color: wf.enabled ? FitGoColors.slateBg : FitGoColors.navyFit,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Header: Mode Badge + Audio Mute + Demo Sync + Exercise Picker
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _ModeBadge(
                          mode: store.aiMode,
                          isRunning: _isStreamRunning,
                          fps: _fps,
                          avgInferenceMs: _avgInferenceMs,
                          isWireframe: wf.enabled,
                        ),
                        if (store.apiHealth.online)
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: store.isDemoAuthConnected
                                ? null
                                : () => store.ensureDemoMemberConnected(),
                            child: WireframeDashedBox(
                              enabled: wf.enabled,
                              borderRadius: 12,
                              backgroundColor: Colors.white,
                              strokeWidth: 1.2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              highFiDecoration: BoxDecoration(
                                color: store.isDemoAuthConnected
                                    ? FitGoColors.emeraldFit
                                        .withValues(alpha: 0.16)
                                    : FitGoColors.navySurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: store.isDemoAuthConnected
                                      ? FitGoColors.emeraldFit
                                      : const Color(0xFF475569),
                                ),
                              ),
                              child: Text(
                                store.isDemoAuthConnected
                                    ? 'Ví thật: Đã kết nối'
                                    : 'Kết nối tài khoản Demo',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: wf.ink(
                                    store.isDemoAuthConnected
                                        ? const Color(0xFF6EE7B7)
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      exercise.name,
                      style: TextStyle(
                        fontFamily: wf.headingFont,
                        fontFamilyFallback: wf.fallback,
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                        color: wf.ink(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: store.toggleSound,
                tooltip: store.soundEnabled
                    ? 'Tắt âm thanh đếm rep'
                    : 'Bật âm thanh đếm rep',
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  backgroundColor:
                      wf.enabled ? Colors.white : FitGoColors.navySurface,
                  side: BorderSide(
                    color: wf.enabled
                        ? WireframeColors.dashedBorder
                        : const Color(0xFF334155),
                  ),
                ),
                icon: Icon(
                  store.soundEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  size: 19,
                  color: wf.enabled
                      ? WireframeColors.ink
                      : (store.soundEnabled
                          ? FitGoColors.emeraldFit
                          : const Color(0xFF94A3B8)),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: wf.enabled ? Colors.white : FitGoColors.navySurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: wf.enabled
                        ? WireframeColors.dashedBorder
                        : const Color(0xFF334155),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<ExerciseItem>(
                    value: exercise,
                    dropdownColor:
                        wf.enabled ? Colors.white : FitGoColors.navySurface,
                    iconEnabledColor:
                        wf.enabled ? WireframeColors.ink : Colors.white,
                    style: TextStyle(
                      fontFamily: wf.bodyFont,
                      fontFamilyFallback: wf.fallback,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: wf.ink(Colors.white),
                    ),
                    items: store.exercises
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(item.exerciseCode),
                          ),
                        )
                        .toList(),
                    onChanged: (item) {
                      if (item != null) _handleExerciseChanged(item);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 3 Transparent Modes Selector
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: wf.enabled ? Colors.white : FitGoColors.navySurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: wf.enabled
                    ? WireframeColors.cardBorder
                    : const Color(0xFF334155),
              ),
            ),
            child: Row(
              children: [
                _ModeSegmentButton(
                  label: 'Camera AI',
                  icon: Icons.videocam_outlined,
                  selected: store.aiMode == AiPoseMode.camera,
                  activeColor: FitGoColors.emeraldFit,
                  isWireframe: wf.enabled,
                  onTap: () => _handleModeChanged(AiPoseMode.camera),
                ),
                _ModeSegmentButton(
                  label: 'Video Mẫu',
                  icon: Icons.video_file_outlined,
                  selected: store.aiMode == AiPoseMode.video,
                  activeColor: FitGoColors.emeraldFit,
                  isWireframe: wf.enabled,
                  onTap: () => _handleModeChanged(AiPoseMode.video),
                ),
                _ModeSegmentButton(
                  label: 'Mô phỏng',
                  icon: Icons.touch_app_outlined,
                  selected: store.aiMode == AiPoseMode.simulation,
                  activeColor: FitGoColors.orangeFit,
                  isWireframe: wf.enabled,
                  onTap: () => _handleModeChanged(AiPoseMode.simulation),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Camera Setup Guide + Safety + On-Device Legal Notice
          Container(
            padding: const EdgeInsets.all(11),
            decoration: wf.enabled
                ? wf.cardDecoration(radius: 14)
                : BoxDecoration(
                    color: FitGoColors.navySurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.camera_alt_outlined,
                      size: 17,
                      color: wf.accent(FitGoColors.emeraldFit),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Góc máy: ${exercise.guideSummary} ${exercise.safetyNote}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: wf.ink(const Color(0xFFE2E8F0)),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'AI hỗ trợ kỹ thuật, không thay thế PT/bác sĩ • Video xử lý 100% cục bộ, không tải lên máy chủ.',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: wf.muted(const Color(0xFF94A3B8)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Friendly Actionable Brand Voice Coaching Banner ABOVE Numeric Angles
          WireframeDashedBox(
            enabled: wf.enabled,
            borderRadius: 16,
            strokeWidth: 1.5,
            padding: const EdgeInsets.all(12),
            highFiDecoration: BoxDecoration(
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
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: wf.ink(Colors.white),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_bridgeErrorText != null) ...[
            const SizedBox(height: 8),
            WireframeDashedBox(
              enabled: wf.enabled,
              borderRadius: 12,
              strokeWidth: 1.4,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              highFiDecoration: BoxDecoration(
                color: FitGoColors.orangeFit.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: FitGoColors.orangeFit),
              ),
              child: Text(
                _bridgeErrorText!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: wf.ink(const Color(0xFFFDBA74)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Live MediaPipe Camera/Video Canvas Stage + Angle Telemetry Overlay
          WireframeDashedBox(
            enabled: wf.enabled,
            borderRadius: 24,
            strokeWidth: 1.8,
            clipBehavior: Clip.antiAlias,
            highFiDecoration: BoxDecoration(
              color: const Color(0xFF020617),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF334155), width: 1.5),
            ),
            child: SizedBox(
              height: 224,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _bridge.buildCameraSurface(
                      key: const ValueKey('fitgo-pose-surface'),
                    ),
                  ),
                  if (store.aiMode == AiPoseMode.simulation ||
                      (!_isStreamRunning && !_isStreamLoading))
                    Positioned.fill(
                      child: Container(
                        color: wf.enabled
                            ? WireframeColors.surface
                            : const Color(0xFF020617),
                        alignment: Alignment.center,
                        child: CustomPaint(
                          size: const Size(150, 175),
                          painter: _PoseSkeletonPainter(
                            isCorrect: feedback.isFormCorrect,
                            wireframe: wf.enabled,
                          ),
                        ),
                      ),
                    ),

                  if (store.aiMode != AiPoseMode.simulation &&
                      !_isStreamRunning &&
                      !_isStreamLoading)
                    Positioned(
                      bottom: 12,
                      left: 12,
                      right: 12,
                      child: Center(
                        child: WireframeDashedBox(
                          enabled: wf.enabled,
                          borderRadius: 12,
                          backgroundColor: Colors.white,
                          strokeWidth: 1.5,
                          child: ElevatedButton.icon(
                            onPressed: store.aiMode == AiPoseMode.camera
                                ? _startCameraAi
                                : _pickVideoAi,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: wf.enabled
                                  ? Colors.transparent
                                  : FitGoColors.emeraldFit,
                              foregroundColor: wf.enabled
                                  ? WireframeColors.ink
                                  : Colors.white,
                              elevation: 0,
                              shadowColor: Colors.transparent,
                              side: BorderSide.none,
                              minimumSize: const Size(180, 44),
                            ),
                            icon: Icon(
                              store.aiMode == AiPoseMode.camera
                                  ? Icons.videocam
                                  : Icons.upload_file,
                              size: 18,
                            ),
                            label: Text(
                              store.aiMode == AiPoseMode.camera
                                  ? 'Bật Camera AI'
                                  : 'Chọn Video (.mp4/.webm)',
                            ),
                          ),
                        ),
                      ),
                    ),

                  if (_isStreamLoading)
                    Positioned.fill(
                      child: Container(
                        color: wf.enabled
                            ? const Color(0xEEE2E8F0)
                            : const Color(0xAA020617),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              color: wf.accent(FitGoColors.emeraldFit),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _bridgeStatusText.isEmpty
                                  ? 'Đang tải MediaPipe Pose...'
                                  : _bridgeStatusText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: wf.ink(Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Top-left Numeric Angles
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: wf.enabled
                            ? Colors.white
                            : FitGoColors.navyFit.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: wf.enabled
                              ? WireframeColors.dashedBorder
                              : const Color(0xFF334155),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feedback.kneeAngleLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            feedback.backAngleLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Top-right Accuracy Badge
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: wf.enabled
                            ? Colors.white
                            : statusColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: statusColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'ĐỘ CHUẨN',
                            style: TextStyle(
                              fontSize: 9,
                              color: wf.muted(Colors.white70),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${feedback.accuracyPercent}%',
                            style: TextStyle(
                              fontFamily: wf.headingFont,
                              fontFamilyFallback: wf.fallback,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: statusColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom-left Inference Badge when Live
                  if (_isStreamRunning)
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: wf.enabled
                              ? Colors.white
                              : FitGoColors.navyFit.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: wf.enabled
                                ? WireframeColors.dashedBorder
                                : FitGoColors.emeraldFit,
                          ),
                        ),
                        child: Text(
                          '$_delegate • $_fps FPS • $_avgInferenceMs ms',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: wf.ink(const Color(0xFF6EE7B7)),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Rep / Hold Counter & Session FitPoints
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: wf.enabled
                      ? wf.cardDecoration(radius: 16)
                      : BoxDecoration(
                          color: FitGoColors.navySurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF334155)),
                        ),
                  child: Column(
                    children: [
                      Text(
                        exercise.isHoldExercise
                            ? 'GIÂY GIỮ CHUẨN'
                            : 'SỐ REP HOÀN THÀNH',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: wf.muted(const Color(0xFF94A3B8)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        exercise.isHoldExercise
                            ? '${store.repCount}s / ${exercise.targetReps}s'
                            : '${store.repCount} / ${exercise.targetReps}',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontFamilyFallback: wf.fallback,
                          fontWeight: FontWeight.w800,
                          fontSize: 19,
                          color: wf.ink(FitGoColors.emeraldFit),
                          fontFeatures: const [FontFeature.tabularFigures()],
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
                  decoration: wf.enabled
                      ? wf.cardDecoration(radius: 16)
                      : BoxDecoration(
                          color: FitGoColors.navySurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFF334155)),
                        ),
                  child: Column(
                    children: [
                      Text(
                        'ĐIỂM DỰ KIẾN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: wf.muted(const Color(0xFF94A3B8)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '+${store.sessionPoints} FitPoints',
                        style: TextStyle(
                          fontFamily: wf.headingFont,
                          fontFamilyFallback: wf.fallback,
                          fontWeight: FontWeight.w800,
                          fontSize: 17.5,
                          color: wf.ink(FitGoColors.orangeFit),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Daily Cap 500 FitPoints Progress Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: wf.enabled
                ? wf.cardDecoration(radius: 12)
                : BoxDecoration(
                    color: FitGoColors.navySurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Hạn mức hôm nay (Daily Cap)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: wf.muted(const Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${store.dailyEarnedPoints} / ${store.dailyCap} FitPoints',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: wf.ink(FitGoColors.emeraldFit),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: dailyRatio,
                    minHeight: 5,
                    backgroundColor: wf.enabled
                        ? const Color(0xFFCBD5E1)
                        : FitGoColors.navyFit,
                    color: wf.enabled
                        ? WireframeColors.shellBorder
                        : (dailyRatio >= 1.0
                            ? FitGoColors.orangeFit
                            : FitGoColors.emeraldFit),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Mode-specific controls
          if (store.aiMode == AiPoseMode.simulation) ...[
            Row(
              children: [
                Expanded(
                  child: WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 12,
                    strokeWidth: 1.5,
                    child: ElevatedButton.icon(
                      onPressed: _handleSimulatedGoodRep,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: wf.enabled
                            ? Colors.transparent
                            : FitGoColors.emeraldFit,
                        foregroundColor:
                            wf.enabled ? WireframeColors.ink : Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        side: BorderSide.none,
                        minimumSize: const Size(double.infinity, 44),
                      ),
                      icon: const Icon(Icons.check_circle_outline, size: 17),
                      label: Text(
                        exercise.isHoldExercise
                            ? '+5 giây chuẩn'
                            : 'Rep chuẩn (+${exercise.pointsPerRep}đ)',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 12,
                    strokeWidth: 1.5,
                    child: ElevatedButton.icon(
                      onPressed: _handleSimulatedBadPosture,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: wf.enabled
                            ? Colors.transparent
                            : FitGoColors.orangeFit,
                        foregroundColor:
                            wf.enabled ? WireframeColors.ink : Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        side: BorderSide.none,
                        minimumSize: const Size(double.infinity, 44),
                      ),
                      icon: const Icon(Icons.report_problem_outlined, size: 17),
                      label: const Text(
                        'Sai tư thế',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: WireframeDashedBox(
                    enabled: wf.enabled,
                    borderRadius: 12,
                    strokeWidth: 1.5,
                    child: ElevatedButton.icon(
                      onPressed: _isStreamRunning
                          ? _stopLiveStream
                          : (store.aiMode == AiPoseMode.camera
                              ? _startCameraAi
                              : _pickVideoAi),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: wf.enabled
                            ? Colors.transparent
                            : (_isStreamRunning
                                ? const Color(0xFF475569)
                                : FitGoColors.emeraldFit),
                        foregroundColor:
                            wf.enabled ? WireframeColors.ink : Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        side: BorderSide.none,
                        minimumSize: const Size(double.infinity, 44),
                      ),
                      icon: Icon(
                        _isStreamRunning
                            ? Icons.stop_circle_outlined
                            : (store.aiMode == AiPoseMode.camera
                                ? Icons.videocam
                                : Icons.video_file_outlined),
                        size: 18,
                      ),
                      label: Text(
                        _isStreamRunning
                            ? (store.aiMode == AiPoseMode.camera
                                ? 'Dừng Camera'
                                : 'Dừng Video')
                            : (store.aiMode == AiPoseMode.camera
                                ? 'Bật Camera AI'
                                : 'Chọn Video Mẫu'),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _handleRetrySet,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: wf.enabled ? Colors.white : null,
                    foregroundColor: wf.ink(Colors.white),
                    side: BorderSide(
                      color: wf.enabled
                          ? WireframeColors.dashedBorder
                          : const Color(0xFF475569),
                    ),
                    minimumSize: const Size(100, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.replay, size: 16),
                  label: const Text('Thử lại', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Finish & Save Session + Retry (for simulation mode)
          Row(
            children: [
              if (store.aiMode == AiPoseMode.simulation) ...[
                OutlinedButton.icon(
                  onPressed: _handleRetrySet,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: wf.enabled ? Colors.white : null,
                    foregroundColor: wf.ink(Colors.white),
                    side: BorderSide(
                      color: wf.enabled
                          ? WireframeColors.dashedBorder
                          : const Color(0xFF475569),
                    ),
                    minimumSize: const Size(96, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.replay, size: 16),
                  label: const Text('Thử lại', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: WireframeDashedBox(
                  enabled: wf.enabled,
                  borderRadius: 12,
                  strokeWidth: 1.5,
                  child: ElevatedButton.icon(
                    onPressed: canComplete ? _submitCurrentWorkout : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: wf.enabled
                          ? Colors.transparent
                          : FitGoColors.orangeFit,
                      foregroundColor:
                          wf.enabled ? WireframeColors.ink : Colors.white,
                      disabledBackgroundColor: wf.enabled
                          ? const Color(0xFFE2E8F0)
                          : const Color(0xFF334155),
                      disabledForegroundColor: wf.enabled
                          ? WireframeColors.dashedBorder
                          : const Color(0xFF94A3B8),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      side: BorderSide.none,
                      minimumSize: const Size(double.infinity, 46),
                    ),
                    icon: store.isSubmittingWorkout
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: wf.ink(Colors.white),
                            ),
                          )
                        : const Icon(Icons.save_alt_rounded, size: 18),
                    label: Text(
                      store.isSubmittingWorkout
                          ? 'Đang lưu telemetry...'
                          : (exercise.isHoldExercise && store.repCount < 5
                              ? 'Giữ tối thiểu 5 giây để lưu'
                              : 'Hoàn thành & Lưu buổi tập'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeBadge extends StatelessWidget {
  const _ModeBadge({
    required this.mode,
    required this.isRunning,
    required this.fps,
    required this.avgInferenceMs,
    required this.isWireframe,
  });

  final AiPoseMode mode;
  final bool isRunning;
  final int fps;
  final int avgInferenceMs;
  final bool isWireframe;

  @override
  Widget build(BuildContext context) {
    final isSim = mode == AiPoseMode.simulation;
    final color = isSim ? FitGoColors.orangeFit : FitGoColors.emeraldFit;

    String text;
    if (isSim) {
      text = 'Chế độ Mô phỏng Dự phòng';
    } else if (isRunning) {
      text = 'MediaPipe Edge AI • $fps FPS • $avgInferenceMs ms';
    } else if (mode == AiPoseMode.camera) {
      text = 'Camera AI Thực (33 điểm khớp)';
    } else {
      text = 'Video Mẫu AI Thực (33 điểm khớp)';
    }

    return WireframeDashedBox(
      enabled: isWireframe,
      borderRadius: 12,
      strokeWidth: 1.2,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      highFiDecoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isWireframe
              ? WireframeColors.ink
              : (isSim ? const Color(0xFFFDBA74) : const Color(0xFF6EE7B7)),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _ModeSegmentButton extends StatelessWidget {
  const _ModeSegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.isWireframe,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final bool isWireframe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = isWireframe
        ? (selected ? WireframeColors.surface : Colors.transparent)
        : (selected ? activeColor.withValues(alpha: 0.2) : Colors.transparent);
    final border = selected
        ? Border.all(
            color: isWireframe ? WireframeColors.ink : activeColor,
            width: isWireframe ? 1.4 : 1,
          )
        : null;
    final iconColor = isWireframe
        ? (selected ? WireframeColors.ink : WireframeColors.inkMuted)
        : (selected ? activeColor : const Color(0xFF94A3B8));
    final textColor = isWireframe
        ? (selected ? WireframeColors.ink : WireframeColors.inkMuted)
        : (selected ? Colors.white : const Color(0xFF94A3B8));

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: border,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: iconColor,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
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
    required this.wf,
  });

  final String label;
  final String value;
  final WireframeStyle wf;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: wf.muted(const Color(0xFF94A3B8)),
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
                color: wf.ink(Colors.white),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PoseSkeletonPainter extends CustomPainter {
  const _PoseSkeletonPainter({
    required this.isCorrect,
    this.wireframe = false,
  });

  final bool isCorrect;
  final bool wireframe;

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()
      ..color = wireframe
          ? WireframeColors.cardBorder
          : FitGoColors.emeraldFit.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    for (double y = 10; y < size.height; y += 18) {
      for (double x = 10; x < size.width; x += 18) {
        canvas.drawCircle(Offset(x, y), 1.0, dotPaint);
      }
    }

    final lineColor = wireframe
        ? WireframeColors.inkMuted
        : (isCorrect ? FitGoColors.emeraldFit : FitGoColors.orangeFit);
    final bonePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final jointPaint = Paint()
      ..color = wireframe
          ? WireframeColors.ink
          : (isCorrect ? FitGoColors.orangeFit : Colors.redAccent)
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

    canvas.drawLine(neck, shoulderMid, bonePaint);
    canvas.drawLine(leftShoulder, rightShoulder, bonePaint);
    canvas.drawLine(shoulderMid, hipMid, bonePaint);
    canvas.drawLine(leftHip, rightHip, bonePaint);

    canvas.drawLine(leftShoulder, Offset(size.width * 0.16, 80), bonePaint);
    canvas.drawLine(
      Offset(size.width * 0.16, 80),
      Offset(size.width * 0.28, 98),
      bonePaint,
    );
    canvas.drawLine(rightShoulder, Offset(size.width * 0.84, 80), bonePaint);
    canvas.drawLine(
      Offset(size.width * 0.84, 80),
      Offset(size.width * 0.72, 98),
      bonePaint,
    );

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
      oldDelegate.isCorrect != isCorrect || oldDelegate.wireframe != wireframe;
}
