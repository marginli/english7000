import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/daily_record.dart';
import 'vocab_provider.dart';

const _kDailyRecords = 'daily_records';

class CalendarNotifier extends Notifier<Map<String, DailyRecord>> {
  @override
  Map<String, DailyRecord> build() {
    ref.watch(sharedPreferencesProvider).whenData((prefs) {
      state = _load(prefs);
    });
    return {};
  }

  Map<String, DailyRecord> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_kDailyRecords);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) =>
          MapEntry(k, DailyRecord.fromJson(Map<String, dynamic>.from(v as Map))));
    } catch (_) {
      return {};
    }
  }

  Future<void> _persist() async {
    final prefs = await ref.read(sharedPreferencesProvider.future);
    final encoded = state.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_kDailyRecords, jsonEncode(encoded));
  }

  String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  DailyRecord _getOrCreate(String dateStr) =>
      state[dateStr] ?? DailyRecord(dateStr: dateStr);

  /// Increment words studied for today (with optional level tracking).
  Future<void> recordStudy({int? level}) async {
    final today = _today();
    final existing = _getOrCreate(today);
    Map<int, int>? updatedLevelStudied;
    if (level != null) {
      updatedLevelStudied = Map<int, int>.from(existing.levelStudied);
      updatedLevelStudied[level] = (updatedLevelStudied[level] ?? 0) + 1;
    }
    state = Map.from(state)
      ..[today] = existing.copyWith(
        wordsStudied: existing.wordsStudied + 1,
        levelStudied: updatedLevelStudied,
      );
    await _persist();
  }

  /// Record quiz results for today.
  Future<void> recordQuiz(int correct, int total) async {
    final today = _today();
    final existing = _getOrCreate(today);
    state = Map.from(state)
      ..[today] = existing.copyWith(
        quizzesTaken: existing.quizzesTaken + 1,
        correctCount: existing.correctCount + correct,
        totalQuizCount: existing.totalQuizCount + total,
      );
    await _persist();
  }
}

final calendarProvider =
    NotifierProvider<CalendarNotifier, Map<String, DailyRecord>>(
        CalendarNotifier.new);
