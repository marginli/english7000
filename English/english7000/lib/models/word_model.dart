class WordModel {
  final int id;
  final String word;
  final String zhMeaning;
  final String enSentence;
  final String zhSentence;
  final int level;
  final String pos;
  String status; // 'unseen' | 'learning' | 'mastered'
  bool bookmarked;
  int wrongCount;
  String? nextReviewDate;
  int srsInterval;
  int srsRepetitions;
  double srsEasiness;

  WordModel({
    required this.id,
    required this.word,
    required this.zhMeaning,
    required this.enSentence,
    required this.zhSentence,
    required this.level,
    required this.pos,
    this.status = 'unseen',
    this.bookmarked = false,
    this.wrongCount = 0,
    this.nextReviewDate,
    this.srsInterval = 1,
    this.srsRepetitions = 0,
    this.srsEasiness = 2.5,
  });

  factory WordModel.fromJson(Map<String, dynamic> json) {
    return WordModel(
      id: json['id'] as int,
      word: json['word'] as String,
      zhMeaning: json['zh_meaning'] as String? ?? '',
      enSentence: json['en_sentence'] as String? ?? '',
      zhSentence: json['zh_sentence'] as String? ?? '',
      level: json['level'] as int? ?? 1,
      pos: json['pos'] as String? ?? 'n.',
      status: json['status'] as String? ?? 'unseen',
      bookmarked: json['bookmarked'] as bool? ?? false,
      wrongCount: json['wrong_count'] as int? ?? 0,
      nextReviewDate: json['nextReviewDate'] as String?,
      srsInterval: json['srsInterval'] as int? ?? 1,
      srsRepetitions: json['srsRepetitions'] as int? ?? 0,
      srsEasiness: (json['srsEasiness'] as num?)?.toDouble() ?? 2.5,
    );
  }

  Map<String, dynamic> toProgressJson() {
    return {
      'status': status,
      'bookmarked': bookmarked,
      'wrong_count': wrongCount,
      'nextReviewDate': nextReviewDate,
      'srsInterval': srsInterval,
      'srsRepetitions': srsRepetitions,
      'srsEasiness': srsEasiness,
    };
  }

  WordModel copyWith({
    String? status,
    bool? bookmarked,
    int? wrongCount,
    String? nextReviewDate,
    int? srsInterval,
    int? srsRepetitions,
    double? srsEasiness,
  }) {
    return WordModel(
      id: id,
      word: word,
      zhMeaning: zhMeaning,
      enSentence: enSentence,
      zhSentence: zhSentence,
      level: level,
      pos: pos,
      status: status ?? this.status,
      bookmarked: bookmarked ?? this.bookmarked,
      wrongCount: wrongCount ?? this.wrongCount,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      srsInterval: srsInterval ?? this.srsInterval,
      srsRepetitions: srsRepetitions ?? this.srsRepetitions,
      srsEasiness: srsEasiness ?? this.srsEasiness,
    );
  }
}
