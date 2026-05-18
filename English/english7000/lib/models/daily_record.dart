class DailyRecord {
  final String dateStr; // YYYY-MM-DD
  final int wordsStudied;
  final int quizzesTaken;
  final int correctCount;
  final int totalQuizCount;
  final Map<int, int> levelStudied; // level -> word count studied that day

  const DailyRecord({
    required this.dateStr,
    this.wordsStudied = 0,
    this.quizzesTaken = 0,
    this.correctCount = 0,
    this.totalQuizCount = 0,
    this.levelStudied = const {},
  });

  factory DailyRecord.fromJson(Map<String, dynamic> json) {
    final levelMap = <int, int>{};
    final raw = json['level_studied'] as Map<String, dynamic>? ?? {};
    raw.forEach((k, v) => levelMap[int.parse(k)] = (v as int?) ?? 0);
    return DailyRecord(
      dateStr: json['date_str'] as String,
      wordsStudied: (json['words_studied'] as int?) ?? 0,
      quizzesTaken: (json['quizzes_taken'] as int?) ?? 0,
      correctCount: (json['correct_count'] as int?) ?? 0,
      totalQuizCount: (json['total_quiz_count'] as int?) ?? 0,
      levelStudied: levelMap,
    );
  }

  Map<String, dynamic> toJson() => {
        'date_str': dateStr,
        'words_studied': wordsStudied,
        'quizzes_taken': quizzesTaken,
        'correct_count': correctCount,
        'total_quiz_count': totalQuizCount,
        'level_studied': levelStudied.map((k, v) => MapEntry(k.toString(), v)),
      };

  DailyRecord copyWith({
    int? wordsStudied,
    int? quizzesTaken,
    int? correctCount,
    int? totalQuizCount,
    Map<int, int>? levelStudied,
  }) =>
      DailyRecord(
        dateStr: dateStr,
        wordsStudied: wordsStudied ?? this.wordsStudied,
        quizzesTaken: quizzesTaken ?? this.quizzesTaken,
        correctCount: correctCount ?? this.correctCount,
        totalQuizCount: totalQuizCount ?? this.totalQuizCount,
        levelStudied: levelStudied ?? this.levelStudied,
      );

  int get accuracy => totalQuizCount == 0 ? 0 : (correctCount / totalQuizCount * 100).round();
}
