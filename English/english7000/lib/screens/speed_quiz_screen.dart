import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word_model.dart';
import '../providers/vocab_provider.dart';
import '../providers/level_provider.dart';
import '../utils/quiz_generator.dart';
import '../widgets/countdown_timer.dart';

const _kHighScore = 'speed_quiz_high_score';
const _kQuestionSeconds = 10;

class SpeedQuizScreen extends ConsumerStatefulWidget {
  const SpeedQuizScreen({super.key});

  @override
  ConsumerState<SpeedQuizScreen> createState() => _SpeedQuizScreenState();
}

class _SpeedQuizScreenState extends ConsumerState<SpeedQuizScreen> {
  bool _started = false;
  int _highScore = 0;

  @override
  void initState() {
    super.initState();
    _loadHighScore();
  }

  Future<void> _loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _highScore = prefs.getInt(_kHighScore) ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) {
      return _SetupScreen(
        highScore: _highScore,
        onStart: () => setState(() => _started = true),
      );
    }

    final pool = ref.read(filteredWordsProvider);
    if (pool.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('計時挑戰')),
        body: const Center(child: Text('尚無單字資料')),
      );
    }

    final questions = QuizGenerator.generate(
      pool: pool,
      count: 20,
      types: [QuizType.enToZh, QuizType.zhToEn],
    );

    return _SpeedSession(
      questions: questions,
      previousHighScore: _highScore,
      onFinish: (score) async {
        if (score > _highScore) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt(_kHighScore, score);
          setState(() => _highScore = score);
        }
        setState(() => _started = false);
      },
    );
  }
}

class _SetupScreen extends StatelessWidget {
  final int highScore;
  final VoidCallback onStart;

