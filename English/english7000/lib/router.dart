import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'screens/level_select_screen.dart';
import 'screens/home_shell.dart';
import 'screens/word_list_screen.dart';
import 'screens/word_detail_screen.dart';
import 'screens/flashcard_screen.dart';
import 'screens/quiz_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/bookmark_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/srs_screen.dart';
import 'screens/spelling_screen.dart';
import 'screens/speed_quiz_screen.dart';
import 'screens/achievement_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/share_card_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/level-select',
    routes: [
      // Level selection is the entry point (full screen, no shell)
      GoRoute(
        path: '/level-select',
        builder: (context, state) => const LevelSelectScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => HomeShell(child: child),
        routes: [
          GoRoute(
            path: '/words',
            builder: (context, state) => const WordListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => WordDetailScreen(
                  wordId: int.parse(state.pathParameters['id']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/flashcard',
            builder: (context, state) => const FlashcardScreen(),
          ),
          GoRoute(
            path: '/quiz',
            builder: (context, state) => const QuizScreen(),
          ),
          GoRoute(
            path: '/stats',
            builder: (context, state) => const StatsScreen(),
          ),
          GoRoute(
            path: '/bookmarks',
            builder: (context, state) => const BookmarkScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/srs',
        builder: (context, state) => const SrsScreen(),
      ),
      GoRoute(
        path: '/spelling',
        builder: (context, state) => const SpellingScreen(),
      ),
      GoRoute(
        path: '/speed-quiz',
        builder: (context, state) => const SpeedQuizScreen(),
      ),
      GoRoute(
        path: '/achievements',
        builder: (context, state) => const AchievementScreen(),
      ),
      GoRoute(
        path: '/calendar',
        builder: (context, state) => const CalendarScreen(),
      ),
      GoRoute(
        path: '/share-card',
        builder: (context, state) => const ShareCardScreen(),
      ),
    ],
  );
});
