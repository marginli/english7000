import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word_model.dart';
import '../repositories/word_repository.dart';

const _kStatus = 'word_status_v2';
const _kBookmark = 'word_bookmarks_v2';
const _kWrongCount = 'word_wrong_counts_v2';
const _kSrs = 'word_srs_v2';
const _kStreak = 'streak_data';
const _kDailyGoal = 'daily_goal';
const _kLastStudyDate = 'last_study_date';
const _kTodayCount = 'today_count';

final sharedPreferencesProvider = FutureProvider<SharedPreferences>((_) async {
  return SharedPreferences.getInstance();
});

// All words loaded from JSON (source of truth)
final wordListProvider = FutureProvider<List<WordModel>>((ref) async {
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  final words = await WordRepository.loadAll();
  _applyPersistedState(words, prefs);
  return words;
});

void _applyPersistedState(List<WordModel> words, SharedPreferences prefs) {
  final statusMap = _decodeMap(prefs.getString(_kStatus));
  final bookmarks = _decodeSet(prefs.getString(_kBookmark));
  final wrongMap = _decodeIntMap(prefs.getString(_kWrongCount));
  final srsMap = _decodeSrsMap(prefs.getString(_kSrs));

  for (final w in words) {
    final key = w.id.toString();
    if (statusMap.containsKey(key)) w.status = statusMap[key]!;
    w.bookmarked = bookmarks.contains(key);
    w.wrongCount = wrongMap[key] ?? 0;
    if (srsMap.containsKey(key)) {
      final srs = srsMap[key]!;
      w.nextReviewDate = srs['nextReviewDate'] as String?;
      w.srsInterval = (srs['srsInterval'] as int?) ?? 1;
      w.srsRepetitions = (srs['srsRepetitions'] as int?) ?? 0;
      w.srsEasiness = (srs['srsEasiness'] as num?)?.toDouble() ?? 2.5;
    }
  }
}

// Mutable vocab state
class VocabNotifier extends Notifier<AsyncValue<List<WordModel>>> {
  @override
  AsyncValue<List<WordModel>> build() {
    ref.watch(wordListProvider).whenData((words) => state = AsyncData(words));
    return ref.watch(wordListProvider);
  }

  Future<void> _save(List<WordModel> words) async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    // Only store words with non-default state (lightweight storage for 7000 words)
    final statusMap = <String, String>{};
    final bookmarks = <String>[];
    final wrongMap = <String, int>{};
    final srsMap = <String, Map<String, dynamic>>{};

    for (final w in words) {
      final key = w.id.toString();
      if (w.status != 'unseen') statusMap[key] = w.status;
      if (w.bookmarked) bookmarks.add(key);
      if (w.wrongCount > 0) wrongMap[key] = w.wrongCount;
      if (w.nextReviewDate != null) {
        srsMap[key] = {
          'nextReviewDate': w.nextReviewDate,
          'srsInterval': w.srsInterval,
          'srsRepetitions': w.srsRepetitions,
          'srsEasiness': w.srsEasiness,
        };
      }
    }

    await prefs.setString(_kStatus, jsonEncode(statusMap));
    await prefs.setString(_kBookmark, jsonEncode(bookmarks));
    await prefs.setString(_kWrongCount, jsonEncode(wrongMap));
    await prefs.setString(_kSrs, jsonEncode(srsMap));
  }

  void _update(int id, WordModel Function(WordModel) updater) {
    state.whenData((words) {
      final idx = words.indexWhere((w) => w.id == id);
      if (idx == -1) return;
      final updated = List<WordModel>.from(words);
      updated[idx] = updater(words[idx]);
      state = AsyncData(updated);
      _save(updated);
    });
  }

  void setStatus(int id, String status) =>
      _update(id, (w) => w.copyWith(status: status));

  void toggleBookmark(int id) =>
      _update(id, (w) => w.copyWith(bookmarked: !w.bookmarked));

  void incrementWrong(int id) =>
      _update(id, (w) => w.copyWith(wrongCount: w.wrongCount + 1));

  void clearWrong(int id) =>
      _update(id, (w) => w.copyWith(wrongCount: 0));

  void updateSrsData(int id, {
    required String nextReviewDate,
    required int srsInterval,
    required int srsRepetitions,
    required double srsEasiness,
  }) =>
      _update(id, (w) => w.copyWith(
            nextReviewDate: nextReviewDate,
            srsInterval: srsInterval,
            srsRepetitions: srsRepetitions,
            srsEasiness: srsEasiness,
          ));
}

