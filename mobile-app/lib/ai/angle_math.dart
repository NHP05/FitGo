import 'dart:math' as math;

import 'pose_landmark.dart';

/// Computes the 2D interior angle (in degrees, 0..180) at vertex [b]
/// formed by segments [b -> a] and [b -> c].
double calculateAngleDegrees(
  PoseLandmark a,
  PoseLandmark b,
  PoseLandmark c,
) {
  final v1x = a.x - b.x;
  final v1y = a.y - b.y;
  final v2x = c.x - b.x;
  final v2y = c.y - b.y;

  final norm1 = math.sqrt(v1x * v1x + v1y * v1y);
  final norm2 = math.sqrt(v2x * v2x + v2y * v2y);
  if (norm1 < 1e-6 || norm2 < 1e-6) {
    return 180.0;
  }

  final dot = v1x * v2x + v1y * v2y;
  final cosTheta = (dot / (norm1 * norm2)).clamp(-1.0, 1.0);
  return math.acos(cosTheta) * 180.0 / math.pi;
}

/// Computes torso tilt angle relative to upward vertical (0, -1) in degrees (0..180).
double calculateVerticalTiltDegrees(
  PoseLandmark top,
  PoseLandmark bottom,
) {
  final dx = top.x - bottom.x;
  final dy = top.y - bottom.y;
  final norm = math.sqrt(dx * dx + dy * dy);
  if (norm < 1e-6) {
    return 0.0;
  }
  final cosTheta = (-dy / norm).clamp(-1.0, 1.0);
  return math.acos(cosTheta) * 180.0 / math.pi;
}

class BodySideSelection {
  const BodySideSelection({
    required this.isLeft,
    required this.avgVisibility,
    required this.isVisible,
  });

  final bool isLeft;
  final double avgVisibility;
  final bool isVisible;
}

/// Picks whichever side (left vs right) has higher average landmark visibility,
/// enabling accurate tracking when the athlete faces 45-90 degrees sideways.
BodySideSelection selectBestSide(
  List<PoseLandmark> landmarks,
  List<int> leftIndices,
  List<int> rightIndices, {
  double minVisibility = 0.5,
}) {
  if (landmarks.length < 33) {
    return const BodySideSelection(
      isLeft: true,
      avgVisibility: 0.0,
      isVisible: false,
    );
  }

  double avgFor(List<int> indices) {
    if (indices.isEmpty) return 0.0;
    var sum = 0.0;
    for (final idx in indices) {
      sum += landmarks[idx].visibility;
    }
    return sum / indices.length;
  }

  final leftAvg = avgFor(leftIndices);
  final rightAvg = avgFor(rightIndices);
  final useLeft = leftAvg >= rightAvg;
  final bestAvg = useLeft ? leftAvg : rightAvg;

  return BodySideSelection(
    isLeft: useLeft,
    avgVisibility: bestAvg,
    isVisible: bestAvg >= minVisibility,
  );
}

bool areLandmarksVisible(
  List<PoseLandmark> landmarks,
  List<int> indices, {
  double minVisibility = 0.5,
}) {
  if (landmarks.length < 33 || indices.isEmpty) return false;
  var sum = 0.0;
  for (final idx in indices) {
    sum += landmarks[idx].visibility;
  }
  return (sum / indices.length) >= minVisibility;
}

/// Exponential Moving Average (EMA) filter to suppress frame-to-frame keypoint jitter.
class EmaAngleFilter {
  EmaAngleFilter({this.alpha = 0.40});

  final double alpha;
  double? _smoothed;

  double? get value => _smoothed;

  double update(double rawAngle) {
    final prev = _smoothed;
    if (prev == null) {
      _smoothed = rawAngle;
      return rawAngle;
    }
    final next = alpha * rawAngle + (1.0 - alpha) * prev;
    _smoothed = next;
    return next;
  }

  void reset() {
    _smoothed = null;
  }
}
