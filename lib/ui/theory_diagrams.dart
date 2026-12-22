import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

class TheoryDiagramCard extends StatelessWidget {
  final String type;
  final Strings strings;

  const TheoryDiagramCard({
    super.key,
    required this.type,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final content = switch (type) {
      'fs_tree' => _FsTreeDiagram(ru: strings.isRu),
      'perms_rwx' => _PermsInteractiveDiagram(ru: strings.isRu),
      'request_flow' => _RequestFlowDiagram(ru: strings.isRu),
      'vm_vs_docker' => _VmVsDockerDiagram(ru: strings.isRu),
      'cicd_pipe' => _CiCdDiagram(ru: strings.isRu),
      'golden_signals' => _GoldenSignalsDiagram(ru: strings.isRu),
      _ => const SizedBox.shrink(),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: glassOpsCard(accent: OpsColors.cyan, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.schema_rounded, size: 16, color: OpsColors.cyan),
              const SizedBox(width: 6),
              Text(
                strings.visualMap.toUpperCase(),
                style: monoStyle.copyWith(
                  fontSize: 10,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                  color: OpsColors.cyan,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          content,
        ],
      ),
    );
  }
}

class _FsTreeDiagram extends StatelessWidget {
  final bool ru;
  const _FsTreeDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('/etc', ru ? 'Конфиги сервисов (nginx, api, hosts)' : 'Service configs (nginx, api, hosts)', OpsColors.amber),
      ('/var/log', ru ? 'Логи приложений и системы' : 'System & application logs', OpsColors.rose),
      ('/opt', ru ? 'Проекты, docker-compose, скрипты' : 'Apps, docker-compose & scripts', OpsColors.emerald),
      ('/home', ru ? 'Домашние папки пользователей' : 'User home directories', OpsColors.cyan),
      ('/tmp', ru ? 'Временные файлы (чистятся)' : 'Temporary files (ephemeral)', OpsColors.textMuted),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('/  (root)', style: monoStyle.copyWith(color: OpsColors.emerald, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(left: 10, bottom: 7),
            child: Row(
              children: [
                Text('├── ', style: monoStyle.copyWith(color: OpsColors.borderBright)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: r.$3.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: r.$3.withValues(alpha: 0.4)),
                  ),
                  child: Text(r.$1, style: monoStyle.copyWith(fontSize: 11.2, color: r.$3, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(r.$2, style: const TextStyle(fontSize: 11.5, color: OpsColors.textSecondary)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PermsInteractiveDiagram extends StatefulWidget {
  final bool ru;
  const _PermsInteractiveDiagram({required this.ru});

  @override
  State<_PermsInteractiveDiagram> createState() => _PermsInteractiveDiagramState();
}

class _PermsInteractiveDiagramState extends State<_PermsInteractiveDiagram> {
  // owner, group, others: [r, w, x]
  final List<List<bool>> _bits = [
    [true, true, true],
    [true, false, true],
    [true, false, true],
  ];

  int _octal(List<bool> row) => (row[0] ? 4 : 0) + (row[1] ? 2 : 0) + (row[2] ? 1 : 0);

  String _sym(List<bool> row) =>
      '${row[0] ? 'r' : '-'}${row[1] ? 'w' : '-'}${row[2] ? 'x' : '-'}';

  void _applyPreset(int u, int g, int o) {
    HapticFeedback.selectionClick();
    setState(() {
      for (var i = 0; i < 3; i++) {
        final v = [u, g, o][i];
        _bits[i][0] = (v & 4) != 0;
        _bits[i][1] = (v & 2) != 0;
        _bits[i][2] = (v & 1) != 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final code = '${_octal(_bits[0])}${_octal(_bits[1])}${_octal(_bits[2])}';
    final symbolic = '${_sym(_bits[0])}${_sym(_bits[1])}${_sym(_bits[2])}';
    final names = widget.ru ? ['Владелец', 'Группа', 'Другие'] : ['Owner', 'Group', 'Others'];

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: OpsColors.terminalBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: OpsColors.emerald.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Text('chmod $code', style: monoStyle.copyWith(fontSize: 15, fontWeight: FontWeight.w800, color: OpsColors.emerald)),
              const Spacer(),
              Text('-$symbolic', style: monoStyle.copyWith(fontSize: 13.5, color: OpsColors.cyan)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  child: Text(names[i], style: const TextStyle(fontSize: 12, color: OpsColors.textSecondary, fontWeight: FontWeight.w600)),
                ),
                for (var b = 0; b < 3; b++) ...[
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _bits[i][b] = !_bits[i][b]);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _bits[i][b] ? OpsColors.emeraldDim : OpsColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _bits[i][b] ? OpsColors.emerald : OpsColors.border,
                          ),
                        ),
                        child: Text(
                          ['r (4)', 'w (2)', 'x (1)'][b],
                          style: monoStyle.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _bits[i][b] ? OpsColors.emerald : OpsColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                SizedBox(
                  width: 24,
                  child: Text(
                    '${_octal(_bits[i])}',
                    textAlign: TextAlign.right,
                    style: monoStyle.copyWith(fontWeight: FontWeight.w800, color: OpsColors.amber),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _presetChip('755', () => _applyPreset(7, 5, 5)),
            const SizedBox(width: 6),
            _presetChip('644', () => _applyPreset(6, 4, 4)),
            const SizedBox(width: 6),
            _presetChip('600', () => _applyPreset(6, 0, 0)),
          ],
        ),
      ],
    );
  }

  Widget _presetChip(String label, VoidCallback onTap) => ActionChip(
        label: Text(label, style: monoStyle.copyWith(fontSize: 11, color: OpsColors.cyan)),
        backgroundColor: OpsColors.surfaceAlt,
        side: const BorderSide(color: OpsColors.borderBright),
        visualDensity: VisualDensity.compact,
        onPressed: onTap,
      );
}

class _RequestFlowDiagram extends StatelessWidget {
  final bool ru;
  const _RequestFlowDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Browser', ru ? 'Запрос' : 'Request', OpsColors.cyan),
      ('DNS', '→ IP', OpsColors.amber),
      ('Nginx :80', ru ? 'Прокси' : 'Proxy', OpsColors.emerald),
      ('App :8081', '502/500', OpsColors.rose),
      ('DB :5432', 'SQL', OpsColors.violet),
    ];
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                Container(
                  width: 78,
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                  decoration: BoxDecoration(
                    color: steps[i].$3.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: steps[i].$3.withValues(alpha: 0.55)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        steps[i].$1,
                        textAlign: TextAlign.center,
                        style: monoStyle.copyWith(fontSize: 10.2, fontWeight: FontWeight.w700, color: steps[i].$3),
                      ),
                      const SizedBox(height: 2),
                      Text(steps[i].$2, style: const TextStyle(fontSize: 9.5, color: OpsColors.textMuted)),
                    ],
                  ),
                ),
                if (i + 1 < steps.length)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(Icons.arrow_forward_rounded, size: 15, color: OpsColors.borderBright),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          ru
              ? 'Если Nginx живой, а App не отвечает на :8081 — пользователь видит 502 Bad Gateway.'
              : 'If Nginx is alive but App refuses :8081, users receive 502 Bad Gateway.',
          style: const TextStyle(fontSize: 11.5, color: OpsColors.textSecondary),
        ),
      ],
    );
  }
}

class _VmVsDockerDiagram extends StatelessWidget {
  final bool ru;
  const _VmVsDockerDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            children: [
              Text(ru ? 'Виртуальная машина' : 'Virtual Machine', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OpsColors.amber)),
              const SizedBox(height: 6),
              _layer(ru ? 'App A + Libs' : 'App A + Libs', OpsColors.amber),
              _layer('Guest OS (GBs)', OpsColors.rose),
              _layer('Hypervisor', OpsColors.surfaceElevated),
              _layer('Host OS / HW', OpsColors.border),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              Text('Docker Container', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: OpsColors.emerald)),
              const SizedBox(height: 6),
              _layer(ru ? 'App A + Libs' : 'App A + Libs', OpsColors.emerald),
              _layer('Docker Engine', OpsColors.cyan),
              _layer(ru ? 'Общее ядро Linux' : 'Shared Linux Kernel', OpsColors.border),
            ],
          ),
        ),
      ],
    );
  }

  Widget _layer(String text, Color c) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.withValues(alpha: 0.55)),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: monoStyle.copyWith(fontSize: 10, fontWeight: FontWeight.w600, color: OpsColors.textPrimary),
        ),
      );
}

