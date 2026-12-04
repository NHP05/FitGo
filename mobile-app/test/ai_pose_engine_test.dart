import 'dart:convert';
import 'dart:math' as math;

import 'package:fitgo_mobile/ai/angle_math.dart';
import 'package:fitgo_mobile/ai/exercise_analyzers.dart';
import 'package:fitgo_mobile/ai/pose_landmark.dart';
import 'package:fitgo_mobile/ai/workout_session_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

List<PoseLandmark> _blankLandmarks({double visibility = 0.95}) {
  return List<PoseLandmark>.generate(
    33,
    (_) => PoseLandmark(x: 0.5, y: 0.5, z: 0.0, visibility: visibility),
  );
}

/// Builds a pose frame where the left side (and optionally right side)
/// matches exact joint angles for testing biomechanics deterministically.
PoseFrame _buildSquatFrame({
  required double kneeAngleDeg,
  required double torsoTiltDeg,
  required int timestampMs,
  int inferenceMs = 22,
  double leftVisibility = 0.95,
  double rightVisibility = 0.90,
}) {
  final lm = _blankLandmarks(visibility: rightVisibility);
  const hip = PoseLandmark(x: 0.5, y: 0.5, visibility: 0.95);
  const knee = PoseLandmark(x: 0.5, y: 0.7, visibility: 0.95);

  // Place ankle relative to knee so angle(hip, knee, ankle) == kneeAngleDeg.
  // Vector knee->hip is (0, -0.2), angle = -pi/2.
  // Rotating by kneeAngleDeg gives ankle direction.
  final radKnee = kneeAngleDeg * math.pi / 180.0;
  final ankleX = knee.x + 0.2 * math.sin(radKnee);
  final ankleY = knee.y - 0.2 * math.cos(radKnee);
  final ankle = PoseLandmark(x: ankleX, y: ankleY, visibility: leftVisibility);

  // Place shoulder relative to hip with torsoTiltDeg from upward vertical (0, -1).
  final radTilt = torsoTiltDeg * math.pi / 180.0;
  final shoulderX = hip.x + 0.25 * math.sin(radTilt);
  final shoulderY = hip.y - 0.25 * math.cos(radTilt);
  final shoulder =
      PoseLandmark(x: shoulderX, y: shoulderY, visibility: leftVisibility);

  lm[PoseLandmarkIndex.leftShoulder] = shoulder;
  lm[PoseLandmarkIndex.leftHip] =
      PoseLandmark(x: hip.x, y: hip.y, visibility: leftVisibility);
  lm[PoseLandmarkIndex.leftKnee] =
      PoseLandmark(x: knee.x, y: knee.y, visibility: leftVisibility);
  lm[PoseLandmarkIndex.leftAnkle] = ankle;

  lm[PoseLandmarkIndex.rightShoulder] =
      PoseLandmark(x: shoulderX, y: shoulderY, visibility: rightVisibility);
  lm[PoseLandmarkIndex.rightHip] =
      PoseLandmark(x: hip.x, y: hip.y, visibility: rightVisibility);
  lm[PoseLandmarkIndex.rightKnee] =
      PoseLandmark(x: knee.x, y: knee.y, visibility: rightVisibility);
  lm[PoseLandmarkIndex.rightAnkle] =
      PoseLandmark(x: ankleX, y: ankleY, visibility: rightVisibility);

  return PoseFrame(
    landmarks: lm,
    timestampMs: timestampMs,
    inferenceMs: inferenceMs,
  );
}

PoseFrame _buildPushupFrame({
  required double elbowAngleDeg,
  required double bodyAngleDeg,
  required int timestampMs,
}) {
  final lm = _blankLandmarks(visibility: 0.95);
  const shoulder = PoseLandmark(x: 0.30, y: 0.50, visibility: 0.95);
  const elbow = PoseLandmark(x: 0.30, y: 0.65, visibility: 0.95);

  final radElbow = elbowAngleDeg * math.pi / 180.0;
  final wrist = PoseLandmark(
    x: elbow.x + 0.15 * math.sin(radElbow),
    y: elbow.y - 0.15 * math.cos(radElbow),
    visibility: 0.95,
  );

  // Horizontal plank-like body: shoulder at (0.30, 0.50), hip at (0.55, 0.50).
  const hip = PoseLandmark(x: 0.55, y: 0.50, visibility: 0.95);
  // Vector hip->shoulder is (-0.25, 0). Rotate by bodyAngleDeg for ankle.
  final radBody = bodyAngleDeg * math.pi / 180.0;
  final ankle = PoseLandmark(
    x: hip.x - 0.25 * math.cos(radBody),
    y: hip.y + 0.25 * math.sin(radBody),
    visibility: 0.95,
  );

  for (final idx in [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.rightShoulder]) {
    lm[idx] = shoulder;
  }
  for (final idx in [PoseLandmarkIndex.leftElbow, PoseLandmarkIndex.rightElbow]) {
    lm[idx] = elbow;
  }
  for (final idx in [PoseLandmarkIndex.leftWrist, PoseLandmarkIndex.rightWrist]) {
    lm[idx] = wrist;
  }
  for (final idx in [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.rightHip]) {
    lm[idx] = hip;
  }
  for (final idx in [PoseLandmarkIndex.leftAnkle, PoseLandmarkIndex.rightAnkle]) {
    lm[idx] = ankle;
  }

  return PoseFrame(landmarks: lm, timestampMs: timestampMs, inferenceMs: 20);
}

