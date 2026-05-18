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
import '../utils/quiz_generator.dart';

final _quizCountProvider = StateProvider((_) => 20);
final _quizTypeProvider = StateProvider((_) => <QuizType>{
      QuizType.enToZh,
      QuizType.zhToEn,
      QuizType.fillBlank,
    });

class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('測驗模式')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TypeChips(),
            const SizedBox(height: 8),
            _CountRow(),
            const SizedBox(height: 16),
            // Extra mode buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.spellcheck),
                    label: const Text('拼寫練習'),
                    onPressed: () => context.push('/spelling'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.bolt),
                    label: const Text('計時挑戰'),
                    onPressed: () => context.push('/speed-quiz'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: const Text('開始測驗'),
              onPressed: () {
                // Use level-filtered words
                final pool = ref.read(filteredWordsProvider);
                if (pool.isEmpty) return;
                final types = ref.read(_quizTypeProvider).toList();
                final count = ref.read(_quizCountProvider);
                final questions = QuizGenerator.generate(
                  pool: pool,
                  count: count,
                  types: types.isEmpty ? null : types,
                );
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _QuizSession(questions: questions),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChips extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_quizTypeProvider);
    return Wrap(
      spacing: 8,
      children: [
        _typeChip(ref, selected, QuizType.enToZh, '英翻中'),
        _typeChip(ref, selected, QuizType.zhToEn, '中翻英'),
        _typeChip(ref, selected, QuizType.fillBlank, '例句填空'),
      ],
    );
  }

  Widget _typeChip(WidgetRef ref, Set<QuizType> selected, QuizType t, String label) {
    return FilterChip(
      label: Text(label),
      selected: selected.contains(t),
      onSelected: (on) {
        final next = Set<QuizType>.from(selected);
        on ? next.add(t) : next.remove(t);
        ref.read(_quizTypeProvider.notifier).state = next;
      },
    );
  }
}

class _CountRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_quizCountProvider);
    return Row(
      children: [
        const Text('題數：'),
        Expanded(
          child: Slider(
            value: count.toDouble(),
            min: 5,
            max: 50,
            divisions: 9,
            label: count.toString(),
            onChanged: (v) =>
                ref.read(_quizCountProvider.notifier).state = v.round(),
          ),
        ),
        Text('$count 題'),
      ],
    );
  }
}

// ── Quiz session ──────────────────────────────────────────────────────────────
class _QuizSession extends ConsumerStatefulWidget {
  final List<QuizQuestion> questions;
  const _QuizSession({required this.questions});

  @override
  ConsumerState<_QuizSession> createState() => _QuizSessionState();
}

class _QuizSessionState extends ConsumerState<_QuizSession> {
  int _index = 0;
  int? _selected;
  int _correct = 0;
  final List<WordModel> _wrongWords = [];

  QuizQuestion get _q => widget.questions[_index];
  bool get _answered => _selected != null;

  void _select(int idx) {
    if (_answered) return;
    setState(() => _selected = idx);
    if (idx == _q.correctIndex) {
      _correct++;
    } else {
      _wrongWords.add(_q.word);
      ref.read(vocabProvider.notifier).incrementWrong(_q.word.id);
    }
  }

  void _next() {
    if (_index < widget.questions.length - 1) {
      setState(() {
        _index++;
        _selected = null;
      });
    } else {
      // Record quiz for calendar
      ref.read(calendarProvider.notifier).recordQuiz(_correct, widget.questions.length);
      // Check achievements
      ref.read(achievementProvider.notifier).checkAchievements();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _QuizResult(
            total: widget.questions.length,
            correct: _correct,
            wrongWords: _wrongWords,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Activate TTS settings
    ref.watch(ttsSettingsApplierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('第 ${_index + 1} / ${widget.questions.length} 題'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / widget.questions.length,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Question type label
            Text(
              switch (_q.type) {
                QuizType.enToZh => '看英文選中文',
                QuizType.zhToEn => '看中文選英文',
                QuizType.fillBlank => '例句填空',
              },
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(height: 12),
            // Question card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _q.question,
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (_q.type == QuizType.enToZh)
                      IconButton(
                        icon: const Icon(Icons.volume_up),
                        onPressed: () => ref
                            .read(ttsServiceProvider)
                            .speak(_q.word.word),
                      ),
                    // fillBlank: speak the word (not sentence)
                    if (_q.type == QuizType.fillBlank)
                      IconButton(
                        icon: const Icon(Icons.volume_up),
                        tooltip: '朗讀單字',
                        onPressed: () => ref
                            .read(ttsServiceProvider)
                            .speak(_q.word.word),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Choices
            ...List.generate(4, (i) => _ChoiceTile(
                  label: _q.choices[i],
                  index: i,
                  selected: _selected,
                  correct: _q.correctIndex,
                  onTap: () => _select(i),
                )),
            const Spacer(),
            if (_answered)
              FilledButton(
                onPressed: _next,
                child: Text(_index < widget.questions.length - 1 ? '下一題' : '查看結果'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final String label;
  final int index;
  final int? selected;
  final int correct;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.label,
    required this.index,
    required this.selected,
    required this.correct,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color? bgColor;
    Color? borderColor;
    if (selected != null) {
      if (index == correct) {
        bgColor = Colors.green.shade100;
        borderColor = Colors.green;
      } else if (index == selected) {
        bgColor = Colors.red.shade100;
        borderColor = Colors.red;
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(color: borderColor ?? Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: borderColor?.withOpacity(0.2) ??
              Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Text(
            String.fromCharCode(65 + index), // A B C D
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: borderColor,
            ),
          ),
        ),
        title: Text(label),
        trailing: selected != null
            ? (index == correct
                ? const Icon(Icons.check_circle, color: Colors.green)
                : index == selected
                    ? const Icon(Icons.cancel, color: Colors.red)
                    : null)
            : null,
        onTap: selected == null ? onTap : null,
      ),
    );
  }
}

// ── Quiz result ───────────────────────────────────────────────────────────────
class _QuizResult extends StatelessWidget {
  final int total;
  final int correct;
  final List<WordModel> wrongWords;

  const _QuizResult({
    required this.total,
    required this.correct,
    required this.wrongWords,
  });

  @override
  Widget build(BuildContext context) {
    final rate = (correct / total * 100).toStringAsFixed(0);
    final color = correct / total >= 0.8 ? Colors.green : Colors.orange;

    return Scaffold(
      appBar: AppBar(title: const Text('測驗結果')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Score
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text('$correct / $total',
                        style: Theme.of(context)
                            .textTheme
                            .displayMedium
                            ?.copyWith(color: color, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('正確率 $rate%',
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Wrong words
            if (wrongWords.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text('答錯的單字（${wrongWords.length} 個）',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              const SizedBox(height: 8),
              ...wrongWords.map((w) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.close, color: Colors.red, size: 18),
                    title: Text(w.word),
                    subtitle: Text(w.zhMeaning),
                  )),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('返回測驗設定'),
            ),
          ],
        ),
      ),
    );
  }
}
