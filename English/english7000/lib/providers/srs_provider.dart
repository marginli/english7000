import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word_model.dart';
import '../utils/srs_algorithm.dart';
import 'vocab_provider.dart';
import 'level_provider.dart';

const _kSrsData = 'srs_data_v2';

class SrsNotifier extends StateNotifier<Map<String, Map<String, dynamic>>> {
  final Ref _ref;

  SrsNotifier(this._ref) : super({}) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSrsData);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = decoded.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)));
    } catch (_) {}
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    // Only persist words with SRS data (lightweight for 7000 words)
    await prefs.setString(_kSrsData, jsonEncode(state));
  }

  Future<void> rateWord(WordModel word, int rating) async {
    final current = state[word.id.toString()];
    final interval = (current?['srs_interval'] as int?) ?? word.srsInterval;
    final repetitions = (current?['srs_repetitions'] as int?) ?? word.srsRepetitions;
    final easiness = (current?['srs_easiness'] as num?)?.toDouble() ?? word.srsEasiness;

    final result = SrsAlgorithm.calculate(
      rating: rating,
      interval: interval,
      repetitions: repetitions,
      easiness: easiness,
    );

    final newData = {
      'next_review_date': SrsAlgorithm.formatDate(result.nextReviewDate),
      'srs_interval': result.interval,
      'srs_repetitions': result.repetitions,
      'srs_easiness': result.easiness,
    };

    state = Map.from(state)..[word.id.toString()] = newData;
    await _persist();

    _ref.read(vocabProvider.notifier).updateSrsData(
          word.id,
          nextReviewDate: SrsAlgorithm.formatDate(result.nextReviewDate),
          srsInterval: result.interval,
          srsRepetitions: result.repetitions,
          srsEasiness: result.easiness,
        );
  }

  Map<String, dynamic>? getSrsData(int wordId) => state[wordId.toString()];
}

final srsProvider =
    StateNotifierProvider<SrsNotifier, Map<String, Map<String, dynamic>>>(
  (ref) => SrsNotifier(ref),
);

// All words due for SRS review today
final todayDueSrsWordsProvider = Provider<List<WordModel>>((ref) {
  final words = ref.watch(allWordsProvider);
  final srsData = ref.watch(srsProvider);

  return words.where((w) {
    final data = srsData[w.id.toString()];
    final nextReview = data?['next_review_date'] as String?;
    return SrsAlgorithm.isDue(nextReview ?? w.nextReviewDate);
  }).toList();
});

// Due SRS words filtered by currently selected levels
final levelDueSrsWordsProvider = Provider<List<WordModel>>((ref) {
  final dueWords = ref.watch(todayDueSrsWordsProvider);
  final selectedLevels = ref.watch(levelSelectionProvider);
  return dueWords.where((w) => selectedLevels.contains(w.level)).toList();
});

// Due count by level (for SRS home display)
final dueSrsByLevelProvider = Provider<Map<int, int>>((ref) {
  final dueWords = ref.watch(todayDueSrsWordsProvider);
  final result = <int, int>{};
  for (final w in dueWords) {
    result[w.level] = (result[w.level] ?? 0) + 1;
  }
  return result;
});

final dueSrsCountProvider = Provider<int>((ref) {
  return ref.watch(levelDueSrsWordsProvider).length;
});
