import 'i18n.dart';

enum Difficulty { easy, normal, hard }

extension DifficultyX on Difficulty {
  String get id => name;

  static Difficulty fromId(String? raw) {
    return switch (raw) {
      'normal' => Difficulty.normal,
      'hard' => Difficulty.hard,
      _ => Difficulty.easy,
    };
  }

  String label(Strings s) => switch (this) {
        Difficulty.easy => s.easyName,
        Difficulty.normal => s.normalName,
        Difficulty.hard => s.hardName,
      };

  String description(Strings s) => switch (this) {
        Difficulty.easy => s.easyDesc,
        Difficulty.normal => s.normalDesc,
        Difficulty.hard => s.hardDesc,
      };

  double get xpMultiplier => switch (this) {
        Difficulty.easy => 1.0,
        Difficulty.normal => 1.25,
        Difficulty.hard => 1.5,
      };

  bool get autoShowExplain => this == Difficulty.easy;
  bool get showBrokenHighlight => this != Difficulty.hard;
  bool get defaultChipsExpanded => this != Difficulty.hard;
  bool get hasSlaTimer => this == Difficulty.hard;
}

enum NodeKind { client, dns, proxy, app, container, database, server, pipeline }

enum NodeHealth { up, warn, down }

class TopologyNode {
  final String id;
  final String label;
  final NodeKind kind;
  final double x; // normalized 0..1
  final double y; // normalized 0..1
  final String? serviceRef;
  final String? containerRef;
  final String? processRef;
  final List<int> ports;
  final int baseCpu;
  final int baseMem;
  final int baseDisk;
  final String? quickLogCmd;
  final String? quickStatusCmd;

  const TopologyNode({
    required this.id,
    required this.label,
    required this.kind,
    required this.x,
    required this.y,
    this.serviceRef,
    this.containerRef,
    this.processRef,
    this.ports = const [],
    this.baseCpu = 12,
    this.baseMem = 28,
    this.baseDisk = 35,
    this.quickLogCmd,
    this.quickStatusCmd,
  });

  factory TopologyNode.fromJson(Map<String, dynamic> j) {
    return TopologyNode(
      id: j['id'].toString(),
      label: j['label'].toString(),
      kind: NodeKind.values.firstWhere(
        (e) => e.name == (j['kind'] ?? 'server'),
        orElse: () => NodeKind.server,
      ),
      x: (j['x'] as num).toDouble(),
      y: (j['y'] as num).toDouble(),
      serviceRef: j['serviceRef']?.toString(),
      containerRef: j['containerRef']?.toString(),
      processRef: j['processRef']?.toString(),
      ports: (j['ports'] as List<dynamic>? ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
      baseCpu: (j['cpu'] as num?)?.toInt() ?? 12,
      baseMem: (j['mem'] as num?)?.toInt() ?? 28,
      baseDisk: (j['disk'] as num?)?.toInt() ?? 35,
      quickLogCmd: j['quickLogCmd']?.toString(),
      quickStatusCmd: j['quickStatusCmd']?.toString(),
    );
  }
}

class TopologyEdge {
  final String from;
  final String to;
  final String? label;

  const TopologyEdge({required this.from, required this.to, this.label});

  factory TopologyEdge.fromJson(Map<String, dynamic> j) => TopologyEdge(
        from: j['from'].toString(),
        to: j['to'].toString(),
        label: j['label']?.toString(),
      );
}

class VirtualFile {
  final String content;
  final String permissions; // e.g. "rw-r--r--" or "rwxr-xr-x"
  final String owner;
  final int sizeMb;
  final bool editable;

  const VirtualFile({
    required this.content,
    this.permissions = 'rw-r--r--',
    this.owner = 'root',
    this.sizeMb = 1,
    this.editable = false,
  });

  bool get isExecutable => permissions.contains('x');

  VirtualFile copyWith({
    String? content,
    String? permissions,
    String? owner,
    int? sizeMb,
    bool? editable,
  }) =>
      VirtualFile(
        content: content ?? this.content,
        permissions: permissions ?? this.permissions,
        owner: owner ?? this.owner,
        sizeMb: sizeMb ?? this.sizeMb,
        editable: editable ?? this.editable,
      );

