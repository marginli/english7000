import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/level_provider.dart';
import '../providers/vocab_provider.dart';

class LevelSelectScreen extends ConsumerStatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  ConsumerState<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends ConsumerState<LevelSelectScreen> {
  bool _multiSelectMode = false;

  static const _levelDescriptions = {
    1: '基礎',
    2: '初級',
    3: '中初級',
    4: '中級',
    5: '中高級',
    6: '高級',
  };

  void _enterSingleLevel(int level) {
    ref.read(levelSelectionProvider.notifier).selectSingle(level);
    ref.read(lastLevelProvider.notifier).save(level);
    context.go('/words');
  }

  void _startMultiLevel() {
    final selected = ref.read(levelSelectionProvider);
    if (selected.isEmpty) return;
    context.go('/words');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vocabAsync = ref.watch(vocabProvider);
    final selectedLevels = ref.watch(levelSelectionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('English 7000', style: TextStyle(fontWeight: FontWeight.bold)),
            vocabAsync.whenData((words) => Text(
                  '共 ${words.length} 個單字',
                  style: const TextStyle(fontSize: 12),
                )).valueOrNull ??
                const SizedBox.shrink(),
          ],
        ),
        actions: [
          if (_multiSelectMode) ...[
            TextButton(
              onPressed: () => ref.read(levelSelectionProvider.notifier).selectAll(),
              child: const Text('全選'),
            ),
            FilledButton.icon(
              onPressed: selectedLevels.isNotEmpty ? _startMultiLevel : null,
              icon: const Icon(Icons.play_arrow, size: 16),
              label: Text('開始 (${selectedLevels.length})'),
            ),
            const SizedBox(width: 8),
          ] else ...[
            IconButton(
              tooltip: '多選 Level',
              icon: const Icon(Icons.checklist),
              onPressed: () => setState(() => _multiSelectMode = true),
            ),
            TextButton(
              onPressed: () {
                ref.read(levelSelectionProvider.notifier).selectAll();
                context.go('/words');
              },
              child: const Text('全部'),
            ),
          ],
        ],
      ),
      body: vocabAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('載入失敗: $e')),
        data: (_) => Column(
          children: [
            if (_multiSelectMode)
              Container(
                width: double.infinity,
                color: theme.colorScheme.tertiaryContainer,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 14),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '長按選取多個 Level，再點「開始」進入混合學習',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _multiSelectMode = false),
                      child: const Text('取消'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: 6,
                  itemBuilder: (context, i) {
                    final level = i + 1;
                    return _LevelCard(
                      level: level,
                      description: _levelDescriptions[level]!,
                      isSelected: _multiSelectMode && selectedLevels.contains(level),
                      multiSelectMode: _multiSelectMode,
                      onTap: () {
                        if (_multiSelectMode) {
                          ref.read(levelSelectionProvider.notifier).toggleLevel(level);
                        } else {
                          _enterSingleLevel(level);
                        }
                      },
                      onLongPress: () {
                        setState(() => _multiSelectMode = true);
                        ref.read(levelSelectionProvider.notifier).selectSingle(level);
                      },
                    );
                  },
                ),
              ),
            ),
            _OverallProgressBar(),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends ConsumerWidget {
  final int level;
  final String description;
  final bool isSelected;
  final bool multiSelectMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _LevelCard({
    required this.level,
    required this.description,
    required this.isSelected,
    required this.multiSelectMode,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(levelStatsProvider(level));
    final color = Color(levelColors[level]!);
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isSelected ? color.withOpacity(0.15) : theme.colorScheme.surface,
          border: Border.all(
            color: isSelected ? color : color.withOpacity(0.4),
            width: isSelected ? 2.5 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.12),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Level $level',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (stats.isCleared)
                    const Icon(Icons.check_circle, color: Colors.green, size: 18)
                  else if (multiSelectMode && isSelected)
                    Icon(Icons.check_circle, color: color, size: 18),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
              const Spacer(),
              if (stats.total > 0) ...[
                Row(
                  children: [
                    Text(
                      '${stats.mastered}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: color,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      ' / ${stats.total}',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.45),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: stats.masteredPct,
                    backgroundColor: color.withOpacity(0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 7,
                  ),
                ),
              ] else
                const Text('載入中...', style: TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverallProgressBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allStats = ref.watch(allLevelStatsProvider);
    final total = allStats.fold(0, (s, e) => s + e.total);
    final mastered = allStats.fold(0, (s, e) => s + e.mastered);
    if (total == 0) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '整體進度：$mastered / $total',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Text(
                '${(mastered / total * 100).toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Row(
              children: allStats.map((s) {
                final color = Color(levelColors[s.level]!);
                return Expanded(
                  flex: s.total,
                  child: LinearProgressIndicator(
                    value: s.masteredPct,
                    backgroundColor: color.withOpacity(0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 10,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
