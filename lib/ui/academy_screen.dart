import 'package:flutter/material.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/progress_store.dart';
import '../core/theme.dart';
import '../core/theory_models.dart';
import 'theory_lesson_screen.dart';

class AcademyScreen extends StatefulWidget {
  final List<TheoryLesson> lessons;
  final List<LevelDef> allLevels;
  final ProgressStore store;

  const AcademyScreen({
    super.key,
    required this.lessons,
    required this.allLevels,
    required this.store,
  });

  @override
  State<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends State<AcademyScreen> {
  String _selectedTrack = 'all';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = Strings(widget.store.language);
        final tracks = ['all', 'linux', 'services', 'networking', 'docker', 'cicd', 'sre'];
        final filtered = _selectedTrack == 'all'
            ? widget.lessons
            : widget.lessons.where((l) => l.track == _selectedTrack).toList();
        final done = widget.lessons.where((l) => widget.store.completedLessons.contains(l.id)).length;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [OpsColors.cyan, OpsColors.violet],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.menu_book_rounded, color: Color(0xFF041421), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.academyTitle, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                        Text(s.academySubtitle, style: const TextStyle(fontSize: 11.8, color: OpsColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Progress card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: glassOpsCard(accent: OpsColors.cyan, radius: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.lessonsProgress.toUpperCase(),
                            style: monoStyle.copyWith(fontSize: 10, letterSpacing: 1.1, color: OpsColors.cyan, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$done / ${widget.lessons.length}',
                            style: monoStyle.copyWith(fontSize: 19, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: widget.lessons.isEmpty ? 0 : done / widget.lessons.length,
                              minHeight: 7,
                              backgroundColor: OpsColors.surfaceElevated,
                              color: OpsColors.cyan,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: OpsColors.emeraldDim,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: OpsColors.emerald.withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.auto_stories_rounded, color: OpsColors.emerald, size: 18),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.lessons.fold<int>(0, (s, l) => s + l.xpReward)} XP',
                            style: monoStyle.copyWith(fontSize: 11, color: OpsColors.emerald, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Filter chips
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: tracks.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 7),
                  itemBuilder: (_, idx) {
                    final t = tracks[idx];
                    final active = _selectedTrack == t;
                    final label = t == 'all'
                        ? s.filterAll
                        : (t == 'sre' ? 'SRE' : s.moduleTitle(t));
                    final col = t == 'all' ? OpsColors.emerald : moduleAccent(t);
                    return ChoiceChip(
                      selected: active,
                      onSelected: (_) => setState(() => _selectedTrack = t),
                      label: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w700,
                          color: active ? col : OpsColors.textSecondary,
                        ),
                      ),
                      selectedColor: col.withValues(alpha: 0.16),
                      backgroundColor: OpsColors.surface,
                      side: BorderSide(color: active ? col : OpsColors.border),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                    );
                  },
                ),
              ),

              const SizedBox(height: 14),

              // Lesson cards
              for (final lesson in filtered) _lessonCard(context, s, lesson),
            ],
          ),
        );
      },
    );
  }

  Widget _lessonCard(BuildContext context, Strings s, TheoryLesson lesson) {
    final accent = moduleAccent(lesson.track);
    final mastered = widget.store.completedLessons.contains(lesson.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TheoryLessonScreen(
                lesson: lesson,
                allLevels: widget.allLevels,
                store: widget.store,
              ),
            ),
          ),
          child: Ink(
            decoration: glassOpsCard(accent: mastered ? OpsColors.emerald : accent, radius: 18),
            padding: const EdgeInsets.all(15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.4)),
                  ),
                  child: Icon(
                    mastered ? Icons.verified_rounded : moduleGlyph(lesson.track),
                    color: mastered ? OpsColors.emerald : accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: OpsColors.terminalBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: accent.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              lesson.code,
                              style: monoStyle.copyWith(fontSize: 9.8, fontWeight: FontWeight.w800, color: accent),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (lesson.diagramType != null)
                            Icon(Icons.schema_rounded, size: 13, color: OpsColors.cyan.withValues(alpha: 0.85)),
                          const Spacer(),
                          Text(
                            '${lesson.readMinutes} ${s.readTimeMin} · +${lesson.xpReward} XP',
                            style: monoStyle.copyWith(fontSize: 10, color: OpsColors.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        lesson.title.resolve(s.lang),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.25),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lesson.summary.resolve(s.lang),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.2, color: OpsColors.textSecondary, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