PoseFrame _buildPlankFrame({
  required double bodyAngleDeg,
  required int timestampMs,
  bool horizontal = true,
}) {
  final lm = _blankLandmarks(visibility: 0.95);
  final shoulder = horizontal
      ? const PoseLandmark(x: 0.25, y: 0.55, visibility: 0.95)
      : const PoseLandmark(x: 0.50, y: 0.20, visibility: 0.95);
  final hip = horizontal
      ? const PoseLandmark(x: 0.52, y: 0.55, visibility: 0.95)
      : const PoseLandmark(x: 0.50, y: 0.52, visibility: 0.95);

  PoseLandmark ankle;
  if (horizontal) {
    final radBody = bodyAngleDeg * math.pi / 180.0;
    ankle = PoseLandmark(
      x: hip.x - 0.28 * math.cos(radBody),
      y: hip.y + 0.28 * math.sin(radBody),
      visibility: 0.95,
    );
  } else {
    ankle = const PoseLandmark(x: 0.50, y: 0.85, visibility: 0.95);
  }

  lm[PoseLandmarkIndex.leftShoulder] = shoulder;
  lm[PoseLandmarkIndex.rightShoulder] = shoulder;
  lm[PoseLandmarkIndex.leftHip] = hip;
  lm[PoseLandmarkIndex.rightHip] = hip;
  lm[PoseLandmarkIndex.leftAnkle] = ankle;
  lm[PoseLandmarkIndex.rightAnkle] = ankle;

  return PoseFrame(landmarks: lm, timestampMs: timestampMs, inferenceMs: 18);
}

PoseFrame _buildLungeFrame({
  required double frontKneeDeg,
  required double backKneeDeg,
  required double torsoTiltDeg,
  required int timestampMs,
}) {
  final lm = _blankLandmarks(visibility: 0.95);

  const lHip = PoseLandmark(x: 0.45, y: 0.50, visibility: 0.95);
  const lKnee = PoseLandmark(x: 0.45, y: 0.70, visibility: 0.95);
  final radFront = frontKneeDeg * math.pi / 180.0;
  final lAnkle = PoseLandmark(
    x: lKnee.x + 0.2 * math.sin(radFront),
    y: lKnee.y - 0.2 * math.cos(radFront),
    visibility: 0.95,
  );

  const rHip = PoseLandmark(x: 0.55, y: 0.50, visibility: 0.95);
  const rKnee = PoseLandmark(x: 0.55, y: 0.70, visibility: 0.95);
  final radBack = backKneeDeg * math.pi / 180.0;
  final rAnkle = PoseLandmark(
    x: rKnee.x + 0.2 * math.sin(radBack),
    y: rKnee.y - 0.2 * math.cos(radBack),
    visibility: 0.95,
  );

  final radTilt = torsoTiltDeg * math.pi / 180.0;
  final shoulderShiftX = 0.25 * math.sin(radTilt);
  final shoulderShiftY = -0.25 * math.cos(radTilt);

  lm[PoseLandmarkIndex.leftShoulder] = PoseLandmark(
    x: lHip.x + shoulderShiftX,
    y: lHip.y + shoulderShiftY,
    visibility: 0.95,
  );
  lm[PoseLandmarkIndex.rightShoulder] = PoseLandmark(
    x: rHip.x + shoulderShiftX,
    y: rHip.y + shoulderShiftY,
    visibility: 0.95,
  );
  lm[PoseLandmarkIndex.leftHip] = lHip;
  lm[PoseLandmarkIndex.rightHip] = rHip;
  lm[PoseLandmarkIndex.leftKnee] = lKnee;
  lm[PoseLandmarkIndex.rightKnee] = rKnee;
  lm[PoseLandmarkIndex.leftAnkle] = lAnkle;
  lm[PoseLandmarkIndex.rightAnkle] = rAnkle;

  return PoseFrame(landmarks: lm, timestampMs: timestampMs, inferenceMs: 24);
}

