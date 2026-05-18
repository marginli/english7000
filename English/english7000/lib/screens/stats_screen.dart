import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/vocab_provider.dart';
import '../providers/level_provider.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final streak = ref.watch(streakProvider);
    final dailyGoal = ref.watch(dailyGoalProvider);
    final total = stats.unseen + stats.learning + stats.mastered;

    return Scaffold(
      appBar: AppBar(title: const Text('學習統計')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Streak & goal row
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.local_fire_department,
                    iconColor: Colors.orange,
                    title: '連續學習',
                    value: '${streak.streak} 天',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.today,
                    iconColor: Colors.blue,
                    title: '今日學習',
                    value: '${streak.todayCount} / $dailyGoal',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Today progress bar
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('今日目標進度'),
                        Text('${(streak.todayCount / dailyGoal * 100).clamp(0, 100).toStringAsFixed(0)}%'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (streak.todayCount / dailyGoal).clamp(0.0, 1.0),
                        minHeight: 10,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation(Colors.blue),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Pie chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('學習進度分布',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: total == 0
                          ? const Center(child: Text('尚無學習資料'))
                          : PieChart(
                              PieChartData(
                                sectionsSpace: 2,
                                centerSpaceRadius: 40,
                                sections: [
                                  if (stats.mastered > 0)
                                    _pieSection(
                                      value: stats.mastered.toDouble(),
                                      color: Colors.green,
                                      title: '熟練\n${stats.mastered}',
                                    ),
                                  if (stats.learning > 0)
                                    _pieSection(
                                      value: stats.learning.toDouble(),
                                      color: Colors.orange,
                                      title: '複習中\n${stats.learning}',
                                    ),
                                  if (stats.unseen > 0)
                                    _pieSection(
                                      value: stats.unseen.toDouble(),
                                      color: Colors.grey.shade400,
                                      title: '未學習\n${stats.unseen}',
                                    ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 12),
                    // Legend
                    Wrap(
                      spacing: 16,
                      children: [
                        _LegendDot(color: Colors.green, label: '已熟練 ${stats.mastered}'),
                        _LegendDot(color: Colors.orange, label: '複習中 ${stats.learning}'),
                        _LegendDot(color: Colors.grey.shade400, label: '未學習 ${stats.unseen}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Summary cards
            Row(
              children: [
                Expanded(child: _StatCard(
                  icon: Icons.check_circle,
                  iconColor: Colors.green,
                  title: '已熟練',
                  value: '${stats.mastered}',
                )),
                const SizedBox(width: 8),
                Expanded(child: _StatCard(
                  icon: Icons.loop,
                  iconColor: Colors.orange,
                  title: '複習中',
                  value: '${stats.learning}',
                )),
                const SizedBox(width: 8),
                Expanded(child: _StatCard(
                  icon: Icons.radio_button_unchecked,
                  iconColor: Colors.grey,
                  title: '未學習',
                  value: '${stats.unseen}',
                )),
              ],
            ),
            const SizedBox(height: 12),
            // Level progress horizontal bars (new feature)
            _LevelProgressChart(),
            const SizedBox(height: 12),
            // POS Distribution Bar Chart
            _PosDistributionChart(),
            const SizedBox(height: 12),
            // Daily goal setting
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _DailyGoalSetter(),
              ),
            ),
            const SizedBox(height: 12),
            // Navigation buttons row
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.emoji_events),
                    label: const Text('我的成就'),
                    onPressed: () => context.push('/achievements'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('學習日曆'),
                    onPressed: () => context.push('/calendar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.share),
              label: const Text('分享進度'),
              onPressed: () => context.push('/share-card'),
            ),
          ],
        ),
      ),
    );
  }

  PieChartSectionData _pieSection({
    required double value,
    required Color color,
    required String title,
  }) =>
      PieChartSectionData(
        value: value,
        color: color,
        title: title,
        titleStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        radius: 70,
      );
}

// ── Level Progress Chart ───────────────────────────────────────────────────────
class _LevelProgressChart extends ConsumerWidget {
  static const _levelNames = {
    1: '基礎', 2: '初級', 3: '中初級', 4: '中級', 5: '中高級', 6: '高級'
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allStats = ref.watch(allLevelStatsProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('各 Level 進度', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...allStats.map((s) {
              final color = Color(levelColors[s.level]!);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8, height: 8,
                          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'L${s.level} ${_levelNames[s.level]}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Text(
                          '${s.mastered}/${s.total}',
                          style: TextStyle(fontSize: 11, color: color),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${(s.masteredPct * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: s.masteredPct,
                        backgroundColor: color.withOpacity(0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ── POS Distribution Chart ─────────────────────────────────────────────────────
class _PosDistributionChart extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(vocabProvider).valueOrNull ?? [];
    if (words.isEmpty) return const SizedBox.shrink();

    // Count by POS
    final posCounts = <String, int>{};
    final posMastered = <String, int>{};

    for (final w in words) {
      posCounts[w.pos] = (posCounts[w.pos] ?? 0) + 1;
      if (w.status == 'mastered') {
        posMastered[w.pos] = (posMastered[w.pos] ?? 0) + 1;
      }
    }

    final posList = posCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (posList.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('詞性分布', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...posList.map((entry) {
              final total = entry.value;
              final mastered = posMastered[entry.key] ?? 0;
              final ratio = total == 0 ? 0.0 : mastered / total;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: Text(entry.key,
                          style: const TextStyle(
                              fontSize: 12, fontStyle: FontStyle.italic)),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Container(
                            height: 18,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor:
                                total / (posList.first.value),
                            child: Container(
                              height: 18,
                              decoration: BoxDecoration(
                                color: Colors.blue.shade200,
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: ratio * total / posList.first.value,
                            child: Container(
                              height: 18,
                              decoration: BoxDecoration(
                                color: Colors.green.shade500,
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 60,
                      child: Text(
                        '$mastered/$total',
                        style: const TextStyle(fontSize: 11),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Row(
              children: [
                _LegendDot(color: Colors.blue.shade200, label: '全部'),
                const SizedBox(width: 12),
                _LegendDot(color: Colors.green.shade500, label: '已熟練'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(height: 4),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text(title,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12, height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      );
}

class _DailyGoalSetter extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(dailyGoalProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('每日學習目標：$goal 個單字',
            style: Theme.of(context).textTheme.titleSmall),
        Slider(
          value: goal.toDouble(),
          min: 5,
          max: 50,
          divisions: 9,
          label: goal.toString(),
          onChanged: (v) =>
              ref.read(dailyGoalProvider.notifier).setGoal(v.round()),
        ),
      ],
    );
  }
}
