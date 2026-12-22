import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/progress_store.dart';
import '../core/theme.dart';
import '../core/theory_models.dart';
import '../engine/levels_loader.dart';
import 'academy_screen.dart';
import 'game_screen.dart';
import 'levels_screen.dart';
import 'ops_backdrop.dart';
import 'theory_lesson_screen.dart';

class MainShell extends StatefulWidget {
  final List<LevelDef> levels;
  final List<TheoryLesson> lessons;
  final ProgressStore store;

  const MainShell({
    super.key,
    required this.levels,
    required this.lessons,
    required this.store,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = Strings(widget.store.language);

        final body = switch (_tab) {
          0 => _HomeTab(
              levels: widget.levels,
              lessons: widget.lessons,
              store: widget.store,
              onOpenAcademy: () => setState(() => _tab = 1),
            ),
          1 => AcademyScreen(
              lessons: widget.lessons,
              allLevels: widget.levels,
              store: widget.store,
            ),
          _ => _CommandsTab(strings: s),
        };

        return Scaffold(
          backgroundColor: OpsColors.bg,
          body: OpsBackdrop(child: body),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: Color(0xEE0B1219),
              border: Border(top: BorderSide(color: OpsColors.border)),
            ),
            child: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (idx) {
                HapticFeedback.selectionClick();
                setState(() => _tab = idx);
              },
              backgroundColor: Colors.transparent,
              indicatorColor: OpsColors.emerald.withValues(alpha: 0.16),
              height: 66,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.terminal_rounded, color: OpsColors.textMuted),
                  selectedIcon: const Icon(Icons.terminal_rounded, color: OpsColors.emerald),
                  label: s.navPlay,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.menu_book_rounded, color: OpsColors.textMuted),
                  selectedIcon: const Icon(Icons.menu_book_rounded, color: OpsColors.cyan),
                  label: s.navTheory,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bolt_rounded, color: OpsColors.textMuted),
                  selectedIcon: const Icon(Icons.bolt_rounded, color: OpsColors.amber),
                  label: s.navCheat,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HomeTab extends StatelessWidget {
  final List<LevelDef> levels;
  final List<TheoryLesson> lessons;
  final ProgressStore store;
  final VoidCallback onOpenAcademy;

  const _HomeTab({
    required this.levels,
    required this.lessons,
    required this.store,
    required this.onOpenAcademy,
  });

  LevelDef? _nextUncompleted() {
    for (final lvl in levels) {
      if (!store.completed.containsKey(lvl.id)) return lvl;
    }
    return levels.isNotEmpty ? levels.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings(store.language);
    final doneCount = store.completed.length;
    final totalCount = levels.length;
    final lessonsDone = store.completedLessons.length;
    final totalProgress = (doneCount + lessonsDone) / (totalCount + lessons.length).clamp(1, 999);
    final pct = (totalProgress * 100).round();
    final nextLevel = _nextUncompleted();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          // Brand Header + RU/EN toggle
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: OpsColors.emerald.withValues(alpha: 0.5)),
                  boxShadow: [
                    BoxShadow(
                      color: OpsColors.emerald.withValues(alpha: 0.25),
                      blurRadius: 14,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('assets/icon/opsquest_icon.png', fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          s.appTitle,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: OpsColors.emeraldDim,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: OpsColors.emerald.withValues(alpha: 0.4)),
                          ),
                          child: Text(
                            'v1.1',
                            style: monoStyle.copyWith(fontSize: 9.5, color: OpsColors.emerald, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      s.appSubtitle,
                      style: const TextStyle(fontSize: 11.6, color: OpsColors.textSecondary),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () {
                  HapticFeedback.selectionClick();
                  store.toggleLanguage();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: OpsColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(11),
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

          // Hero Dashboard Card with circular progress ring
          Container(
            padding: const EdgeInsets.all(16),
            decoration: glassOpsCard(accent: OpsColors.emerald, radius: 22),
            child: Row(
              children: [
                OpsProgressRing(
                  progress: totalProgress,
                  centerText: '$pct%',
                  subText: 'MASTERED',
                  size: 82,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.rank.toUpperCase(),
                        style: monoStyle.copyWith(fontSize: 9.8, letterSpacing: 1.2, fontWeight: FontWeight.w700, color: OpsColors.emerald),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.rankForXp(store.xp),
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 7,
                        runSpacing: 6,
                        children: [
                          _miniBadge('${store.xp} XP', OpsColors.emerald),
                          _miniBadge('$doneCount/$totalCount ${s.isRu ? 'лаб' : 'labs'}', OpsColors.amber),
                          _miniBadge('$lessonsDone/${lessons.length} ${s.isRu ? 'урок.' : 'les.'}', OpsColors.cyan),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Difficulty selector
          Text(s.difficulty, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 9),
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
              color: OpsColors.surface.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: OpsColors.border),
            ),
            child: Text(
              store.difficulty.description(s),
              style: const TextStyle(fontSize: 12, color: OpsColors.textSecondary, height: 1.35),
            ),
          ),

          const SizedBox(height: 15),

          // Primary CTA
          if (nextLevel != null)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [OpsColors.emerald, Color(0xFF28F0B4)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: OpsColors.emerald.withValues(alpha: 0.3),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GameScreen(
                        level: nextLevel,
                        allLevels: levels,
                        lessons: lessons,
                        store: store,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_arrow_rounded, color: Color(0xFF032116), size: 24),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            doneCount > 0
                                ? '${s.continuePlay}: ${nextLevel.title.resolve(s.lang)}'
                                : s.startJourney,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF032116),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          const SizedBox(height: 11),

          // Quick jump banner to Academy
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onOpenAcademy,
              child: Ink(
                padding: const EdgeInsets.all(14),
                decoration: glassOpsCard(accent: OpsColors.cyan, radius: 18),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: OpsColors.cyan.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.auto_stories_rounded, color: OpsColors.cyan, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.academyTitle, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                          Text(s.academySubtitle, style: const TextStyle(fontSize: 11.5, color: OpsColors.textSecondary)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded, color: OpsColors.cyan, size: 20),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Modules section header
          Row(
            children: [
              Text(s.modules, style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LevelsScreen(levels: levels, lessons: lessons, store: store),
                  ),
                ),
                child: Text(s.allMissions, style: const TextStyle(color: OpsColors.emerald, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),

          for (final mod in LevelsLoader.moduleOrder) _moduleCard(context, s, mod),

          // Featured theory card shortcut
          if (lessons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              s.isRu ? 'Рекомендуемый урок' : 'Featured Lesson',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _featuredLesson(context, s),
          ],

          const SizedBox(height: 18),
          Text(
            s.openSourceNote,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: OpsColors.textMuted),
          ),
          if (store.completed.isNotEmpty || store.completedLessons.isNotEmpty)
            TextButton(
              onPressed: () => _confirmReset(context, s),
              child: Text(s.resetProgress, style: const TextStyle(color: OpsColors.rose, fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Widget _featuredLesson(BuildContext context, Strings s) {
    final lesson = lessons.firstWhere(
      (l) => !store.completedLessons.contains(l.id),
      orElse: () => lessons.first,
    );
    final accent = moduleAccent(lesson.track);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TheoryLessonScreen(lesson: lesson, allLevels: levels, store: store),
          ),
        ),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: glassOpsCard(accent: accent, radius: 18),
          child: Row(
            children: [
              Icon(moduleGlyph(lesson.track), color: accent, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${lesson.code} · ${lesson.readMinutes} ${s.readTimeMin}',
                      style: monoStyle.copyWith(fontSize: 10, color: accent, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      lesson.title.resolve(s.lang),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: OpsColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniBadge(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: monoStyle.copyWith(fontSize: 10.2, fontWeight: FontWeight.w700, color: color),
        ),
      );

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
      onTap: () {
        HapticFeedback.selectionClick();
        store.setDifficulty(d);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0.06)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                )
              : null,
          color: selected ? null : OpsColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : OpsColors.border,
            width: selected ? 1.7 : 1.0,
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

  Widget _moduleCard(BuildContext context, Strings s, String mod) {
    final color = moduleAccent(mod);
    final modLevels = levels.where((l) => l.module == mod).toList();
    final done = modLevels.where((l) => store.completed.containsKey(l.id)).length;
    final ratio = modLevels.isEmpty ? 0.0 : done / modLevels.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LevelsScreen(levels: levels, lessons: lessons, store: store, initialModule: mod),
            ),
          ),
          child: Ink(
            padding: const EdgeInsets.all(13),
            decoration: glassOpsCard(accent: done == modLevels.length && modLevels.isNotEmpty ? color : null, radius: 17),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(moduleGlyph(mod), color: color, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.moduleTitle(mod), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(s.moduleSubtitle(mod), style: const TextStyle(fontSize: 11.4, color: OpsColors.textMuted)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 4,
                          backgroundColor: OpsColors.surfaceElevated,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '$done/${modLevels.length}',
                  style: monoStyle.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: color),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, color: OpsColors.textMuted, size: 20),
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
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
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

class _CommandsTab extends StatelessWidget {
  final Strings strings;
  const _CommandsTab({required this.strings});

  void _copy(BuildContext context, String cmd) {
    Clipboard.setData(ClipboardData(text: cmd));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${strings.copiedCmd}: $cmd', style: monoStyle.copyWith(fontSize: 12)),
        duration: const Duration(milliseconds: 1200),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ru = strings.isRu;
    final sections = [
      (ru ? 'Linux и файлы' : 'Linux & Files', OpsColors.emerald, [
        ('ls -la', ru ? 'Список файлов с правами и размерами' : 'List files with permissions & sizes'),
        ('grep -i ERROR file', ru ? 'Поиск ошибок без учёта регистра' : 'Case-insensitive log search'),
        ('tail -n 50 file', ru ? 'Последние 50 строк лога' : 'Last 50 lines of a log'),
        ('df -h', ru ? 'Свободное место на дисках' : 'Disk free space overview'),
        ('du -sh /var/log/*', ru ? 'Размеры всех файлов в папке' : 'Sizes of files inside a folder'),
        ('chmod +x script.sh', ru ? 'Сделать скрипт исполняемым' : 'Make script executable'),
        ('truncate -s 0 file', ru ? 'Обнулить активный лог без удаления' : 'Empty an active log in place'),
      ]),
      (ru ? 'Процессы и systemd' : 'Processes & systemd', OpsColors.cyan, [
        ('systemctl status <svc>', ru ? 'Статус, PID и последний лог' : 'Status, PID & latest log'),
        ('journalctl -u <svc>', ru ? 'Системный журнал сервиса' : 'Read systemd journal logs'),
        ('systemctl restart <svc>', ru ? 'Перезапустить юнит' : 'Restart a service unit'),
        ('systemctl daemon-reload', ru ? 'Перечитать .service файлы' : 'Reload modified unit files'),
        ('ps aux', ru ? 'Найти процессы с высоким CPU' : 'Find high-CPU processes'),
        ('kill -9 <pid>', ru ? 'Жёстко завершить процесс' : 'Force kill a hung process'),
      ]),
      (ru ? 'Сети и Nginx' : 'Networking & Nginx', OpsColors.amber, [
        ('ss -tulpn', ru ? 'Открытые порты и процессы' : 'Listening sockets & processes'),
        ('curl -v http://localhost', ru ? 'HTTP-проверка с заголовками' : 'Verbose HTTP status check'),
        ('nginx -t && nginx -s reload', ru ? 'Тест и мягкий reload Nginx' : 'Validate & reload Nginx'),
        ('dig domain', ru ? 'Проверить DNS-запись' : 'Query DNS A-record'),
        ('ping -c 3 host', ru ? 'Проверить доступность хоста' : 'Check ICMP reachability'),
      ]),
      ('Docker & Compose', OpsColors.violet, [
        ('docker ps -a', ru ? 'Все контейнеры, включая упавшие' : 'All containers including exited'),
        ('docker logs <name>', ru ? 'Логи stdout/stderr контейнера' : 'Container stdout/stderr logs'),
        ('docker run -d -p H:C -e K=V', ru ? 'Запуск в фоне с портом и ENV' : 'Run detached with port & ENV'),
        ('docker inspect <name>', ru ? 'Полный JSON-конфиг контейнера' : 'Full container JSON config'),
        ('docker stats', ru ? 'Живой расход CPU / RAM' : 'Live CPU / RAM usage'),
        ('docker compose up -d', ru ? 'Применить docker-compose.yml' : 'Apply docker-compose.yml'),
        ('docker image prune', ru ? 'Очистить висячие старые образы' : 'Remove dangling images'),
      ]),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [OpsColors.amber, OpsColors.rose]),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.bolt_rounded, color: Color(0xFF1F1202), size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.cheatSheet, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                    Text(
                      ru ? 'Нажми на любую команду, чтобы скопировать' : 'Tap any command card to copy',
                      style: const TextStyle(fontSize: 11.8, color: OpsColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final sec in sections) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 13),
              padding: const EdgeInsets.all(14),
              decoration: glassOpsCard(accent: sec.$2, radius: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sec.$1, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: sec.$2)),
                  const SizedBox(height: 10),
                  for (final item in sec.$3)
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _copy(context, item.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: OpsColors.terminalBg,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: sec.$2.withValues(alpha: 0.4)),
                              ),
                              child: Text(item.$1, style: monoStyle.copyWith(fontSize: 11, color: sec.$2, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(item.$2, style: const TextStyle(fontSize: 12, color: OpsColors.textSecondary)),
                              ),
                            ),
                            const Icon(Icons.copy_rounded, size: 13, color: OpsColors.textMuted),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