void main() {
  group('angle_math', () {
    test('calculateAngleDegrees computes 90, 180, 0 and handles zero-length vectors', () {
      const a = PoseLandmark(x: 0, y: 0);
      const b = PoseLandmark(x: 0, y: 1);
      const c90 = PoseLandmark(x: 1, y: 1);
      const c180 = PoseLandmark(x: 0, y: 2);
      const c0 = PoseLandmark(x: 0, y: 0);

      expect(calculateAngleDegrees(a, b, c90), closeTo(90.0, 0.01));
      expect(calculateAngleDegrees(a, b, c180), closeTo(180.0, 0.01));
      expect(calculateAngleDegrees(a, b, c0), closeTo(0.0, 0.01));
      expect(calculateAngleDegrees(b, b, c90), equals(180.0));
    });

    test('selectBestSide chooses higher-visibility side and flags low visibility', () {
      final lm = _blankLandmarks(visibility: 0.2);
      lm[PoseLandmarkIndex.leftHip] = const PoseLandmark(x: 0.4, y: 0.5, visibility: 0.4);
      lm[PoseLandmarkIndex.leftKnee] = const PoseLandmark(x: 0.4, y: 0.7, visibility: 0.4);
      lm[PoseLandmarkIndex.leftAnkle] = const PoseLandmark(x: 0.4, y: 0.9, visibility: 0.4);

      lm[PoseLandmarkIndex.rightHip] = const PoseLandmark(x: 0.6, y: 0.5, visibility: 0.9);
      lm[PoseLandmarkIndex.rightKnee] = const PoseLandmark(x: 0.6, y: 0.7, visibility: 0.85);
      lm[PoseLandmarkIndex.rightAnkle] = const PoseLandmark(x: 0.6, y: 0.9, visibility: 0.88);

      final pickedRight = selectBestSide(
        lm,
        [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.leftKnee, PoseLandmarkIndex.leftAnkle],
        [PoseLandmarkIndex.rightHip, PoseLandmarkIndex.rightKnee, PoseLandmarkIndex.rightAnkle],
      );
      expect(pickedRight.isLeft, isFalse);
      expect(pickedRight.isVisible, isTrue);

      final invisible = selectBestSide(
        _blankLandmarks(visibility: 0.2),
        [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.leftKnee],
        [PoseLandmarkIndex.rightHip, PoseLandmarkIndex.rightKnee],
      );
      expect(invisible.isVisible, isFalse);
    });

    test('EmaAngleFilter smooths noisy spike and converges monotonically', () {
      final ema = EmaAngleFilter(alpha: 0.4);
      expect(ema.update(170), equals(170));
      final spikeFiltered = ema.update(90);
      // 0.4 * 90 + 0.6 * 170 = 138
      expect(spikeFiltered, closeTo(138.0, 0.01));
      final recovered = ema.update(170);
      expect(recovered, greaterThan(spikeFiltered));
      expect(recovered, lessThan(170));
    });
  });

  group('SquatAnalyzer', () {
    test('counts 1 valid rep with >= 600ms cycle and debounces rapid bounce', () {
      final analyzer = SquatAnalyzer();
      var t = 1000;

      // Stand steady
      for (var i = 0; i < 4; i++) {
        analyzer.analyze(_buildSquatFrame(kneeAngleDeg: 172, torsoTiltDeg: 8, timestampMs: t));
        t += 100;
      }
      // Descend to bottom <= 100 deg
      for (final angle in [140.0, 120.0, 95.0, 88.0, 88.0, 88.0]) {
        analyzer.analyze(_buildSquatFrame(kneeAngleDeg: angle, torsoTiltDeg: 18, timestampMs: t));
        t += 120;
      }
      // Return to standing > 155 deg
      late PoseAnalysisResult last;
      for (final angle in [125.0, 165.0, 174.0, 174.0]) {
        last = analyzer.analyze(_buildSquatFrame(kneeAngleDeg: angle, torsoTiltDeg: 8, timestampMs: t));
        t += 120;
      }
      expect(last.repCount, equals(1));

      // Rapid oscillation within < 600ms must be debounced (still 1 rep)
      for (final angle in [140.0, 85.0, 85.0, 174.0, 174.0]) {
        last = analyzer.analyze(_buildSquatFrame(kneeAngleDeg: angle, torsoTiltDeg: 8, timestampMs: t));
        t += 50;
      }
      expect(last.repCount, equals(1));
    });

    test('flags SHALLOW_SQUAT without incrementing rep and flags BACK_LEAN_FORWARD', () {
      final analyzer = SquatAnalyzer();
      var t = 1000;

      for (var i = 0; i < 3; i++) {
        analyzer.analyze(_buildSquatFrame(kneeAngleDeg: 172, torsoTiltDeg: 8, timestampMs: t));
        t += 100;
      }
      // Shallow descent (stops around 125 deg) with excessive forward lean (55 deg)
      late PoseAnalysisResult mid;
      for (var i = 0; i < 5; i++) {
        mid = analyzer.analyze(_buildSquatFrame(kneeAngleDeg: 122, torsoTiltDeg: 58, timestampMs: t));
        t += 150;
      }
      expect(mid.isFormCorrect, isFalse);
      expect(mid.activeErrors, contains('BACK_LEAN_FORWARD'));
      expect(mid.errorSegments, isNotEmpty);

      // Stand back up without hitting <= 100 deg -> SHALLOW_SQUAT, rep stays 0
      final seenErrors = <String>{};
      late PoseAnalysisResult end;
      for (var i = 0; i < 5; i++) {
        end = analyzer.analyze(_buildSquatFrame(kneeAngleDeg: 172, torsoTiltDeg: 8, timestampMs: t));
        seenErrors.addAll(end.activeErrors);
        t += 150;
      }
      expect(end.repCount, equals(0));
      expect(seenErrors, contains('SHALLOW_SQUAT'));
    });

    test('flags LOW_VISIBILITY when landmarks are occluded', () {
      final analyzer = SquatAnalyzer();
      final res = analyzer.analyze(_buildSquatFrame(
        kneeAngleDeg: 170,
        torsoTiltDeg: 10,
        timestampMs: 1000,
        leftVisibility: 0.1,
        rightVisibility: 0.2,
      ));
      expect(res.isFormCorrect, isFalse);
      expect(res.activeErrors, contains('LOW_VISIBILITY'));
    });
  });

  group('PushupAnalyzer', () {
    test('counts valid push-up rep and detects HIP_SAG_OR_PIKE', () {
      final analyzer = PushupAnalyzer();
      var t = 1000;

      for (var i = 0; i < 4; i++) {
        analyzer.analyze(_buildPushupFrame(elbowAngleDeg: 170, bodyAngleDeg: 176, timestampMs: t));
        t += 100;
      }
      for (final elbow in [130.0, 92.0, 86.0, 86.0, 86.0]) {
        analyzer.analyze(_buildPushupFrame(elbowAngleDeg: elbow, bodyAngleDeg: 175, timestampMs: t));
        t += 150;
      }
      late PoseAnalysisResult up;
      for (final elbow in [135.0, 170.0, 175.0, 175.0]) {
        up = analyzer.analyze(_buildPushupFrame(elbowAngleDeg: elbow, bodyAngleDeg: 175, timestampMs: t));
        t += 150;
      }
      expect(up.repCount, equals(1));

      // Hip sag (body angle 135 deg)
      late PoseAnalysisResult sag;
      for (var i = 0; i < 5; i++) {
        sag = analyzer.analyze(_buildPushupFrame(elbowAngleDeg: 165, bodyAngleDeg: 130, timestampMs: t));
        t += 100;
      }
      expect(sag.isFormCorrect, isFalse);
      expect(sag.activeErrors, contains('HIP_SAG_OR_PIKE'));
      expect(sag.errorSegments, isNotEmpty);
    });
  });

  group('PlankAnalyzer', () {
    test('accumulates hold seconds while horizontal and straight, pauses on sag or upright', () {
      final analyzer = PlankAnalyzer();
      var t = 1000;

      // 2.2 seconds of straight horizontal plank
      late PoseAnalysisResult res;
      for (var i = 0; i < 12; i++) {
        res = analyzer.analyze(_buildPlankFrame(bodyAngleDeg: 175, timestampMs: t));
        t += 200;
      }
      expect(res.holdSeconds, greaterThanOrEqualTo(2));
      expect(res.repCount, equals(res.holdSeconds));
      expect(res.isFormCorrect, isTrue);

      final heldBeforeSag = res.holdSeconds;
      // 1 second of hip sag (130 deg) -> timer must pause
      for (var i = 0; i < 6; i++) {
        res = analyzer.analyze(_buildPlankFrame(bodyAngleDeg: 130, timestampMs: t));
        t += 200;
      }
      expect(res.holdSeconds, equals(heldBeforeSag));
      expect(res.activeErrors, contains('HIP_SAG_OR_PIKE'));

      // Upright standing -> NOT_HORIZONTAL, timer stays paused
      res = analyzer.analyze(_buildPlankFrame(
        bodyAngleDeg: 175,
        timestampMs: t,
        horizontal: false,
      ));
      expect(res.holdSeconds, equals(heldBeforeSag));
      expect(res.activeErrors, contains('NOT_HORIZONTAL'));
    });
  });

  group('LungeAnalyzer', () {
    test('counts valid lunge rep and detects TORSO_LEAN_FORWARD', () {
      final analyzer = LungeAnalyzer();
      var t = 1000;

      for (var i = 0; i < 4; i++) {
        analyzer.analyze(_buildLungeFrame(
          frontKneeDeg: 172,
          backKneeDeg: 172,
          torsoTiltDeg: 6,
          timestampMs: t,
        ));
        t += 100;
      }
      for (var i = 0; i < 5; i++) {
        analyzer.analyze(_buildLungeFrame(
          frontKneeDeg: 92,
          backKneeDeg: 98,
          torsoTiltDeg: 10,
          timestampMs: t,
        ));
        t += 150;
      }
      late PoseAnalysisResult done;
      for (var i = 0; i < 5; i++) {
        done = analyzer.analyze(_buildLungeFrame(
          frontKneeDeg: 172,
          backKneeDeg: 172,
          torsoTiltDeg: 6,
          timestampMs: t,
        ));
        t += 150;
      }
      expect(done.repCount, equals(1));

      // Torso leaning forward > 25 deg
      late PoseAnalysisResult lean;
      for (var i = 0; i < 5; i++) {
        lean = analyzer.analyze(_buildLungeFrame(
          frontKneeDeg: 105,
          backKneeDeg: 110,
          torsoTiltDeg: 38,
          timestampMs: t,
        ));
        t += 120;
      }
      expect(lean.isFormCorrect, isFalse);
      expect(lean.activeErrors, contains('TORSO_LEAN_FORWARD'));
    });
  });

  group('WorkoutSessionTracker (Backend Telemetry Contract)', () {
    test('produces strict whitelisted JSON matching backend DTO and plausibility bounds', () {
      final tracker = WorkoutSessionTracker(
        exerciseCode: PoseExerciseCode.squat,
        clientPlatform: 'simulation',
        isSamplePlan: true,
        startedAtMs: 10000,
      );

      for (var i = 0; i < 12; i++) {
        tracker.recordSimulatedGoodRep(timestampMs: 10000 + i * 200);
      }
      tracker.recordSimulatedPostureError('BACK_LEAN_FORWARD', timestampMs: 12500);

      // Even if wall-clock elapsed is only 2.5s in quick simulation, durationSec satisfies rep <= max(10, durationSec * 2)
      final payload = tracker.buildPayload(
        title: 'Buổi tập Squat cùng AI Pose',
        nowMs: 12500,
      );
      final json = payload.toJson();

      expect(
        json.keys.toSet(),
        equals({'title', 'durationSec', 'isSamplePlan', 'aiLogs'}),
      );
      final logs = json['aiLogs'] as List<dynamic>;
      expect(logs.length, equals(1));
      final log = logs.first as Map<String, dynamic>;
      expect(
        log.keys.toSet(),
        equals({
          'exerciseCode',
          'repCount',
          'accuracyScore',
          'postureErrors',
          'avgInferenceMs',
          'clientPlatform',
        }),
      );
      expect(log['exerciseCode'], equals('SQUAT'));
      expect(log['repCount'], equals(12));
      expect(log['avgInferenceMs'], isA<int>());
      expect(log['avgInferenceMs'], greaterThan(0));
      expect(log['postureErrors'], isA<List<String>>());
      expect((log['postureErrors'] as List<String>), contains('BACK_LEAN_FORWARD_x1'));
      expect(json['durationSec'] as int, greaterThanOrEqualTo(36));

      final encoded = jsonEncode(json);
      expect(encoded.contains('data:image/'), isFalse);
      expect(encoded.contains('data:video/'), isFalse);
    });
  });
}
