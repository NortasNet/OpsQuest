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
      'osi_layers' => _OsiLayersDiagram(ru: strings.isRu),
      'deploy_strategies' => _DeployStrategiesDiagram(ru: strings.isRu),
      'k8s_arch' => _K8sArchDiagram(ru: strings.isRu),
      'observability_pillars' => _ObservabilityPillarsDiagram(ru: strings.isRu),
      'git_flow' => _GitFlowDiagram(ru: strings.isRu),
      'iac_flow' => _IacFlowDiagram(ru: strings.isRu),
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

class _OsiLayersDiagram extends StatelessWidget {
  final bool ru;
  const _OsiLayersDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final layers = [
      ('L7', 'Application', 'HTTP · DNS · SSH', OpsColors.emerald),
      ('L6', 'Presentation', 'TLS / SSL · JSON', OpsColors.cyan),
      ('L5', 'Session', ru ? 'Сессии / RPC' : 'Sessions / RPC', const Color(0xFF60A5FA)),
      ('L4', 'Transport', 'TCP / UDP · Ports', OpsColors.amber),
      ('L3', 'Network', 'IP · Routing · CIDR', const Color(0xFFF97316)),
      ('L2', 'Data Link', 'Ethernet · MAC · ARP', OpsColors.violet),
      ('L1', 'Physical', ru ? 'Кабель · Wi-Fi · Оптоволокно' : 'Cable · Wi-Fi · Fiber', OpsColors.textMuted),
    ];
    return Column(
      children: [
        for (final l in layers)
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: l.$4.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: l.$4.withValues(alpha: 0.45)),
            ),
            child: Row(
              children: [
                SizedBox(width: 28, child: Text(l.$1, style: monoStyle.copyWith(fontSize: 10.5, fontWeight: FontWeight.w800, color: l.$4))),
                Expanded(child: Text(l.$2, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
                Text(l.$3, style: monoStyle.copyWith(fontSize: 9.8, color: OpsColors.textSecondary)),
              ],
            ),
          ),
      ],
    );
  }
}

class _DeployStrategiesDiagram extends StatelessWidget {
  final bool ru;
  const _DeployStrategiesDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final cards = [
      ('Rolling', ru ? 'Замена по одному\nv1 → v1 → v2' : 'One-by-one swap\nv1 → v1 → v2', OpsColors.cyan),
      ('Blue-Green', ru ? '2 копии, переключение\nза 1 сек.' : '2 full stacks,\ninstant flip', OpsColors.emerald),
      ('Canary', ru ? '5% на v2 → проверка\n→ 100% трафика' : '5% to v2 → watch\n→ 100% rollout', OpsColors.amber),
      ('Rollback', ru ? 'Откат на прошлый\nстабильный тег' : 'Revert to last\ngood image tag', OpsColors.rose),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      childAspectRatio: 2.05,
      children: [
        for (final c in cards)
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: c.$3.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: c.$3.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(c.$1, style: monoStyle.copyWith(fontSize: 11.2, fontWeight: FontWeight.w800, color: c.$3)),
                const SizedBox(height: 3),
                Text(c.$2, style: const TextStyle(fontSize: 10.2, color: OpsColors.textSecondary, height: 1.25)),
              ],
            ),
          ),
      ],
    );
  }
}

class _K8sArchDiagram extends StatelessWidget {
  final bool ru;
  const _K8sArchDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, Color c) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: c.withValues(alpha: 0.5)),
          ),
          child: Text(label, style: monoStyle.copyWith(fontSize: 10, fontWeight: FontWeight.w700, color: c)),
        );

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1B2A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF60A5FA).withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CONTROL PLANE', style: monoStyle.copyWith(fontSize: 9.5, fontWeight: FontWeight.w800, color: const Color(0xFF60A5FA))),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                chip('API Server', const Color(0xFF60A5FA)),
                chip('etcd', OpsColors.amber),
                chip('Scheduler', OpsColors.cyan),
                chip('Controller', OpsColors.violet),
              ]),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 4),
          child: Icon(Icons.swap_vert_rounded, color: OpsColors.borderBright, size: 18),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1F1B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: OpsColors.emerald.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ru ? 'WORKER NODE (СЕРВЕР)' : 'WORKER NODE', style: monoStyle.copyWith(fontSize: 9.5, fontWeight: FontWeight.w800, color: OpsColors.emerald)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                chip('kubelet', OpsColors.emerald),
                chip('Pod (app)', OpsColors.cyan),
                chip('Service', OpsColors.amber),
                chip('Ingress', OpsColors.rose),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

