import 'dart:math' as math;

import 'angle_math.dart';
import 'pose_landmark.dart';

class PoseAnalysisResult {
  const PoseAnalysisResult({
    required this.repCount,
    required this.holdSeconds,
    required this.phase,
    required this.isFormCorrect,
    required this.primaryAngleLabel,
    required this.secondaryAngleLabel,
    required this.primaryAngleDeg,
    required this.secondaryAngleDeg,
    required this.coachingMessage,
    required this.activeErrors,
    required this.errorSegments,
    required this.instantAccuracy,
    required this.repCompletedThisFrame,
  });

  final int repCount;
  final int holdSeconds;
  final String phase;
  final bool isFormCorrect;
  final String primaryAngleLabel;
  final String secondaryAngleLabel;
  final double primaryAngleDeg;
  final double secondaryAngleDeg;
  final String coachingMessage;
  final List<String> activeErrors;
  final List<List<int>> errorSegments;
  final double instantAccuracy;
  final bool repCompletedThisFrame;
}

abstract class ExercisePoseAnalyzer {
  PoseExerciseCode get exerciseCode;
  PoseAnalysisResult analyze(PoseFrame frame);
  void reset();
}

ExercisePoseAnalyzer createAnalyzerFor(PoseExerciseCode code) {
  switch (code) {
    case PoseExerciseCode.squat:
      return SquatAnalyzer();
    case PoseExerciseCode.pushup:
      return PushupAnalyzer();
    case PoseExerciseCode.plank:
      return PlankAnalyzer();
    case PoseExerciseCode.lunge:
      return LungeAnalyzer();
  }
}

enum _RepPhase { up, descending, bottom }

class SquatAnalyzer implements ExercisePoseAnalyzer {
  static const int minRepIntervalMs = 600;
  static const List<List<int>> _torsoSegments = [
    [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.leftHip],
    [PoseLandmarkIndex.rightShoulder, PoseLandmarkIndex.rightHip],
    [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.rightShoulder],
    [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.rightHip],
  ];
  static const List<List<int>> _legSegments = [
    [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.leftKnee],
    [PoseLandmarkIndex.leftKnee, PoseLandmarkIndex.leftAnkle],
    [PoseLandmarkIndex.rightHip, PoseLandmarkIndex.rightKnee],
    [PoseLandmarkIndex.rightKnee, PoseLandmarkIndex.rightAnkle],
  ];

  final EmaAngleFilter _kneeFilter = EmaAngleFilter(alpha: 0.40);
  final EmaAngleFilter _backFilter = EmaAngleFilter(alpha: 0.40);
  final EmaAngleFilter _tiltFilter = EmaAngleFilter(alpha: 0.40);

  _RepPhase _phase = _RepPhase.up;
  int _repCount = 0;
  int _lastRepTimestampMs = -10000;
  double _minKneeInCycle = 180.0;
  bool _hadLeanErrorInCycle = false;

  @override
  PoseExerciseCode get exerciseCode => PoseExerciseCode.squat;

  @override
  void reset() {
    _kneeFilter.reset();
    _backFilter.reset();
    _tiltFilter.reset();
    _phase = _RepPhase.up;
    _repCount = 0;
    _lastRepTimestampMs = -10000;
    _minKneeInCycle = 180.0;
    _hadLeanErrorInCycle = false;
  }

