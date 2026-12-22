import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/i18n.dart';
import '../core/models.dart';
import '../core/progress_store.dart';
import '../core/theme.dart';
import '../core/theory_models.dart';
import '../engine/sim_engine.dart';
import '../engine/validator.dart';
import 'debrief_sheet.dart';
import 'file_editor_sheet.dart';
import 'glossary_sheet.dart';
import 'theory_lesson_screen.dart';
import 'topology_view.dart';

class GameScreen extends StatefulWidget {
  final LevelDef level;
  final List<LevelDef> allLevels;
  final List<TheoryLesson> lessons;
  final ProgressStore store;

  const GameScreen({
    super.key,
    required this.level,
    required this.allLevels,
    this.lessons = const [],
    required this.store,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late LevelDef _level;
  late SimState _state;
  late SimEngine _engine;
  final List<TerminalLine> _lines = [];
  final List<String> _history = [];
  int _historyIdx = -1;
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  late bool _showChips;
  int _hintsUnlocked = 0;
  int _elapsedSeconds = 0;
  bool _won = false;
  bool _slaAlertShown = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initLevel(widget.level);
  }

  void _initLevel(LevelDef lvl) {
    _timer?.cancel();
    _level = lvl;
    _state = SimState.fromLevel(lvl);
    _engine = SimEngine(lang: widget.store.language);
    _lines.clear();
    _history.clear();
    _historyIdx = -1;
    _inputCtrl.clear();
    _showChips = widget.store.difficulty.defaultChipsExpanded;
    _hintsUnlocked = 0;
    _elapsedSeconds = 0;
    _won = false;
    _slaAlertShown = false;

    final s = Strings(widget.store.language);
    _lines.add(TerminalLine(
      text: 'Connected to ops@${lvl.hostname} (${lvl.id})',
      kind: TerminalLineKind.info,
    ));
    _lines.add(TerminalLine(
      text: s.isRu
          ? 'Введи help для списка команд или нажимай чипсы ниже.'
          : 'Type help for commands or tap quick chips below.',
      kind: TerminalLineKind.stdout,
    ));

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _won) return;
      setState(() {
        _elapsedSeconds++;
      });
      if (widget.store.difficulty.hasSlaTimer &&
          !_slaAlertShown &&
          _elapsedSeconds >= _level.slaSeconds) {
        _slaAlertShown = true;
        _showSlaExpiredDialog();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _runCommand(String raw) {
    final cmd = raw.trim();
    if (cmd.isEmpty) return;

    HapticFeedback.selectionClick();
    _history.add(cmd);
    _historyIdx = _history.length;
    _inputCtrl.clear();

    final res = _engine.execute(_state, cmd);
    setState(() {
      if (res.clearTerminal) {
        _lines.clear();
      } else {
        for (final line in res.lines) {
          if (line.kind == TerminalLineKind.explain &&
              !widget.store.difficulty.autoShowExplain) {
            continue;
          }
          _lines.add(line);
        }
      }
    });
    _scrollToBottom();

    if (res.openEditorPath != null) {
      _openFileEditor(res.openEditorPath!);
    }
    _checkWin();
  }

  Future<void> _checkWin() async {
    if (_won) return;
    if (!GoalValidator.isLevelSolved(_state)) return;

    _won = true;
    _timer?.cancel();
    HapticFeedback.heavyImpact();

    final diff = widget.store.difficulty;
    final slaMet = !diff.hasSlaTimer || _elapsedSeconds <= _level.slaSeconds;
    final stars = _hintsUnlocked == 0 && slaMet
        ? 3
        : (_hintsUnlocked <= 1 ? 2 : 1);

    final earnedXp = await widget.store.recordWin(
      level: _level,
      stars: stars,
      seconds: _elapsedSeconds,
      diff: diff,
      slaMet: slaMet,
    );

    if (!mounted) return;
    final currentIdx = widget.allLevels.indexWhere((l) => l.id == _level.id);
    final hasNext = currentIdx != -1 && currentIdx + 1 < widget.allLevels.length;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => DebriefSheet(
        level: _level,
        strings: Strings(widget.store.language),
        stars: stars,
        earnedXp: earnedXp,
        commandsUsed: _state.commandsCount,
        hintsUsed: _hintsUnlocked,
        elapsedSeconds: _elapsedSeconds,
        hasNext: hasNext,
        onNext: () {
          Navigator.of(context).pop();
          setState(() => _initLevel(widget.allLevels[currentIdx + 1]));
        },
        onBackToMap: () {
          Navigator.of(context).pop();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  void _openFileEditor(String path) {
    final file = _state.files[path];
    if (file == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: OpsColors.surface,
      builder: (_) => FileEditorSheet(
        path: path,
        file: file,
        strings: Strings(widget.store.language),
        onSave: (newContent) {
          setState(() {
            _state.files[path] = file.copyWith(content: newContent);
            if (path == '/etc/hosts') {
              // Sync DNS records when /etc/hosts is edited visually
              for (final line in newContent.split('\n')) {
                final clean = line.split('#').first.trim();
                final parts = clean.split(RegExp(r'\s+'));
                if (parts.length >= 2) {
                  for (final host in parts.sublist(1)) {
                    _state.dnsRecords[host] = parts[0];
                  }
                }
              }
            }
            _lines.add(TerminalLine(
              text: '✔ ${Strings(widget.store.language).fileSaved}: $path',
              kind: TerminalLineKind.success,
            ));
          });
          _scrollToBottom();
          _checkWin();
        },
      ),
    );
  }

  void _showFilesPicker() {
    final s = Strings(widget.store.language);
    final paths = _state.files.keys.toList()..sort();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: OpsColors.surface,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.folder_open_rounded, color: OpsColors.cyan, size: 20),
                  const SizedBox(width: 8),
                  Text(s.files, style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
              const SizedBox(height: 10),
              if (paths.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(s.noFiles, textAlign: TextAlign.center),
                )
              else
                for (final p in paths)
                  ListTile(
                    dense: true,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    leading: Icon(
                      _state.files[p]!.editable ? Icons.edit_document : Icons.article_outlined,
                      color: _state.files[p]!.editable ? OpsColors.emerald : OpsColors.textMuted,
                      size: 20,
                    ),
                    title: Text(p, style: monoStyle.copyWith(fontSize: 12.2)),
                    trailing: Text(
                      _state.files[p]!.editable ? s.editFile : s.readOnly,
                      style: TextStyle(
                        fontSize: 11,
                        color: _state.files[p]!.editable ? OpsColors.emerald : OpsColors.textMuted,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openFileEditor(p);
                    },
                  ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHintsSheet() {
    final s = Strings(widget.store.language);
    final total = _level.hints.length;
    setState(() {
      if (_hintsUnlocked < total) _hintsUnlocked++;
    });
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: OpsColors.surface,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.lightbulb_rounded, color: OpsColors.amber, size: 22),
                  const SizedBox(width: 8),
                  Text('${s.hints} ($_hintsUnlocked/$total)', style: Theme.of(context).textTheme.titleLarge),
                ],
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _hintsUnlocked; i++)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: OpsColors.amberDim.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: OpsColors.amber.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    '${i + 1}. ${_level.hints[i].resolve(s.lang)}',
                    style: const TextStyle(color: OpsColors.textPrimary, fontSize: 13.5, height: 1.4),
                  ),
                ),
              if (_hintsUnlocked < total)
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _showHintsSheet();
                  },
                  icon: const Icon(Icons.lock_open_rounded, color: OpsColors.amber, size: 18),
                  label: Text(
                    s.isRu ? 'Открыть следующую подсказку' : 'Unlock next hint',
                    style: const TextStyle(color: OpsColors.amber),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(s.noMoreHints, style: Theme.of(context).textTheme.bodySmall),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNodeInspector(TopologyNode node) {
    final s = Strings(widget.store.language);
    final health = _engine.nodeHealth(_state, node);
    final color = switch (health) {
      NodeHealth.up => OpsColors.emerald,
      NodeHealth.warn => OpsColors.amber,
      NodeHealth.down => OpsColors.rose,
    };
    final statusLabel = switch (health) {
      NodeHealth.up => s.statusUp,
      NodeHealth.warn => s.statusWarn,
      NodeHealth.down => s.statusDown,
    };

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: OpsColors.surface,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(node.label, style: monoStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(statusLabel, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (node.ports.isNotEmpty)
                Text('${s.ports}: ${node.ports.join(', ')}', style: monoStyle.copyWith(color: OpsColors.cyan)),
              const SizedBox(height: 8),
              if (node.kind == NodeKind.server && _level.id == 'linux-02')
                _metricBar('DISK', _state.diskUsagePercent),
              if (node.processRef != null)
                _metricBar('CPU', _state.maxProcessCpu),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (node.quickStatusCmd != null)
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          _runCommand(node.quickStatusCmd!);
                        },
                        icon: const Icon(Icons.radar_rounded, size: 17),
                        label: Text(s.checkStatus),
                      ),
                    ),
                  if (node.quickStatusCmd != null && node.quickLogCmd != null)
                    const SizedBox(width: 8),
                  if (node.quickLogCmd != null)
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          _runCommand(node.quickLogCmd!);
                        },
                        icon: const Icon(Icons.receipt_long_rounded, size: 17),
                        label: Text(s.inspectLogs),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricBar(String label, int pct) {
    final c = pct >= 85 ? OpsColors.rose : (pct >= 65 ? OpsColors.amber : OpsColors.emerald);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 48, child: Text(label, style: monoStyle.copyWith(fontSize: 11, color: OpsColors.textMuted))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: (pct / 100).clamp(0, 1),
                minHeight: 8,
                backgroundColor: OpsColors.surfaceElevated,
                color: c,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('$pct%', style: monoStyle.copyWith(fontSize: 11, color: c, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  void _showSlaExpiredDialog() {
    final s = Strings(widget.store.language);
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: OpsColors.surface,
        title: Text(s.slaExpired, style: const TextStyle(color: OpsColors.rose)),
        content: Text(s.slaExpiredDesc, style: const TextStyle(color: OpsColors.textSecondary)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() => _initLevel(_level));
            },
            child: Text(s.restart, style: const TextStyle(color: OpsColors.amber)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(backgroundColor: OpsColors.emerald, foregroundColor: const Color(0xFF032116)),
            child: Text(s.keepGoing),
          ),
        ],
      ),
    );
  }

  String _fmtSla() {
    final rem = (_level.slaSeconds - _elapsedSeconds).clamp(0, 9999);
    final m = rem ~/ 60;
    final sec = rem % 60;
    return '${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings(widget.store.language);
    final diff = widget.store.difficulty;
    final checks = GoalValidator.evaluateAll(_state);
    final slaLow = diff.hasSlaTimer && (_level.slaSeconds - _elapsedSeconds) <= 30;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _level.title.resolve(s.lang),
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              diff.label(s),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: diff == Difficulty.hard
                    ? OpsColors.rose
                    : (diff == Difficulty.normal ? OpsColors.amber : OpsColors.emerald),
              ),
            ),
          ],
        ),
        actions: [
          if (diff.hasSlaTimer)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: slaLow ? OpsColors.roseDim : OpsColors.surfaceAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: slaLow ? OpsColors.rose : OpsColors.border),
              ),
              alignment: Alignment.center,
              child: Text(
                '${s.slaLeft} ${_fmtSla()}',
                style: monoStyle.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: slaLow ? OpsColors.rose : OpsColors.amber,
                ),
              ),
            ),
          IconButton(
            tooltip: s.files,
            onPressed: _showFilesPicker,
            icon: const Icon(Icons.folder_open_rounded, color: OpsColors.cyan, size: 21),
          ),
          IconButton(
            tooltip: s.hint,
            onPressed: _showHintsSheet,
            icon: const Icon(Icons.lightbulb_outline_rounded, color: OpsColors.amber, size: 21),
          ),
          IconButton(
            tooltip: s.openTheory,
            onPressed: () {
              if (widget.lessons.isEmpty) {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: OpsColors.surface,
                  builder: (_) => GlossarySheet(strings: s),
                );
                return;
              }
              final match = widget.lessons.firstWhere(
                (l) => l.relatedLevelIds.contains(_level.id),
                orElse: () => widget.lessons.firstWhere(
                  (l) => l.track == _level.module,
                  orElse: () => widget.lessons.first,
                ),
              );
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TheoryLessonScreen(
                    lesson: match,
                    allLevels: widget.allLevels,
                    store: widget.store,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.menu_book_rounded, color: OpsColors.violet, size: 20),
          ),
          IconButton(
            tooltip: s.resetLevel,
            onPressed: () => setState(() => _initLevel(_level)),
            icon: const Icon(Icons.refresh_rounded, color: OpsColors.textMuted, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Live animated topology map
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: SizedBox(
                height: 138,
                child: TopologyView(
                  state: _state,
                  engine: _engine,
                  showBrokenHighlight: diff.showBrokenHighlight,
                  onNodeTap: _showNodeInspector,
                ),
              ),
            ),

            // Incident & live checks strip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: OpsColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: OpsColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _level.incident.resolve(s.lang),
                      style: const TextStyle(fontSize: 12.2, color: OpsColors.textPrimary, height: 1.32),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        for (final chk in checks)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: chk.passed ? OpsColors.emeraldDim : OpsColors.surfaceAlt,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: chk.passed ? OpsColors.emerald : OpsColors.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  chk.passed ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                  size: 12,
                                  color: chk.passed ? OpsColors.emerald : OpsColors.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    chk.check.label?.resolve(s.lang) ?? chk.check.type,
                                    style: TextStyle(
                                      fontSize: 10.6,
                                      fontWeight: FontWeight.w600,
                                      color: chk.passed ? OpsColors.emerald : OpsColors.textSecondary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Terminal output area
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: OpsColors.terminalBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: OpsColors.border),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: const BoxDecoration(
                        color: OpsColors.surface,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
                        border: Border(bottom: BorderSide(color: OpsColors.border)),
                      ),
                      child: Row(
                        children: [
                          _dot(OpsColors.rose),
                          const SizedBox(width: 5),
                          _dot(OpsColors.amber),
                          const SizedBox(width: 5),
                          _dot(OpsColors.emerald),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'ops@${_level.hostname}:${_state.cwd}',
                              style: monoStyle.copyWith(fontSize: 10.8, color: OpsColors.textMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => setState(() => _showChips = !_showChips),
                            child: Text(
                              _showChips ? s.chipsHide : s.chipsShow,
                              style: const TextStyle(
                                fontSize: 10.8,
                                fontWeight: FontWeight.w600,
                                color: OpsColors.cyan,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.all(10),
                        itemCount: _lines.length,
                        itemBuilder: (_, idx) => _buildTerminalLine(_lines[idx]),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Quick command chips builder
            if (_showChips)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  itemCount: _level.quickChips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final chip = _level.quickChips[idx];
                    return ActionChip(
                      backgroundColor: OpsColors.surfaceAlt,
                      side: const BorderSide(color: OpsColors.borderBright),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        chip,
                        style: monoStyle.copyWith(fontSize: 11.2, color: OpsColors.emerald),
                      ),
                      onPressed: () {
                        _inputCtrl.text = chip;
                        _inputCtrl.selection = TextSelection.fromPosition(
                          TextPosition(offset: chip.length),
                        );
                      },
                    );
                  },
                ),
              ),

            // Command input bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: OpsColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: OpsColors.borderBright),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          Text(
                            '\$',
                            style: monoStyle.copyWith(
                              color: OpsColors.emerald,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _inputCtrl,
                              style: monoStyle.copyWith(fontSize: 13),
                              cursorColor: OpsColors.emerald,
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.send,
                              onSubmitted: _runCommand,
                              decoration: InputDecoration(
                                hintText: s.cmdHint,
                                hintStyle: monoStyle.copyWith(color: OpsColors.textMuted, fontSize: 12),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          if (_history.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                if (_history.isEmpty) return;
                                _historyIdx = (_historyIdx - 1).clamp(0, _history.length - 1);
                                _inputCtrl.text = _history[_historyIdx];
                              },
                              child: const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(Icons.history_rounded, color: OpsColors.textMuted, size: 19),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => _runCommand(_inputCtrl.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: OpsColors.emerald,
                      foregroundColor: const Color(0xFF032116),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      minimumSize: Size.zero,
                    ),
                    child: const Icon(Icons.keyboard_return_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color c) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: c.withValues(alpha: 0.85), shape: BoxShape.circle),
      );

  Widget _buildTerminalLine(TerminalLine line) {
    if (line.kind == TerminalLineKind.explain) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: OpsColors.cyan.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: OpsColors.cyan.withValues(alpha: 0.3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, size: 13, color: OpsColors.cyan),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                line.text,
                style: const TextStyle(fontSize: 11.3, color: OpsColors.cyan, height: 1.32),
              ),
            ),
          ],
        ),
      );
    }

    final color = switch (line.kind) {
      TerminalLineKind.command => OpsColors.emerald,
      TerminalLineKind.stderr => OpsColors.rose,
      TerminalLineKind.success => const Color(0xFF4ADE80),
      TerminalLineKind.info => OpsColors.amber,
      TerminalLineKind.stdout => OpsColors.textSecondary,
      TerminalLineKind.explain => OpsColors.cyan,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 2.5),
      child: SelectableText(
        line.text,
        style: monoStyle.copyWith(
          color: color,
          fontSize: 11.8,
          fontWeight: line.kind == TerminalLineKind.command ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    );
  }
}