class _ObservabilityPillarsDiagram extends StatelessWidget {
  final bool ru;
  const _ObservabilityPillarsDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final pillars = [
      (ru ? 'Метрики' : 'Metrics', 'Prometheus\nGrafana', OpsColors.emerald, Icons.show_chart_rounded),
      (ru ? 'Логи' : 'Logs', 'Loki / ELK\nJSON', OpsColors.amber, Icons.receipt_long_rounded),
      (ru ? 'Трейсы' : 'Traces', 'Jaeger\nOpenTelemetry', OpsColors.cyan, Icons.alt_route_rounded),
    ];
    return Row(
      children: [
        for (var i = 0; i < pillars.length; i++) ...[
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: pillars[i].$3.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: pillars[i].$3.withValues(alpha: 0.45)),
              ),
              child: Column(
                children: [
                  Icon(pillars[i].$4, color: pillars[i].$3, size: 22),
                  const SizedBox(height: 5),
                  Text(pillars[i].$1, style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800, color: pillars[i].$3)),
                  const SizedBox(height: 3),
                  Text(pillars[i].$2, textAlign: TextAlign.center, style: monoStyle.copyWith(fontSize: 9.2, color: OpsColors.textSecondary, height: 1.25)),
                ],
              ),
            ),
          ),
          if (i + 1 < pillars.length) const SizedBox(width: 7),
        ],
      ],
    );
  }
}

class _GitFlowDiagram extends StatelessWidget {
  final bool ru;
  const _GitFlowDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _branchRow('main', ['c1', 'c2', 'merge PR', 'v1.2.0'], OpsColors.emerald),
        const SizedBox(height: 8),
        _branchRow('feature', ['↳ edit', 'test', 'PR review'], const Color(0xFFF97316)),
        const SizedBox(height: 8),
        Text(
          ru ? 'Откат на общей ветке: используй git revert, не force-push.' : 'Rollback on shared main with git revert — never force-push.',
          style: const TextStyle(fontSize: 11.2, color: OpsColors.textSecondary),
        ),
      ],
    );
  }

  Widget _branchRow(String name, List<String> nodes, Color c) => Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(name, style: monoStyle.copyWith(fontSize: 10.5, fontWeight: FontWeight.w800, color: c)),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < nodes.length; i++) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: c.withValues(alpha: 0.5)),
                      ),
                      child: Text(nodes[i], style: monoStyle.copyWith(fontSize: 9.8, color: OpsColors.textPrimary)),
                    ),
                    if (i + 1 < nodes.length)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Text('→', style: monoStyle.copyWith(color: c)),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
}

class _IacFlowDiagram extends StatelessWidget {
  final bool ru;
  const _IacFlowDiagram({required this.ru});

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('*.tf', ru ? 'Код' : 'Code', OpsColors.cyan),
      ('plan', ru ? 'Дифф' : 'Diff', OpsColors.amber),
      ('apply', ru ? 'Старт' : 'Build', OpsColors.emerald),
      ('state', 'S3 Lock', OpsColors.violet),
      ('Cloud', 'AWS/VPS', const Color(0xFF818CF8)),
    ];
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              decoration: BoxDecoration(
                color: steps[i].$3.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: steps[i].$3.withValues(alpha: 0.45)),
              ),
              child: Column(
                children: [
                  Text(steps[i].$1, style: monoStyle.copyWith(fontSize: 10, fontWeight: FontWeight.w800, color: steps[i].$3)),
                  Text(steps[i].$2, style: const TextStyle(fontSize: 8.8, color: OpsColors.textMuted)),
                ],
              ),
            ),
          ),
          if (i + 1 < steps.length)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 2),
              child: Icon(Icons.chevron_right_rounded, size: 13, color: OpsColors.borderBright),
            ),
        ],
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
