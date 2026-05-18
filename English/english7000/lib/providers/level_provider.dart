import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word_model.dart';
import 'vocab_provider.dart';

// Level color mapping
const levelColors = {
  1: 0xFF4CAF50, // Green - 基礎
  2: 0xFF00BCD4, // Cyan - 初級
  3: 0xFF2196F3, // Blue - 中初級
  4: 0xFFFF9800, // Orange - 中級
  5: 0xFFF44336, // Red - 中高級
  6: 0xFF9C27B0, // Purple - 高級
};

const levelNames = {
  1: '基礎',
  2: '初級',
  3: '中初級',
  4: '中級',
  5: '中高級',
  6: '高級',
};

// Currently selected levels (Set of level numbers 1-6)
class LevelSelectionNotifier extends StateNotifier<Set<int>> {
  LevelSelectionNotifier() : super({1});

  void selectSingle(int level) => state = {level};

  void toggleLevel(int level) {
    final next = Set<int>.from(state);
    if (next.contains(level)) {
      if (next.length > 1) next.remove(level);
    } else {
      next.add(level);
    }
    state = next;
  }

  void selectAll() => state = {1, 2, 3, 4, 5, 6};

  bool isSelected(int level) => state.contains(level);

  String get label {
    if (state.length == 6) return '全部 Level';
    if (state.length == 1) return 'Level ${state.first}';
    final sorted = state.toList()..sort();
    return 'Level ${sorted.join('+')}';
  }
}

final levelSelectionProvider =
    StateNotifierProvider<LevelSelectionNotifier, Set<int>>(
  (_) => LevelSelectionNotifier(),
);

// Stats per level
class LevelStats {
  final int level;
  final int total;
  final int mastered;
  final int learning;
  final int unseen;

  const LevelStats({
    required this.level,
    required this.total,
    required this.mastered,
    required this.learning,
    required this.unseen,
  });

  double get masteredPct => total == 0 ? 0 : mastered / total;
  double get progressPct => total == 0 ? 0 : (mastered + learning) / total;
  bool get isCleared => total > 0 && mastered == total;
}

final levelStatsProvider = Provider.family<LevelStats, int>((ref, level) {
  final words = ref.watch(allWordsProvider);
  final levelWords = words.where((w) => w.level == level).toList();
  return LevelStats(
    level: level,
    total: levelWords.length,
    mastered: levelWords.where((w) => w.status == 'mastered').length,
    learning: levelWords.where((w) => w.status == 'learning').length,
    unseen: levelWords.where((w) => w.status == 'unseen').length,
  );
});

// All stats together
final allLevelStatsProvider = Provider<List<LevelStats>>((ref) {
  return List.generate(6, (i) => ref.watch(levelStatsProvider(i + 1)));
});

// Filtered words for selected levels
final filteredWordsProvider = Provider<List<WordModel>>((ref) {
  final words = ref.watch(allWordsProvider);
  final selectedLevels = ref.watch(levelSelectionProvider);
  return words.where((w) => selectedLevels.contains(w.level)).toList();
});

// Last visited level (persisted)
final lastLevelProvider = StateNotifierProvider<LastLevelNotifier, int>(
  (_) => LastLevelNotifier(),
);

class LastLevelNotifier extends StateNotifier<int> {
  LastLevelNotifier() : super(1) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getInt('last_level') ?? 1;
  }

  Future<void> save(int level) async {
    state = level;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('last_level', level);
  }
}
