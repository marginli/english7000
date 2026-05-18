import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/vocab_provider.dart';
import '../providers/tts_provider.dart';
import '../providers/level_provider.dart';
import '../widgets/status_badge.dart';
import '../widgets/level_badge.dart';

class WordDetailScreen extends ConsumerWidget {
  final int wordId;
  const WordDetailScreen({super.key, required this.wordId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wordsAsync = ref.watch(vocabProvider);

    return wordsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('錯誤：$e'))),
      data: (words) {
        final word = words.firstWhere((w) => w.id == wordId);
        final notifier = ref.read(vocabProvider.notifier);

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Text(word.word),
                const SizedBox(width: 8),
                LevelBadge(level: word.level),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    word.pos,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: Icon(
                  word.bookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: word.bookmarked ? Colors.amber : null,
                ),
                onPressed: () => notifier.toggleBookmark(word.id),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Word + meaning
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(word.word,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displaySmall
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.volume_up),
                              onPressed: () =>
                                  ref.read(ttsServiceProvider).speak(word.word),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(word.zhMeaning,
                            style: Theme.of(context).textTheme.titleLarge),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Example sentence
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('例句',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                    color: Theme.of(context).colorScheme.primary)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(word.enSentence,
                                  style: Theme.of(context).textTheme.bodyLarge),
                            ),
                            IconButton(
                              icon: const Icon(Icons.volume_up, size: 20),
                              onPressed: () => ref
                                  .read(ttsServiceProvider)
                                  .speak(word.enSentence),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Text(word.zhSentence,
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Status
                Row(
                  children: [
                    const Text('學習狀態：'),
                    StatusBadge(status: word.status),
                  ],
                ),
                const SizedBox(height: 12),
                // Status buttons
                Wrap(
                  spacing: 8,
                  children: [
                    _StatusButton(
                      label: '未學習',
                      value: 'unseen',
                      current: word.status,
                      onTap: () => notifier.setStatus(word.id, 'unseen'),
                    ),
                    _StatusButton(
                      label: '複習中',
                      value: 'learning',
                      current: word.status,
                      onTap: () => notifier.setStatus(word.id, 'learning'),
                    ),
                    _StatusButton(
                      label: '已熟練',
                      value: 'mastered',
                      current: word.status,
                      onTap: () => notifier.setStatus(word.id, 'mastered'),
                    ),
                  ],
                ),
                if (word.wrongCount > 0) ...[
                  const SizedBox(height: 16),
                  Text('答錯次數：${word.wrongCount} 次',
                      style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusButton extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final VoidCallback onTap;

  const _StatusButton({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == current;
    return FilledButton.tonal(
      style: isSelected
          ? FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            )
          : null,
      onPressed: onTap,
      child: Text(label),
    );
  }
}
