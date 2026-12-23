import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/progress_store.dart';
import '../core/theme.dart';
import '../core/theory_models.dart';
import 'game_screen.dart';
import 'theory_diagrams.dart';

class TheoryLessonScreen extends StatefulWidget {
  final TheoryLesson lesson;
  final List<LevelDef> allLevels;
  final ProgressStore store;

  const TheoryLessonScreen({
    super.key,
    required this.lesson,
    required this.allLevels,
    required this.store,
  });

  @override
  State<TheoryLessonScreen> createState() => _TheoryLessonScreenState();
}

class _TheoryLessonScreenState extends State<TheoryLessonScreen> {
  final Map<int, int> _selectedAnswers = {};

  Future<void> _completeLesson() async {
    final s = Strings(widget.store.language);
    final earned = await widget.store.markLessonComplete(
      widget.lesson.id,
      widget.lesson.xpReward,
    );
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          earned
              ? '✔ ${s.lessonXpToast} +${widget.lesson.xpReward} XP'
              : '✔ ${s.lessonRead}',
        ),
        backgroundColor: OpsColors.emeraldDim,
      ),
    );
  }

  void _copyCmd(String cmd) {
    final s = Strings(widget.store.language);
    Clipboard.setData(ClipboardData(text: cmd));
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${s.copiedCmd}: $cmd', style: monoStyle.copyWith(fontSize: 12)),
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final s = Strings(widget.store.language);
        final lesson = widget.lesson;
        final accent = moduleAccent(lesson.track);
        final mastered = widget.store.completedLessons.contains(lesson.id);

        final related = widget.allLevels
            .where((l) => lesson.relatedLevelIds.contains(l.id))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: accent.withValues(alpha: 0.45)),
                  ),
                  child: Text(
                    lesson.code,
                    style: monoStyle.copyWith(fontSize: 10.5, fontWeight: FontWeight.w800, color: accent),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${lesson.readMinutes} ${s.readTimeMin}',
                  style: const TextStyle(fontSize: 12.5, color: OpsColors.textMuted),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: s.savedOnly,
                onPressed: () async {
                  HapticFeedback.selectionClick();
                  await widget.store.toggleBookmark(lesson.id);
                  if (!context.mounted) return;
                  final nowSaved = widget.store.bookmarkedLessons.contains(lesson.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(nowSaved ? s.bookmarkAdded : s.bookmarkRemoved),
                      duration: const Duration(milliseconds: 1100),
                    ),
                  );
                },
                icon: Icon(
                  widget.store.bookmarkedLessons.contains(lesson.id)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: widget.store.bookmarkedLessons.contains(lesson.id)
                      ? OpsColors.amber
                      : OpsColors.textMuted,
                ),
              ),
              if (mastered)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Chip(
                    avatar: const Icon(Icons.verified_rounded, size: 16, color: OpsColors.emerald),
                    label: Text(s.lessonRead, style: const TextStyle(fontSize: 11, color: OpsColors.emerald, fontWeight: FontWeight.w700)),
                    backgroundColor: OpsColors.emeraldDim,
                    side: BorderSide(color: OpsColors.emerald.withValues(alpha: 0.5)),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
            children: [
              // Hero card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: glassOpsCard(accent: accent, radius: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(moduleGlyph(lesson.track), color: accent, size: 28),
                    const SizedBox(height: 10),
                    Text(
                      lesson.title.resolve(s.lang),
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lesson.summary.resolve(s.lang),
                      style: const TextStyle(fontSize: 13.5, color: OpsColors.textSecondary, height: 1.45),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Simple Analogy callout
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: OpsColors.amberDim.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: OpsColors.amber.withValues(alpha: 0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_rounded, color: OpsColors.amber, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.analogyLabel, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: OpsColors.amber)),
                          const SizedBox(height: 4),
                          Text(
                            lesson.analogy.resolve(s.lang),
                            style: const TextStyle(fontSize: 13, color: OpsColors.textPrimary, height: 1.42),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (lesson.diagramType != null) ...[
                const SizedBox(height: 14),
                TheoryDiagramCard(type: lesson.diagramType!, strings: s),
              ],

              const SizedBox(height: 16),

              // Content sections
              for (final sec in lesson.sections) ...[
                Text(
                  sec.heading.resolve(s.lang),
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: accent),
                ),
                const SizedBox(height: 6),
                Text(
                  sec.body.resolve(s.lang),
                  style: const TextStyle(fontSize: 13.8, color: OpsColors.textSecondary, height: 1.5),
                ),
                if (sec.commands.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final sample in sec.commands) _commandCard(sample, accent),
                ],
                const SizedBox(height: 18),
              ],

              // Pitfalls
              if (lesson.pitfalls.isNotEmpty) ...[
                Text(s.pitfallsLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                for (final p in lesson.pitfalls)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: OpsColors.surface,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: OpsColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.close_rounded, color: OpsColors.rose, size: 17),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                '${s.avoidLabel}: ${p.bad.resolve(s.lang)}',
                                style: const TextStyle(fontSize: 12.6, color: OpsColors.rose, height: 1.38),
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: OpsColors.border, height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_rounded, color: OpsColors.emerald, size: 17),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                '${s.doLabel}: ${p.good.resolve(s.lang)}',
                                style: const TextStyle(fontSize: 12.6, color: OpsColors.emerald, height: 1.38),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
              ],

              // Interactive Mini-Quiz
              if (lesson.quiz.isNotEmpty) ...[
                Row(
                  children: [
                    const Icon(Icons.quiz_rounded, color: OpsColors.violet, size: 20),
                    const SizedBox(width: 7),
                    Text(s.quickQuiz, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 8),
                for (var qi = 0; qi < lesson.quiz.length; qi++) _quizCard(s, qi, lesson.quiz[qi]),
                const SizedBox(height: 10),
              ],

              // Related practice missions
              if (related.isNotEmpty) ...[
                Text(s.practiceNow, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                for (final lvl in related)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: OpsColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => GameScreen(level: lvl, allLevels: widget.allLevels, store: widget.store),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: accent.withValues(alpha: 0.45)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.play_circle_fill_rounded, color: accent, size: 26),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(lvl.title.resolve(s.lang), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.8)),
                                    Text(lvl.subtitle.resolve(s.lang), style: monoStyle.copyWith(fontSize: 10.5, color: OpsColors.textMuted)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_rounded, color: OpsColors.textMuted, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ],

              // Mark complete button
              FilledButton.icon(
                onPressed: _completeLesson,
                icon: Icon(mastered ? Icons.verified_rounded : Icons.check_circle_rounded),
                label: Text(mastered ? s.lessonRead : s.markRead.replaceAll('+XP', '+${lesson.xpReward} XP')),
                style: FilledButton.styleFrom(
                  backgroundColor: mastered ? OpsColors.emeraldDim : OpsColors.emerald,
                  foregroundColor: mastered ? OpsColors.emerald : const Color(0xFF032116),
                  side: mastered ? const BorderSide(color: OpsColors.emerald) : BorderSide.none,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _commandCard(TheoryCodeSample sample, Color accent) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: OpsColors.terminalBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OpsColors.borderBright),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _copyCmd(sample.cmd),
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '\$ ${sample.cmd}',
                      style: monoStyle.copyWith(color: accent, fontWeight: FontWeight.w700, fontSize: 12.2),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      sample.note.resolve(widget.store.language),
                      style: const TextStyle(fontSize: 11.4, color: OpsColors.textMuted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.copy_rounded, size: 16, color: OpsColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quizCard(Strings s, int idx, TheoryQuiz q) {
    final picked = _selectedAnswers[idx];
    final answeredCorrect = picked == q.correctIndex;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: glassOpsCard(accent: OpsColors.violet, radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(q.question.resolve(s.lang), style: const TextStyle(fontSize: 13.8, fontWeight: FontWeight.w700, height: 1.35)),
          const SizedBox(height: 10),
          for (var oi = 0; oi < q.options.length; oi++) ...[
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedAnswers[idx] = oi);
              },
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                decoration: BoxDecoration(
                  color: picked == oi
                      ? (oi == q.correctIndex ? OpsColors.emeraldDim : OpsColors.roseDim)
                      : OpsColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: picked == oi
                        ? (oi == q.correctIndex ? OpsColors.emerald : OpsColors.rose)
                        : OpsColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      picked == oi
                          ? (oi == q.correctIndex ? Icons.check_circle_rounded : Icons.cancel_rounded)
                          : Icons.radio_button_unchecked_rounded,
                      size: 16,
                      color: picked == oi
                          ? (oi == q.correctIndex ? OpsColors.emerald : OpsColors.rose)
                          : OpsColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(q.options[oi].resolve(s.lang), style: const TextStyle(fontSize: 12.8)),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (picked != null) ...[
            const SizedBox(height: 6),
            Text(
              answeredCorrect
                  ? '✔ ${s.quizCorrect} ${q.explanation.resolve(s.lang)}'
                  : '✕ ${s.quizWrong}',
              style: TextStyle(
                fontSize: 12,
                color: answeredCorrect ? OpsColors.emerald : OpsColors.rose,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