  factory VirtualFile.fromJson(Map<String, dynamic> j) => VirtualFile(
        content: (j['content'] ?? '').toString(),
        permissions: (j['permissions'] ?? 'rw-r--r--').toString(),
        owner: (j['owner'] ?? 'root').toString(),
        sizeMb: (j['sizeMb'] as num?)?.toInt() ?? 1,
        editable: j['editable'] == true,
      );
}

class VirtualService {
  final String name;
  final bool active;
  final bool enabled;
  final int? port;
  final String description;
  final List<String> logs;
  final String? requiresFileContains;
  final String? requiresFilePath;
  final String? requiresFileExec;

  const VirtualService({
    required this.name,
    required this.active,
    this.enabled = true,
    this.port,
    this.description = '',
    this.logs = const [],
    this.requiresFilePath,
    this.requiresFileContains,
    this.requiresFileExec,
  });

  VirtualService copyWith({
    bool? active,
    bool? enabled,
    int? port,
    List<String>? logs,
  }) =>
      VirtualService(
        name: name,
        active: active ?? this.active,
        enabled: enabled ?? this.enabled,
        port: port ?? this.port,
        description: description,
        logs: logs ?? this.logs,
        requiresFilePath: requiresFilePath,
        requiresFileContains: requiresFileContains,
        requiresFileExec: requiresFileExec,
      );