  @override
  PoseAnalysisResult analyze(PoseFrame frame) {
    final side = selectBestSide(
      frame.landmarks,
      const [
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.leftKnee,
        PoseLandmarkIndex.leftAnkle,
      ],
      const [
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.rightHip,
        PoseLandmarkIndex.rightKnee,
        PoseLandmarkIndex.rightAnkle,
      ],
    );

    if (!side.isVisible) {
      return PoseAnalysisResult(
        repCount: _repCount,
        holdSeconds: 0,
        phase: _phase.name,
        isFormCorrect: false,
        primaryAngleLabel: 'Góc gối: --°',
        secondaryAngleLabel: 'Góc lưng: --°',
        primaryAngleDeg: 0,
        secondaryAngleDeg: 0,
        coachingMessage:
            'Lùi lại một chút để camera thấy rõ vai, hông, gối và cổ chân nhé.',
        activeErrors: const ['LOW_VISIBILITY'],
        errorSegments: const [],
        instantAccuracy: 60.0,
        repCompletedThisFrame: false,
      );
    }

    final shoulderIdx = side.isLeft
        ? PoseLandmarkIndex.leftShoulder
        : PoseLandmarkIndex.rightShoulder;
    final hipIdx =
        side.isLeft ? PoseLandmarkIndex.leftHip : PoseLandmarkIndex.rightHip;
    final kneeIdx =
        side.isLeft ? PoseLandmarkIndex.leftKnee : PoseLandmarkIndex.rightKnee;
    final ankleIdx = side.isLeft
        ? PoseLandmarkIndex.leftAnkle
        : PoseLandmarkIndex.rightAnkle;

    final shoulder = frame.landmarks[shoulderIdx];
    final hip = frame.landmarks[hipIdx];
    final knee = frame.landmarks[kneeIdx];
    final ankle = frame.landmarks[ankleIdx];

    final kneeAngle =
        _kneeFilter.update(calculateAngleDegrees(hip, knee, ankle));
    final backAngle =
        _backFilter.update(calculateAngleDegrees(shoulder, hip, knee));
    final torsoTilt =
        _tiltFilter.update(calculateVerticalTiltDegrees(shoulder, hip));

    final errors = <String>[];
    final errorSegments = <List<int>>[];
    var repCompleted = false;
    var shallowDetected = false;

    final isDescendingOrBottom = kneeAngle < 145.0;
    if (isDescendingOrBottom && (backAngle < 135.0 || torsoTilt > 45.0)) {
      errors.add('BACK_LEAN_FORWARD');
      errorSegments.addAll(_torsoSegments);
      _hadLeanErrorInCycle = true;
    }

    switch (_phase) {
      case _RepPhase.up:
        if (kneeAngle < 145.0) {
          _phase = _RepPhase.descending;
          _minKneeInCycle = kneeAngle;
          _hadLeanErrorInCycle = errors.contains('BACK_LEAN_FORWARD');
        }
        break;
      case _RepPhase.descending:
        _minKneeInCycle = math.min(_minKneeInCycle, kneeAngle);
        if (kneeAngle <= 100.0) {
          _phase = _RepPhase.bottom;
        } else if (kneeAngle > 155.0) {
          if (_minKneeInCycle < 135.0) {
            shallowDetected = true;
            errors.add('SHALLOW_SQUAT');
            errorSegments.addAll(_legSegments);
          }
          _phase = _RepPhase.up;
          _minKneeInCycle = 180.0;
          _hadLeanErrorInCycle = false;
        }
        break;
      case _RepPhase.bottom:
        _minKneeInCycle = math.min(_minKneeInCycle, kneeAngle);
        if (kneeAngle > 155.0) {
          if (frame.timestampMs - _lastRepTimestampMs >= minRepIntervalMs) {
            _repCount += 1;
            _lastRepTimestampMs = frame.timestampMs;
            repCompleted = true;
          }
          _phase = _RepPhase.up;
          _minKneeInCycle = 180.0;
          _hadLeanErrorInCycle = false;
        }
        break;
    }

    final isFormCorrect = errors.isEmpty;
    final accuracy = isFormCorrect
        ? (kneeAngle <= 105.0 ? 98.0 : 95.0)
        : (errors.contains('BACK_LEAN_FORWARD') ? 70.0 : 76.0);

    String coaching;
    if (repCompleted) {
      coaching = _hadLeanErrorInCycle
          ? 'Hoàn thành Rep #$_repCount! Lần sau nhớ giữ ngực mở thẳng hơn nhé.'
          : 'Tuyệt vời! Rep #$_repCount chuẩn kỹ thuật, giữ nhịp thở đều!';
    } else if (errors.contains('BACK_LEAN_FORWARD')) {
      coaching =
          'Hơi đổ lưng về trước rồi! Mở ngực và giữ cột sống thẳng tự nhiên nhé.';
    } else if (shallowDetected) {
      coaching =
          'Hạ hông sâu thêm chút nữa (đùi song song sàn) để đạt trọn điểm rep nhé!';
    } else if (_phase == _RepPhase.bottom) {
      coaching = 'Độ sâu rất chuẩn! Đẩy gót chân đứng lên nào.';
    } else if (_phase == _RepPhase.descending) {
      coaching = 'Kiểm soát nhịp hạ hông xuống chậm và giữ gối mở theo mũi chân.';
    } else {
      coaching = 'Tư thế chuẩn bị vững vàng! Bắt đầu hạ hông Squat nhé.';
    }

    return PoseAnalysisResult(
      repCount: _repCount,
      holdSeconds: 0,
      phase: _phase.name,
      isFormCorrect: isFormCorrect,
      primaryAngleLabel: 'Góc gối: ${kneeAngle.round()}°',
      secondaryAngleLabel: 'Góc lưng: ${backAngle.round()}°',
      primaryAngleDeg: kneeAngle,
      secondaryAngleDeg: backAngle,
      coachingMessage: coaching,
      activeErrors: errors,
      errorSegments: errorSegments,
      instantAccuracy: accuracy,
      repCompletedThisFrame: repCompleted,
    );
  }
}

