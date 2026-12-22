import 'package:flutter/material.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/theme.dart';

class DebriefSheet extends StatelessWidget {
  final LevelDef level;
  final Strings strings;
  final int stars;
  final int earnedXp;
  final int commandsUsed;
  final int hintsUsed;
  final int elapsedSeconds;
  final bool hasNext;
  final VoidCallback onNext;
  final VoidCallback onBackToMap;

  const DebriefSheet({
    super.key,
    required this.level,
    required this.strings,
    required this.stars,
    required this.earnedXp,
    required this.commandsUsed,
    required this.hintsUsed,
    required this.elapsedSeconds,
    required this.hasNext,
    required this.onNext,
    required this.onBackToMap,
  });

  String _fmtTime(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = strings;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: const BoxDecoration(
        color: OpsColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: OpsColors.borderBright,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: OpsColors.emeraldDim,
                  shape: BoxShape.circle,
                  border: Border.all(color: OpsColors.emerald, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: OpsColors.emerald.withValues(alpha: 0.35),
                      blurRadius: 22,
                    ),
                  ],
                ),
                child: const Icon(Icons.verified_rounded, color: OpsColors.emerald, size: 34),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s.incidentResolved,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: OpsColors.emerald),
            ),
            const SizedBox(height: 4),
            Text(
              level.title.resolve(s.lang),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final filled = i < stars;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 36,
                    color: filled ? OpsColors.amber : OpsColors.textMuted,
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _statBox(s.earnedXp, '+$earnedXp', OpsColors.emerald),
                const SizedBox(width: 8),
                _statBox(s.timeTaken, _fmtTime(elapsedSeconds), OpsColors.cyan),
                const SizedBox(width: 8),
                _statBox(s.commandsUsed, '$commandsUsed', OpsColors.textPrimary),
                const SizedBox(width: 8),
                _statBox(s.hintsUsed, '$hintsUsed', OpsColors.amber),
              ],
            ),
            const SizedBox(height: 16),
            _infoCard(
              icon: Icons.psychology_rounded,
              color: OpsColors.cyan,
              title: s.underTheHood,
              body: level.debrief.resolve(s.lang),
            ),
            const SizedBox(height: 10),
            _infoCard(
              icon: Icons.tips_and_updates_rounded,
              color: OpsColors.amber,
              title: s.realWorldTip,
              body: level.realWorldTip.resolve(s.lang),
            ),
            const SizedBox(height: 18),
            if (hasNext)
              FilledButton.icon(
                onPressed: onNext,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(s.nextMission),
                style: FilledButton.styleFrom(
                  backgroundColor: OpsColors.emerald,
                  foregroundColor: const Color(0xFF032116),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            if (hasNext) const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onBackToMap,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: OpsColors.border),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(s.backToMap, style: const TextStyle(color: OpsColors.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: OpsColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: OpsColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: OpsColors.textMuted),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: OpsColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: OpsColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(fontSize: 13, height: 1.4, color: OpsColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
