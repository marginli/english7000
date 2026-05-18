import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/vocab_provider.dart';
import '../providers/level_provider.dart';
import '../providers/tts_provider.dart';
import '../models/word_model.dart';
import '../widgets/status_badge.dart';
import '../widgets/level_badge.dart';

const _allPos = ['n.', 'v.', 'adj.', 'adv.', 'prep.', 'conj.', 'pron.', 'art.'];

// Filtered by level + search + POS
final wordListDisplayProvider = Provider<List<WordModel>>((ref) {
  final query = ref.watch(searchQueryProvider).toLowerCase().trim();
  final posFilter = ref.watch(posFilterProvider);
  final levelWords = ref.watch(filteredWordsProvider); // level filter from level_provider

  var result = levelWords;
  if (query.isNotEmpty) {
    result = result.where((w) =>
        w.word.toLowerCase().contains(query) || w.zhMeaning.contains(query)).toList();
  }
  if (posFilter.isNotEmpty) {
    result = result.where((w) => w.pos == posFilter).toList();
  }
  return result;
});

class WordListScreen extends ConsumerWidget {
  const WordListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wordsAsync = ref.watch(vocabProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('English 7000'),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(108),
          child: Column(
            children: [
              _SearchBar(ref: ref),
              _PosFilterRow(),
            ],
          ),
        ),
      ),
      body: wordsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('載入失敗：$e')),
        data: (_) {
          final filtered = ref.watch(wordListDisplayProvider);
          if (filtered.isEmpty) {
            return const Center(child: Text('找不到符合的單字'));
          }
          return ListView.builder(
            itemCount: filtered.length,
            itemExtent: 72,
            itemBuilder: (_, i) => _WordTile(word: filtered[i]),
          );
        },
      ),
    );
  }
}

class _SearchBar extends ConsumerWidget {
  final WidgetRef ref;
  const _SearchBar({required this.ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: TextField(
        decoration: InputDecoration(
          hintText: '搜尋英文或中文...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: ref.watch(searchQueryProvider).isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () =>
                      ref.read(searchQueryProvider.notifier).state = '',
                )
              : null,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
          filled: true,
        ),
        onChanged: (v) => ref.read(searchQueryProvider.notifier).state = v,
      ),
    );
  }
}

class _PosFilterRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(posFilterProvider);
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: const Text('全部詞性'),
              selected: current.isEmpty,
              onSelected: (_) => ref.read(posFilterProvider.notifier).state = '',
            ),
          ),
          ..._allPos.map((pos) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(pos),
                  selected: current == pos,
                  onSelected: (_) =>
                      ref.read(posFilterProvider.notifier).state =
                          current == pos ? '' : pos,
                ),
              )),
        ],
      ),
    );
  }
}

class _WordTile extends ConsumerWidget {
  final WordModel word;
  const _WordTile({required this.word});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: CircleAvatar(
        radius: 20,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(
          word.id.toString(),
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(word.word,
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 4),
          LevelBadge(level: word.level, small: true),
          const SizedBox(width: 4),
          Text(word.pos,
              style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.primary,
                  fontStyle: FontStyle.italic)),
        ],
      ),
      subtitle: Text(word.zhMeaning),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusBadge(status: word.status),
          if (word.bookmarked)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.bookmark, size: 16, color: Colors.amber),
            ),
          IconButton(
            icon: const Icon(Icons.volume_up, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: () => ref.read(ttsServiceProvider).speak(word.word),
          ),
        ],
      ),
      onTap: () => context.go('/words/${word.id}'),
    );
  }
}
