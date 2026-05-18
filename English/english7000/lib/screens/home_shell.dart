import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/level_provider.dart';

class HomeShell extends ConsumerWidget {
  final Widget child;
  const HomeShell({super.key, required this.child});

  static const _tabs = [
    (icon: Icons.list, label: '單字', path: '/words'),
    (icon: Icons.style, label: '複習', path: '/flashcard'),
    (icon: Icons.quiz, label: '測驗', path: '/quiz'),
    (icon: Icons.bar_chart, label: '統計', path: '/stats'),
    (icon: Icons.bookmark, label: '書籤', path: '/bookmarks'),
    (icon: Icons.settings, label: '設定', path: '/settings'),
  ];

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    for (int i = 0; i < _tabs.length; i++) {
      if (location.startsWith(_tabs[i].path)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final idx = _selectedIndex(context);
    final selectedLevels = ref.watch(levelSelectionProvider);
    final levelLabel = selectedLevels.length == 6
        ? '全部 Level'
        : selectedLevels.length == 1
            ? 'Level ${selectedLevels.first}'
            : 'Level ${(selectedLevels.toList()..sort()).join("+")}';

    return Scaffold(
      body: child,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Level indicator bar - tap to go back to level select
          GestureDetector(
            onTap: () => context.go('/level-select'),
            child: Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.primaryContainer,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.layers, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    levelLabel,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_drop_down, size: 16),
                ],
              ),
            ),
          ),
          NavigationBar(
            selectedIndex: idx,
            onDestinationSelected: (i) => context.go(_tabs[i].path),
            destinations: _tabs
                .map((t) => NavigationDestination(icon: Icon(t.icon), label: t.label))
                .toList(),
          ),
        ],
      ),
    );
  }
}
