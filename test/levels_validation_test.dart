import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:opsquest/core/i18n.dart';
import 'package:opsquest/core/models.dart';
import 'package:opsquest/engine/levels_loader.dart';
import 'package:opsquest/engine/sim_engine.dart';
import 'package:opsquest/engine/validator.dart';

void main() {
  test('All JSON level packs start unsolved and pass with reference solutions', () {
    final allLevels = <LevelDef>[];
    for (final relPath in LevelsLoader.levelPackAssets) {
      final file = File(relPath);
      expect(file.existsSync(), isTrue, reason: 'Missing pack $relPath');
      final decoded = jsonDecode(file.readAsStringSync()) as List<dynamic>;
      for (final raw in decoded) {
        allLevels.add(LevelDef.fromJson(raw as Map<String, dynamic>));
      }
    }

    expect(allLevels.length, greaterThanOrEqualTo(12));

    for (final level in allLevels) {
      expect(level.title.ru, isNotEmpty, reason: '${level.id}: missing RU title');
      expect(level.title.en, isNotEmpty, reason: '${level.id}: missing EN title');
      expect(level.incident.ru, isNotEmpty, reason: '${level.id}: missing RU incident');
      expect(level.incident.en, isNotEmpty, reason: '${level.id}: missing EN incident');
      expect(level.solution, isNotEmpty, reason: '${level.id}: missing solution');

      final state = SimState.fromLevel(level);
      expect(
        GoalValidator.isLevelSolved(state),
        isFalse,
        reason: '${level.id} must NOT start already solved!',
      );

      final engine = SimEngine(lang: AppLanguage.en);
      for (final cmd in level.solution) {
        engine.execute(state, cmd);
      }

      final checks = GoalValidator.evaluateAll(state);
      final failed = checks.where((c) => !c.passed).map((c) => c.check.type).toList();
      expect(
        GoalValidator.isLevelSolved(state),
        isTrue,
        reason: '${level.id} failed checks after solution: $failed',
      );
    }
  });
}