class PushupAnalyzer implements ExercisePoseAnalyzer {
  static const int minRepIntervalMs = 600;
  static const List<List<int>> _coreSegments = [
    [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.leftHip],
    [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.leftAnkle],
    [PoseLandmarkIndex.rightShoulder, PoseLandmarkIndex.rightHip],
    [PoseLandmarkIndex.rightHip, PoseLandmarkIndex.rightAnkle],
  ];
  static const List<List<int>> _armSegments = [
    [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.leftElbow],
    [PoseLandmarkIndex.leftElbow, PoseLandmarkIndex.leftWrist],
    [PoseLandmarkIndex.rightShoulder, PoseLandmarkIndex.rightElbow],
    [PoseLandmarkIndex.rightElbow, PoseLandmarkIndex.rightWrist],
  ];

  final EmaAngleFilter _elbowFilter = EmaAngleFilter(alpha: 0.45);
  final EmaAngleFilter _bodyFilter = EmaAngleFilter(alpha: 0.40);

  _RepPhase _phase = _RepPhase.up;
  int _repCount = 0;
  int _lastRepTimestampMs = -10000;
  double _minElbowInCycle = 180.0;

  @override
  PoseExerciseCode get exerciseCode => PoseExerciseCode.pushup;

  @override
  void reset() {
    _elbowFilter.reset();
    _bodyFilter.reset();
    _phase = _RepPhase.up;
    _repCount = 0;
    _lastRepTimestampMs = -10000;
    _minElbowInCycle = 180.0;
  }

