import 'dart:convert';
import 'dart:math' as math;

import 'package:fitgo_mobile/ai/angle_math.dart';
import 'package:fitgo_mobile/ai/exercise_analyzers.dart';
import 'package:fitgo_mobile/ai/pose_landmark.dart';
import 'package:fitgo_mobile/ai/workout_session_tracker.dart';
import 'package:fitgo_mobile/models/fitgo_models.dart';
import 'package:flutter_test/flutter_test.dart';

List<PoseLandmark> _blankPose({double visibility = 0.95}) {
  return List<PoseLandmark>.generate(
    33,
    (_) => PoseLandmark(x: 0.5, y: 0.5, visibility: visibility),
  );
}

List<PoseLandmark> _squatPose({
  required double kneeDeg,
  required double torsoTiltDeg,
}) {
  final pts = _blankPose();
  const ankle = PoseLandmark(x: 0.50, y: 0.90);
  const knee = PoseLandmark(x: 0.42, y: 0.70);

  // Place hip relative to knee & ankle to achieve exact kneeDeg
  final rad = kneeDeg * math.pi / 180.0;
  final vAnkleX = ankle.x - knee.x;
  final vAnkleY = ankle.y - knee.y;
  final len = math.sqrt(vAnkleX * vAnkleX + vAnkleY * vAnkleY);
  final ux = vAnkleX / len;
  final uy = vAnkleY / len;
  final hx = knee.x + (ux * math.cos(-rad) - uy * math.sin(-rad)) * 0.22;
  final hy = knee.y + (ux * math.sin(-rad) + uy * math.cos(-rad)) * 0.22;
  final computedHip = PoseLandmark(x: hx, y: hy);

  final tiltRad = torsoTiltDeg * math.pi / 180.0;
  final shoulder = PoseLandmark(
    x: computedHip.x - math.sin(tiltRad) * 0.25,
    y: computedHip.y - math.cos(tiltRad) * 0.25,
  );

  for (final idx in [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.rightShoulder]) {
    pts[idx] = shoulder;
  }
  for (final idx in [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.rightHip]) {
    pts[idx] = computedHip;
  }
  for (final idx in [PoseLandmarkIndex.leftKnee, PoseLandmarkIndex.rightKnee]) {
    pts[idx] = knee;
  }
  for (final idx in [PoseLandmarkIndex.leftAnkle, PoseLandmarkIndex.rightAnkle]) {
    pts[idx] = ankle;
  }
  return pts;
}

List<PoseLandmark> _elbowPushPose({
  required double elbowDeg,
  double bodyAngleDeg = 175.0,
}) {
  final pts = _blankPose();
  const shoulder = PoseLandmark(x: 0.30, y: 0.45);
  const hip = PoseLandmark(x: 0.55, y: 0.50);
  final ankleRad = (180.0 - bodyAngleDeg) * math.pi / 180.0;
  final ankle = PoseLandmark(
    x: hip.x + math.cos(ankleRad) * 0.30,
    y: hip.y + math.sin(ankleRad) * 0.30,
  );

  // Place elbow directly below-right of shoulder and wrist according to elbowDeg
  const elbow = PoseLandmark(x: 0.30, y: 0.62);
  final rad = elbowDeg * math.pi / 180.0;
  // Vector elbow -> shoulder is (0, -1). Rotate by rad to get elbow -> wrist.
  final wrist = PoseLandmark(
    x: elbow.x + math.sin(rad) * 0.16,
    y: elbow.y - math.cos(rad) * 0.16,
  );

  for (final idx in [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.rightShoulder]) {
    pts[idx] = shoulder;
  }
  for (final idx in [PoseLandmarkIndex.leftElbow, PoseLandmarkIndex.rightElbow]) {
    pts[idx] = elbow;
  }
  for (final idx in [PoseLandmarkIndex.leftWrist, PoseLandmarkIndex.rightWrist]) {
    pts[idx] = wrist;
  }
  for (final idx in [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.rightHip]) {
    pts[idx] = hip;
  }
  for (final idx in [PoseLandmarkIndex.leftAnkle, PoseLandmarkIndex.rightAnkle]) {
    pts[idx] = ankle;
  }
  return pts;
}

