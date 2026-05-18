import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/word_model.dart';
import '../providers/srs_provider.dart';
import '../providers/level_provider.dart';
import '../providers/tts_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/srs_algorithm.dart';
import '../widgets/flip_card.dart';

class SrsScreen extends ConsumerWidget {
  const SrsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dueWords = ref.watch(levelDueSrsWordsProvider);
    final dueSrsByLevel = ref.watch(dueSrsByLevelProvider);
    // Limit to max 50 for a single session
    final sessionWords = dueWords.take(50).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('SRS 今日複習')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.psychology, size: 72, color: Colors.deepPurple),
              const SizedBox(height: 16),
              Text(
                '今日待複習',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                '${sessionWords.length} 個單字',
                style: Theme.of(context)
                    .textTheme
                    .displaySmall
                    ?.copyWith(
                        color: Colors.deepPurple, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                sessionWords.isEmpty
                    ? '今天所有單字都已複習完畢！'
                    : '根據記憶曲線，這些單字需要複習',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              // Level distribution of due words
              if (dueSrsByLevel.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: dueSrsByLevel.entries.map((e) {
                    final color = Color(levelColors[e.key]!);
                    return Chip(
                      label: Text('L${e.key}: ${e.value}',
                          style: const TextStyle(fontSize: 11)),
                      backgroundColor: color.withOpacity(0.15),
                      side: BorderSide(color: color.withOpacity(0.5)),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 32),
              if (sessionWords.isNotEmpty)
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('開始 SRS 複習'),
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.deepPurple),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            _SrsSession(words: sessionWords),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 12),
              // Info card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('關於 SRS',
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      const Text(
                        '間隔重複系統（SM-2 演算法）根據您的記憶狀況，'
                        '自動計算每個單字的最佳複習時間。\n\n'
                        '• 評分 0-2：重置，明天再複習\n'
                        '• 評分 3-5：延長間隔，減少複習頻率\n'
                        '• 評分越高，下次複習間隔越長',
                        style: TextStyle(fontSize: 13, height: 1.6),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── SRS Session ───────────────────────────────────────────────────────────────
class _SrsSession extends ConsumerStatefulWidget {
  final List<WordModel> words;
  const _SrsSession({required this.words});

  @override
  ConsumerState<_SrsSession> createState() => _SrsSessionState();
}

class _SrsSessionState extends ConsumerState<_SrsSession> {
  int _index = 0;
  bool _isFlipped = false;
  final List<int> _ratings = [];

  WordModel get _current => widget.words[_index];
  bool get _isLast => _index >= widget.words.length - 1;

  void _flip() => setState(() => _isFlipped = !_isFlipped);

  void _autoSpeak() {
    final settings = ref.read(settingsProvider);
    if (settings.ttsAutoSpeak) {
      ref.read(ttsServiceProvider).speak(_current.word);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSpeak());
  }

  Future<void> _rate(int rating) async {
    _ratings.add(rating);
    await ref.read(srsProvider.notifier).rateWord(_current, rating);

    if (_isLast) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _SrsResult(
            total: widget.words.length,
            ratings: _ratings,
          ),
        ),
      );
      return;
    }

    setState(() {
      _index++;
      _isFlipped = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSpeak());
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(ttsSettingsApplierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('SRS ${_index + 1} / ${widget.words.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / widget.words.length,
            color: Colors.deepPurple,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _flip,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: FlipCard(
                  isFlipped: _isFlipped,
                  front: _SrsCardFace(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_current.word,
                            style: Theme.of(context)
                                .textTheme
                                .displaySmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        IconButton(
                          icon: const Icon(Icons.volume_up, size: 28),
                          onPressed: () =>
                              ref.read(ttsServiceProvider).speak(_current.word),
                        ),
                        const SizedBox(height: 8),
                        const Text('點擊翻牌查看答案',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                  back: _SrsCardFace(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_current.zhMeaning,
                            style: Theme.of(context).textTheme.headlineMedium,
                            textAlign: TextAlign.center),
                        const Divider(height: 32),
                        Text(_current.enSentence,
                            style: Theme.of(context).textTheme.bodyLarge,
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Text(_current.zhSentence,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: Colors.grey),
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Rating buttons (show only after flip)
          if (_isFlipped)
            _RatingButtons(onRate: _rate)
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.flip),
                label: const Text('翻牌查看答案'),
                onPressed: _flip,
              ),
            ),
        ],
      ),
    );
  }
}

class _SrsCardFace extends StatelessWidget {
  final Widget child;
  const _SrsCardFace({required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6,
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Padding(padding: const EdgeInsets.all(24), child: child),
      ),
    );
  }
}

class _RatingButtons extends StatelessWidget {
  final Future<void> Function(int) onRate;
  const _RatingButtons({required this.onRate});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('您記得這個單字嗎？',
              style: Theme.of(context).textTheme.labelMedium,
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(6, (i) {
              final color = Color(SrsAlgorithm.ratingColor(i));
              return ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: const Size(80, 40),
                ),
                onPressed: () => onRate(i),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$i', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(SrsAlgorithm.ratingLabel(i),
                        style: const TextStyle(fontSize: 10)),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ── SRS Result ────────────────────────────────────────────────────────────────
class _SrsResult extends StatelessWidget {
  final int total;
  final List<int> ratings;
  const _SrsResult({required this.total, required this.ratings});

  @override
  Widget build(BuildContext context) {
    final avgRating = ratings.isEmpty
        ? 0.0
        : ratings.reduce((a, b) => a + b) / ratings.length;
    final goodCount = ratings.where((r) => r >= 3).length;

    return Scaffold(
      appBar: AppBar(title: const Text('SRS 複習完成')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.psychology, size: 64, color: Colors.deepPurple),
              const SizedBox(height: 16),
              Text('已完成 $total 個 SRS 單字',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ResultStat(
                      label: '記得', value: '$goodCount', color: Colors.green),
                  _ResultStat(
                      label: '不熟',
                      value: '${total - goodCount}',
                      color: Colors.orange),
                  _ResultStat(
                      label: '平均評分',
                      value: avgRating.toStringAsFixed(1),
                      color: Colors.deepPurple),
                ],
              ),
              const SizedBox(height: 24),
              const Text('系統已根據您的評分更新複習時程',
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('返回'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _ResultStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: color, fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