  @override
  PoseAnalysisResult analyze(PoseFrame frame) {
    final side = selectBestSide(
      frame.landmarks,
      const [
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.leftElbow,
        PoseLandmarkIndex.leftWrist,
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.leftAnkle,
      ],
      const [
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.rightElbow,
        PoseLandmarkIndex.rightWrist,
        PoseLandmarkIndex.rightHip,
        PoseLandmarkIndex.rightAnkle,
      ],
    );

    if (!side.isVisible) {
      return PoseAnalysisResult(
        repCount: _repCount,
        holdSeconds: 0,
        phase: _phase.name,
        isFormCorrect: false,
        primaryAngleLabel: 'Khuỷu tay: --°',
        secondaryAngleLabel: 'Thân người: --°',
        primaryAngleDeg: 0,
        secondaryAngleDeg: 0,
        coachingMessage:
            'Đặt máy ngang thân người để AI bắt trọn tay, vai, hông và cổ chân.',
        activeErrors: const ['LOW_VISIBILITY'],
        errorSegments: const [],
        instantAccuracy: 60.0,
        repCompletedThisFrame: false,
      );
    }

    final shoulder = frame.landmarks[side.isLeft
        ? PoseLandmarkIndex.leftShoulder
        : PoseLandmarkIndex.rightShoulder];
    final elbow = frame.landmarks[side.isLeft
        ? PoseLandmarkIndex.leftElbow
        : PoseLandmarkIndex.rightElbow];
    final wrist = frame.landmarks[side.isLeft
        ? PoseLandmarkIndex.leftWrist
        : PoseLandmarkIndex.rightWrist];
    final hip = frame.landmarks[
        side.isLeft ? PoseLandmarkIndex.leftHip : PoseLandmarkIndex.rightHip];
    final ankle = frame.landmarks[side.isLeft
        ? PoseLandmarkIndex.leftAnkle
        : PoseLandmarkIndex.rightAnkle];

    final elbowAngle =
        _elbowFilter.update(calculateAngleDegrees(shoulder, elbow, wrist));
    final bodyAngle =
        _bodyFilter.update(calculateAngleDegrees(shoulder, hip, ankle));

    final errors = <String>[];
    final errorSegments = <List<int>>[];
    var repCompleted = false;
    var shallowDetected = false;

    if (bodyAngle < 155.0) {
      errors.add('HIP_SAG_OR_PIKE');
      errorSegments.addAll(_coreSegments);
    }

    switch (_phase) {
      case _RepPhase.up:
        if (elbowAngle < 145.0) {
          _phase = _RepPhase.descending;
          _minElbowInCycle = elbowAngle;
        }
        break;
      case _RepPhase.descending:
        _minElbowInCycle = math.min(_minElbowInCycle, elbowAngle);
        if (elbowAngle <= 98.0) {
          _phase = _RepPhase.bottom;
        } else if (elbowAngle > 155.0) {
          if (_minElbowInCycle < 135.0) {
            shallowDetected = true;
            errors.add('SHALLOW_PUSHUP');
            errorSegments.addAll(_armSegments);
          }
          _phase = _RepPhase.up;
          _minElbowInCycle = 180.0;
        }
        break;
      case _RepPhase.bottom:
        _minElbowInCycle = math.min(_minElbowInCycle, elbowAngle);
        if (elbowAngle > 155.0) {
          if (frame.timestampMs - _lastRepTimestampMs >= minRepIntervalMs) {
            _repCount += 1;
            _lastRepTimestampMs = frame.timestampMs;
            repCompleted = true;
          }
          _phase = _RepPhase.up;
          _minElbowInCycle = 180.0;
        }
        break;
    }

    final isFormCorrect = errors.isEmpty;
    final accuracy = isFormCorrect
        ? (elbowAngle <= 100.0 ? 97.0 : 94.0)
        : (errors.contains('HIP_SAG_OR_PIKE') ? 69.0 : 76.0);

    String coaching;
    if (repCompleted) {
      coaching = 'Chuẩn rồi! Rep Push-up #$_repCount gọn và chắc nhịp.';
    } else if (errors.contains('HIP_SAG_OR_PIKE')) {
      coaching = 'Siết nhẹ cơ bụng và mông để giữ vai – hông – gót thẳng hàng nhé!';
    } else if (shallowDetected) {
      coaching = 'Gập khuỷu tay sâu hơn một chút (≤ 95°) rồi hãy đẩy lên nhé.';
    } else if (_phase == _RepPhase.bottom) {
      coaching = 'Độ sâu đạt chuẩn! Đẩy mạnh thân người trở lại vị trí cao.';
    } else {
      coaching = 'Giữ thân thẳng và khép nhẹ khuỷu tay 45° khi hạ ngực xuống.';
    }

    return PoseAnalysisResult(
      repCount: _repCount,
      holdSeconds: 0,
      phase: _phase.name,
      isFormCorrect: isFormCorrect,
      primaryAngleLabel: 'Khuỷu tay: ${elbowAngle.round()}°',
      secondaryAngleLabel: 'Thân người: ${bodyAngle.round()}°',
      primaryAngleDeg: elbowAngle,
      secondaryAngleDeg: bodyAngle,
      coachingMessage: coaching,
      activeErrors: errors,
      errorSegments: errorSegments,
      instantAccuracy: accuracy,
      repCompletedThisFrame: repCompleted,
    );
  }
}

class PlankAnalyzer implements ExercisePoseAnalyzer {
  static const List<List<int>> _coreSegments = [
    [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.leftHip],
    [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.leftAnkle],
    [PoseLandmarkIndex.rightShoulder, PoseLandmarkIndex.rightHip],
    [PoseLandmarkIndex.rightHip, PoseLandmarkIndex.rightAnkle],
  ];

