import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/settings_provider.dart';
import 'providers/vocab_provider.dart';
import 'utils/app_themes.dart';
import 'router.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.instance.initialize();
  } catch (_) {}
  runApp(const ProviderScope(child: English7000App()));
}

class English7000App extends ConsumerWidget {
  const English7000App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);

    ref.listen(vocabProvider, (prev, next) {
      next.whenData((words) {
        if (prev?.valueOrNull == null && words.isNotEmpty) {
          _updateWidget(words);
          _rescheduleNotifications(ref);
        }
      });
    });

    return MaterialApp.router(
      title: 'English 7000',
      debugShowCheckedModeBanner: false,
      theme: AppThemes.light(settings.scheme, settings.fontScale),
      darkTheme: AppThemes.dark(settings.scheme, settings.fontScale),
      themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
    );
  }

  Future<void> _updateWidget(List words) async {
    try {
      final unmastered = words.where((w) => (w.status as String?) != 'mastered').toList();
      if (unmastered.isEmpty) return;
      unmastered.shuffle();
      final word = unmastered.first;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('widget_word', word.word as String);
      await prefs.setString('widget_meaning', word.zhMeaning as String);
    } catch (_) {}
  }

  Future<void> _rescheduleNotifications(WidgetRef ref) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('notify_enabled') ?? false;
      if (enabled) {
        final hour = prefs.getInt('notify_hour') ?? 20;
        final minute = prefs.getInt('notify_minute') ?? 0;
        await NotificationService.instance.scheduleDailyNotification(
          TimeOfDay(hour: hour, minute: minute),
        );
      }
    } catch (_) {}
  }
}