  const _SetupScreen({required this.highScore, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('計時挑戰')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.bolt, size: 80, color: Colors.amber),
              const SizedBox(height: 16),
              Text('計時挑戰',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('最高分：$highScore 分',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: Colors.amber)),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('遊戲規則',
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      const Text(
                        '• 共 20 題，每題限時 10 秒\n'
                        '• 連續答對可獲得 Combo 加成\n'
                        '• Combo ×1 → ×1.5 → ×2 → ×3\n'
                        '• 答錯或超時：Combo 重置\n'
                        '• 挑戰最高分！',
                        style: TextStyle(fontSize: 13, height: 1.8),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                icon: const Icon(Icons.bolt),
                label: const Text('開始挑戰'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 16),
                ),
                onPressed: onStart,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Speed Quiz Session ─────────────────────────────────────────────────────────
class _SpeedSession extends StatefulWidget {
  final List<QuizQuestion> questions;
  final int previousHighScore;
  final Future<void> Function(int score) onFinish;

  const _SpeedSession({
    required this.questions,
    required this.previousHighScore,
    required this.onFinish,
  });

  @override
  State<_SpeedSession> createState() => _SpeedSessionState();
}

class _SpeedSessionState extends State<_SpeedSession> {
  int _index = 0;
  int _score = 0;
  int _combo = 0;
  int _correct = 0;
  bool _answered = false;
  int? _selected;
  final _timerKey = GlobalKey<_CountdownTimerState>();

  QuizQuestion get _q => widget.questions[_index];
  bool get _isLast => _index >= widget.questions.length - 1;

  double get _comboMultiplier {
    if (_combo >= 5) return 3.0;
    if (_combo >= 3) return 2.0;
    if (_combo >= 2) return 1.5;
    return 1.0;
  }

  void _onTimeUp() {
    if (_answered) return;
    setState(() {
      _answered = true;
      _combo = 0;
    });
    Future.delayed(const Duration(milliseconds: 800), _advance);
  }

  void _select(int idx) {
    if (_answered) return;
    final isCorrect = idx == _q.correctIndex;

    setState(() {
      _answered = true;
      _selected = idx;
    });

    if (isCorrect) {
      _combo++;
      _correct++;
      final points = (10 * _comboMultiplier).round();
      _score += points;
    } else {
      _combo = 0;
    }

    Future.delayed(const Duration(milliseconds: 600), _advance);
  }

  void _advance() {
    if (_isLast) {
      widget.onFinish(_score);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _SpeedResult(
            score: _score,
            correct: _correct,
            total: widget.questions.length,
            previousHighScore: widget.previousHighScore,
          ),
        ),
      );
      return;
    }
    setState(() {
      _index++;
      _answered = false;
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1} / ${widget.questions.length}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$_score 分',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  if (_combo >= 2)
                    Text('Combo ×${_comboMultiplier.toStringAsFixed(_comboMultiplier == _comboMultiplier.roundToDouble() ? 0 : 1)}',
                        style: const TextStyle(
                            color: Colors.amber, fontSize: 11)),
                ],
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_index + 1) / widget.questions.length,
            color: Colors.amber,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Timer + combo row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CountdownTimer(
                  key: ValueKey(_index),
                  durationSeconds: _kQuestionSeconds,
                  onTimeUp: _onTimeUp,
                  color: Theme.of(context).colorScheme.primary,
                ),
                if (_combo >= 2)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'COMBO x$_combo 🔥',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            // Question type
            Text(
              switch (_q.type) {
                QuizType.enToZh => '看英文選中文',
                QuizType.zhToEn => '看中文選英文',
                QuizType.fillBlank => '例句填空',
              },
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(height: 8),
            // Question card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _q.question,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Choices — large tap targets
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: List.generate(4, (i) {
                  Color? bg;
                  if (_answered) {
                    if (i == _q.correctIndex) {
                      bg = Colors.green.shade200;
                    } else if (i == _selected) {
                      bg = Colors.red.shade200;
                    }
                  }
                  return Material(
                    color: bg ?? Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _answered ? null : () => _select(i),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            _q.choices[i],
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Wrapper to use GlobalKey pattern
class _CountdownTimer extends StatefulWidget {
  final int durationSeconds;
  final VoidCallback onTimeUp;
  final Color color;

  const _CountdownTimer({
    super.key,
    required this.durationSeconds,
    required this.onTimeUp,
    required this.color,
  });

  @override
  State<_CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<_CountdownTimer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.durationSeconds),
    );
    _controller.reverse(from: 1.0);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && mounted) {
        widget.onTimeUp();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final remaining = (_controller.value * widget.durationSeconds).ceil();
        final isUrgent = remaining <= 3;
        return SizedBox(
          width: 64,
          height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: _controller.value,
                strokeWidth: 5,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(
                  isUrgent ? Colors.red : widget.color,
                ),
              ),
              Text(
                '$remaining',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isUrgent ? Colors.red : widget.color,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Speed Quiz Result ──────────────────────────────────────────────────────────
class _SpeedResult extends StatelessWidget {
  final int score;
  final int correct;
  final int total;
  final int previousHighScore;

  const _SpeedResult({
    required this.score,
    required this.correct,
    required this.total,
    required this.previousHighScore,
  });

  @override
  Widget build(BuildContext context) {
    final isNewRecord = score > previousHighScore;

    return Scaffold(
      appBar: AppBar(title: const Text('挑戰結果')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isNewRecord ? Icons.emoji_events : Icons.bolt,
                size: 72,
                color: isNewRecord ? Colors.amber : Colors.blue,
              ),
              const SizedBox(height: 16),
              if (isNewRecord)
                const Text('新紀錄！',
                    style: TextStyle(
                        fontSize: 20,
                        color: Colors.amber,
                        fontWeight: FontWeight.bold)),
              Text('$score 分',
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('正確 $correct / $total',
                  style: Theme.of(context).textTheme.titleMedium),
              Text('最高分：${isNewRecord ? score : previousHighScore} 分',
                  style: const TextStyle(color: Colors.grey)),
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