  factory VirtualService.fromJson(Map<String, dynamic> j) => VirtualService(
        name: j['name'].toString(),
        active: j['active'] == true,
        enabled: j['enabled'] != false,
        port: (j['port'] as num?)?.toInt(),
        description: (j['description'] ?? '').toString(),
        logs: (j['logs'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        requiresFilePath: j['requiresFilePath']?.toString(),
        requiresFileContains: j['requiresFileContains']?.toString(),
        requiresFileExec: j['requiresFileExec']?.toString(),
      );
}

class VirtualProcess {
  final int pid;
  final String user;
  final String command;
  final double cpu;
  final double mem;
  final bool killable;

  const VirtualProcess({
    required this.pid,
    required this.user,
    required this.command,
    required this.cpu,
    required this.mem,
    this.killable = true,
  });

  factory VirtualProcess.fromJson(Map<String, dynamic> j) => VirtualProcess(
        pid: (j['pid'] as num).toInt(),
        user: (j['user'] ?? 'root').toString(),
        command: j['command'].toString(),
        cpu: (j['cpu'] as num?)?.toDouble() ?? 0.5,
        mem: (j['mem'] as num?)?.toDouble() ?? 1.2,
        killable: j['killable'] != false,
      );
}

class VirtualContainer {
  final String id;
  final String name;
  final String image;
  final String status; // "Up", "Exited (1)", "Exited (137)", "Created"
  final Map<int, int> ports; // host -> container
  final Map<String, String> env;
  final List<String> volumes;
  final int memoryLimitMb;
  final int memoryUsageMb;
  final List<String> logs;

  const VirtualContainer({
    required this.id,
    required this.name,
    required this.image,
    required this.status,
    this.ports = const {},
    this.env = const {},
    this.volumes = const [],
    this.memoryLimitMb = 512,
    this.memoryUsageMb = 64,
    this.logs = const [],
  });

  bool get isUp => status.startsWith('Up');

  VirtualContainer copyWith({
    String? name,
    String? image,
    String? status,
    Map<int, int>? ports,
    Map<String, String>? env,
    List<String>? volumes,
    int? memoryLimitMb,
    int? memoryUsageMb,
    List<String>? logs,
  }) =>
      VirtualContainer(
        id: id,
        name: name ?? this.name,
        image: image ?? this.image,
        status: status ?? this.status,
        ports: ports ?? this.ports,
        env: env ?? this.env,
        volumes: volumes ?? this.volumes,
        memoryLimitMb: memoryLimitMb ?? this.memoryLimitMb,
        memoryUsageMb: memoryUsageMb ?? this.memoryUsageMb,
        logs: logs ?? this.logs,
      );

  factory VirtualContainer.fromJson(Map<String, dynamic> j) {
    final portsMap = <int, int>{};
    final rawPorts = j['ports'] as Map<String, dynamic>?;
    if (rawPorts != null) {
      rawPorts.forEach((k, v) {
        final hk = int.tryParse(k);
        final cv = (v as num?)?.toInt();
        if (hk != null && cv != null) portsMap[hk] = cv;
      });
    }
    final envMap = <String, String>{};
    final rawEnv = j['env'] as Map<String, dynamic>?;
    if (rawEnv != null) {
      rawEnv.forEach((k, v) => envMap[k] = v.toString());
    }
    return VirtualContainer(
      id: (j['id'] ?? 'c${j['name']}').toString(),
      name: j['name'].toString(),
      image: j['image'].toString(),
      status: (j['status'] ?? 'Exited (1)').toString(),
      ports: portsMap,
      env: envMap,
      volumes: (j['volumes'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      memoryLimitMb: (j['memoryLimitMb'] as num?)?.toInt() ?? 512,
      memoryUsageMb: (j['memoryUsageMb'] as num?)?.toInt() ?? 64,
      logs: (j['logs'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class VirtualHttpRule {
  final String url; // e.g. "http://localhost"
  final int okCode;
  final String okBody;
  final int failCode;
  final String failBody;
  final List<GoalCheck> requires;

  const VirtualHttpRule({
    required this.url,
    this.okCode = 200,
    this.okBody = 'OK',
    this.failCode = 502,
    this.failBody = '502 Bad Gateway',
    this.requires = const [],
  });

  factory VirtualHttpRule.fromJson(Map<String, dynamic> j) => VirtualHttpRule(
        url: j['url'].toString(),
        okCode: (j['okCode'] as num?)?.toInt() ?? 200,
        okBody: (j['okBody'] ?? 'OK').toString(),
        failCode: (j['failCode'] as num?)?.toInt() ?? 502,
        failBody: (j['failBody'] ?? '502 Bad Gateway').toString(),
        requires: (j['requires'] as List<dynamic>? ?? const [])
            .map((e) => GoalCheck.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class GoalCheck {
  final String type;
  final Map<String, dynamic> params;
  final LocalizedText? label;

  const GoalCheck({required this.type, required this.params, this.label});

  factory GoalCheck.fromJson(Map<String, dynamic> j) => GoalCheck(
        type: j['type'].toString(),
        params: Map<String, dynamic>.from(j),
        label: j['label'] != null ? LocalizedText.fromJson(j['label']) : null,
      );
}

class LevelDef {
  final String id;
  final String module;
  final int order;
  final LocalizedText title;
  final LocalizedText subtitle;
  final LocalizedText incident;
  final LocalizedText goal;
  final LocalizedText debrief;
  final LocalizedText realWorldTip;
  final int xpReward;
  final int slaSeconds;
  final String hostname;
  final String cwd;
  final List<LocalizedText> hints;
  final List<String> quickChips;
  final List<String> solution;
  final List<TopologyNode> nodes;
  final List<TopologyEdge> edges;
  final Map<String, VirtualFile> files;
  final List<VirtualService> services;
  final List<VirtualProcess> processes;
  final List<VirtualContainer> containers;
  final List<String> dockerImages;
  final List<String> danglingImages;
  final Map<String, String> dnsRecords;
  final List<String> gitLog;
  final List<String> dmesg;
  final int diskTotalMb;
  final int diskBaseUsedMb;
  final List<VirtualHttpRule> httpRules;
  final List<GoalCheck> winChecks;
  final String? composeFile;
  final String? nginxFile;
  final List<String> flags;

  const LevelDef({
    required this.id,
    required this.module,
    required this.order,
    required this.title,
    required this.subtitle,
    required this.incident,
    required this.goal,
    required this.debrief,
    required this.realWorldTip,
    required this.xpReward,
    required this.slaSeconds,
    required this.hostname,
    required this.cwd,
    required this.hints,
    required this.quickChips,
    required this.solution,
    required this.nodes,
    required this.edges,
    required this.files,
    required this.services,
    required this.processes,
    required this.containers,
    required this.dockerImages,
    required this.danglingImages,
    required this.dnsRecords,
    required this.gitLog,
    required this.dmesg,
    required this.diskTotalMb,
    required this.diskBaseUsedMb,
    required this.httpRules,
    required this.winChecks,
    this.composeFile,
    this.nginxFile,
    this.flags = const [],
  });

  factory LevelDef.fromJson(Map<String, dynamic> j) {
    final env = (j['env'] as Map<String, dynamic>?) ?? const {};
    final files = <String, VirtualFile>{};
    final rawFiles = env['files'] as Map<String, dynamic>?;
    if (rawFiles != null) {
      rawFiles.forEach(
        (path, data) => files[path] = VirtualFile.fromJson(data as Map<String, dynamic>),
      );
    }
    final dns = <String, String>{};
    final rawDns = env['dns'] as Map<String, dynamic>?;
    if (rawDns != null) {
      rawDns.forEach((k, v) => dns[k] = v.toString());
    }
    return LevelDef(
      id: j['id'].toString(),
      module: j['module'].toString(),
      order: (j['order'] as num?)?.toInt() ?? 1,
      title: LocalizedText.fromJson(j['title']),
      subtitle: LocalizedText.fromJson(j['subtitle']),
      incident: LocalizedText.fromJson(j['incident']),
      goal: LocalizedText.fromJson(j['goal']),
      debrief: LocalizedText.fromJson(j['debrief']),
      realWorldTip: LocalizedText.fromJson(j['realWorldTip']),
      xpReward: (j['xp'] as num?)?.toInt() ?? 150,
      slaSeconds: (j['slaSeconds'] as num?)?.toInt() ?? 180,
      hostname: (env['hostname'] ?? 'prod-node-01').toString(),
      cwd: (env['cwd'] ?? '/home/ops').toString(),
      hints: (j['hints'] as List<dynamic>? ?? const [])
          .map(LocalizedText.fromJson)
          .toList(),
      quickChips: (j['quickChips'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      solution: (j['solution'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      nodes: (j['topology']?['nodes'] as List<dynamic>? ?? const [])
          .map((e) => TopologyNode.fromJson(e as Map<String, dynamic>))
          .toList(),
      edges: (j['topology']?['edges'] as List<dynamic>? ?? const [])
          .map((e) => TopologyEdge.fromJson(e as Map<String, dynamic>))
          .toList(),
      files: files,
      services: (env['services'] as List<dynamic>? ?? const [])
          .map((e) => VirtualService.fromJson(e as Map<String, dynamic>))
          .toList(),
      processes: (env['processes'] as List<dynamic>? ?? const [])
          .map((e) => VirtualProcess.fromJson(e as Map<String, dynamic>))
          .toList(),
      containers: (env['containers'] as List<dynamic>? ?? const [])
          .map((e) => VirtualContainer.fromJson(e as Map<String, dynamic>))
          .toList(),
      dockerImages: (env['dockerImages'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      danglingImages: (env['danglingImages'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      dnsRecords: dns,
      gitLog: (env['gitLog'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      dmesg: (env['dmesg'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      diskTotalMb: (env['diskTotalMb'] as num?)?.toInt() ?? 10000,
      diskBaseUsedMb: (env['diskBaseUsedMb'] as num?)?.toInt() ?? 2400,
      httpRules: (env['httpRules'] as List<dynamic>? ?? const [])
          .map((e) => VirtualHttpRule.fromJson(e as Map<String, dynamic>))
          .toList(),
      winChecks: (j['winChecks'] as List<dynamic>? ?? const [])
          .map((e) => GoalCheck.fromJson(e as Map<String, dynamic>))
          .toList(),
      composeFile: env['composeFile']?.toString(),
      nginxFile: env['nginxFile']?.toString(),
      flags: (env['flags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class SimState {
  final LevelDef level;
  String cwd;
  final Map<String, VirtualFile> files;
  final Map<String, VirtualService> services;
  final List<VirtualProcess> processes;
  final List<VirtualContainer> containers;
  final List<String> dockerImages;
  final List<String> danglingImages;
  final Map<String, String> dnsRecords;
  final Set<String> ranCommands;
  final Set<String> executedScripts;
  final Set<String> prunedImages;
  final Set<String> reloadedServices;
  final Set<String> events;
  int commandsCount = 0;

  SimState._({
    required this.level,
    required this.cwd,
    required this.files,
    required this.services,
    required this.processes,
    required this.containers,
    required this.dockerImages,
    required this.danglingImages,
    required this.dnsRecords,
    required this.ranCommands,
    required this.executedScripts,
    required this.prunedImages,
    required this.reloadedServices,
    required this.events,
  });

  factory SimState.fromLevel(LevelDef level) {
    final files = <String, VirtualFile>{};
    level.files.forEach((k, v) => files[k] = v.copyWith());
    final services = <String, VirtualService>{};
    for (final s in level.services) {
      services[s.name] = s.copyWith(logs: List<String>.from(s.logs));
    }
    return SimState._(
      level: level,
      cwd: level.cwd,
      files: files,
      services: services,
      processes: List<VirtualProcess>.from(level.processes),
      containers: level.containers
          .map((c) => c.copyWith(
                ports: Map<int, int>.from(c.ports),
                env: Map<String, String>.from(c.env),
                volumes: List<String>.from(c.volumes),
                logs: List<String>.from(c.logs),
              ))
          .toList(),
      dockerImages: List<String>.from(level.dockerImages),
      danglingImages: List<String>.from(level.danglingImages),
      dnsRecords: Map<String, String>.from(level.dnsRecords),
      ranCommands: <String>{},
      executedScripts: <String>{},
      prunedImages: <String>{},
      reloadedServices: <String>{},
      events: <String>{},
    );
  }

  int get diskUsedMb {
    var total = level.diskBaseUsedMb;
    for (final f in files.values) {
      total += f.sizeMb;
    }
    return total;
  }

  int get diskUsagePercent {
    if (level.diskTotalMb <= 0) return 0;
    return ((diskUsedMb / level.diskTotalMb) * 100).round().clamp(0, 100);
  }

  int get maxProcessCpu {
    if (processes.isEmpty) return 6;
    var sum = 0.0;
    for (final p in processes) {
      sum += p.cpu;
    }
    return sum.round().clamp(0, 100);
  }

  List<String> get editableFiles => files.entries
      .where((e) => e.value.editable)
      .map((e) => e.key)
      .toList()
    ..sort();
}

enum TerminalLineKind { command, stdout, stderr, success, info, explain }

class TerminalLine {
  final String text;
  final TerminalLineKind kind;
  final DateTime at;

  TerminalLine({
    required this.text,
    required this.kind,
    DateTime? at,
  }) : at = at ?? DateTime.now();
}

class CommandResult {
  final List<TerminalLine> lines;
  final String? openEditorPath;
  final bool clearTerminal;
  final bool stateChanged;

  const CommandResult({
    this.lines = const [],
    this.openEditorPath,
    this.clearTerminal = false,
    this.stateChanged = true,
  });
}

class LevelProgress {
  final int bestStars; // 0..3
  final int bestSeconds;
  final Difficulty? bestDifficulty;

  const LevelProgress({
    required this.bestStars,
    required this.bestSeconds,
    this.bestDifficulty,
  });

  Map<String, dynamic> toJson() => {
        'stars': bestStars,
        'seconds': bestSeconds,
        'difficulty': bestDifficulty?.id,
      };

  factory LevelProgress.fromJson(Map<String, dynamic> j) => LevelProgress(
        bestStars: (j['stars'] as num?)?.toInt() ?? 0,
        bestSeconds: (j['seconds'] as num?)?.toInt() ?? 0,
        bestDifficulty:
            j['difficulty'] != null ? DifficultyX.fromId(j['difficulty'].toString()) : null,
      );
}