List<PoseLandmark> _supineHipAnglePose({
  required double shoulderHipKneeDeg,
  double kneeDeg = 175.0,
}) {
  final pts = _blankPose();
  const shoulder = PoseLandmark(x: 0.25, y: 0.70);
  const hip = PoseLandmark(x: 0.50, y: 0.70);
  final rad = shoulderHipKneeDeg * math.pi / 180.0;
  // Vector hip -> shoulder is (-1, 0). Rotate clockwise by rad to get hip -> knee.
  final knee = PoseLandmark(
    x: hip.x + (-math.cos(rad)) * 0.22,
    y: hip.y + (-math.sin(rad)) * 0.22,
  );
  final kneeRad = (180.0 - kneeDeg) * math.pi / 180.0;
  final vx = knee.x - hip.x;
  final vy = knee.y - hip.y;
  final ankle = PoseLandmark(
    x: knee.x + vx * math.cos(kneeRad) - vy * math.sin(kneeRad),
    y: knee.y + vx * math.sin(kneeRad) + vy * math.cos(kneeRad),
  );

  for (final idx in [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.rightShoulder]) {
    pts[idx] = shoulder;
  }
  for (final idx in [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.rightHip]) {
    pts[idx] = hip;
  }
  for (final idx in [PoseLandmarkIndex.leftKnee, PoseLandmarkIndex.rightKnee]) {
    pts[idx] = knee;
  }
  for (final idx in [PoseLandmarkIndex.leftAnkle, PoseLandmarkIndex.rightAnkle]) {
    pts[idx] = ankle;
  }
  return pts;
}