  final EmaAngleFilter _bodyFilter = EmaAngleFilter(alpha: 0.38);

  int _validHoldMs = 0;
  int? _lastTimestampMs;
  int _lastMilestoneSecond = 0;

  @override
  PoseExerciseCode get exerciseCode => PoseExerciseCode.plank;

  @override
  void reset() {
    _bodyFilter.reset();
    _validHoldMs = 0;
    _lastTimestampMs = null;
    _lastMilestoneSecond = 0;
  }

  @override
  PoseAnalysisResult analyze(PoseFrame frame) {
    final side = selectBestSide(
      frame.landmarks,
      const [
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.leftAnkle,
      ],
      const [
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.rightHip,
        PoseLandmarkIndex.rightAnkle,
      ],
    );

    if (!side.isVisible) {
      _lastTimestampMs = frame.timestampMs;
      final secs = _validHoldMs ~/ 1000;
      return PoseAnalysisResult(
        repCount: secs,
        holdSeconds: secs,
        phase: 'paused',
        isFormCorrect: false,
        primaryAngleLabel: 'Độ thẳng: --°',
        secondaryAngleLabel: 'Giữ chuẩn: ${secs}s',
        primaryAngleDeg: 0,
        secondaryAngleDeg: secs.toDouble(),
        coachingMessage:
            'Đặt máy ngang hông để AI thấy trọn vai, hông và cổ chân khi Plank.',
        activeErrors: const ['LOW_VISIBILITY'],
        errorSegments: const [],
        instantAccuracy: 60.0,
        repCompletedThisFrame: false,
      );
    }

    final shoulder = frame.landmarks[side.isLeft
        ? PoseLandmarkIndex.leftShoulder
        : PoseLandmarkIndex.rightShoulder];
    final hip = frame.landmarks[
        side.isLeft ? PoseLandmarkIndex.leftHip : PoseLandmarkIndex.rightHip];
    final ankle = frame.landmarks[side.isLeft
        ? PoseLandmarkIndex.leftAnkle
        : PoseLandmarkIndex.rightAnkle];

    final bodyAngle =
        _bodyFilter.update(calculateAngleDegrees(shoulder, hip, ankle));
    final dx = (shoulder.x - ankle.x).abs();
    final dy = (shoulder.y - ankle.y).abs();
    final isHorizontal = dx > dy * 0.85;

    final prevTimestamp = _lastTimestampMs;
    _lastTimestampMs = frame.timestampMs;
    final deltaMs = prevTimestamp == null
        ? 0
        : (frame.timestampMs - prevTimestamp).clamp(0, 500);

    final errors = <String>[];
    final errorSegments = <List<int>>[];

    if (!isHorizontal) {
      errors.add('NOT_HORIZONTAL');
    } else if (bodyAngle < 158.0 || bodyAngle > 185.0) {
      errors.add('HIP_SAG_OR_PIKE');
      errorSegments.addAll(_coreSegments);
    } else {
      _validHoldMs += deltaMs;
    }

    final holdSeconds = _validHoldMs ~/ 1000;
    final milestoneHit = holdSeconds > 0 &&
        holdSeconds % 5 == 0 &&
        holdSeconds > _lastMilestoneSecond;
    if (milestoneHit) {
      _lastMilestoneSecond = holdSeconds;
    }

    final isFormCorrect = errors.isEmpty;
    final accuracy = isFormCorrect
        ? 97.0
        : (errors.contains('HIP_SAG_OR_PIKE') ? 68.0 : 72.0);

    String coaching;
    if (errors.contains('NOT_HORIZONTAL')) {
      coaching =
          'Vào tư thế Plank ngang sàn để bộ đếm giây chuẩn tự động chạy nhé.';
    } else if (errors.contains('HIP_SAG_OR_PIKE')) {
      coaching =
          'Hông hơi võng hoặc nhô cao! Tạm dừng đếm — siết cơ bụng cân bằng lại ngay.';
    } else {
      coaching =
          'Giữ rất chắc! Đường thẳng vai–hông–cổ chân ổn định (${holdSeconds}s).';
    }

    return PoseAnalysisResult(
      repCount: holdSeconds,
      holdSeconds: holdSeconds,
      phase: isFormCorrect ? 'holding' : 'paused',
      isFormCorrect: isFormCorrect,
      primaryAngleLabel: 'Độ thẳng: ${bodyAngle.round()}°',
      secondaryAngleLabel: 'Giữ chuẩn: ${holdSeconds}s',
      primaryAngleDeg: bodyAngle,
      secondaryAngleDeg: holdSeconds.toDouble(),
      coachingMessage: coaching,
      activeErrors: errors,
      errorSegments: errorSegments,
      instantAccuracy: accuracy,
      repCompletedThisFrame: milestoneHit,
    );
  }
}

