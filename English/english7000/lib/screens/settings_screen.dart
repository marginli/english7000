import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';
import '../providers/tts_provider.dart';
import '../providers/vocab_provider.dart';
import '../utils/app_themes.dart';
import '../services/notification_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        children: [
          // Dark mode
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text('深色模式'),
            value: settings.darkMode,
            onChanged: notifier.setDarkMode,
          ),
          const Divider(),
          // Color scheme
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text('主題配色',
                style: Theme.of(context).textTheme.labelLarge),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: AppColorScheme.values.map((s) {
                final label = switch (s) {
                  AppColorScheme.blue => '藍色',
                  AppColorScheme.green => '綠色',
                  AppColorScheme.purple => '紫色',
                };
                final color = switch (s) {
                  AppColorScheme.blue => const Color(0xFF4A90E2),
                  AppColorScheme.green => const Color(0xFF2E7D32),
                  AppColorScheme.purple => const Color(0xFF6A1B9A),
                };
                final isSelected = settings.scheme == s;
                return ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: color, radius: 10),
                  label: Text(label),
                  selected: isSelected,
                  onSelected: (_) => notifier.setScheme(s),
                );
              }).toList(),
            ),
          ),
          const Divider(),
          // Font size
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text('字型大小',
                style: Theme.of(context).textTheme.labelLarge),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Icon(Icons.text_fields, size: 16),
                Expanded(
                  child: Slider(
                    value: settings.fontScale,
                    min: 0.8,
                    max: 1.4,
                    divisions: 6,
                    label: _fontScaleLabel(settings.fontScale),
                    onChanged: notifier.setFontScale,
                  ),
                ),
                const Icon(Icons.text_fields, size: 24),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '預覽：VocabMaster 單字複習',
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          const Divider(),
          // TTS Section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text('語音朗讀 (TTS)',
                style: Theme.of(context).textTheme.labelLarge),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.record_voice_over),
            title: const Text('自動朗讀'),
            subtitle: const Text('翻頁時自動朗讀單字'),
            value: settings.ttsAutoSpeak,
            onChanged: notifier.setTtsAutoSpeak,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                const Icon(Icons.speed, size: 18),
                const SizedBox(width: 8),
                const Text('語速：'),
                Expanded(
                  child: Slider(
                    value: settings.ttsSpeechRate,
                    min: 0.2,
                    max: 1.0,
                    divisions: 8,
                    label: _speechRateLabel(settings.ttsSpeechRate),
                    onChanged: (v) {
                      notifier.setTtsSpeechRate(v);
                      ref.read(ttsServiceProvider).applySettings(v, settings.ttsVolume);
                    },
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text(_speechRateLabel(settings.ttsSpeechRate),
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Icon(Icons.volume_down, size: 18),
                const SizedBox(width: 8),
                const Text('音量：'),
                Expanded(
                  child: Slider(
                    value: settings.ttsVolume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 10,
                    label: '${(settings.ttsVolume * 100).round()}%',
                    onChanged: (v) {
                      notifier.setTtsVolume(v);
                      ref.read(ttsServiceProvider).applySettings(settings.ttsSpeechRate, v);
                    },
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text('${(settings.ttsVolume * 100).round()}%',
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.play_circle_outline),
              label: const Text('測試朗讀'),
              onPressed: () => ref.read(ttsServiceProvider).speak('Hello, welcome to VocabMaster!'),
            ),
          ),
          const Divider(),
          // Notifications section
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text('每日提醒',
                style: Theme.of(context).textTheme.labelLarge),
          ),
          _NotificationSettings(),
          if (Platform.isAndroid) ...[
            const Divider(),
            // Widget instructions — Android only
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text('桌面小工具說明',
                  style: Theme.of(context).textTheme.labelLarge),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                '1. 長按 Android 桌面空白處\n'
                '2. 選擇「小工具」\n'
                '3. 找到「VocabMaster 每日單字」\n'
                '4. 拖曳到桌面即可顯示今日單字\n'
                '（需安裝 APK 並重啟一次 App）',
                style: TextStyle(fontSize: 13, height: 1.8),
              ),
            ),
          ],
          const Divider(),
          // About
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('關於 English 7000'),
            subtitle: const Text('版本 1.2.0+3 · 教育部國中英語 1200 字'),
          ),
        ],
      ),
    );
  }

  String _fontScaleLabel(double scale) {
    if (scale <= 0.8) return '最小';
    if (scale <= 1.0) return '標準';
    if (scale <= 1.2) return '大';
    return '最大';
  }

  String _speechRateLabel(double rate) {
    if (rate <= 0.3) return '慢';
    if (rate <= 0.7) return '標準';
    return '快';
  }
}

// ── Notification Settings Widget ──────────────────────────────────────────────
class _NotificationSettings extends ConsumerStatefulWidget {
  @override
  ConsumerState<_NotificationSettings> createState() => _NotificationSettingsState();
}

class _NotificationSettingsState extends ConsumerState<_NotificationSettings> {
  bool _enabled = false;
  int _hour = 20;
  int _minute = 0;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      if (mounted) {
        setState(() {
          _enabled = prefs.getBool('notify_enabled') ?? false;
          _hour = prefs.getInt('notify_hour') ?? 20;
          _minute = prefs.getInt('notify_minute') ?? 0;
        });
      }
    } catch (_) {}
  }

  Future<void> _savePrefs() async {
    try {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      await prefs.setBool('notify_enabled', _enabled);
      await prefs.setInt('notify_hour', _hour);
      await prefs.setInt('notify_minute', _minute);
      // Schedule or cancel
      if (_enabled) {
        await NotificationService.instance.scheduleDailyNotification(
          TimeOfDay(hour: _hour, minute: _minute),
        );
      } else {
        await NotificationService.instance.cancelAll();
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final timeStr = '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';
    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.notifications_active),
          title: const Text('開啟每日提醒'),
          subtitle: Text(_enabled ? '提醒時間：$timeStr' : '已關閉'),
          value: _enabled,
          onChanged: (v) {
            setState(() => _enabled = v);
            _savePrefs();
          },
        ),
        if (_enabled) ...[
          ListTile(
            leading: const Icon(Icons.access_time),
            title: const Text('設定提醒時間'),
            trailing: Text(timeStr,
                style: Theme.of(context).textTheme.titleMedium),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: _hour, minute: _minute),
              );
              if (picked != null) {
                setState(() {
                  _hour = picked.hour;
                  _minute = picked.minute;
                });
                _savePrefs();
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.send),
              label: const Text('傳送測試通知'),
              onPressed: () async {
                await NotificationService.instance.sendTestNotification();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('測試通知已發送')),
                  );
                }
              },
            ),
          ),
        ],
      ],
    );
  }
}
