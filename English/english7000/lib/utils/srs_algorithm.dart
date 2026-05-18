/// SM-2 Spaced Repetition Algorithm Implementation
///
/// Based on the SuperMemo SM-2 algorithm.
/// Rating scale: 0-5 where
///   0 = complete blackout
///   1 = incorrect response, but upon seeing correct answer it was easy to remember
///   2 = incorrect response, but upon seeing correct answer it felt familiar
///   3 = correct response with serious difficulty
///   4 = correct response after some hesitation
///   5 = perfect response

class SrsResult {
  final int interval; // days until next review
  final int repetitions;
  final double easiness; // EF: ease factor
  final DateTime nextReviewDate;

  const SrsResult({
    required this.interval,
    required this.repetitions,
    required this.easiness,
    required this.nextReviewDate,
  });
}

class SrsAlgorithm {
  static const double _minEasiness = 1.3;

  /// Apply SM-2 algorithm.
  /// [rating] must be 0-5.
  /// [interval] current interval in days (0 for new cards).
  /// [repetitions] number of successful reviews.
  /// [easiness] ease factor (default 2.5 for new cards).
  static SrsResult calculate({
    required int rating,
    required int interval,
    required int repetitions,
    required double easiness,
  }) {
    assert(rating >= 0 && rating <= 5, 'Rating must be 0-5');

    int newInterval;
    int newRepetitions;
    double newEasiness;

    if (rating >= 3) {
      // Correct response
      if (repetitions == 0) {
        newInterval = 1;
      } else if (repetitions == 1) {
        newInterval = 6;
      } else {
        newInterval = (interval * easiness).round();
      }
      newRepetitions = repetitions + 1;
    } else {
      // Incorrect response — reset
      newInterval = 1;
      newRepetitions = 0;
    }

    // Update easiness factor
    newEasiness = easiness + (0.1 - (5 - rating) * (0.08 + (5 - rating) * 0.02));
    if (newEasiness < _minEasiness) newEasiness = _minEasiness;

    final nextDate = DateTime.now().add(Duration(days: newInterval));

    return SrsResult(
      interval: newInterval,
      repetitions: newRepetitions,
      easiness: newEasiness,
      nextReviewDate: nextDate,
    );
  }

  /// Check if a word is due for review today or earlier.
  static bool isDue(String? nextReviewDateStr) {
    if (nextReviewDateStr == null) return true; // never reviewed = due
    try {
      final reviewDate = DateTime.parse(nextReviewDateStr);
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final reviewDateOnly = DateTime(reviewDate.year, reviewDate.month, reviewDate.day);
      return !reviewDateOnly.isAfter(todayDate);
    } catch (_) {
      return true;
    }
  }

  /// Format DateTime to ISO date string (YYYY-MM-DD).
  static String formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get rating label for display.
  static String ratingLabel(int rating) {
    return switch (rating) {
      0 => '完全不會',
      1 => '很難',
      2 => '困難',
      3 => '一般',
      4 => '熟練',
      5 => '輕鬆',
      _ => '',
    };
  }

  /// Get rating color.
  static int ratingColor(int rating) {
    return switch (rating) {
      0 => 0xFFD32F2F, // red
      1 => 0xFFE64A19, // deep orange
      2 => 0xFFF57C00, // orange
      3 => 0xFFFBC02D, // yellow
      4 => 0xFF388E3C, // green
      5 => 0xFF1976D2, // blue
      _ => 0xFF757575,
    };
  }
}
