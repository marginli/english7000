import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/word_model.dart';

class WordRepository {
  static List<WordModel>? _cache;

  static Future<List<WordModel>> loadAll() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/words_7000.json');
    final List<dynamic> jsonList = jsonDecode(raw);
    _cache = jsonList.map((e) => WordModel.fromJson(e as Map<String, dynamic>)).toList();
    return _cache!;
  }

  static void clearCache() => _cache = null;
}