void main() {
  group('Angle math & Mifflin-St Jeor', () {
    test('calculateAngleDegrees computes 90° and 180° accurately', () {
      const a = PoseLandmark(x: 0, y: 1);
      const b = PoseLandmark(x: 0, y: 0);
      const c = PoseLandmark(x: 1, y: 0);
      expect(calculateAngleDegrees(a, b, c), closeTo(90.0, 0.01));

      const d = PoseLandmark(x: 0, y: -1);
      expect(calculateAngleDegrees(a, b, d), closeTo(180.0, 0.01));
    });

    test('calculateMifflinStJeorDart matches backend & FitGo V2 formula exactly', () {
      final metrics = calculateMifflinStJeorDart(
        heightCm: 170,
        weightKg: 68,
        age: 22,
        gender: GenderOption.male,
        fitnessGoal: 'Giảm mỡ',
      );
      expect(metrics.bmi, 23.5);
      expect(metrics.targetKcal, 1893);
      expect(metrics.targetProteinG, 122);

      final bulk = calculateMifflinStJeorDart(
        heightCm: 165,
        weightKg: 55,
        age: 24,
        gender: GenderOption.female,
        fitnessGoal: 'Tăng cơ',
      );
      expect(bulk.bmi, 20.2);
      expect(bulk.targetProteinG, 99);
      expect(bulk.targetKcal, greaterThan(2000));
    });
  });

  group('All 12 Exercise Pose Analyzers', () {
    test('Factory creates distinct analyzer for all 12 PoseExerciseCode values', () {
      expect(PoseExerciseCode.values, hasLength(12));
      for (final code in PoseExerciseCode.values) {
        final analyzer = createAnalyzerFor(code);
        expect(analyzer.exerciseCode, code);
      }
    });

    test('1. SQUAT counts valid rep and flags BACK_LEAN_FORWARD', () {
      final analyzer = SquatAnalyzer();
      var ts = 0;
      for (final angle in [
        172.0, 172.0, 130.0, 90.0, 85.0, 85.0, 85.0, 130.0, 170.0, 172.0, 172.0, 172.0,
      ]) {
        ts += 150;
        analyzer.analyze(
          PoseFrame(landmarks: _squatPose(kneeDeg: angle, torsoTiltDeg: 15), timestampMs: ts),
        );
      }
      expect(analyzer.analyze(
        PoseFrame(landmarks: _squatPose(kneeDeg: 172, torsoTiltDeg: 15), timestampMs: ts + 150),
      ).repCount, 1);

      PoseAnalysisResult? lean;
      for (var i = 0; i < 6; i++) {
        ts += 150;
        lean = analyzer.analyze(
          PoseFrame(landmarks: _squatPose(kneeDeg: 95, torsoTiltDeg: 65), timestampMs: ts),
        );
      }
      expect(lean!.activeErrors, contains('BACK_LEAN_FORWARD'));
    });

    test('2. LUNGE counts valid rep across both knees', () {
      final analyzer = LungeAnalyzer();
      var ts = 0;
      for (final angle in [
        172.0, 172.0, 130.0, 92.0, 90.0, 90.0, 90.0, 135.0, 170.0, 172.0, 172.0, 172.0,
      ]) {
        ts += 150;
        analyzer.analyze(
          PoseFrame(landmarks: _squatPose(kneeDeg: angle, torsoTiltDeg: 10), timestampMs: ts),
        );
      }
      final res = analyzer.analyze(
        PoseFrame(landmarks: _squatPose(kneeDeg: 172, torsoTiltDeg: 10), timestampMs: ts + 150),
      );
      expect(res.repCount, 1);
    });

    test('3. GLUTE_BRIDGE counts full hip extension rep', () {
      final analyzer = GluteBridgeAnalyzer();
      var ts = 0;
      for (final hipAngle in [
        110.0, 110.0, 145.0, 172.0, 175.0, 175.0, 175.0, 135.0, 112.0, 110.0, 110.0, 110.0,
      ]) {
        ts += 150;
        analyzer.analyze(
          PoseFrame(landmarks: _supineHipAnglePose(shoulderHipKneeDeg: hipAngle), timestampMs: ts),
        );
      }
      final res = analyzer.analyze(
        PoseFrame(landmarks: _supineHipAnglePose(shoulderHipKneeDeg: 110.0), timestampMs: ts + 150),
      );
      expect(res.repCount, 1);
    });

    test('4-6. PUSHUP, INCLINE_PUSHUP, WIDE_PUSHUP count elbow flexion reps', () {
      for (final code in [
        PoseExerciseCode.pushup,
        PoseExerciseCode.inclinePushup,
        PoseExerciseCode.widePushup,
      ]) {
        final analyzer = createAnalyzerFor(code);
        var ts = 0;
        for (final deg in [
          172.0, 172.0, 130.0, 88.0, 85.0, 85.0, 85.0, 135.0, 170.0, 172.0, 172.0, 172.0,
        ]) {
          ts += 150;
          analyzer.analyze(
            PoseFrame(landmarks: _elbowPushPose(elbowDeg: deg), timestampMs: ts),
          );
        }
        final res = analyzer.analyze(
          PoseFrame(landmarks: _elbowPushPose(elbowDeg: 172), timestampMs: ts + 150),
        );
        expect(res.repCount, 1, reason: '${code.apiCode} should count 1 rep');
      }
    });

    test('7. PIKE_PUSHUP counts rep in inverted-V posture', () {
      final analyzer = PikePushupAnalyzer();
      var ts = 0;
      for (final deg in [
        170.0, 170.0, 128.0, 88.0, 85.0, 85.0, 85.0, 135.0, 168.0, 170.0, 170.0, 170.0,
      ]) {
        ts += 150;
        analyzer.analyze(
          PoseFrame(
            landmarks: _elbowPushPose(elbowDeg: deg, bodyAngleDeg: 110.0),
            timestampMs: ts,
          ),
        );
      }
      final res = analyzer.analyze(
        PoseFrame(
          landmarks: _elbowPushPose(elbowDeg: 170, bodyAngleDeg: 110.0),
          timestampMs: ts + 150,
        ),
      );
      expect(res.repCount, 1);
    });

    test('8. SHOULDER_TAP counts alternating shoulder taps', () {
      final analyzer = ShoulderTapAnalyzer();
      List<PoseLandmark> tapPose({bool leftTap = false, bool rightTap = false}) {
        final pts = _blankPose();
        pts[PoseLandmarkIndex.leftShoulder] = const PoseLandmark(x: 0.35, y: 0.35);
        pts[PoseLandmarkIndex.rightShoulder] = const PoseLandmark(x: 0.65, y: 0.35);
        pts[PoseLandmarkIndex.leftHip] = const PoseLandmark(x: 0.38, y: 0.65);
        pts[PoseLandmarkIndex.rightHip] = const PoseLandmark(x: 0.62, y: 0.65);
        pts[PoseLandmarkIndex.leftWrist] =
            leftTap ? const PoseLandmark(x: 0.63, y: 0.36) : const PoseLandmark(x: 0.35, y: 0.72);
        pts[PoseLandmarkIndex.rightWrist] =
            rightTap ? const PoseLandmark(x: 0.37, y: 0.36) : const PoseLandmark(x: 0.65, y: 0.72);
        return pts;
      }

      analyzer.analyze(PoseFrame(landmarks: tapPose(), timestampMs: 100));
      analyzer.analyze(PoseFrame(landmarks: tapPose(leftTap: true), timestampMs: 700));
      analyzer.analyze(PoseFrame(landmarks: tapPose(), timestampMs: 1100));
      final res = analyzer.analyze(
        PoseFrame(landmarks: tapPose(rightTap: true), timestampMs: 1700),
      );
      expect(res.repCount, 2);
    });

    test('9. ARM_CIRCLES accumulates hold seconds when arms are horizontal', () {
      final analyzer = ArmCirclesAnalyzer();
      final pts = _blankPose();
      pts[PoseLandmarkIndex.leftShoulder] = const PoseLandmark(x: 0.40, y: 0.35);
      pts[PoseLandmarkIndex.rightShoulder] = const PoseLandmark(x: 0.60, y: 0.35);
      pts[PoseLandmarkIndex.leftElbow] = const PoseLandmark(x: 0.20, y: 0.35);
      pts[PoseLandmarkIndex.rightElbow] = const PoseLandmark(x: 0.80, y: 0.35);
      pts[PoseLandmarkIndex.leftHip] = const PoseLandmark(x: 0.42, y: 0.65);
      pts[PoseLandmarkIndex.rightHip] = const PoseLandmark(x: 0.58, y: 0.65);

      PoseAnalysisResult? last;
      for (var ms = 0; ms <= 2500; ms += 250) {
        last = analyzer.analyze(PoseFrame(landmarks: pts, timestampMs: ms));
      }
      expect(last!.holdSeconds, greaterThanOrEqualTo(2));
      expect(last.isFormCorrect, isTrue);
    });

    test('10. PLANK accumulates valid hold seconds when horizontal & aligned', () {
      final analyzer = PlankAnalyzer();
      final pts = _blankPose();
      for (final idx in [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.rightShoulder]) {
        pts[idx] = const PoseLandmark(x: 0.20, y: 0.55);
      }
      for (final idx in [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.rightHip]) {
        pts[idx] = const PoseLandmark(x: 0.50, y: 0.55);
      }
      for (final idx in [PoseLandmarkIndex.leftAnkle, PoseLandmarkIndex.rightAnkle]) {
        pts[idx] = const PoseLandmark(x: 0.85, y: 0.56);
      }

      PoseAnalysisResult? last;
      for (var ms = 0; ms <= 2500; ms += 250) {
        last = analyzer.analyze(PoseFrame(landmarks: pts, timestampMs: ms));
      }
      expect(last!.holdSeconds, greaterThanOrEqualTo(2));
    });

    test('11. CRUNCH counts abdominal flexion rep', () {
      final analyzer = CrunchAnalyzer();
      var ts = 0;
      for (final deg in [
        142.0, 142.0, 110.0, 82.0, 80.0, 80.0, 80.0, 118.0, 140.0, 142.0, 142.0, 142.0,
      ]) {
        ts += 150;
        analyzer.analyze(
          PoseFrame(landmarks: _supineHipAnglePose(shoulderHipKneeDeg: deg), timestampMs: ts),
        );
      }
      final res = analyzer.analyze(
        PoseFrame(landmarks: _supineHipAnglePose(shoulderHipKneeDeg: 142.0), timestampMs: ts + 150),
      );
      expect(res.repCount, 1);
    });

    test('12. LEG_RAISE counts hip flexion rep and flags KNEES_BENT', () {
      final analyzer = LegRaiseAnalyzer();
      var ts = 0;
      for (final deg in [
        172.0, 172.0, 130.0, 92.0, 90.0, 90.0, 90.0, 140.0, 170.0, 172.0, 172.0, 172.0,
      ]) {
        ts += 150;
        analyzer.analyze(
          PoseFrame(landmarks: _supineHipAnglePose(shoulderHipKneeDeg: deg), timestampMs: ts),
        );
      }
      final res = analyzer.analyze(
        PoseFrame(landmarks: _supineHipAnglePose(shoulderHipKneeDeg: 172.0), timestampMs: ts + 150),
      );
      expect(res.repCount, 1);

      PoseAnalysisResult? bent;
      for (var i = 0; i < 6; i++) {
        ts += 150;
        bent = analyzer.analyze(
          PoseFrame(
            landmarks: _supineHipAnglePose(shoulderHipKneeDeg: 100.0, kneeDeg: 105.0),
            timestampMs: ts,
          ),
        );
      }
      expect(bent!.activeErrors, contains('KNEES_BENT'));
    });

    test('WorkoutSessionTracker emits strict privacy-safe JSON payload with sessionId', () {
      final tracker = WorkoutSessionTracker(
        exerciseCode: PoseExerciseCode.gluteBridge,
        clientPlatform: 'flutter-web',
        isSamplePlan: false,
        sessionId: 'sess-123',
        startedAtMs: 0,
      );
      tracker.recordSimulatedGoodRep(repIncrement: 12, timestampMs: 20000);
      final payload = tracker.buildPayload(
        title: 'Glute Bridge · AI Pose',
        nowMs: 30000,
      );
      final encoded = jsonEncode(payload.toJson());
      expect(payload.toJson()['sessionId'], 'sess-123');
      expect(payload.payloadByteSize, lessThan(1024));
      expect(encoded, isNot(contains('data:video')));
      expect(encoded, isNot(contains('data:image')));
    });
  });
}
