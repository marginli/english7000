import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/vocab_provider.dart';
import '../models/word_model.dart';
import '../widgets/status_badge.dart';
import '../widgets/level_badge.dart';

class BookmarkScreen extends ConsumerWidget {
  const BookmarkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('書籤與錯題本'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.bookmark), text: '書籤'),
              Tab(icon: Icon(Icons.error_outline), text: '錯題本'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _BookmarkTab(),
            _WrongTab(),
          ],
        ),
      ),
    );
  }
}

// ── Bookmarks ─────────────────────────────────────────────────────────────────
class _BookmarkTab extends ConsumerWidget {
  const _BookmarkTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(bookmarkedWordsProvider);

    if (words.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border, size: 56, color: Colors.grey),
            SizedBox(height: 12),
            Text('尚無書籤', style: TextStyle(color: Colors.grey)),
            SizedBox(height: 4),
            Text('在單字詳細頁點擊書籤圖示加入',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: words.length,
      itemExtent: 72,
      itemBuilder: (_, i) => _WordTileWithAction(
        word: words[i],
        trailing: IconButton(
          icon: const Icon(Icons.bookmark, color: Colors.amber),
          tooltip: '移除書籤',
          onPressed: () =>
              ref.read(vocabProvider.notifier).toggleBookmark(words[i].id),
        ),
      ),
    );
  }
}

// ── Wrong words ───────────────────────────────────────────────────────────────
class _WrongTab extends ConsumerWidget {
  const _WrongTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(wrongWordsProvider);

    if (words.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 56, color: Colors.green),
            SizedBox(height: 12),
            Text('錯題本是空的！', style: TextStyle(color: Colors.grey)),
            SizedBox(height: 4),
            Text('繼續保持！', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Action row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('共 ${words.length} 個單字',
                  style: Theme.of(context).textTheme.bodySmall),
              TextButton.icon(
                icon: const Icon(Icons.delete_sweep, size: 18),
                label: const Text('清除全部'),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () => _confirmClearAll(context, ref, words),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: words.length,
            itemExtent: 72,
            itemBuilder: (_, i) => _WordTileWithAction(
              word: words[i],
              leading: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '×${words[i].wrongCount}',
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close, size: 18),
                tooltip: '從錯題本移除',
                onPressed: () =>
                    ref.read(vocabProvider.notifier).clearWrong(words[i].id),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmClearAll(
      BuildContext context, WidgetRef ref, List<WordModel> words) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('清除全部錯題？'),
        content: Text('將移除 ${words.length} 個單字的錯題記錄，此操作無法復原。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('清除')),
        ],
      ),
    );
    if (ok == true) {
      final notifier = ref.read(vocabProvider.notifier);
      for (final w in words) {
        notifier.clearWrong(w.id);
      }
    }
  }
}

// ── Shared tile ───────────────────────────────────────────────────────────────
class _WordTileWithAction extends ConsumerWidget {
  final WordModel word;
  final Widget trailing;
  final Widget? leading;

  const _WordTileWithAction({
    required this.word,
    required this.trailing,
    this.leading,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      leading: leading ??
          CircleAvatar(
            radius: 18,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              word.id.toString(),
              style: TextStyle(
                fontSize: 10,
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
        ],
      ),
      subtitle: Text(word.zhMeaning),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusBadge(status: word.status),
          trailing,
        ],
      ),
      onTap: () => context.go('/words/${word.id}'),
    );
  }
}