class LungeAnalyzer implements ExercisePoseAnalyzer {
  static const int minRepIntervalMs = 600;
  static const List<List<int>> _torsoSegments = [
    [PoseLandmarkIndex.leftShoulder, PoseLandmarkIndex.leftHip],
    [PoseLandmarkIndex.rightShoulder, PoseLandmarkIndex.rightHip],
  ];
  static const List<List<int>> _legSegments = [
    [PoseLandmarkIndex.leftHip, PoseLandmarkIndex.leftKnee],
    [PoseLandmarkIndex.leftKnee, PoseLandmarkIndex.leftAnkle],
    [PoseLandmarkIndex.rightHip, PoseLandmarkIndex.rightKnee],
    [PoseLandmarkIndex.rightKnee, PoseLandmarkIndex.rightAnkle],
  ];

  final EmaAngleFilter _leftKneeFilter = EmaAngleFilter(alpha: 0.40);
  final EmaAngleFilter _rightKneeFilter = EmaAngleFilter(alpha: 0.40);
  final EmaAngleFilter _tiltFilter = EmaAngleFilter(alpha: 0.40);

  _RepPhase _phase = _RepPhase.up;
  int _repCount = 0;
  int _lastRepTimestampMs = -10000;
  double _minFrontKneeInCycle = 180.0;

  @override
  PoseExerciseCode get exerciseCode => PoseExerciseCode.lunge;

  @override
  void reset() {
    _leftKneeFilter.reset();
    _rightKneeFilter.reset();
    _tiltFilter.reset();
    _phase = _RepPhase.up;
    _repCount = 0;
    _lastRepTimestampMs = -10000;
    _minFrontKneeInCycle = 180.0;
  }

