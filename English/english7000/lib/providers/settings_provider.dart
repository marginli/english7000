import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'vocab_provider.dart';
import '../utils/app_themes.dart';

const _kDarkMode = 'dark_mode';
const _kColorScheme = 'color_scheme';
const _kFontScale = 'font_scale';
const _kTtsAutoSpeak = 'tts_auto_speak';
const _kTtsSpeechRate = 'tts_speech_rate';
const _kTtsVolume = 'tts_volume';

typedef SettingsState = ({
  bool darkMode,
  AppColorScheme scheme,
  double fontScale,
  bool ttsAutoSpeak,
  double ttsSpeechRate,
  double ttsVolume,
});

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    ref.watch(sharedPreferencesProvider).whenData((prefs) {
      state = _load(prefs);
    });
    return (
      darkMode: false,
      scheme: AppColorScheme.blue,
      fontScale: 1.0,
      ttsAutoSpeak: false,
      ttsSpeechRate: 0.5,
      ttsVolume: 1.0,
    );
  }

  SettingsState _load(SharedPreferences prefs) {
    final dark = prefs.getBool(_kDarkMode) ?? false;
    final schemeIdx = prefs.getInt(_kColorScheme) ?? 0;
    final scale = prefs.getDouble(_kFontScale) ?? 1.0;
    final ttsAutoSpeak = prefs.getBool(_kTtsAutoSpeak) ?? false;
    final ttsSpeechRate = prefs.getDouble(_kTtsSpeechRate) ?? 0.5;
    final ttsVolume = prefs.getDouble(_kTtsVolume) ?? 1.0;
    return (
      darkMode: dark,
      scheme: AppColorScheme.values[schemeIdx.clamp(0, AppColorScheme.values.length - 1)],
      fontScale: scale,
      ttsAutoSpeak: ttsAutoSpeak,
      ttsSpeechRate: ttsSpeechRate,
      ttsVolume: ttsVolume,
    );
  }

  Future<void> setDarkMode(bool v) async {
    state = (
      darkMode: v,
      scheme: state.scheme,
      fontScale: state.fontScale,
      ttsAutoSpeak: state.ttsAutoSpeak,
      ttsSpeechRate: state.ttsSpeechRate,
      ttsVolume: state.ttsVolume,
    );
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kDarkMode, v);
  }

  Future<void> setScheme(AppColorScheme s) async {
    state = (
      darkMode: state.darkMode,
      scheme: s,
      fontScale: state.fontScale,
      ttsAutoSpeak: state.ttsAutoSpeak,
      ttsSpeechRate: state.ttsSpeechRate,
      ttsVolume: state.ttsVolume,
    );
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setInt(_kColorScheme, s.index);
  }

  Future<void> setFontScale(double s) async {
    state = (
      darkMode: state.darkMode,
      scheme: state.scheme,
      fontScale: s,
      ttsAutoSpeak: state.ttsAutoSpeak,
      ttsSpeechRate: state.ttsSpeechRate,
      ttsVolume: state.ttsVolume,
    );
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setDouble(_kFontScale, s);
  }

  Future<void> setTtsAutoSpeak(bool v) async {
    state = (
      darkMode: state.darkMode,
      scheme: state.scheme,
      fontScale: state.fontScale,
      ttsAutoSpeak: v,
      ttsSpeechRate: state.ttsSpeechRate,
      ttsVolume: state.ttsVolume,
    );
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setBool(_kTtsAutoSpeak, v);
  }

  Future<void> setTtsSpeechRate(double v) async {
    state = (
      darkMode: state.darkMode,
      scheme: state.scheme,
      fontScale: state.fontScale,
      ttsAutoSpeak: state.ttsAutoSpeak,
      ttsSpeechRate: v,
      ttsVolume: state.ttsVolume,
    );
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setDouble(_kTtsSpeechRate, v);
  }

  Future<void> setTtsVolume(double v) async {
    state = (
      darkMode: state.darkMode,
      scheme: state.scheme,
      fontScale: state.fontScale,
      ttsAutoSpeak: state.ttsAutoSpeak,
      ttsSpeechRate: state.ttsSpeechRate,
      ttsVolume: v,
    );
    final prefs = await ref.read(sharedPreferencesProvider.future);
    await prefs.setDouble(_kTtsVolume, v);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);
