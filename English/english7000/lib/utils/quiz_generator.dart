import 'dart:math';
import '../models/word_model.dart';

enum QuizType { enToZh, zhToEn, fillBlank }

class QuizQuestion {
  final WordModel word;
  final QuizType type;
  final String question;
  final List<String> choices; // 4 options
  final int correctIndex;

  const QuizQuestion({
    required this.word,
    required this.type,
    required this.question,
    required this.choices,
    required this.correctIndex,
  });
}

class QuizGenerator {
  static final _rng = Random();

  static List<QuizQuestion> generate({
    required List<WordModel> pool,
    required int count,
    List<QuizType>? types,
  }) {
    final availableTypes = types ?? QuizType.values;
    final shuffled = List<WordModel>.from(pool)..shuffle(_rng);
    final targets = shuffled.take(count).toList();

    return targets.map((w) {
      final type = availableTypes[_rng.nextInt(availableTypes.length)];
      return _buildQuestion(w, type, pool);
    }).toList();
  }

  static QuizQuestion _buildQuestion(
      WordModel word, QuizType type, List<WordModel> pool) {
    switch (type) {
      case QuizType.enToZh:
        return _enToZh(word, pool);
      case QuizType.zhToEn:
        return _zhToEn(word, pool);
      case QuizType.fillBlank:
        return _fillBlank(word, pool);
    }
  }

  // Type 1: English → Chinese
  static QuizQuestion _enToZh(WordModel word, List<WordModel> pool) {
    final distractors = _pickDistractors(
        pool, word, 3, (w) => w.zhMeaning);
    final correctAnswer = word.zhMeaning;
    final allChoices = [...distractors, correctAnswer]..shuffle(_rng);
    return QuizQuestion(
      word: word,
      type: QuizType.enToZh,
      question: word.word,
      choices: allChoices,
      correctIndex: allChoices.indexOf(correctAnswer),
    );
  }

  // Type 2: Chinese → English
  static QuizQuestion _zhToEn(WordModel word, List<WordModel> pool) {
    final distractors = _pickDistractors(pool, word, 3, (w) => w.word);
    final correctAnswer = word.word;
    final allChoices = [...distractors, correctAnswer]..shuffle(_rng);
    return QuizQuestion(
      word: word,
      type: QuizType.zhToEn,
      question: word.zhMeaning,
      choices: allChoices,
      correctIndex: allChoices.indexOf(correctAnswer),
    );
  }

  // Type 3: Fill blank in English sentence
  static QuizQuestion _fillBlank(WordModel word, List<WordModel> pool) {
    final blank = word.enSentence.replaceFirst(
      RegExp(word.word, caseSensitive: false),
      '______',
    );
    final distractors = _pickDistractors(pool, word, 3, (w) => w.word);
    final correctAnswer = word.word;
    final allChoices = [...distractors, correctAnswer]..shuffle(_rng);
    return QuizQuestion(
      word: word,
      type: QuizType.fillBlank,
      question: blank,
      choices: allChoices,
      correctIndex: allChoices.indexOf(correctAnswer),
    );
  }

  static List<String> _pickDistractors(
    List<WordModel> pool,
    WordModel exclude,
    int count,
    String Function(WordModel) extract,
  ) {
    final candidates = pool
        .where((w) => w.id != exclude.id)
        .map(extract)
        .where((s) => s.isNotEmpty)
        .toList()
      ..shuffle(_rng);
    return candidates.take(count).toList();
  }
}
