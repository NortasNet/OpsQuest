import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/progress_store.dart';
import '../core/theme.dart';
import '../core/theory_models.dart';
import '../engine/theory_loader.dart';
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
  int _selectedStage = 0; // 0 = all, -1 = saved bookmarks, 1..8 = specific stage
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<TheoryLesson> _filter(Strings s) {
    final q = _query.trim().toLowerCase();
    return widget.lessons.where((l) {
      if (_selectedStage == -1 && !widget.store.bookmarkedLessons.contains(l.id)) {
        return false;
      }
      if (_selectedStage > 0 && l.stage != _selectedStage) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay = [
        l.code,
        l.track,
        l.title.ru,
        l.title.en,
        l.summary.ru,
        l.summary.en,
        ...l.tags,
      ].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = Strings(widget.store.language);
        final filtered = _filter(s);
        final done = widget.lessons.where((l) => widget.store.completedLessons.contains(l.id)).length;
        final totalXp = widget.lessons.fold<int>(0, (sum, l) => sum + l.xpReward);
        final savedCount = widget.store.bookmarkedLessons.length;
        final isRoadmapGrouped = _selectedStage == 0 && _query.trim().isEmpty;

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [OpsColors.cyan, OpsColors.violet],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.route_rounded, color: Color(0xFF041421), size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(s.academyTitle, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                            const SizedBox(width: 7),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: OpsColors.cyan.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: OpsColors.cyan.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                '${widget.lessons.length}',
                                style: monoStyle.copyWith(fontSize: 10, color: OpsColors.cyan, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        Text(s.roadmapSubtitle, style: const TextStyle(fontSize: 11.4, color: OpsColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Overall mastery card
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
                            '${s.lessonsProgress.toUpperCase()} · ${TheoryLoader.stageOrder.length} ${s.isRu ? 'ЭТАПОВ' : 'STAGES'}',
                            style: monoStyle.copyWith(fontSize: 10, letterSpacing: 1.0, color: OpsColors.cyan, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text('$done / ${widget.lessons.length}', style: monoStyle.copyWith(fontSize: 19, fontWeight: FontWeight.w800)),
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
                          Text('$totalXp XP', style: monoStyle.copyWith(fontSize: 10.8, color: OpsColors.emerald, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Search bar
              Container(
                decoration: BoxDecoration(
                  color: OpsColors.surface,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: OpsColors.borderBright),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 11),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: OpsColors.textMuted, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: s.searchLessons,
                          hintStyle: const TextStyle(fontSize: 12, color: OpsColors.textMuted),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        child: const Icon(Icons.close_rounded, color: OpsColors.textMuted, size: 18),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Stage filter chips
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _stageChip(0, s.filterAll, OpsColors.emerald),
                    const SizedBox(width: 7),
                    _stageChip(-1, '★ ${s.savedOnly} ($savedCount)', OpsColors.amber),
                    for (final st in TheoryLoader.stageOrder) ...[
                      const SizedBox(width: 7),
                      _stageChip(st, s.stageShort(st), _stageColor(st)),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Column(
                    children: [
                      const Icon(Icons.search_off_rounded, size: 40, color: OpsColors.textMuted),
                      const SizedBox(height: 8),
                      Text(s.nothingFound, style: const TextStyle(color: OpsColors.textMuted)),
                    ],
                  ),
                )
              else if (isRoadmapGrouped)
                for (final st in TheoryLoader.stageOrder) ...[
                  _stageHeader(s, st),
                  const SizedBox(height: 8),
                  for (final lesson in widget.lessons.where((l) => l.stage == st))
                    _roadmapLessonRow(context, s, lesson, _stageColor(st)),
                  const SizedBox(height: 14),
                ]
              else
                for (final lesson in filtered)
                  _roadmapLessonRow(context, s, lesson, moduleAccent(lesson.track)),
            ],
          ),
        );
      },
    );
  }

  Color _stageColor(int st) => switch (st) {
        1 => OpsColors.emerald,
        2 => OpsColors.cyan,
        3 => OpsColors.amber,
        4 => OpsColors.violet,
        5 => const Color(0xFF818CF8),
        6 => const Color(0xFF60A5FA),
        7 => const Color(0xFF2DD4BF),
        8 => const Color(0xFFA3E635),
        _ => OpsColors.emerald,
      };

  Widget _stageChip(int value, String label, Color col) {
    final active = _selectedStage == value;
    return ChoiceChip(
      selected: active,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        setState(() => _selectedStage = value);
      },
      label: Text(
        label,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? col : OpsColors.textSecondary),
      ),
      selectedColor: col.withValues(alpha: 0.16),
      backgroundColor: OpsColors.surface,
      side: BorderSide(color: active ? col : OpsColors.border),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _stageHeader(Strings s, int st) {
    final col = _stageColor(st);
    final stageLessons = widget.lessons.where((l) => l.stage == st).toList();
    final stageDone = stageLessons.where((l) => widget.store.completedLessons.contains(l.id)).length;
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: col.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(color: col, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text('$st', style: monoStyle.copyWith(fontSize: 12, fontWeight: FontWeight.w800, color: col)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            s.stageTitle(st),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: col),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: OpsColors.surfaceAlt,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: col.withValues(alpha: 0.35)),
          ),
          child: Text('$stageDone/${stageLessons.length}', style: monoStyle.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700, color: col)),
        ),
      ],
    );
  }

  Widget _roadmapLessonRow(BuildContext context, Strings s, TheoryLesson lesson, Color lineCol) {
    final accent = moduleAccent(lesson.track);
    final mastered = widget.store.completedLessons.contains(lesson.id);
    final saved = widget.store.bookmarkedLessons.contains(lesson.id);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vertical glowing roadmap rail
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Expanded(child: Container(width: 2, color: lineCol.withValues(alpha: 0.28))),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: mastered ? OpsColors.emerald : OpsColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: mastered ? OpsColors.emerald : accent, width: 2),
                  ),
                ),
                Expanded(child: Container(width: 2, color: lineCol.withValues(alpha: 0.28))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 9),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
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
                    decoration: glassOpsCard(accent: mastered ? OpsColors.emerald : accent, radius: 16),
                    padding: const EdgeInsets.all(13),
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
                              child: Text(lesson.code, style: monoStyle.copyWith(fontSize: 9.6, fontWeight: FontWeight.w800, color: accent)),
                            ),
                            const SizedBox(width: 6),
                            if (lesson.diagramType != null)
                              const Icon(Icons.schema_rounded, size: 13, color: OpsColors.cyan),
                            if (lesson.relatedLevelIds.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.videogame_asset_rounded, size: 13, color: OpsColors.emerald),
                            ],
                            const Spacer(),
                            Text(
                              '${lesson.readMinutes}${s.isRu ? 'м' : 'm'} · +${lesson.xpReward}',
                              style: monoStyle.copyWith(fontSize: 9.8, color: OpsColors.textMuted),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.store.toggleBookmark(lesson.id);
                              },
                              child: Icon(
                                saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                                size: 18,
                                color: saved ? OpsColors.amber : OpsColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          lesson.title.resolve(s.lang),
                          style: const TextStyle(fontSize: 14.2, fontWeight: FontWeight.w700, height: 1.24),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          lesson.summary.resolve(s.lang),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.8, color: OpsColors.textSecondary, height: 1.32),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