class _CiCdDiagram extends StatelessWidget {
  final bool ru;
  const _CiCdDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final stages = [
      ('GIT', 'push', OpsColors.cyan),
      ('CI', ru ? 'тесты' : 'test', OpsColors.emerald),
      ('IMG', 'v2.3.1', OpsColors.violet),
      ('CD', 'deploy', OpsColors.amber),
      ('↩', 'rollback', OpsColors.rose),
    ];
    return Row(
      children: [
        for (var i = 0; i < stages.length; i++) ...[
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
              decoration: BoxDecoration(
                color: stages[i].$3.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: stages[i].$3.withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  Text(stages[i].$1, style: monoStyle.copyWith(fontSize: 11, fontWeight: FontWeight.w800, color: stages[i].$3)),
                  Text(stages[i].$2, style: const TextStyle(fontSize: 9.2, color: OpsColors.textMuted)),
                ],
              ),
            ),
          ),
          if (i + 1 < stages.length)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2),
              child: Icon(Icons.chevron_right_rounded, size: 14, color: OpsColors.borderBright),
            ),
        ],
      ],
    );
  }
}

class _GoldenSignalsDiagram extends StatelessWidget {
  final bool ru;
  const _GoldenSignalsDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final cards = [
      ('Latency', ru ? 'Задержка ответа' : 'Response time', Icons.speed_rounded, OpsColors.cyan),
      ('Traffic', ru ? 'Запросы в сек.' : 'Requests / sec', Icons.show_chart_rounded, OpsColors.emerald),
      ('Errors', ru ? 'Доля 5xx сбоев' : '5xx failure rate', Icons.error_outline_rounded, OpsColors.rose),
      ('Saturation', ru ? 'CPU / RAM / диск' : 'CPU / RAM / disk', Icons.memory_rounded, OpsColors.amber),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.25,
      children: [
        for (final c in cards)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: c.$4.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.$4.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                Icon(c.$3, color: c.$4, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.$1, style: monoStyle.copyWith(fontSize: 11.2, fontWeight: FontWeight.w800, color: c.$4)),
                      Text(c.$2, style: const TextStyle(fontSize: 9.8, color: OpsColors.textSecondary), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
