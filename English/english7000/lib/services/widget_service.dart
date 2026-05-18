import 'package:shared_preferences/shared_preferences.dart';
import '../models/word_model.dart';

/// Service to update the Android home screen widget via SharedPreferences.
/// The HomeWidgetProvider.kt reads flutter.widget_word and flutter.widget_meaning.
class WidgetService {
  static Future<void> updateDailyWord(WordModel word) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('widget_word', word.word);
      await prefs.setString('widget_meaning', word.zhMeaning);
    } catch (_) {
      // Silently fail if widget update fails
    }
  }
}
