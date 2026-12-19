import 'dart:convert';
import 'dart:math' as math;

import 'exercise_analyzers.dart';
import 'pose_landmark.dart';

class WorkoutSessionPayload {
  const WorkoutSessionPayload({
    this.sessionId,
    required this.title,
    required this.durationSec,
    required this.isSamplePlan,
    required this.exerciseCode,
    required this.repCount,
    required this.accuracyScore,
    required this.postureErrors,
    required this.avgInferenceMs,
    required this.clientPlatform,
  });

  final String? sessionId;
  final String title;
  final int durationSec;
  final bool isSamplePlan;
  final String exerciseCode;
  final int repCount;
  final double accuracyScore;
  final List<String> postureErrors;
  final int avgInferenceMs;
  final String clientPlatform;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (sessionId != null && sessionId!.isNotEmpty) 'sessionId': sessionId,
      'title': title,
      'durationSec': durationSec,
      'isSamplePlan': isSamplePlan,
      'aiLogs': <Map<String, dynamic>>[
        <String, dynamic>{
          'exerciseCode': exerciseCode,
          'repCount': repCount,
          'accuracyScore': accuracyScore,
          'postureErrors': postureErrors,
          'avgInferenceMs': avgInferenceMs,
          'clientPlatform': clientPlatform,
        },
      ],
    };
  }

  int get payloadByteSize => utf8.encode(jsonEncode(toJson())).length;
}

class WorkoutSessionTracker {
  WorkoutSessionTracker({
    required this.exerciseCode,
    required this.clientPlatform,
    required this.isSamplePlan,
    this.sessionId,
    int? startedAtMs,
  }) : _startedAtMs = startedAtMs ?? DateTime.now().millisecondsSinceEpoch;

  final PoseExerciseCode exerciseCode;
  final String clientPlatform;
  final bool isSamplePlan;
  String? sessionId;

  int _startedAtMs;
  int _repCount = 0;
  final List<double> _accuracySamples = <double>[];
  final List<int> _inferenceSamples = <int>[];
  final Map<String, int> _errorCounts = <String, int>{};

  int get repCount => _repCount;

  double get currentAccuracy {
    if (_accuracySamples.isEmpty) return 95.0;
    final sum = _accuracySamples.fold<double>(0.0, (a, b) => a + b);
    return double.parse(
      (sum / _accuracySamples.length).clamp(0.0, 100.0).toStringAsFixed(1),
    );
  }

  int get currentAvgInferenceMs {
    if (_inferenceSamples.isEmpty) return 24;
    final sum = _inferenceSamples.fold<int>(0, (a, b) => a + b);
    return (sum / _inferenceSamples.length).round().clamp(1, 5000);
  }

  List<String> get formattedPostureErrors {
    final result = <String>[];
    final uriPattern = RegExp(r'data:(image|video)/', caseSensitive: false);
    for (final entry in _errorCounts.entries) {
      if (result.length >= 50) break;
      final cleanKey = entry.key.replaceAll(uriPattern, '').trim();
      if (cleanKey.isEmpty) continue;
      final formatted = '${cleanKey}_x${entry.value}';
      result.add(
        formatted.length > 120 ? formatted.substring(0, 120) : formatted,
      );
    }
    return result;
  }

  void reset({int? startedAtMs, String? newSessionId}) {
    _startedAtMs = startedAtMs ?? DateTime.now().millisecondsSinceEpoch;
    if (newSessionId != null) {
      sessionId = newSessionId;
    }
    _repCount = 0;
    _accuracySamples.clear();
    _inferenceSamples.clear();
    _errorCounts.clear();
  }

  void recordAnalysis(
    PoseAnalysisResult result, {
    required int inferenceMs,
    required int timestampMs,
  }) {
    _repCount = math.max(_repCount, result.repCount);
    if (!result.activeErrors.contains('LOW_VISIBILITY')) {
      _accuracySamples.add(result.instantAccuracy.clamp(0.0, 100.0));
    }
    if (inferenceMs > 0) {
      _inferenceSamples.add(inferenceMs.clamp(1, 5000));
    }
    for (final err in result.activeErrors) {
      if (err == 'LOW_VISIBILITY' || err == 'NOT_HORIZONTAL') continue;
      _errorCounts[err] = (_errorCounts[err] ?? 0) + 1;
    }
  }

  void recordSimulatedGoodRep({int repIncrement = 1, required int timestampMs}) {
    _repCount = (_repCount + repIncrement).clamp(0, 500);
    _accuracySamples.add(96.0);
    _inferenceSamples.add(24);
  }

  void recordSimulatedPostureError(
    String errorCode, {
    required int timestampMs,
  }) {
    _accuracySamples.add(68.0);
    _inferenceSamples.add(24);
    _errorCounts[errorCode] = (_errorCounts[errorCode] ?? 0) + 1;
  }

  WorkoutSessionPayload buildPayload({
    required String title,
    int? nowMs,
  }) {
    final currentMs = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final elapsedSec = math.max(1, ((currentMs - _startedAtMs) / 1000).round());

    int durationSec;
    if (exerciseCode.isHoldExercise) {
      durationSec = math.max(elapsedSec, math.max(10, _repCount));
    } else if (clientPlatform == 'simulation') {
      durationSec = math.max(elapsedSec, math.max(10, _repCount * 3));
    } else {
      final minPlausibleSec = (_repCount / 2).ceil() + 2;
      durationSec = math.max(elapsedSec, math.max(10, minPlausibleSec));
    }

    final safeTitle = title.trim().isEmpty
        ? 'Buổi tập ${exerciseCode.apiCode} cùng AI Pose'
        : (title.trim().length > 150
            ? title.trim().substring(0, 150)
            : title.trim());

    return WorkoutSessionPayload(
      sessionId: sessionId,
      title: safeTitle,
      durationSec: durationSec.clamp(1, 14400),
      isSamplePlan: isSamplePlan,
      exerciseCode: exerciseCode.apiCode,
      repCount: _repCount.clamp(0, 500),
      accuracyScore: currentAccuracy,
      postureErrors: formattedPostureErrors,
      avgInferenceMs: currentAvgInferenceMs,
      clientPlatform: clientPlatform,
    );
  }
}
