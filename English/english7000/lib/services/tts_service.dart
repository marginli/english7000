import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  TtsService() {
    _init();
  }

  Future<void> _init() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// Apply TTS settings (speech rate and volume).
  Future<void> applySettings(double speechRate, double volume) async {
    try {
      await _tts.setSpeechRate(speechRate.clamp(0.2, 1.0));
      await _tts.setVolume(volume.clamp(0.0, 1.0));
    } catch (_) {}
  }

  /// Speak the given text. Strips special characters that confuse TTS
  /// (e.g. "a / an" → "a an", parentheses removed).
  Future<void> speak(String text) async {
    if (!_ready) return;
    final cleaned = text
        .replaceAll('/', ' ')
        .replaceAll('(', '')
        .replaceAll(')', '')
        .trim();
    try {
      await _tts.stop();
      await _tts.speak(cleaned);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void dispose() {
    _tts.stop();
  }
}
