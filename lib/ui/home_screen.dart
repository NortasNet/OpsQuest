import 'package:flutter/material.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/progress_store.dart';
import '../core/theme.dart';
import '../engine/levels_loader.dart';
import 'game_screen.dart';
import 'glossary_sheet.dart';
import 'levels_screen.dart';

class HomeScreen extends StatelessWidget {
  final List<LevelDef> levels;
  final ProgressStore store;

  const HomeScreen({
    super.key,
    required this.levels,
    required this.store,
  });

  LevelDef? _nextUncompleted() {
    for (final lvl in levels) {
      if (!store.completed.containsKey(lvl.id)) return lvl;
    }
    return levels.isNotEmpty ? levels.first : null;
  }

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
        final doneCount = store.completed.length;
        final totalCount = levels.length;
        final nextLevel = _nextUncompleted();

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                // Top brand header + RU/EN switcher
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [OpsColors.emerald, OpsColors.cyan],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.terminal_rounded, color: Color(0xFF041C14), size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.appTitle,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                          ),
                          Text(
                            s.appSubtitle,
                            style: const TextStyle(fontSize: 11.8, color: OpsColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: store.toggleLanguage,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: OpsColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: OpsColors.borderBright),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.language_rounded, size: 15, color: OpsColors.emerald),
                            const SizedBox(width: 5),
                            Text(
                              store.language.label,
                              style: monoStyle.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: OpsColors.emerald),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Stats hero card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF10221D), Color(0xFF101924)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: OpsColors.emerald.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.rank.toUpperCase(),
                                  style: const TextStyle(fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: OpsColors.emerald),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.rankForXp(store.xp),
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                          _pillStat('${store.xp}', s.totalXp, OpsColors.emerald),
                          const SizedBox(width: 8),
                          _pillStat('$doneCount/$totalCount', s.completed, OpsColors.cyan),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: totalCount == 0 ? 0 : doneCount / totalCount,
                          minHeight: 8,
                          backgroundColor: OpsColors.surfaceElevated,
                          color: OpsColors.emerald,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Difficulty selector
                Text(s.difficulty, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final d in Difficulty.values) ...[
                      Expanded(child: _difficultyCard(s, d)),
                      if (d != Difficulty.hard) const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: OpsColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: OpsColors.border),
                  ),
                  child: Text(
                    store.difficulty.description(s),
                    style: const TextStyle(fontSize: 12, color: OpsColors.textSecondary, height: 1.35),
                  ),
                ),

                const SizedBox(height: 16),

                // Primary CTA
                if (nextLevel != null)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => GameScreen(
                            level: nextLevel,
                            allLevels: levels,
                            store: store,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 24),
                    label: Text(
                      doneCount > 0
                          ? '${s.continuePlay}: ${nextLevel.title.resolve(s.lang)}'
                          : s.startJourney,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: OpsColors.emerald,
                      foregroundColor: const Color(0xFF032116),
                      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
                      textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => LevelsScreen(levels: levels, store: store),
                            ),
                          );
                        },
                        icon: const Icon(Icons.map_rounded, size: 18, color: OpsColors.cyan),
                        label: Text(s.allMissions, style: const TextStyle(color: OpsColors.textPrimary)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: OpsColors.borderBright),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: OpsColors.surface,
                          builder: (_) => GlossarySheet(strings: s),
                        ),
                        icon: const Icon(Icons.menu_book_rounded, size: 18, color: OpsColors.amber),
                        label: Text(s.cheatSheet, style: const TextStyle(color: OpsColors.textPrimary)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: OpsColors.borderBright),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Modules Grid
                Text(s.modules, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                for (final mod in LevelsLoader.moduleOrder) _moduleRow(context, s, mod),

                const SizedBox(height: 16),

                // How it works card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: OpsColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: OpsColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: OpsColors.cyan, size: 18),
                          const SizedBox(width: 7),
                          Text(s.howItWorks, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(s.howItWorksBody, style: const TextStyle(fontSize: 12.5, color: OpsColors.textSecondary, height: 1.4)),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                Text(
                  s.openSourceNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11.2, color: OpsColors.textMuted),
                ),
                if (store.completed.isNotEmpty)
                  TextButton(
                    onPressed: () => _confirmReset(context, s),
                    child: Text(s.resetProgress, style: const TextStyle(color: OpsColors.rose, fontSize: 12)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _pillStat(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: OpsColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(value, style: monoStyle.copyWith(fontWeight: FontWeight.w800, color: color, fontSize: 13)),
          Text(label, style: const TextStyle(fontSize: 9.5, color: OpsColors.textMuted)),
        ],
      ),
    );
  }

  Widget _difficultyCard(Strings s, Difficulty d) {
    final selected = store.difficulty == d;
    final color = switch (d) {
      Difficulty.easy => OpsColors.emerald,
      Difficulty.normal => OpsColors.amber,
      Difficulty.hard => OpsColors.rose,
    };
    final icon = switch (d) {
      Difficulty.easy => Icons.school_rounded,
      Difficulty.normal => Icons.build_rounded,
      Difficulty.hard => Icons.local_fire_department_rounded,
    };
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => store.setDifficulty(d),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : OpsColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : OpsColors.border,
            width: selected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? color : OpsColors.textMuted, size: 22),
            const SizedBox(height: 5),
            Text(
              d == Difficulty.hard ? (s.isRu ? 'Инженер' : 'On-Call') : d.label(s),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? color : OpsColors.textSecondary,
              ),
            ),
            Text(
              '×${d.xpMultiplier.toStringAsFixed(d == Difficulty.normal ? 2 : 1)} XP',
              style: monoStyle.copyWith(fontSize: 9.5, color: selected ? color : OpsColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _moduleRow(BuildContext context, Strings s, String mod) {
    final color = _moduleColor(mod);
    final modLevels = levels.where((l) => l.module == mod).toList();
    final done = modLevels.where((l) => store.completed.containsKey(l.id)).length;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: OpsColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LevelsScreen(levels: levels, store: store, initialModule: mod),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: OpsColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_moduleIcon(mod), color: color, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.moduleTitle(mod), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(s.moduleSubtitle(mod), style: const TextStyle(fontSize: 11.8, color: OpsColors.textMuted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: done == modLevels.length && modLevels.isNotEmpty
                        ? color.withValues(alpha: 0.18)
                        : OpsColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '$done/${modLevels.length}',
                    style: monoStyle.copyWith(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: OpsColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context, Strings s) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: OpsColors.surface,
        title: Text(s.resetProgress),
        content: Text(s.resetConfirm, style: const TextStyle(color: OpsColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await store.resetAll();
            },
            style: FilledButton.styleFrom(backgroundColor: OpsColors.rose, foregroundColor: Colors.white),
            child: Text(s.reset),
          ),
        ],
      ),
    );
  }
}
