import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/achievement.dart';
import 'vocab_provider.dart';
import 'level_provider.dart';

const _kAchievements = 'unlocked_achievements_v2';

class AchievementNotifier extends StateNotifier<List<Achievement>> {
  final Ref _ref;

  AchievementNotifier(this._ref) : super(List.from(allAchievements)) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kAchievements) ?? [];
    final unlockedSet = <String, String>{};
    for (final entry in raw) {
      final parts = entry.split('|');
      if (parts.length == 2) unlockedSet[parts[0]] = parts[1];
    }
    state = allAchievements.map((a) {
      final dateStr = unlockedSet[a.id];
      if (dateStr != null) {
        try { return a.copyWithUnlocked(DateTime.parse(dateStr)); } catch (_) {}
      }
      return a;
    }).toList();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final entries = state
        .where((a) => a.isUnlocked)
        .map((a) => '${a.id}|${a.unlockedAt!.toIso8601String()}')
        .toList();
    await prefs.setStringList(_kAchievements, entries);
  }

  Future<Achievement?> _unlock(String id) async {
    final existing = state.firstWhere((a) => a.id == id, orElse: () => Achievement(id: '', name: '', description: '', iconData: allAchievements[0].iconData));
    if (existing.id.isEmpty || existing.isUnlocked) return null;
    final now = DateTime.now();
    state = state.map((a) => a.id == id ? a.copyWithUnlocked(now) : a).toList();
    await _persist();
    return state.firstWhere((a) => a.id == id);
  }

  Future<List<Achievement>> checkAchievements() async {
    final words = _ref.read(allWordsProvider);
    final streak = _ref.read(streakProvider);
    final masteredCount = words.where((w) => w.status == 'mastered').length;
    final bookmarkCount = words.where((w) => w.bookmarked).length;

    final newlyUnlocked = <Achievement>[];

    final checks = <String, bool Function()>{
      'streak_3': () => streak.streak >= 3,
      'streak_7': () => streak.streak >= 7,
      'streak_30': () => streak.streak >= 30,
      'mastered_10': () => masteredCount >= 10,
      'mastered_100': () => masteredCount >= 100,
      'mastered_500': () => masteredCount >= 500,
      'mastered_1000': () => masteredCount >= 1000,
      'mastered_3500': () => masteredCount >= 3500,
      'mastered_7000': () => masteredCount >= 7000,
      'bookmark_50': () => bookmarkCount >= 50,
    };

    // Level clear checks
    for (int level = 1; level <= 6; level++) {
      final stats = _ref.read(levelStatsProvider(level));
      checks['level${level}_clear'] = () => stats.isCleared;
    }

    // All clear
    checks['all_clear'] = () {
      return List.generate(6, (i) => _ref.read(levelStatsProvider(i + 1)))
          .every((s) => s.isCleared);
    };

    for (final entry in checks.entries) {
      if (!isUnlocked(entry.key) && entry.value()) {
        final a = await _unlock(entry.key);
        if (a != null) newlyUnlocked.add(a);
      }
    }

    return newlyUnlocked;
  }

  Future<List<Achievement>> recordQuizCompletion({required int correct, required int total}) async {
    final newlyUnlocked = <Achievement>[];
    final a1 = await _unlock('first_quiz');
    if (a1 != null) newlyUnlocked.add(a1);
    if (total >= 10 && correct == total) {
      final a2 = await _unlock('perfect_quiz');
      if (a2 != null) newlyUnlocked.add(a2);
    }
    return newlyUnlocked;
  }

  Future<List<Achievement>> recordCrossLevelChallenge() async {
    final a = await _unlock('cross_level');
    return a != null ? [a] : [];
  }

  bool isUnlocked(String id) => state.any((a) => a.id == id && a.isUnlocked);
}

final achievementProvider =
    StateNotifierProvider<AchievementNotifier, List<Achievement>>(
  (ref) => AchievementNotifier(ref),
);
