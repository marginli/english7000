import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/tts_service.dart';
import 'settings_provider.dart';

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService();
  ref.onDispose(service.dispose);
  return service;
});

/// Watches settings and applies TTS audio settings whenever they change.
final ttsSettingsApplierProvider = Provider<void>((ref) {
  final settings = ref.watch(settingsProvider);
  final tts = ref.watch(ttsServiceProvider);
  tts.applySettings(settings.ttsSpeechRate, settings.ttsVolume);
});
