import '../core/models.dart';

class CheckResult {
  final GoalCheck check;
  final bool passed;

  const CheckResult({required this.check, required this.passed});
}

class GoalValidator {
  static bool evaluate(GoalCheck check, SimState state) {
    final p = check.params;
    switch (check.type) {
      case 'file_exists':
        return state.files.containsKey(p['path']?.toString() ?? '');
      case 'file_missing':
        final path = p['path']?.toString() ?? '';
        final f = state.files[path];
        return f == null || f.sizeMb == 0;
      case 'file_contains':
        final f = state.files[p['path']?.toString() ?? ''];
        final needle = p['value']?.toString() ?? '';
        return f != null && f.content.contains(needle);
      case 'file_not_contains':
        final f = state.files[p['path']?.toString() ?? ''];
        final needle = p['value']?.toString() ?? '';
        return f != null && !f.content.contains(needle);
      case 'file_executable':
        final f = state.files[p['path']?.toString() ?? ''];
        return f != null && f.isExecutable;
      case 'disk_below':
        final limit = (p['percent'] as num?)?.toInt() ?? 80;
        return state.diskUsagePercent <= limit;
      case 'service_active':
        final name = _normSvc(p['name']?.toString() ?? '');
        final svc = state.services[name];
        return svc != null && svc.active;
      case 'service_reloaded':
        final name = _normSvc(p['name']?.toString() ?? '');
        return state.reloadedServices.contains(name);
      case 'process_absent':
        final match = p['match']?.toString() ?? '';
        return !state.processes.any((proc) => proc.command.contains(match));
      case 'dns_equals':
        final host = p['host']?.toString() ?? '';
        final ip = p['ip']?.toString() ?? '';
        final hostsFile = state.files['/etc/hosts']?.content ?? '';
        final inHosts = hostsFile.split('\n').any((line) {
          final clean = line.split('#').first.trim();
          return clean.contains(ip) && clean.contains(host);
        });
        return state.dnsRecords[host] == ip || inHosts;
      case 'container_up':
        final name = p['name']?.toString() ?? '';
        final c = _findContainer(state, name);
        return c != null && c.isUp;
      case 'container_absent':
        final name = p['name']?.toString() ?? '';
        return _findContainer(state, name) == null;
      case 'container_port':
        final name = p['name']?.toString() ?? '';
        final hostPort = (p['hostPort'] as num?)?.toInt();
        final containerPort = (p['containerPort'] as num?)?.toInt();
        final c = _findContainer(state, name);
        if (c == null || !c.isUp) return false;
        if (hostPort != null && containerPort != null) {
          return c.ports[hostPort] == containerPort;
        }
        if (hostPort != null) return c.ports.containsKey(hostPort);
        return c.ports.isNotEmpty;
      case 'container_env':
        final name = p['name']?.toString() ?? '';
        final key = p['key']?.toString() ?? '';
        final val = p['value']?.toString();
        final c = _findContainer(state, name);
        if (c == null || !c.isUp) return false;
        if (!c.env.containsKey(key)) return false;
        if (val != null) return c.env[key] == val;
        return (c.env[key] ?? '').isNotEmpty;
      case 'container_volume':
        final name = p['name']?.toString() ?? '';
        final needle = p['match']?.toString() ?? '';
        final c = _findContainer(state, name);
        if (c == null) return false;
        return c.volumes.any((v) => v.contains(needle));
      case 'container_image':
        final name = p['name']?.toString() ?? '';
        final image = p['image']?.toString() ?? '';
        final c = _findContainer(state, name);
        return c != null && c.isUp && c.image == image;
      case 'container_min_mem':
        final name = p['name']?.toString() ?? '';
        final minMb = (p['mb'] as num?)?.toInt() ?? 256;
        final c = _findContainer(state, name);
        return c != null && c.isUp && c.memoryLimitMb >= minMb;
      case 'dangling_empty':
        return state.danglingImages.isEmpty;
      case 'script_executed':
        final path = p['path']?.toString() ?? '';
        return state.executedScripts.contains(path);
      case 'command_ran':
        final match = p['match']?.toString() ?? '';
        return state.ranCommands.any((cmd) => cmd.contains(match));
      case 'event':
        final ev = p['name']?.toString() ?? '';
        return state.events.contains(ev);
      case 'http_ok':
        final url = p['url']?.toString() ?? '';
        for (final rule in state.level.httpRules) {
          if (rule.url == url) {
            return rule.requires.every((sub) => evaluate(sub, state));
          }
        }
        return false;
      default:
        return false;
    }
  }

  static List<CheckResult> evaluateAll(SimState state) {
    return state.level.winChecks
        .map((c) => CheckResult(check: c, passed: evaluate(c, state)))
        .toList();
  }

  static bool isLevelSolved(SimState state) {
    if (state.level.winChecks.isEmpty) return false;
    return state.level.winChecks.every((c) => evaluate(c, state));
  }

  static VirtualContainer? _findContainer(SimState state, String name) {
    for (final c in state.containers) {
      if (c.name == name) return c;
    }
    return null;
  }

  static String _normSvc(String raw) =>
      raw.endsWith('.service') ? raw.substring(0, raw.length - 8) : raw;
}
