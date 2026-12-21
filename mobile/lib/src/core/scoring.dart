/// Round half to even (banker's rounding) to match Python's built-in `round()`.
int _roundHalfToEven(double value) {
  final floorVal = value.floor();
  final diff = value - floorVal;
  if (diff < 0.5) return floorVal;
  if (diff > 0.5) return floorVal + 1;
  return floorVal.isEven ? floorVal : floorVal + 1;
}

/// Matches backend/app/services/toeic_scoring.py::estimate_toeic_reading_score.
int estimateToeicReadingScore(int correctCount, int totalQuestions) {
  if (totalQuestions <= 0) return 5;
  final ratio = (correctCount / totalQuestions).clamp(0.0, 1.0);
  final raw = 5 + ratio * 490;
  final rounded = _roundHalfToEven(raw / 5.0) * 5;
  return rounded.clamp(5, 495);
}

String formatCountdown(int totalSeconds) {
  final s = totalSeconds < 0 ? 0 : totalSeconds;
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  if (h > 0) {
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${sec.toString().padLeft(2, '0')}';
  }
  return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
}

const List<String> kCanonicalOptions = ['A', 'B', 'C', 'D'];
