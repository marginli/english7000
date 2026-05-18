import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/vocab_provider.dart';
import '../providers/level_provider.dart';
import '../providers/tts_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/calendar_provider.dart';
import '../providers/achievement_provider.dart';
import '../models/word_model.dart';
import '../widgets/flip_card.dart';
import '../widgets/level_badge.dart';

// Filter mode for flashcard session
enum FlashcardFilter { all, bookmarked, wrong, unseen }

final _flashFilterProvider = StateProvider((_) => FlashcardFilter.all);
final _flashCountProvider = StateProvider((_) => 20); // cards per session

class FlashcardScreen extends ConsumerWidget {
  const FlashcardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('複習模式')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // SRS review button
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: Icon(Icons.psychology,
                    color: Theme.of(context).colorScheme.primary),
                title: const Text('SRS 今日複習',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('間隔重複系統，根據記憶曲線複習'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => context.push('/srs'),
              ),
            ),
            const SizedBox(height: 12),
            _FilterRow(),
            const SizedBox(height: 8),
            _CountRow(),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('開始複習'),
              onPressed: () {
                final words = _buildSessionWords(ref);
                if (words.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('沒有符合條件的單字')),
                  );
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _FlashcardSession(words: words),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<WordModel> _buildSessionWords(WidgetRef ref) {
    final filter = ref.read(_flashFilterProvider);
    final count = ref.read(_flashCountProvider);
    // Use level-filtered words
    final levelWords = ref.read(filteredWordsProvider);

    List<WordModel> pool = switch (filter) {
      FlashcardFilter.bookmarked => levelWords.where((w) => w.bookmarked).toList(),
      FlashcardFilter.wrong => levelWords.where((w) => w.wrongCount > 0).toList(),
      FlashcardFilter.unseen => levelWords.where((w) => w.status == 'unseen').toList(),
      FlashcardFilter.all => List.from(levelWords),
    };
    pool.shuffle();
    return pool.take(count).toList();
  }
}

class _FilterRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(_flashFilterProvider);
    return Wrap(
      spacing: 8,
      children: FlashcardFilter.values.map((f) {
        final label = switch (f) {
          FlashcardFilter.all => '全部',
          FlashcardFilter.bookmarked => '書籤',
          FlashcardFilter.wrong => '錯題',
          FlashcardFilter.unseen => '未學習',
        };
        return ChoiceChip(
          label: Text(label),
          selected: current == f,
          onSelected: (_) => ref.read(_flashFilterProvider.notifier).state = f,
        );
      }).toList(),
    );
  }
}

class _CountRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_flashCountProvider);
    return Row(
      children: [
        const Text('每次張數：'),
        Expanded(
          child: Slider(
            value: count.toDouble(),
            min: 10,
            max: 100,
            divisions: 18,
            label: count.toString(),
            onChanged: (v) =>
                ref.read(_flashCountProvider.notifier).state = v.round(),
          ),
        ),
        Text('$count 張'),
      ],
    );
  }
}

// ── Flashcard session ─────────────────────────────────────────────────────────
class _FlashcardSession extends ConsumerStatefulWidget {
  final List<WordModel> words;
  const _FlashcardSession({required this.words});

  @override
  ConsumerState<_FlashcardSession> createState() => _FlashcardSessionState();
}

class _FlashcardSessionState extends ConsumerState<_FlashcardSession> {
  int _index = 0;
  bool _isFlipped = false;
  double _dragX = 0;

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
    // Auto-speak first card after build
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSpeak());
  }

  void _next(String status) {
    ref.read(vocabProvider.notifier).setStatus(_current.id, status);
    ref.read(streakProvider.notifier).recordStudy();
    // Record for calendar with level tracking
    ref.read(calendarProvider.notifier).recordStudy(level: _current.level);
    if (_isLast) {
      final masteredCount = widget.words
          .where((w) =>
              ref.read(vocabProvider).valueOrNull
                  ?.firstWhere((x) => x.id == w.id)
                  .status ==
              'mastered')
          .length;
      // Check achievements
      ref.read(achievementProvider.notifier).checkAchievements();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _SessionResult(
            total: widget.words.length,
            mastered: masteredCount,
          ),
        ),
      );
      return;
    }
    setState(() {
      _index++;
      _isFlipped = false;
      _dragX = 0;
    });
    // Auto-speak new card
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoSpeak());
  }

  @override
  Widget build(BuildContext context) {
    // Activate TTS settings applier
    ref.watch(ttsSettingsApplierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1} / ${widget.words.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / widget.words.length,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onHorizontalDragUpdate: (d) =>
                  setState(() => _dragX += d.delta.dx),
              onHorizontalDragEnd: (_) {
                if (_dragX > 80) _next('mastered');
                if (_dragX < -80) _next('learning');
                setState(() => _dragX = 0);
              },
              onTap: _flip,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Transform.translate(
                  offset: Offset(_dragX * 0.3, 0),
                  child: FlipCard(
                    isFlipped: _isFlipped,
                    front: _CardFace(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Level badge on front
                          LevelBadge(level: _current.level),
                          const SizedBox(height: 12),
                          Text(_current.word,
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          IconButton(
                            icon: const Icon(Icons.volume_up, size: 28),
                            onPressed: () => ref
                                .read(ttsServiceProvider)
                                .speak(_current.word),
                          ),
                          const SizedBox(height: 8),
                          const Text('點擊翻牌', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                    back: _CardFace(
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
          ),
          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.arrow_back, color: Colors.orange),
                    label: const Text('還不熟',
                        style: TextStyle(color: Colors.orange)),
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.orange)),
                    onPressed: () => _next('learning'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.check),
                    label: const Text('已熟練'),
                    style: FilledButton.styleFrom(backgroundColor: Colors.green),
                    onPressed: () => _next('mastered'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  final Widget child;
  const _CardFace({required this.child});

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

// ── Session result ─────────────────────────────────────────────────────────────
class _SessionResult extends StatelessWidget {
  final int total;
  final int mastered;
  const _SessionResult({required this.total, required this.mastered});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('複習完成')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.celebration, size: 64, color: Colors.amber),
              const SizedBox(height: 16),
              Text('已完成 $total 張單字卡！',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text('標記熟練：$mastered / $total',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('返回複習設定'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
