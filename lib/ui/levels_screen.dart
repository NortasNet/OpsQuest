import 'package:flutter/material.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/progress_store.dart';
import '../core/theme.dart';
import '../core/theory_models.dart';
import '../engine/levels_loader.dart';
import 'game_screen.dart';

class LevelsScreen extends StatelessWidget {
  final List<LevelDef> levels;
  final List<TheoryLesson> lessons;
  final ProgressStore store;
  final String? initialModule;

  const LevelsScreen({
    super.key,
    required this.levels,
    this.lessons = const [],
    required this.store,
    this.initialModule,
  });

  Color _moduleColor(String mod) => switch (mod) {
        'linux' => OpsColors.emerald,
        'services' => OpsColors.cyan,
        'networking' => OpsColors.amber,
        'docker' => OpsColors.violet,
        'cicd' => OpsColors.rose,
        _ => OpsColors.emerald,
      };

  IconData _moduleIcon(String mod) => switch (mod) {
        'linux' => Icons.terminal_rounded,
        'services' => Icons.settings_suggest_rounded,
        'networking' => Icons.lan_rounded,
        'docker' => Icons.inventory_2_rounded,
        'cicd' => Icons.rocket_launch_rounded,
        _ => Icons.code_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = Strings(store.language);
        final mods = initialModule != null
            ? [initialModule!]
            : LevelsLoader.moduleOrder;

        return Scaffold(
          appBar: AppBar(
            title: Text(initialModule != null ? s.moduleTitle(initialModule!) : s.allMissions),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ActionChip(
                  backgroundColor: OpsColors.surfaceAlt,
                  side: const BorderSide(color: OpsColors.border),
                  label: Text(
                    store.language.label,
                    style: monoStyle.copyWith(fontSize: 12, color: OpsColors.emerald, fontWeight: FontWeight.w700),
                  ),
                  onPressed: store.toggleLanguage,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              for (final mod in mods) ...[
                _moduleHeader(s, mod),
                const SizedBox(height: 10),
                for (final lvl in levels.where((l) => l.module == mod))
                  _levelCard(context, s, lvl, _moduleColor(mod)),
                const SizedBox(height: 18),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _moduleHeader(Strings s, String mod) {
    final color = _moduleColor(mod);
    final modLevels = levels.where((l) => l.module == mod).toList();
    final done = modLevels.where((l) => store.completed.containsKey(l.id)).length;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Icon(_moduleIcon(mod), color: color, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.moduleTitle(mod), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(s.moduleSubtitle(mod), style: const TextStyle(fontSize: 12, color: OpsColors.textMuted)),
            ],
          ),
        ),
        Text(
          '$done/${modLevels.length}',
          style: monoStyle.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }

  Widget _levelCard(BuildContext context, Strings s, LevelDef lvl, Color accent) {
    final prog = store.completed[lvl.id];
    final stars = prog?.bestStars ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: OpsColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => GameScreen(
                  level: lvl,
                  allLevels: levels,
                  lessons: lessons,
                  store: store,
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: prog != null ? accent.withValues(alpha: 0.55) : OpsColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: prog != null ? accent.withValues(alpha: 0.16) : OpsColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: prog != null
                      ? Icon(Icons.check_rounded, color: accent, size: 22)
                      : Text(
                          '${lvl.order}',
                          style: monoStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: OpsColors.textSecondary),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lvl.title.resolve(s.lang),
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: OpsColors.textPrimary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        lvl.subtitle.resolve(s.lang),
                        style: monoStyle.copyWith(fontSize: 11, color: OpsColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        3,
                        (i) => Icon(
                          i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 15,
                          color: i < stars ? OpsColors.amber : OpsColors.borderBright,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+${lvl.xpReward} XP',
                      style: monoStyle.copyWith(fontSize: 10.5, color: accent, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
