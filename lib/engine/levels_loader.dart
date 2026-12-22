import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/models.dart';

class LevelsLoader {
  static const List<String> levelPackAssets = [
    'assets/levels/01_linux_basics.json',
    'assets/levels/02_services.json',
    'assets/levels/03_networking.json',
    'assets/levels/04_docker.json',
    'assets/levels/05_cicd_incidents.json',
  ];

  static const List<String> moduleOrder = [
    'linux',
    'services',
    'networking',
    'docker',
    'cicd',
  ];

  static Future<List<LevelDef>> loadAll() async {
    final all = <LevelDef>[];
    for (final path in levelPackAssets) {
      final raw = await rootBundle.loadString(path);
      final parsed = jsonDecode(raw) as List<dynamic>;
      for (final item in parsed) {
        all.add(LevelDef.fromJson(item as Map<String, dynamic>));
      }
    }
    all.sort((a, b) {
      final modCmp = moduleOrder.indexOf(a.module).compareTo(moduleOrder.indexOf(b.module));
      if (modCmp != 0) return modCmp;
      return a.order.compareTo(b.order);
    });
    return all;
  }
}
