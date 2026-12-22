import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/theory_models.dart';

class TheoryLoader {
  static const String assetPath = 'assets/theory/curriculum.json';

  static Future<List<TheoryLesson>> loadAll() async {
    final raw = await rootBundle.loadString(assetPath);
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => TheoryLesson.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