  @override
  PoseAnalysisResult analyze(PoseFrame frame) {
    final visible = areLandmarksVisible(
      frame.landmarks,
      const [
        PoseLandmarkIndex.leftShoulder,
        PoseLandmarkIndex.rightShoulder,
        PoseLandmarkIndex.leftHip,
        PoseLandmarkIndex.rightHip,
        PoseLandmarkIndex.leftKnee,
        PoseLandmarkIndex.rightKnee,
        PoseLandmarkIndex.leftAnkle,
        PoseLandmarkIndex.rightAnkle,
      ],
    );

    if (!visible) {
      return PoseAnalysisResult(
        repCount: _repCount,
        holdSeconds: 0,
        phase: _phase.name,
        isFormCorrect: false,
        primaryAngleLabel: 'Gối trước: --°',
        secondaryAngleLabel: 'Độ nghiêng thân: --°',
        primaryAngleDeg: 0,
        secondaryAngleDeg: 0,
        coachingMessage:
            'Đặt máy chếch 45° phía trước để thấy rõ cả hai chân khi bước Lunge.',
        activeErrors: const ['LOW_VISIBILITY'],
        errorSegments: const [],
        instantAccuracy: 60.0,
        repCompletedThisFrame: false,
      );
    }

    final lShoulder = frame.landmarks[PoseLandmarkIndex.leftShoulder];
    final rShoulder = frame.landmarks[PoseLandmarkIndex.rightShoulder];
    final lHip = frame.landmarks[PoseLandmarkIndex.leftHip];
    final rHip = frame.landmarks[PoseLandmarkIndex.rightHip];
    final lKnee = frame.landmarks[PoseLandmarkIndex.leftKnee];
    final rKnee = frame.landmarks[PoseLandmarkIndex.rightKnee];
    final lAnkle = frame.landmarks[PoseLandmarkIndex.leftAnkle];
    final rAnkle = frame.landmarks[PoseLandmarkIndex.rightAnkle];

    final leftKnee =
        _leftKneeFilter.update(calculateAngleDegrees(lHip, lKnee, lAnkle));
    final rightKnee =
        _rightKneeFilter.update(calculateAngleDegrees(rHip, rKnee, rAnkle));

    final frontKnee = math.min(leftKnee, rightKnee);
    final backKnee = math.max(leftKnee, rightKnee);

    final midShoulder = PoseLandmark(
      x: (lShoulder.x + rShoulder.x) / 2.0,
      y: (lShoulder.y + rShoulder.y) / 2.0,
    );
    final midHip = PoseLandmark(
      x: (lHip.x + rHip.x) / 2.0,
      y: (lHip.y + rHip.y) / 2.0,
    );
    final torsoTilt =
        _tiltFilter.update(calculateVerticalTiltDegrees(midShoulder, midHip));

    final errors = <String>[];
    final errorSegments = <List<int>>[];
    var repCompleted = false;
    var shallowDetected = false;

    if (torsoTilt > 25.0) {
      errors.add('TORSO_LEAN_FORWARD');
      errorSegments.addAll(_torsoSegments);
    }

    switch (_phase) {
      case _RepPhase.up:
        if (frontKnee < 145.0) {
          _phase = _RepPhase.descending;
          _minFrontKneeInCycle = frontKnee;
        }
        break;
      case _RepPhase.descending:
        _minFrontKneeInCycle = math.min(_minFrontKneeInCycle, frontKnee);
        if (frontKnee <= 105.0 && backKnee <= 115.0) {
          _phase = _RepPhase.bottom;
        } else if (frontKnee > 155.0 && backKnee > 155.0) {
          if (_minFrontKneeInCycle < 135.0) {
            shallowDetected = true;
            errors.add('SHALLOW_LUNGE');
            errorSegments.addAll(_legSegments);
          }
          _phase = _RepPhase.up;
          _minFrontKneeInCycle = 180.0;
        }
        break;
      case _RepPhase.bottom:
        _minFrontKneeInCycle = math.min(_minFrontKneeInCycle, frontKnee);
        if (frontKnee > 155.0 && backKnee > 155.0) {
          if (frame.timestampMs - _lastRepTimestampMs >= minRepIntervalMs) {
            _repCount += 1;
            _lastRepTimestampMs = frame.timestampMs;
            repCompleted = true;
          }
          _phase = _RepPhase.up;
          _minFrontKneeInCycle = 180.0;
        }
        break;
    }

    final isFormCorrect = errors.isEmpty;
    final accuracy = isFormCorrect
        ? (frontKnee <= 105.0 ? 97.0 : 94.0)
        : (errors.contains('TORSO_LEAN_FORWARD') ? 70.0 : 76.0);

    String coaching;
    if (repCompleted) {
      coaching = 'Bước Lunge #$_repCount chuẩn xác! Đổi chân nhẹ nhàng nào.';
    } else if (errors.contains('TORSO_LEAN_FORWARD')) {
      coaching =
          'Thân trên hơi đổ về trước! Giữ lưng thẳng đứng và siết nhẹ cơ lõi.';
    } else if (shallowDetected) {
      coaching = 'Hạ thấp gối trước và gối sau gần 90° hơn để tính trọn rep nhé.';
    } else if (_phase == _RepPhase.bottom) {
      coaching = 'Góc gối trước rất đẹp! Đạp gót chân trước đứng lên.';
    } else {
      coaching = 'Bước dài vừa phải, giữ thân trên thẳng đứng khi hạ người.';
    }

    return PoseAnalysisResult(
      repCount: _repCount,
      holdSeconds: 0,
      phase: _phase.name,
      isFormCorrect: isFormCorrect,
      primaryAngleLabel: 'Gối trước: ${frontKnee.round()}°',
      secondaryAngleLabel: 'Nghiêng thân: ${torsoTilt.round()}°',
      primaryAngleDeg: frontKnee,
      secondaryAngleDeg: torsoTilt,
      coachingMessage: coaching,
      activeErrors: errors,
      errorSegments: errorSegments,
      instantAccuracy: accuracy,
      repCompletedThisFrame: repCompleted,
    );
  }
}
