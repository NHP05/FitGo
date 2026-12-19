enum PoseExerciseCode {
  squat,
  lunge,
  gluteBridge,
  pushup,
  inclinePushup,
  widePushup,
  pikePushup,
  shoulderTap,
  armCircles,
  plank,
  crunch,
  legRaise;

  String get apiCode {
    switch (this) {
      case PoseExerciseCode.squat:
        return 'SQUAT';
      case PoseExerciseCode.lunge:
        return 'LUNGE';
      case PoseExerciseCode.gluteBridge:
        return 'GLUTE_BRIDGE';
      case PoseExerciseCode.pushup:
        return 'PUSHUP';
      case PoseExerciseCode.inclinePushup:
        return 'INCLINE_PUSHUP';
      case PoseExerciseCode.widePushup:
        return 'WIDE_PUSHUP';
      case PoseExerciseCode.pikePushup:
        return 'PIKE_PUSHUP';
      case PoseExerciseCode.shoulderTap:
        return 'SHOULDER_TAP';
      case PoseExerciseCode.armCircles:
        return 'ARM_CIRCLES';
      case PoseExerciseCode.plank:
        return 'PLANK';
      case PoseExerciseCode.crunch:
        return 'CRUNCH';
      case PoseExerciseCode.legRaise:
        return 'LEG_RAISE';
    }
  }

  bool get isHoldExercise =>
      this == PoseExerciseCode.plank || this == PoseExerciseCode.armCircles;

  static PoseExerciseCode fromApiCode(String code) {
    switch (code.trim().toUpperCase()) {
      case 'SQUAT':
        return PoseExerciseCode.squat;
      case 'LUNGE':
        return PoseExerciseCode.lunge;
      case 'GLUTE_BRIDGE':
        return PoseExerciseCode.gluteBridge;
      case 'PUSHUP':
        return PoseExerciseCode.pushup;
      case 'INCLINE_PUSHUP':
        return PoseExerciseCode.inclinePushup;
      case 'WIDE_PUSHUP':
        return PoseExerciseCode.widePushup;
      case 'PIKE_PUSHUP':
        return PoseExerciseCode.pikePushup;
      case 'SHOULDER_TAP':
        return PoseExerciseCode.shoulderTap;
      case 'ARM_CIRCLES':
        return PoseExerciseCode.armCircles;
      case 'PLANK':
        return PoseExerciseCode.plank;
      case 'CRUNCH':
        return PoseExerciseCode.crunch;
      case 'LEG_RAISE':
        return PoseExerciseCode.legRaise;
      default:
        return PoseExerciseCode.squat;
    }
  }
}

class PoseLandmark {
  const PoseLandmark({
    required this.x,
    required this.y,
    this.z = 0.0,
    this.visibility = 1.0,
  });

  final double x;
  final double y;
  final double z;
  final double visibility;

  factory PoseLandmark.fromJson(Map<String, dynamic> json) {
    return PoseLandmark(
      x: (json['x'] as num?)?.toDouble() ?? 0.0,
      y: (json['y'] as num?)?.toDouble() ?? 0.0,
      z: (json['z'] as num?)?.toDouble() ?? 0.0,
      visibility: (json['visibility'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

abstract final class PoseLandmarkIndex {
  static const int nose = 0;
  static const int leftEyeInner = 1;
  static const int leftEye = 2;
  static const int leftEyeOuter = 3;
  static const int rightEyeInner = 4;
  static const int rightEye = 5;
  static const int rightEyeOuter = 6;
  static const int leftEar = 7;
  static const int rightEar = 8;
  static const int mouthLeft = 9;
  static const int mouthRight = 10;
  static const int leftShoulder = 11;
  static const int rightShoulder = 12;
  static const int leftElbow = 13;
  static const int rightElbow = 14;
  static const int leftWrist = 15;
  static const int rightWrist = 16;
  static const int leftPinky = 17;
  static const int rightPinky = 18;
  static const int leftIndex = 19;
  static const int rightIndex = 20;
  static const int leftThumb = 21;
  static const int rightThumb = 22;
  static const int leftHip = 23;
  static const int rightHip = 24;
  static const int leftKnee = 25;
  static const int rightKnee = 26;
  static const int leftAnkle = 27;
  static const int rightAnkle = 28;
  static const int leftHeel = 29;
  static const int rightHeel = 30;
  static const int leftFootIndex = 31;
  static const int rightFootIndex = 32;
}

class PoseFrame {
  const PoseFrame({
    required this.landmarks,
    required this.timestampMs,
    this.inferenceMs = 24,
  });

  final List<PoseLandmark> landmarks;
  final int timestampMs;
  final int inferenceMs;
}
