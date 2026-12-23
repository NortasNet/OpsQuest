import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/theory_models.dart';

class TheoryLoader {
  static const List<String> packAssets = [
    'assets/theory/01_linux_os.json',
    'assets/theory/02_services_git.json',
    'assets/theory/03_networking_sec.json',
    'assets/theory/04_docker.json',
    'assets/theory/05_cloud_iac.json',
    'assets/theory/06_cicd_k8s.json',
    'assets/theory/07_observability.json',
    'assets/theory/08_scripting_db.json',
  ];

  static const List<int> stageOrder = [1, 2, 3, 4, 5, 6, 7, 8];

  static Future<List<TheoryLesson>> loadAll() async {
    final out = <TheoryLesson>[];
    for (final path in packAssets) {
      final raw = await rootBundle.loadString(path);
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        out.add(TheoryLesson.fromJson(item as Map<String, dynamic>));
      }
    }
    return out;
  }
}