final vocabProvider =
    NotifierProvider<VocabNotifier, AsyncValue<List<WordModel>>>(VocabNotifier.new);

// Convenience: all words as flat list (for level_provider to filter)
final allWordsProvider = Provider<List<WordModel>>((ref) {
  return ref.watch(vocabProvider).maybeWhen(
        data: (words) => words,
        orElse: () => [],
      );
});

// Stats
final statsProvider = Provider<({int unseen, int learning, int mastered})>((ref) {
  return ref.watch(vocabProvider).maybeWhen(
        data: (words) => (
          unseen: words.where((w) => w.status == 'unseen').length,
          learning: words.where((w) => w.status == 'learning').length,
          mastered: words.where((w) => w.status == 'mastered').length,
        ),
        orElse: () => (unseen: 0, learning: 0, mastered: 0),
      );
});

// Bookmarked words
final bookmarkedWordsProvider = Provider<List<WordModel>>((ref) {
  return ref.watch(allWordsProvider)
      .where((w) => w.bookmarked)
      .toList();
});

// Wrong words sorted by wrong count
final wrongWordsProvider = Provider<List<WordModel>>((ref) {
  return ref.watch(allWordsProvider)
      .where((w) => w.wrongCount > 0)
      .toList()
    ..sort((a, b) => b.wrongCount.compareTo(a.wrongCount));
});

// Search
final searchQueryProvider = StateProvider<String>((_) => '');
final posFilterProvider = StateProvider<String>((_) => '');

// Daily goal & streak
final dailyGoalProvider = StateNotifierProvider<DailyGoalNotifier, int>(
  (_) => DailyGoalNotifier(),
);

class DailyGoalNotifier extends StateNotifier<int> {
  DailyGoalNotifier() : super(20) {
    _load();
  }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getInt(_kDailyGoal) ?? 20;
  }
  Future<void> setGoal(int goal) async {
    state = goal;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kDailyGoal, goal);
  }
}

final streakProvider =
    StateNotifierProvider<StreakNotifier, ({int streak, int todayCount})>(
  (_) => StreakNotifier(),
);

class StreakNotifier extends StateNotifier<({int streak, int todayCount})> {
  StreakNotifier() : super((streak: 0, todayCount: 0)) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = _compute(prefs);
  }

  ({int streak, int todayCount}) _compute(SharedPreferences prefs) {
    final today = _dateStr(DateTime.now());
    final last = prefs.getString(_kLastStudyDate) ?? '';
    final yesterday = _dateStr(DateTime.now().subtract(const Duration(days: 1)));
    int streak = prefs.getInt(_kStreak) ?? 0;
    int todayCount = prefs.getInt(_kTodayCount) ?? 0;
    if (last != today) {
      todayCount = 0;
      if (last != yesterday) streak = 0;
    }
    return (streak: streak, todayCount: todayCount);
  }

  Future<void> recordStudy() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dateStr(DateTime.now());
    final last = prefs.getString(_kLastStudyDate) ?? '';
    final yesterday = _dateStr(DateTime.now().subtract(const Duration(days: 1)));
    int streak = prefs.getInt(_kStreak) ?? 0;
    int todayCount = last == today ? (prefs.getInt(_kTodayCount) ?? 0) + 1 : 1;
    if (last != today) streak = (last == yesterday) ? streak + 1 : 1;
    await prefs.setString(_kLastStudyDate, today);
    await prefs.setInt(_kStreak, streak);
    await prefs.setInt(_kTodayCount, todayCount);
    state = (streak: streak, todayCount: todayCount);
  }

  String _dateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// Helpers
Map<String, String> _decodeMap(String? raw) {
  if (raw == null) return {};
  return Map<String, String>.from(jsonDecode(raw) as Map);
}

Set<String> _decodeSet(String? raw) {
  if (raw == null) return {};
  return Set<String>.from(jsonDecode(raw) as List);
}

Map<String, int> _decodeIntMap(String? raw) {
  if (raw == null) return {};
  return (jsonDecode(raw) as Map).map((k, v) => MapEntry(k as String, v as int));
}

Map<String, Map<String, dynamic>> _decodeSrsMap(String? raw) {
  if (raw == null) return {};
  return (jsonDecode(raw) as Map).map(
    (k, v) => MapEntry(k as String, Map<String, dynamic>.from(v as Map)),
  );
}
