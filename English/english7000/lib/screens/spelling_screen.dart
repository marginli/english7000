import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/word_model.dart';
import '../providers/vocab_provider.dart';
import '../providers/level_provider.dart';
import '../providers/tts_provider.dart';

// Setup providers
final _spellingCountProvider = StateProvider((_) => 10);
final _spellingFilterProvider = StateProvider((_) => SpellingFilter.all);

enum SpellingFilter { all, bookmarked, wrong, unseen }

class SpellingScreen extends ConsumerWidget {
  const SpellingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_spellingCountProvider);
    final filter = ref.watch(_spellingFilterProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('拼寫練習')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('練習說明',
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    const Text(
                      '根據中文意思，拼寫出正確的英文單字。\n'
                      '可使用提示功能查看第一個字母。',
                      style: TextStyle(fontSize: 13, height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Filter chips
            Text('單字範圍', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: SpellingFilter.values.map((f) {
                final label = switch (f) {
                  SpellingFilter.all => '全部',
                  SpellingFilter.bookmarked => '書籤',
                  SpellingFilter.wrong => '錯題',
                  SpellingFilter.unseen => '未學習',
                };
                return ChoiceChip(
                  label: Text(label),
                  selected: filter == f,
                  onSelected: (_) =>
                      ref.read(_spellingFilterProvider.notifier).state = f,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            // Count slider
            Row(
              children: [
                const Text('題數：'),
                Expanded(
                  child: Slider(
                    value: count.toDouble(),
                    min: 5,
                    max: 30,
                    divisions: 5,
                    label: count.toString(),
                    onChanged: (v) =>
                        ref.read(_spellingCountProvider.notifier).state =
                            v.round(),
                  ),
                ),
                Text('$count 題'),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.spellcheck),
              label: const Text('開始拼寫練習'),
              onPressed: () {
                final words = _buildWords(ref);
                if (words.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('沒有符合條件的單字')),
                  );
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _SpellingSession(words: words),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<WordModel> _buildWords(WidgetRef ref) {
    final filter = ref.read(_spellingFilterProvider);
    final count = ref.read(_spellingCountProvider);
    final all = ref.read(filteredWordsProvider);

    List<WordModel> pool = switch (filter) {
      SpellingFilter.bookmarked => all.where((w) => w.bookmarked).toList(),
      SpellingFilter.wrong => all.where((w) => w.wrongCount > 0).toList(),
      SpellingFilter.unseen => all.where((w) => w.status == 'unseen').toList(),
      SpellingFilter.all => List.from(all),
    };
    pool.shuffle();
    return pool.take(count).toList();
  }
}

// ── Spelling Session ───────────────────────────────────────────────────────────
class _SpellingSession extends ConsumerStatefulWidget {
  final List<WordModel> words;
  const _SpellingSession({required this.words});

  @override
  ConsumerState<_SpellingSession> createState() => _SpellingSessionState();
}

class _SpellingSessionState extends ConsumerState<_SpellingSession> {
  int _index = 0;
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _submitted = false;
  bool _correct = false;
  bool _hintShown = false;
  int _correctCount = 0;
  final List<WordModel> _wrongWords = [];
  late final Stopwatch _stopwatch;

  WordModel get _current => widget.words[_index];
  bool get _isLast => _index >= widget.words.length - 1;

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch()..start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _showHint() {
    setState(() {
      _hintShown = true;
    });
  }

  void _submit() {
    if (_submitted) return;
    final answer = _controller.text.trim().toLowerCase();
    final correct = _current.word.toLowerCase();
    final isCorrect = answer == correct;

    setState(() {
      _submitted = true;
      _correct = isCorrect;
    });

    if (isCorrect) {
      _correctCount++;
    } else {
      _wrongWords.add(_current);
      ref.read(vocabProvider.notifier).incrementWrong(_current.id);
    }
  }

  void _next() {
    if (_isLast) {
      _stopwatch.stop();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _SpellingResult(
            total: widget.words.length,
            correct: _correctCount,
            wrongWords: _wrongWords,
            elapsed: _stopwatch.elapsed,
          ),
        ),
      );
      return;
    }
    setState(() {
      _index++;
      _submitted = false;
      _correct = false;
      _hintShown = false;
      _controller.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('拼寫 ${_index + 1} / ${widget.words.length}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / widget.words.length,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Question card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text('請拼寫這個單字的英文：',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Text(
                      _current.zhMeaning,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    if (_hintShown) ...[
                      const SizedBox(height: 8),
                      Text(
                        '提示：${_current.word[0].toUpperCase()}...',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Input field
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              enabled: !_submitted,
              textCapitalization: TextCapitalization.none,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: '輸入英文拼寫',
                border: const OutlineInputBorder(),
                suffixIcon: _submitted
                    ? Icon(
                        _correct ? Icons.check_circle : Icons.cancel,
                        color: _correct ? Colors.green : Colors.red,
                      )
                    : null,
                filled: _submitted,
                fillColor: _submitted
                    ? (_correct
                        ? Colors.green.shade50
                        : Colors.red.shade50)
                    : null,
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            // Result display
            if (_submitted && !_correct)
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '正確答案：${_current.word}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.volume_up),
                        onPressed: () => ref
                            .read(ttsServiceProvider)
                            .speak(_current.word),
                      ),
                    ],
                  ),
                ),
              ),
            const Spacer(),
            // Action buttons
            Row(
              children: [
                if (!_submitted && !_hintShown)
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.lightbulb_outline),
                      label: const Text('提示'),
                      onPressed: _showHint,
                    ),
                  ),
                if (!_submitted && !_hintShown) const SizedBox(width: 12),
                Expanded(
                  child: _submitted
                      ? FilledButton.icon(
                          icon: const Icon(Icons.arrow_forward),
                          label: Text(_isLast ? '查看結果' : '下一題'),
                          onPressed: _next,
                        )
                      : FilledButton.icon(
                          icon: const Icon(Icons.check),
                          label: const Text('確認'),
                          onPressed: _submit,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Spelling Result ────────────────────────────────────────────────────────────
class _SpellingResult extends StatelessWidget {
  final int total;
  final int correct;
  final List<WordModel> wrongWords;
  final Duration elapsed;

  const _SpellingResult({
    required this.total,
    required this.correct,
    required this.wrongWords,
    required this.elapsed,
  });

  @override
  Widget build(BuildContext context) {
    final rate = total == 0 ? 0 : (correct / total * 100).round();
    final color = rate >= 80 ? Colors.green : Colors.orange;
    final minutes = elapsed.inMinutes;
    final seconds = elapsed.inSeconds % 60;
    final timeStr = '$minutes 分 $seconds 秒';

    return Scaffold(
      appBar: AppBar(title: const Text('拼寫練習結果')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      rate >= 80 ? Icons.emoji_events : Icons.spellcheck,
                      size: 56,
                      color: color,
                    ),
                    const SizedBox(height: 12),
                    Text('$correct / $total',
                        style: Theme.of(context)
                            .textTheme
                            .displayMedium
                            ?.copyWith(
                                color: color, fontWeight: FontWeight.bold)),
                    Text('正確率 $rate%',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text('用時：$timeStr',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
            ),
            if (wrongWords.isNotEmpty) ...[
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('拼錯的單字（${wrongWords.length} 個）',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              const SizedBox(height: 8),
              ...wrongWords.map((w) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.close, color: Colors.red, size: 18),
                    title: Text(w.word,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(w.zhMeaning),
                  )),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('返回'),
            ),
          ],
        ),
      ),
    );
  }
}
