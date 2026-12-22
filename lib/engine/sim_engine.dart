import '../core/i18n.dart';
import '../core/models.dart';
import 'validator.dart';

class SimEngine {
  final AppLanguage lang;

  const SimEngine({this.lang = AppLanguage.ru});

  bool get _ru => lang == AppLanguage.ru;

  CommandResult execute(SimState state, String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return const CommandResult(stateChanged: false);
    }

    state.commandsCount++;
    state.ranCommands.add(trimmed);

    final lines = <TerminalLine>[
      TerminalLine(text: '\$ $trimmed', kind: TerminalLineKind.command),
    ];

    if (trimmed == 'clear') {
      return const CommandResult(clearTerminal: true, stateChanged: false);
    }

    // Handle simple pipe `cmd | grep pattern`
    if (trimmed.contains('|')) {
      final parts = trimmed.split('|').map((s) => s.trim()).toList();
      if (parts.length == 2 && parts[1].startsWith('grep')) {
        final left = _execSingle(state, parts[0]);
        final grepArgs = _tokenize(parts[1]).skip(1).toList();
        final ignoreCase = grepArgs.contains('-i');
        final pattern = grepArgs.firstWhere((a) => !a.startsWith('-'), orElse: () => '');
        if (pattern.isEmpty) {
          lines.add(_err('grep: missing pattern'));
          return CommandResult(lines: lines);
        }
        final matched = left.lines
            .where((l) => l.kind == TerminalLineKind.stdout)
            .where((l) => ignoreCase
                ? l.text.toLowerCase().contains(pattern.toLowerCase())
                : l.text.contains(pattern))
            .toList();
        if (matched.isEmpty) {
          lines.add(_out(_ru ? '(совпадений не найдено)' : '(no matches)'));
        } else {
          lines.addAll(matched);
        }
        _maybeExplain(lines, 'grep');
        return CommandResult(lines: lines);
      }
    }

    // Handle simple redirection `echo "..." > /path` or `>> /path`
    final redirAppend = RegExp(r'^echo\s+(.+?)\s*>>\s*(\S+)$').firstMatch(trimmed);
    final redirOverwrite = RegExp(r'^echo\s+(.+?)\s*>\s*(\S+)$').firstMatch(trimmed);
    if (redirAppend != null || redirOverwrite != null) {
      final m = (redirAppend ?? redirOverwrite)!;
      final isAppend = redirAppend != null;
      final text = _stripQuotes(m.group(1)!.trim());
      final path = _resolvePath(state.cwd, m.group(2)!.trim());
      final existing = state.files[path];
      if (existing != null) {
        final nextContent = isAppend
            ? '${existing.content}${existing.content.endsWith('\n') || existing.content.isEmpty ? '' : '\n'}$text\n'
            : '$text\n';
        state.files[path] = existing.copyWith(content: nextContent);
      } else {
        state.files[path] = VirtualFile(
          content: '$text\n',
          permissions: 'rw-r--r--',
          owner: 'ops',
          sizeMb: 1,
          editable: true,
        );
      }
      if (path == '/etc/hosts') {
        _syncDnsFromHosts(state);
      }
      lines.add(_ok(_ru ? 'Записано в $path' : 'Written to $path'));
      _maybeExplain(lines, 'echo');
      return CommandResult(lines: lines);
    }

    // Handle direct truncate `> /path`
    final truncRedir = RegExp(r'^>\s*(\S+)$').firstMatch(trimmed);
    if (truncRedir != null) {
      final path = _resolvePath(state.cwd, truncRedir.group(1)!);
      final f = state.files[path];
      if (f == null) {
        lines.add(_err('sh: $path: No such file'));
      } else {
        state.files[path] = f.copyWith(content: '', sizeMb: 0);
        lines.add(_ok(_ru ? 'Файл $path очищен (0 MB)' : 'Truncated $path (0 MB)'));
      }
      return CommandResult(lines: lines);
    }

    final single = _execSingle(state, trimmed);
    lines.addAll(single.lines);
    return CommandResult(
      lines: lines,
      openEditorPath: single.openEditorPath,
      stateChanged: single.stateChanged,
    );
  }

  CommandResult _execSingle(SimState state, String input) {
    final tokens = _tokenize(input);
    if (tokens.isEmpty) return const CommandResult(stateChanged: false);
    final cmd = tokens[0];
    final args = tokens.sublist(1);
    final lines = <TerminalLine>[];

    // Direct script execution: ./deploy.sh or /opt/app/deploy.sh
    if (cmd.startsWith('./') || cmd.startsWith('/')) {
      return _runScript(state, _resolvePath(state.cwd, cmd));
    }

    switch (cmd) {
      case 'help':
        lines.add(_info(_ru ? 'Доступные команды:' : 'Available commands:'));
        lines.add(_out('  Linux:   ls, cd, pwd, cat, head, tail, grep, rm, chmod, touch, mkdir, edit/nano, sed -i, echo >'));
        lines.add(_out('  System:  df -h, du -sh, ps aux, top, kill, free -h, dmesg, whoami, hostname, bash'));
        lines.add(_out('  Service: systemctl status|start|stop|restart|reload, journalctl -u, nginx -t|-s reload'));
        lines.add(_out('  Network: ss -tulpn, curl, dig, ping'));
        lines.add(_out('  Docker:  docker ps|images|logs|inspect|stats|run|stop|start|restart|rm|image prune|system df'));
        lines.add(_out('  Compose: docker compose up -d | ps | logs | down'));
        lines.add(_out('  Git/UI:  git log --oneline, clear, help'));
        return CommandResult(lines: lines, stateChanged: false);

      case 'pwd':
        lines.add(_out(state.cwd));
        _maybeExplain(lines, 'pwd');
        return CommandResult(lines: lines, stateChanged: false);

      case 'whoami':
        lines.add(_out('ops'));
        return CommandResult(lines: lines, stateChanged: false);

      case 'hostname':
        lines.add(_out(state.level.hostname));
        return CommandResult(lines: lines, stateChanged: false);

      case 'uname':
        lines.add(_out('Linux ${state.level.hostname} 6.6.14-opsquest x86_64 GNU/Linux'));
        return CommandResult(lines: lines, stateChanged: false);

      case 'uptime':
        final load = (state.maxProcessCpu / 25).toStringAsFixed(2);
        lines.add(_out(' 23:14:02 up 14 days,  3:21,  1 user,  load average: $load, ${(state.maxProcessCpu / 32).toStringAsFixed(2)}, 0.42'));
        return CommandResult(lines: lines, stateChanged: false);

      case 'free':
        final usedMem = 640 + state.containers.where((c) => c.isUp).fold<int>(0, (s, c) => s + c.memoryUsageMb);
        lines.add(_out('              total        used        free      shared  buff/cache   available'));
        lines.add(_out('Mem:          2.0Gi      ${usedMem}Mi       ${(2048 - usedMem).clamp(128, 2048)}Mi        12Mi       310Mi      ${(2048 - usedMem + 240).clamp(180, 2048)}Mi'));
        _maybeExplain(lines, 'free');
        return CommandResult(lines: lines, stateChanged: false);

      case 'cd':
        final target = args.isEmpty ? '/home/ops' : args.first;
        final resolved = _resolvePath(state.cwd, target);
        if (_dirExists(state, resolved)) {
          state.cwd = resolved;
          _maybeExplain(lines, 'cd');
        } else {
          lines.add(_err('cd: $target: No such file or directory'));
        }
        return CommandResult(lines: lines, stateChanged: false);

      case 'ls':
        final long = args.any((a) => a.startsWith('-') && a.contains('l'));
        final pathArg = args.firstWhere((a) => !a.startsWith('-'), orElse: () => state.cwd);
        final dir = _resolvePath(state.cwd, pathArg);
        if (state.files.containsKey(dir)) {
          final f = state.files[dir]!;
          lines.add(_out(long
              ? '-${f.permissions} 1 ${f.owner} ${f.owner} ${f.sizeMb}M $dir'
              : _baseName(dir)));
          _maybeExplain(lines, 'ls');
          return CommandResult(lines: lines, stateChanged: false);
        }
        final entries = _listDir(state, dir);
        if (entries.isEmpty) {
          lines.add(_err('ls: cannot access \'$pathArg\': No such file or directory'));
        } else if (long) {
          for (final e in entries) {
            if (e.isDir) {
              lines.add(_out('drwxr-xr-x 2 root root 4096 ${e.name}/'));
            } else {
              final f = e.file!;
              lines.add(_out('-${f.permissions} 1 ${f.owner} ${f.owner} ${f.sizeMb.toString().padLeft(4)}M ${e.name}'));
            }
          }
        } else {
          lines.add(_out(entries.map((e) => e.isDir ? '${e.name}/' : e.name).join('  ')));
        }
        _maybeExplain(lines, 'ls');
        return CommandResult(lines: lines, stateChanged: false);

      case 'cat':
      case 'head':
      case 'tail':
        final paths = args.where((a) => !a.startsWith('-') && int.tryParse(a) == null).toList();
        if (paths.isEmpty) {
          lines.add(_err('$cmd: missing file operand'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        final path = _resolvePath(state.cwd, paths.first);
        final file = state.files[path];
        if (file == null) {
          lines.add(_err('$cmd: $path: No such file or directory'));
        } else {
          final contentLines = file.content.trimRight().split('\n');
          if (cmd == 'tail') {
            final n = _parseTailN(args) ?? 15;
            final slice = contentLines.length > n
                ? contentLines.sublist(contentLines.length - n)
                : contentLines;
            for (final l in slice) {
              lines.add(_out(l));
            }
          } else if (cmd == 'head') {
            final n = _parseTailN(args) ?? 10;
            for (final l in contentLines.take(n)) {
              lines.add(_out(l));
            }
          } else {
            for (final l in contentLines) {
              lines.add(_out(l));
            }
          }
          _maybeExplain(lines, cmd);
        }
        return CommandResult(lines: lines, stateChanged: false);

      case 'grep':
        final ignoreCase = args.contains('-i');
        final pos = args.where((a) => !a.startsWith('-')).toList();
        if (pos.length < 2) {
          lines.add(_err('Usage: grep [-i] <pattern> <file>'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        final pattern = pos[0];
        final path = _resolvePath(state.cwd, pos[1]);
        final file = state.files[path];
        if (file == null) {
          lines.add(_err('grep: $path: No such file or directory'));
        } else {
          final matches = file.content.split('\n').where((l) {
            return ignoreCase
                ? l.toLowerCase().contains(pattern.toLowerCase())
                : l.contains(pattern);
          }).toList();
          if (matches.isEmpty) {
            lines.add(_out(_ru ? '(совпадений не найдено)' : '(no matches)'));
          } else {
            for (final m in matches) {
              lines.add(_out(m));
            }
          }
          _maybeExplain(lines, 'grep');
        }
        return CommandResult(lines: lines, stateChanged: false);

      case 'find':
        final root = args.isNotEmpty && !args.first.startsWith('-')
            ? _resolvePath(state.cwd, args.first)
            : state.cwd;
        final nameIdx = args.indexOf('-name');
        final pat = (nameIdx != -1 && nameIdx + 1 < args.length)
            ? args[nameIdx + 1].replaceAll('*', '')
            : '';
        final found = state.files.keys
            .where((p) => root == '/' || p.startsWith(root))
            .where((p) => pat.isEmpty || _baseName(p).contains(pat))
            .toList()
          ..sort();
        for (final p in found) {
          lines.add(_out(p));
        }
        _maybeExplain(lines, 'find');
        return CommandResult(lines: lines, stateChanged: false);

      case 'touch':
        if (args.isEmpty) {
          lines.add(_err('touch: missing file operand'));
          return CommandResult(lines: lines);
        }
        final path = _resolvePath(state.cwd, args.first);
        state.files.putIfAbsent(
          path,
          () => const VirtualFile(content: '', editable: true),
        );
        lines.add(_ok(_ru ? 'Создан файл $path' : 'Created $path'));
        return CommandResult(lines: lines);

      case 'rm':
        final targets = args.where((a) => !a.startsWith('-')).toList();
        if (targets.isEmpty) {
          lines.add(_err('rm: missing operand'));
          return CommandResult(lines: lines);
        }
        final path = _resolvePath(state.cwd, targets.first);
        if (state.files.containsKey(path)) {
          final freed = state.files[path]!.sizeMb;
          state.files.remove(path);
          lines.add(_ok(_ru
              ? 'Удалён $path (освобождено ${freed}MB)'
              : 'Removed $path (freed ${freed}MB)'));
          _maybeExplain(lines, 'rm');
        } else {
          lines.add(_err('rm: cannot remove \'$path\': No such file'));
        }
        return CommandResult(lines: lines);

      case 'truncate':
        final target = args.lastWhere((a) => !a.startsWith('-') && a != '0', orElse: () => '');
        final path = _resolvePath(state.cwd, target);
        final f = state.files[path];
        if (f == null) {
          lines.add(_err('truncate: cannot open \'$path\': No such file'));
        } else {
          state.files[path] = f.copyWith(content: '', sizeMb: 0);
          lines.add(_ok(_ru ? 'Очищен $path (0MB)' : 'Truncated $path (0MB)'));
          _maybeExplain(lines, 'truncate');
        }
        return CommandResult(lines: lines);

      case 'chmod':
        if (args.length < 2) {
          lines.add(_err('Usage: chmod <mode> <file>'));
          return CommandResult(lines: lines);
        }
        final mode = args[0];
        final path = _resolvePath(state.cwd, args[1]);
        final f = state.files[path];
        if (f == null) {
          lines.add(_err('chmod: cannot access \'$path\': No such file'));
        } else if (mode.contains('+x') || mode == '755' || mode == '700' || mode == '775') {
          state.files[path] = f.copyWith(permissions: 'rwxr-xr-x');
          lines.add(_ok(_ru ? 'Права $path обновлены -> rwxr-xr-x' : 'Updated $path -> rwxr-xr-x'));
          _maybeExplain(lines, 'chmod');
        } else {
          state.files[path] = f.copyWith(permissions: 'rw-r--r--');
          lines.add(_ok(_ru ? 'Права $path обновлены ($mode)' : 'Updated $path ($mode)'));
        }
        return CommandResult(lines: lines);

      case 'chown':
        if (args.length < 2) {
          lines.add(_err('Usage: chown <user> <file>'));
          return CommandResult(lines: lines);
        }
        final owner = args[0].split(':').first;
        final path = _resolvePath(state.cwd, args[1]);
        final f = state.files[path];
        if (f == null) {
          lines.add(_err('chown: cannot access \'$path\': No such file'));
        } else {
          state.files[path] = f.copyWith(owner: owner);
          lines.add(_ok(_ru ? 'Владелец $path -> $owner' : 'Owner of $path -> $owner'));
          _maybeExplain(lines, 'chown');
        }
        return CommandResult(lines: lines);

      case 'bash':
      case 'sh':
        if (args.isEmpty) {
          lines.add(_err('$cmd: missing script path'));
          return CommandResult(lines: lines);
        }
        return _runScript(state, _resolvePath(state.cwd, args.first));

      case 'edit':
      case 'nano':
      case 'vim':
      case 'vi':
        if (args.isEmpty) {
          final firstEditable = state.editableFiles.isNotEmpty ? state.editableFiles.first : null;
          if (firstEditable != null) {
            lines.add(_info(_ru ? 'Открыт редактор: $firstEditable' : 'Opening editor: $firstEditable'));
            return CommandResult(lines: lines, openEditorPath: firstEditable, stateChanged: false);
          }
          lines.add(_err('Usage: edit <file>'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        final path = _resolvePath(state.cwd, args.first);
        if (!state.files.containsKey(path)) {
          lines.add(_err('$cmd: $path: No such file or directory'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        lines.add(_info(_ru ? 'Открыт редактор: $path' : 'Opening editor: $path'));
        return CommandResult(lines: lines, openEditorPath: path, stateChanged: false);

      case 'sed':
        return _handleSed(state, args, lines);

      case 'df':
        final totalGb = (state.level.diskTotalMb / 1000).toStringAsFixed(1);
        final usedGb = (state.diskUsedMb / 1000).toStringAsFixed(1);
        final availGb = ((state.level.diskTotalMb - state.diskUsedMb).clamp(0, 999999) / 1000).toStringAsFixed(1);
        final pct = state.diskUsagePercent;
        lines.add(_out('Filesystem      Size  Used Avail Use% Mounted on'));
        lines.add(TerminalLine(
          text: '/dev/sda1       ${totalGb}G  ${usedGb}G  ${availGb}G  $pct% /',
          kind: pct >= 90 ? TerminalLineKind.stderr : TerminalLineKind.stdout,
        ));
        _maybeExplain(lines, 'df');
        return CommandResult(lines: lines, stateChanged: false);

      case 'du':
        final target = args.firstWhere((a) => !a.startsWith('-'), orElse: () => '/var/log');
        final clean = _resolvePath(state.cwd, target.replaceAll('/*', ''));
        final matched = state.files.entries
            .where((e) => e.key.startsWith(clean == '/' ? '/' : clean))
            .toList()
          ..sort((a, b) => b.value.sizeMb.compareTo(a.value.sizeMb));
        if (matched.isEmpty) {
          lines.add(_out('4.0K\t$clean'));
        } else {
          for (final e in matched) {
            final size = e.value.sizeMb >= 1000
                ? '${(e.value.sizeMb / 1000).toStringAsFixed(1)}G'
                : '${e.value.sizeMb}M';
            lines.add(TerminalLine(
              text: '$size\t${e.key}',
              kind: e.value.sizeMb >= 2000 ? TerminalLineKind.stderr : TerminalLineKind.stdout,
            ));
          }
        }
        _maybeExplain(lines, 'du');
        return CommandResult(lines: lines, stateChanged: false);

      case 'ps':
      case 'top':
        lines.add(_out('USER       PID  %CPU %MEM COMMAND'));
        for (final p in state.processes) {
          lines.add(TerminalLine(
            text: '${p.user.padRight(9)} ${p.pid.toString().padLeft(4)}  ${p.cpu.toStringAsFixed(1).padLeft(4)} ${p.mem.toStringAsFixed(1).padLeft(4)} ${p.command}',
            kind: p.cpu >= 50 ? TerminalLineKind.stderr : TerminalLineKind.stdout,
          ));
        }
        _maybeExplain(lines, cmd);
        return CommandResult(lines: lines, stateChanged: false);

      case 'kill':
        final pidStr = args.lastWhere((a) => int.tryParse(a) != null, orElse: () => '');
        final pid = int.tryParse(pidStr);
        if (pid == null) {
          lines.add(_err('Usage: kill [-9] <pid>'));
          return CommandResult(lines: lines);
        }
        final idx = state.processes.indexWhere((p) => p.pid == pid);
        if (idx == -1) {
          lines.add(_err('kill: ($pid) - No such process'));
        } else if (!state.processes[idx].killable) {
          lines.add(_err('kill: ($pid) - Operation not permitted (critical system process)'));
        } else {
          final removed = state.processes.removeAt(idx);
          lines.add(_ok(_ru
              ? 'Процесс ${removed.command} (PID $pid) завершён. Нагрузка CPU упала!'
              : 'Terminated ${removed.command} (PID $pid). CPU load dropped!'));
          _maybeExplain(lines, 'kill');
        }
        return CommandResult(lines: lines);

      case 'dmesg':
        if (state.level.dmesg.isEmpty) {
          lines.add(_out('[    0.000000] Linux version 6.6.14-opsquest'));
          lines.add(_out('[   12.310002] systemd[1]: Reached target Multi-User System.'));
        } else {
          for (final d in state.level.dmesg) {
            lines.add(TerminalLine(
              text: d,
              kind: d.toLowerCase().contains('oom') || d.toLowerCase().contains('kill')
                  ? TerminalLineKind.stderr
                  : TerminalLineKind.stdout,
            ));
          }
        }
        _maybeExplain(lines, 'dmesg');
        return CommandResult(lines: lines, stateChanged: false);

      case 'systemctl':
        return _handleSystemctl(state, args, lines);

      case 'journalctl':
        return _handleJournalctl(state, args, lines);

      case 'nginx':
        return _handleNginx(state, args, lines);

      case 'ss':
      case 'netstat':
        lines.add(_out('Netid  State   Local Address:Port   Process'));
        for (final svc in state.services.values) {
          if (svc.active && svc.port != null) {
            lines.add(_out('tcp    LISTEN  0.0.0.0:${svc.port.toString().padRight(13)} ${svc.name}'));
          }
        }
        for (final c in state.containers) {
          if (c.isUp) {
            for (final p in c.ports.keys) {
              lines.add(_out('tcp    LISTEN  0.0.0.0:${p.toString().padRight(13)} docker-proxy (${c.name})'));
            }
          }
        }
        _maybeExplain(lines, 'ss');
        return CommandResult(lines: lines, stateChanged: false);

      case 'curl':
        return _handleCurl(state, args, lines);

      case 'dig':
      case 'nslookup':
        final host = args.firstWhere((a) => !a.startsWith('-'), orElse: () => '');
        if (host.isEmpty) {
          lines.add(_err('Usage: dig <hostname>'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        _syncDnsFromHosts(state);
        final ip = state.dnsRecords[host];
        lines.add(_out(';; QUESTION SECTION: $host. IN A'));
        if (ip == null) {
          lines.add(_err(';; status: NXDOMAIN ($host not found)'));
        } else {
          lines.add(_out(';; ANSWER SECTION:'));
          lines.add(_out('$host.\t\t60\tIN\tA\t$ip'));
        }
        _maybeExplain(lines, 'dig');
        return CommandResult(lines: lines, stateChanged: false);

      case 'ping':
        final host = args.firstWhere((a) => !a.startsWith('-') && int.tryParse(a) == null, orElse: () => '');
        if (host.isEmpty) {
          lines.add(_err('Usage: ping <host>'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        _syncDnsFromHosts(state);
        final ip = host == 'localhost' || host == '127.0.0.1'
            ? '127.0.0.1'
            : state.dnsRecords[host];
        if (ip == null) {
          lines.add(_err('ping: $host: Name or service not known'));
        } else {
          lines.add(_out('PING $host ($ip) 56(84) bytes of data.'));
          lines.add(_out('64 bytes from $ip: icmp_seq=1 ttl=64 time=0.42 ms'));
          lines.add(_out('64 bytes from $ip: icmp_seq=2 ttl=64 time=0.39 ms'));
          lines.add(_ok('2 packets transmitted, 2 received, 0% packet loss'));
        }
        _maybeExplain(lines, 'ping');
        return CommandResult(lines: lines, stateChanged: false);

      case 'docker':
        return _handleDocker(state, args, lines);

      case 'docker-compose':
        return _handleDockerCompose(state, args, lines);

      case 'git':
        if (args.isNotEmpty && args[0] == 'log') {
          if (state.level.gitLog.isEmpty) {
            lines.add(_out('a1b2c3d chore: initial setup'));
          } else {
            for (final entry in state.level.gitLog) {
              lines.add(_out(entry));
            }
          }
          _maybeExplain(lines, 'git log');
          return CommandResult(lines: lines, stateChanged: false);
        }
        if (args.isNotEmpty && args[0] == 'status') {
          lines.add(_out('On branch main — working tree clean'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        lines.add(_err('Supported: git log --oneline, git status'));
        return CommandResult(lines: lines, stateChanged: false);

      default:
        lines.add(_err('$cmd: command not found. ${_ru ? "Введи help для списка команд." : "Type help for available commands."}'));
        return CommandResult(lines: lines, stateChanged: false);
    }
  }

  CommandResult _runScript(SimState state, String path) {
    final lines = <TerminalLine>[];
    final f = state.files[path];
    if (f == null) {
      lines.add(_err('bash: $path: No such file or directory'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    if (!f.isExecutable) {
      lines.add(_err('bash: $path: Permission denied (-${f.permissions})'));
      lines.add(_info(_ru
          ? 'Подсказка: проверь права через ls -la и добавь +x командой chmod.'
          : 'Tip: check permissions with ls -la and add +x via chmod.'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    state.executedScripts.add(path);
    lines.add(_ok(_ru ? '▶ Выполняется $path...' : '▶ Running $path...'));
    lines.add(_ok(_ru ? '✔ Деплой успешно завершён!' : '✔ Deploy completed successfully!'));
    return CommandResult(lines: lines);
  }

  CommandResult _handleSed(SimState state, List<String> args, List<TerminalLine> lines) {
    final expr = args.firstWhere((a) => a.startsWith('s/'), orElse: () => '');
    final fileArg = args.lastWhere((a) => !a.startsWith('-') && !a.startsWith('s/'), orElse: () => '');
    if (expr.isEmpty || fileArg.isEmpty) {
      lines.add(_err('Usage: sed -i s/old/new/ <file>'));
      return CommandResult(lines: lines);
    }
    final parts = expr.split('/');
    if (parts.length < 3) {
      lines.add(_err('sed: invalid substitution expression'));
      return CommandResult(lines: lines);
    }
    final from = parts[1];
    final to = parts[2];
    final path = _resolvePath(state.cwd, fileArg);
    final f = state.files[path];
    if (f == null) {
      lines.add(_err('sed: can\'t read $path: No such file'));
      return CommandResult(lines: lines);
    }
    if (!f.content.contains(from)) {
      lines.add(_info(_ru ? 'Строка "$from" не найдена в $path' : '"$from" not found in $path'));
    } else {
      state.files[path] = f.copyWith(content: f.content.replaceAll(from, to));
      if (path == '/etc/hosts') _syncDnsFromHosts(state);
      lines.add(_ok(_ru ? 'Обновлено $path: "$from" → "$to"' : 'Updated $path: "$from" → "$to"'));
    }
    _maybeExplain(lines, 'sed');
    return CommandResult(lines: lines);
  }

  CommandResult _handleSystemctl(SimState state, List<String> args, List<TerminalLine> lines) {
    if (args.isEmpty) {
      lines.add(_err('Usage: systemctl status|start|restart|reload|stop <service>'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    final action = args[0];
    if (action == 'list-units') {
      for (final s in state.services.values) {
        final st = s.active ? 'active (running)' : 'failed';
        lines.add(TerminalLine(
          text: '${s.name}.service   loaded   $st',
          kind: s.active ? TerminalLineKind.stdout : TerminalLineKind.stderr,
        ));
      }
      return CommandResult(lines: lines, stateChanged: false);
    }
    if (args.length < 2) {
      lines.add(_err('systemctl: missing service name'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    final name = _normSvc(args[1]);
    final svc = state.services[name];
    if (svc == null) {
      lines.add(_err('Unit $name.service could not be found.'));
      return CommandResult(lines: lines, stateChanged: false);
    }

    switch (action) {
      case 'status':
        lines.add(_out('● ${svc.name}.service - ${svc.description}'));
        lines.add(TerminalLine(
          text: svc.active
              ? '   Active: active (running) since today'
              : '   Active: failed (Result: exit-code)',
          kind: svc.active ? TerminalLineKind.success : TerminalLineKind.stderr,
        ));
        if (svc.port != null && svc.active) {
          lines.add(_out('   Listen: 0.0.0.0:${svc.port}'));
        }
        if (svc.logs.isNotEmpty) {
          lines.add(_out('   Last log: ${svc.logs.last}'));
        }
        _maybeExplain(lines, 'systemctl status');
        return CommandResult(lines: lines, stateChanged: false);

      case 'start':
      case 'restart':
      case 'reload':
        final reqPath = svc.requiresFilePath;
        final reqNeedle = svc.requiresFileContains;
        if (reqPath != null && reqNeedle != null) {
          final f = state.files[reqPath];
          if (f == null || !f.content.contains(reqNeedle)) {
            lines.add(_err('Job for ${svc.name}.service failed!'));
            lines.add(_err(_ru
                ? 'Проверь логи: journalctl -u ${svc.name} (конфиг $reqPath всё ещё неверен)'
                : 'Check logs: journalctl -u ${svc.name} ($reqPath is still invalid)'));
            return CommandResult(lines: lines);
          }
        }
        final updatedLogs = List<String>.from(svc.logs)
          ..add('[INFO] ${svc.name}.service ${action}ed successfully.');
        state.services[name] = svc.copyWith(active: true, logs: updatedLogs);
        if (action == 'reload' || action == 'restart') {
          state.reloadedServices.add(name);
        }
        lines.add(_ok('✔ ${svc.name}.service is now active (running)'));
        _maybeExplain(lines, 'systemctl restart');
        return CommandResult(lines: lines);

      case 'stop':
        state.services[name] = svc.copyWith(active: false);
        lines.add(_info('${svc.name}.service stopped.'));
        return CommandResult(lines: lines);

      case 'enable':
        state.services[name] = svc.copyWith(enabled: true);
        lines.add(_ok('Created symlink for ${svc.name}.service'));
        return CommandResult(lines: lines);

      default:
        lines.add(_err('Unknown systemctl action: $action'));
        return CommandResult(lines: lines, stateChanged: false);
    }
  }

  CommandResult _handleJournalctl(SimState state, List<String> args, List<TerminalLine> lines) {
    final uIdx = args.indexOf('-u');
    final name = (uIdx != -1 && uIdx + 1 < args.length)
        ? _normSvc(args[uIdx + 1])
        : (state.services.keys.isNotEmpty ? state.services.keys.first : '');
    final svc = state.services[name];
    if (svc == null) {
      lines.add(_err('No journal files found for "$name".'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    for (final l in svc.logs) {
      lines.add(TerminalLine(
        text: l,
        kind: l.contains('ERROR') || l.contains('FAIL')
            ? TerminalLineKind.stderr
            : TerminalLineKind.stdout,
      ));
    }
    _maybeExplain(lines, 'journalctl');
    return CommandResult(lines: lines, stateChanged: false);
  }

  CommandResult _handleNginx(SimState state, List<String> args, List<TerminalLine> lines) {
    if (args.contains('-t')) {
      lines.add(_ok('nginx: the configuration file /etc/nginx/site.conf syntax is ok'));
      lines.add(_ok('nginx: configuration file /etc/nginx/site.conf test is successful'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    if (args.contains('-s') && args.contains('reload')) {
      final nginx = state.services['nginx'];
      if (nginx != null) {
        state.services['nginx'] = nginx.copyWith(active: true);
      }
      state.reloadedServices.add('nginx');
      lines.add(_ok('nginx: signal process started (config reloaded)'));
      _maybeExplain(lines, 'nginx -s reload');
      return CommandResult(lines: lines);
    }
    lines.add(_err('Supported: nginx -t, nginx -s reload'));
    return CommandResult(lines: lines, stateChanged: false);
  }

  CommandResult _handleCurl(SimState state, List<String> args, List<TerminalLine> lines) {
    final url = args.firstWhere((a) => a.startsWith('http'), orElse: () => 'http://localhost');
    final rule = state.level.httpRules.where((r) => r.url == url).firstOrNull;
    if (rule == null) {
      lines.add(_err('curl: (7) Failed to connect to $url'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    final ok = rule.requires.every((c) => GoalValidator.evaluate(c, state));
    if (ok) {
      lines.add(_ok('HTTP/1.1 ${rule.okCode} OK'));
      lines.add(_ok(rule.okBody));
      state.events.add('curl_ok:$url');
    } else {
      lines.add(_err('HTTP/1.1 ${rule.failCode}'));
      lines.add(_err(rule.failBody));
    }
    _maybeExplain(lines, 'curl');
    return CommandResult(lines: lines, stateChanged: false);
  }

  CommandResult _handleDocker(SimState state, List<String> args, List<TerminalLine> lines) {
    if (args.isEmpty) {
      lines.add(_err('Usage: docker ps|images|logs|inspect|stats|run|stop|start|restart|rm|compose|image|system'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    final sub = args[0];
    final rest = args.sublist(1);

    if (sub == 'compose') {
      return _handleDockerCompose(state, rest, lines);
    }

    switch (sub) {
      case 'ps':
        final showAll = rest.contains('-a');
        lines.add(_out('CONTAINER ID   IMAGE                  STATUS         PORTS                  NAMES'));
        final list = showAll ? state.containers : state.containers.where((c) => c.isUp).toList();
        if (list.isEmpty) {
          lines.add(_out(_ru ? '(нет запущенных контейнеров — попробуй docker ps -a)' : '(no running containers — try docker ps -a)'));
        }
        for (final c in list) {
          final portsStr = c.ports.entries.map((e) => '${e.key}->${e.value}').join(',');
          lines.add(TerminalLine(
            text: '${c.id.padRight(14)} ${c.image.padRight(22)} ${c.status.padRight(14)} ${portsStr.padRight(22)} ${c.name}',
            kind: c.isUp ? TerminalLineKind.success : TerminalLineKind.stderr,
          ));
        }
        _maybeExplain(lines, 'docker ps');
        return CommandResult(lines: lines, stateChanged: false);

      case 'images':
        lines.add(_out('REPOSITORY:TAG            SIZE'));
        for (final img in state.dockerImages) {
          lines.add(_out('${img.padRight(25)} 148MB'));
        }
        for (final d in state.danglingImages) {
          lines.add(TerminalLine(text: '${d.padRight(25)} 820MB (dangling)', kind: TerminalLineKind.stderr));
        }
        _maybeExplain(lines, 'docker images');
        return CommandResult(lines: lines, stateChanged: false);

      case 'logs':
        final name = rest.lastWhere((a) => !a.startsWith('-') && int.tryParse(a) == null, orElse: () => '');
        final c = _findContainer(state, name);
        if (c == null) {
          lines.add(_err('Error: No such container: $name'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        for (final l in c.logs) {
          lines.add(TerminalLine(
            text: l,
            kind: l.contains('ERROR') || l.contains('OOM') || l.contains('panic')
                ? TerminalLineKind.stderr
                : TerminalLineKind.stdout,
          ));
        }
        _maybeExplain(lines, 'docker logs');
        return CommandResult(lines: lines, stateChanged: false);

      case 'inspect':
        final name = rest.lastWhere((a) => !a.startsWith('-'), orElse: () => '');
        final c = _findContainer(state, name);
        if (c == null) {
          lines.add(_err('Error: No such object: $name'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        lines.add(_out('{'));
        lines.add(_out('  "Name": "/${c.name}",'));
        lines.add(_out('  "Image": "${c.image}",'));
        lines.add(_out('  "Status": "${c.status}",'));
        lines.add(_out('  "MemoryLimitMB": ${c.memoryLimitMb},'));
        lines.add(_out('  "Env": ${c.env.entries.map((e) => '${e.key}=${e.value}').toList()},'));
        lines.add(_out('  "Ports": ${c.ports},'));
        lines.add(_out('  "Volumes": ${c.volumes}'));
        lines.add(_out('}'));
        _maybeExplain(lines, 'docker inspect');
        return CommandResult(lines: lines, stateChanged: false);

      case 'stats':
        lines.add(_out('NAME        CPU %   MEM USAGE / LIMIT'));
        for (final c in state.containers) {
          lines.add(TerminalLine(
            text: '${c.name.padRight(11)} ${(c.isUp ? '4.2%' : '0.0%').padRight(7)} ${c.memoryUsageMb}MiB / ${c.memoryLimitMb}MiB',
            kind: c.memoryUsageMb >= c.memoryLimitMb * 0.85
                ? TerminalLineKind.stderr
                : TerminalLineKind.stdout,
          ));
        }
        _maybeExplain(lines, 'docker stats');
        return CommandResult(lines: lines, stateChanged: false);

      case 'rm':
        final name = rest.lastWhere((a) => !a.startsWith('-'), orElse: () => '');
        final idx = state.containers.indexWhere((c) => c.name == name || c.id == name);
        if (idx == -1) {
          lines.add(_err('Error: No such container: $name'));
        } else if (state.containers[idx].isUp && !rest.contains('-f')) {
          lines.add(_err('Cannot remove running container $name. Stop it first or use docker rm -f $name'));
        } else {
          state.containers.removeAt(idx);
          lines.add(_ok(name));
          _maybeExplain(lines, 'docker rm');
        }
        return CommandResult(lines: lines);

      case 'stop':
        final name = rest.firstWhere((a) => !a.startsWith('-'), orElse: () => '');
        final idx = state.containers.indexWhere((c) => c.name == name);
        if (idx == -1) {
          lines.add(_err('Error: No such container: $name'));
        } else {
          state.containers[idx] = state.containers[idx].copyWith(status: 'Exited (0)');
          lines.add(_info(name));
        }
        return CommandResult(lines: lines);

      case 'start':
      case 'restart':
        final name = rest.firstWhere((a) => !a.startsWith('-'), orElse: () => '');
        final idx = state.containers.indexWhere((c) => c.name == name);
        if (idx == -1) {
          lines.add(_err('Error: No such container: $name'));
        } else {
          final c = state.containers[idx];
          if (c.name == 'payments' && (c.env['DB_PASSWORD'] ?? '').isEmpty) {
            state.containers[idx] = c.copyWith(status: 'Exited (1)');
            lines.add(_err('payments exited immediately! Check: docker logs payments'));
          } else {
            state.containers[idx] = c.copyWith(status: 'Up');
            lines.add(_ok(name));
          }
        }
        return CommandResult(lines: lines);

      case 'run':
        return _handleDockerRun(state, rest, lines);

      case 'image':
        if (rest.contains('prune')) {
          final count = state.danglingImages.length;
          state.prunedImages.addAll(state.danglingImages);
          state.danglingImages.clear();
          lines.add(_ok(_ru
              ? 'Удалено dangling-образов: $count (освобождено ${count * 820}MB)'
              : 'Deleted $count dangling images (reclaimed ${count * 820}MB)'));
          _maybeExplain(lines, 'docker image prune');
          return CommandResult(lines: lines);
        }
        lines.add(_err('Supported: docker image prune'));
        return CommandResult(lines: lines, stateChanged: false);

      case 'system':
        if (rest.contains('df')) {
          lines.add(_out('TYPE            TOTAL     ACTIVE    SIZE      RECLAIMABLE'));
          lines.add(_out('Images          ${state.dockerImages.length + state.danglingImages.length}         ${state.dockerImages.length}         ${(state.dockerImages.length * 148 + state.danglingImages.length * 820)}MB     ${state.danglingImages.length * 820}MB'));
          lines.add(_out('Containers      ${state.containers.length}         ${state.containers.where((c) => c.isUp).length}         18MB      4MB'));
          return CommandResult(lines: lines, stateChanged: false);
        }
        if (rest.contains('prune')) {
          final count = state.danglingImages.length;
          state.prunedImages.addAll(state.danglingImages);
          state.danglingImages.clear();
          lines.add(_ok('Total reclaimed space: ${count * 820}MB'));
          return CommandResult(lines: lines);
        }
        lines.add(_err('Supported: docker system df | prune'));
        return CommandResult(lines: lines, stateChanged: false);

      default:
        lines.add(_err('docker: \'$sub\' is not supported in simulator. Type help.'));
        return CommandResult(lines: lines, stateChanged: false);
    }
  }

  CommandResult _handleDockerRun(SimState state, List<String> args, List<TerminalLine> lines) {
    String? name;
    final ports = <int, int>{};
    final env = <String, String>{};
    final volumes = <String>[];
    int memLimit = 512;
    String? image;

    for (var i = 0; i < args.length; i++) {
      final a = args[i];
      if (a == '--name' && i + 1 < args.length) {
        name = args[++i];
      } else if (a == '-p' && i + 1 < args.length) {
        final pair = args[++i].split(':');
        if (pair.length == 2) {
          final hp = int.tryParse(pair[0]);
          final cp = int.tryParse(pair[1]);
          if (hp != null && cp != null) ports[hp] = cp;
        }
      } else if (a == '-e' && i + 1 < args.length) {
        final raw = _stripQuotes(args[++i]);
        final eq = raw.indexOf('=');
        if (eq > 0) env[raw.substring(0, eq)] = raw.substring(eq + 1);
      } else if (a == '-v' && i + 1 < args.length) {
        volumes.add(args[++i]);
      } else if ((a == '-m' || a == '--memory') && i + 1 < args.length) {
        memLimit = _parseMemMb(args[++i]);
      } else if (!a.startsWith('-')) {
        image = a;
      }
    }

    if (image == null) {
      lines.add(_err('docker run: missing image name'));
      return CommandResult(lines: lines, stateChanged: false);
    }

    final finalName = name ?? image.split(':').first.split('/').last;
    if (state.containers.any((c) => c.name == finalName)) {
      lines.add(_err('Conflict: container name "/$finalName" is already in use. Remove it with: docker rm -f $finalName'));
      return CommandResult(lines: lines, stateChanged: false);
    }

    var status = 'Up';
    final logs = <String>['[INFO] Starting $image...'];
    if (image.contains('payments') && (env['DB_PASSWORD'] ?? '').isEmpty) {
      status = 'Exited (1)';
      logs.add('[ERROR] Missing required environment variable: DB_PASSWORD');
    } else if (image.contains('shop:v2.4.0')) {
      logs.add('[ERROR] 500 Internal Server Error on /checkout: NullPointer in DiscountService');
    } else {
      logs.add('[INFO] Server listening and healthy!');
    }

    state.containers.add(VirtualContainer(
      id: 'c${(100 + state.containers.length * 17).toString()}a9f',
      name: finalName,
      image: image,
      status: status,
      ports: ports,
      env: env,
      volumes: volumes,
      memoryLimitMb: memLimit,
      memoryUsageMb: 72,
      logs: logs,
    ));

    if (status == 'Up') {
      lines.add(_ok(_ru
          ? '✔ Контейнер "$finalName" запущен ($image)'
          : '✔ Container "$finalName" started ($image)'));
    } else {
      lines.add(_err('Container "$finalName" exited (1). Check: docker logs $finalName'));
    }
    _maybeExplain(lines, 'docker run');
    return CommandResult(lines: lines);
  }

  CommandResult _handleDockerCompose(SimState state, List<String> args, List<TerminalLine> lines) {
    final composePath = state.level.composeFile ?? '/opt/app/docker-compose.yml';
    final file = state.files[composePath];
    if (file == null) {
      lines.add(_err('no configuration file provided: not found ($composePath)'));
      return CommandResult(lines: lines, stateChanged: false);
    }
    final sub = args.isEmpty ? 'ps' : args[0];

    if (sub == 'ps') {
      return _handleDocker(state, ['ps', '-a'], lines);
    }
    if (sub == 'logs') {
      final svc = args.length > 1 ? args.last : (state.containers.isNotEmpty ? state.containers.first.name : '');
      return _handleDocker(state, ['logs', svc], lines);
    }
    if (sub == 'down') {
      for (var i = 0; i < state.containers.length; i++) {
        state.containers[i] = state.containers[i].copyWith(status: 'Exited (0)');
      }
      lines.add(_info('Stopped compose stack.'));
      return CommandResult(lines: lines);
    }
    if (sub == 'up') {
      final yml = file.content;
      // Apply compose-driven updates to known containers in simulator
      for (var i = 0; i < state.containers.length; i++) {
        var c = state.containers[i];
        // Parse image tags for shop/app
        final imgMatch = RegExp(r'image:\s*(\S+)').allMatches(yml);
        for (final m in imgMatch) {
          final img = m.group(1)!;
          if (img.contains('/${c.name}:')) {
            c = c.copyWith(image: img);
          }
        }
        // Parse DB_HOST
        if (yml.contains('DB_HOST=db')) {
          final e = Map<String, String>.from(c.env)..['DB_HOST'] = 'db';
          c = c.copyWith(env: e);
        } else if (yml.contains('DB_HOST=localhost')) {
          final e = Map<String, String>.from(c.env)..['DB_HOST'] = 'localhost';
          c = c.copyWith(env: e);
        }
        // Parse volume pgdata
        if (c.name == 'db' &&
            yml.contains('pgdata:/var/lib/postgresql/data') &&
            !yml.contains('# - pgdata:/var/lib/postgresql/data') &&
            !yml.contains('#- pgdata:/var/lib/postgresql/data')) {
          final v = List<String>.from(c.volumes);
          if (!v.any((x) => x.contains('pgdata'))) v.add('pgdata:/var/lib/postgresql/data');
          c = c.copyWith(volumes: v);
        }
        // Parse memory limit
        final memMatch = RegExp(r'memory:\s*(\d+)\s*([mMgG])').firstMatch(yml);
        if (memMatch != null && (c.name == 'worker' || c.name == 'app')) {
          final rawNum = int.parse(memMatch.group(1)!);
          final unit = memMatch.group(2)!.toLowerCase();
          final mb = unit == 'g' ? rawNum * 1024 : rawNum;
          c = c.copyWith(memoryLimitMb: mb);
        }

        // Determine new status
        if (c.name == 'worker' && c.memoryLimitMb < 256) {
          c = c.copyWith(
            status: 'Exited (137)',
            logs: [...c.logs, '[FATAL] Killed (OOMKilled) — limit ${c.memoryLimitMb}MB too low!'],
          );
        } else if (c.name == 'app' && c.env['DB_HOST'] == 'localhost' && state.containers.any((x) => x.name == 'db')) {
          c = c.copyWith(
            status: 'Exited (1)',
            logs: [...c.logs, '[ERROR] ECONNREFUSED 127.0.0.1:5432 (use service name "db"!)'],
          );
        } else if (c.name == 'shop' && c.image.endsWith(':v2.4.0')) {
          c = c.copyWith(
            status: 'Up',
            logs: [...c.logs, '[ERROR] /checkout returning 500 on v2.4.0!'],
          );
        } else {
          c = c.copyWith(
            status: 'Up',
            logs: [...c.logs, '[INFO] ${c.name} healthy and ready!'],
          );
        }
        state.containers[i] = c;
      }

      state.events.add('compose_up');
      lines.add(_ok(_ru
          ? '✔ docker compose up -d: стек пересобран и применён!'
          : '✔ docker compose up -d: stack applied!'));
      _maybeExplain(lines, 'docker compose up');
      return CommandResult(lines: lines);
    }

    lines.add(_err('Supported: docker compose up -d | ps | logs | down'));
    return CommandResult(lines: lines, stateChanged: false);
  }

  void _syncDnsFromHosts(SimState state) {
    final hosts = state.files['/etc/hosts'];
    if (hosts == null) return;
    for (final line in hosts.content.split('\n')) {
      final clean = line.split('#').first.trim();
      if (clean.isEmpty) continue;
      final parts = clean.split(RegExp(r'\s+'));
      if (parts.length >= 2) {
        final ip = parts[0];
        for (final host in parts.sublist(1)) {
          state.dnsRecords[host] = ip;
        }
      }
    }
  }

  NodeHealth nodeHealth(SimState state, TopologyNode node) {
    if (node.kind == NodeKind.client) {
      return GoalValidator.isLevelSolved(state) ? NodeHealth.up : NodeHealth.warn;
    }
    if (node.containerRef != null) {
      final c = _findContainer(state, node.containerRef!);
      if (c == null) return NodeHealth.down;
      if (!c.isUp) return NodeHealth.down;
      if (c.name == 'shop' && c.image.endsWith(':v2.4.0')) return NodeHealth.down;
      if (c.name == 'db' &&
          state.level.winChecks.any((w) => w.type == 'container_volume' && w.params['name'] == 'db') &&
          !c.volumes.any((v) => v.contains('pgdata'))) {
        return NodeHealth.warn;
      }
      return NodeHealth.up;
    }
    if (node.serviceRef != null) {
      final s = state.services[node.serviceRef!];
      if (s == null || !s.active) return NodeHealth.down;
      // Check if http rules tied to nginx fail
      if (node.kind == NodeKind.proxy && state.level.httpRules.isNotEmpty) {
        final anyOk = state.level.httpRules
            .any((r) => r.requires.every((c) => GoalValidator.evaluate(c, state)));
        return anyOk ? NodeHealth.up : NodeHealth.warn;
      }
      return NodeHealth.up;
    }
    if (node.processRef != null) {
      final hot = state.processes.any((p) => p.command.contains(node.processRef!) && p.cpu > 50);
      return hot ? NodeHealth.down : NodeHealth.up;
    }
    if (node.kind == NodeKind.dns) {
      final dnsOk = state.level.winChecks
          .where((w) => w.type == 'dns_equals')
          .every((w) => GoalValidator.evaluate(w, state));
      return dnsOk ? NodeHealth.up : NodeHealth.down;
    }
    // Generic server node: green when level checks pass, warn/down otherwise
    if (state.level.id == 'linux-02') {
      return state.diskUsagePercent <= 80 ? NodeHealth.up : NodeHealth.down;
    }
    return GoalValidator.isLevelSolved(state) ? NodeHealth.up : NodeHealth.warn;
  }

  void _maybeExplain(List<TerminalLine> lines, String key) {
    final mapRu = {
      'ls': 'ls показывает файлы и папки (-la добавляет права, владельца и размер).',
      'cd': 'cd переходит в указанную директорию.',
      'pwd': 'pwd печатает текущую рабочую папку.',
      'cat': 'cat выводит содержимое файла целиком.',
      'head': 'head показывает первые строки файла.',
      'tail': 'tail показывает последние строки (удобно для свежих логов).',
      'grep': 'grep ищет строки по шаблону — главный инструмент поиска ошибок в логах.',
      'find': 'find ищет файлы по имени и пути.',
      'df': 'df -h показывает занятое место на дисках в человеческом формате (GB/MB).',
      'du': 'du -sh показывает, какие именно файлы/папки съели диск.',
      'rm': 'rm удаляет файл и освобождает место (осторожно: без корзины!).',
      'truncate': 'truncate / > очищает содержимое файла до 0 байт, не удаляя его.',
      'chmod': 'chmod меняет права доступа (+x делает файл исполняемым).',
      'chown': 'chown меняет владельца файла.',
      'ps': 'ps aux показывает список процессов и сколько CPU/RAM они едят.',
      'top': 'top отображает нагрузку процессов в реальном времени.',
      'kill': 'kill отправляет сигнал завершения процессу по его PID.',
      'dmesg': 'dmesg показывает сообщения ядра Linux (например, OOMKill при нехватке RAM).',
      'systemctl status': 'systemctl status проверяет, жив ли сервис, его порт и последний лог.',
      'systemctl restart': 'systemctl restart/reload перезапускает сервис с новым конфигом.',
      'journalctl': 'journalctl -u читает системный журнал конкретного systemd-сервиса.',
      'nginx -s reload': 'nginx -s reload применяет новый конфиг без обрыва текущих соединений.',
      'ss': 'ss -tulpn показывает открытые TCP/UDP порты и процессы, которые их слушают.',
      'curl': 'curl делает HTTP-запрос прямо из терминала для проверки кода ответа.',
      'dig': 'dig запрашивает DNS-запись и показывает IP-адрес для доменного имени.',
      'ping': 'ping проверяет сетевую доступность хоста по ICMP.',
      'docker ps': 'docker ps показывает запущенные контейнеры (-a — включая упавшие).',
      'docker images': 'docker images выводит локально скачанные и собранные образы.',
      'docker logs': 'docker logs читает stdout/stderr контейнера — первое место поиска причины падения.',
      'docker inspect': 'docker inspect выводит полную конфигурацию контейнера (env, порты, лимиты, volumes).',
      'docker stats': 'docker stats показывает расход CPU и оперативной памяти контейнерами.',
      'docker run': 'docker run создаёт и запускает контейнер (-d в фоне, -p порт, -e переменная).',
      'docker rm': 'docker rm удаляет остановленный контейнер.',
      'docker image prune': 'docker image prune удаляет неиспользуемые «висячие» образы и чистит диск.',
      'docker compose up': 'docker compose up -d поднимает/обновляет все сервисы из docker-compose.yml.',
      'sed': 'sed -i заменяет текст прямо внутри файла без открытия редактора.',
      'echo': 'echo с > перезаписывает файл, а с >> дописывает строку в конец.',
      'free': 'free -h показывает свободную и занятую оперативную память.',
      'git log': 'git log --oneline показывает историю релизов/коммитов — помогает выбрать тег для отката.',
    };
    final mapEn = {
      'ls': 'ls lists files and directories (-la adds permissions, owner, and size).',
      'cd': 'cd changes the current working directory.',
      'pwd': 'pwd prints your current directory path.',
      'cat': 'cat outputs the full contents of a file.',
      'head': 'head prints the first lines of a file.',
      'tail': 'tail prints the last lines (great for recent logs).',
      'grep': 'grep filters lines matching a pattern — essential for digging through logs.',
      'find': 'find searches for files by path and name.',
      'df': 'df -h displays disk space usage in readable units (GB/MB).',
      'du': 'du -sh reveals which files consume the most disk space.',
      'rm': 'rm deletes a file permanently (no recycle bin!).',
      'truncate': 'truncate / > empties a file to 0 bytes while keeping it in place.',
      'chmod': 'chmod changes file permissions (+x makes a script executable).',
      'chown': 'chown changes the file owner.',
      'ps': 'ps aux lists running processes with their CPU/RAM usage.',
      'top': 'top shows live resource usage per process.',
      'kill': 'kill sends a stop signal to a process by its PID.',
      'dmesg': 'dmesg prints kernel ring buffer messages (e.g. OOMKill events).',
      'systemctl status': 'systemctl status shows service health, port, and recent log.',
      'systemctl restart': 'systemctl restart/reload restarts the unit to apply config changes.',
      'journalctl': 'journalctl -u reads systemd journal logs for a specific unit.',
      'nginx -s reload': 'nginx -s reload reloads Nginx config gracefully with zero downtime.',
      'ss': 'ss -tulpn lists listening TCP/UDP ports and owning processes.',
      'curl': 'curl sends an HTTP request from the CLI to verify status codes & responses.',
      'dig': 'dig queries DNS records to resolve hostnames to IP addresses.',
      'ping': 'ping tests basic network reachability to a host.',
      'docker ps': 'docker ps lists running containers (-a includes exited ones).',
      'docker images': 'docker images lists locally available container images.',
      'docker logs': 'docker logs reads container stdout/stderr — the #1 place to debug crashes.',
      'docker inspect': 'docker inspect dumps container config (env, ports, limits, volumes).',
      'docker stats': 'docker stats shows live CPU and memory usage per container.',
      'docker run': 'docker run creates and starts a container (-d detached, -p port, -e env).',
      'docker rm': 'docker rm removes a stopped container.',
      'docker image prune': 'docker image prune deletes unused dangling images to reclaim disk space.',
      'docker compose up': 'docker compose up -d creates/updates every service in docker-compose.yml.',
      'sed': 'sed -i performs in-place text replacement inside a file.',
      'echo': 'echo with > overwrites a file; >> appends a new line.',
      'free': 'free -h displays total, used, and available RAM.',
      'git log': 'git log --oneline lists recent commits/releases to find a safe rollback target.',
    };
    final msg = (_ru ? mapRu : mapEn)[key];
    if (msg != null) {
      lines.add(TerminalLine(text: msg, kind: TerminalLineKind.explain));
    }
  }

  VirtualContainer? _findContainer(SimState state, String name) {
    for (final c in state.containers) {
      if (c.name == name || c.id == name) return c;
    }
    return null;
  }

  String _normSvc(String raw) =>
      raw.endsWith('.service') ? raw.substring(0, raw.length - 8) : raw;

  int? _parseTailN(List<String> args) {
    final idx = args.indexOf('-n');
    if (idx != -1 && idx + 1 < args.length) return int.tryParse(args[idx + 1]);
    return null;
  }

  int _parseMemMb(String raw) {
    final m = RegExp(r'^(\d+)\s*([mMgG]?)$').firstMatch(raw.trim());
    if (m == null) return 512;
    final val = int.parse(m.group(1)!);
    return m.group(2)!.toLowerCase() == 'g' ? val * 1024 : val;
  }

  String _resolvePath(String cwd, String raw) {
    if (raw.isEmpty) return cwd;
    final combined = raw.startsWith('/') ? raw : '${cwd == '/' ? '' : cwd}/$raw';
    final parts = combined.split('/');
    final stack = <String>[];
    for (final p in parts) {
      if (p.isEmpty || p == '.') continue;
      if (p == '..') {
        if (stack.isNotEmpty) stack.removeLast();
      } else {
        stack.add(p);
      }
    }
    return stack.isEmpty ? '/' : '/${stack.join('/')}';
  }

  bool _dirExists(SimState state, String dir) {
    if (dir == '/' || dir == state.level.cwd || dir == '/home/ops') return true;
    final prefix = dir.endsWith('/') ? dir : '$dir/';
    return state.files.keys.any((p) => p.startsWith(prefix));
  }

  List<_DirEntry> _listDir(SimState state, String dir) {
    final prefix = dir == '/' ? '/' : (dir.endsWith('/') ? dir : '$dir/');
    final dirs = <String>{};
    final files = <_DirEntry>[];
    for (final entry in state.files.entries) {
      if (!entry.key.startsWith(prefix)) continue;
      final rest = entry.key.substring(prefix.length);
      final slash = rest.indexOf('/');
      if (slash == -1) {
        files.add(_DirEntry(name: rest, isDir: false, file: entry.value));
      } else {
        dirs.add(rest.substring(0, slash));
      }
    }
    final out = <_DirEntry>[
      ...dirs.map((d) => _DirEntry(name: d, isDir: true)),
      ...files,
    ]..sort((a, b) => a.name.compareTo(b.name));
    return out;
  }

  String _baseName(String path) => path.split('/').last;

  String _stripQuotes(String s) {
    if ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'"))) {
      return s.substring(1, s.length - 1);
    }
    return s;
  }

  List<String> _tokenize(String input) {
    final tokens = <String>[];
    final buf = StringBuffer();
    String? quote;
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (quote != null) {
        if (ch == quote) {
          quote = null;
        } else {
          buf.write(ch);
        }
      } else if (ch == '"' || ch == "'") {
        quote = ch;
      } else if (ch == ' ' || ch == '\t') {
        if (buf.isNotEmpty) {
          tokens.add(buf.toString());
          buf.clear();
        }
      } else {
        buf.write(ch);
      }
    }
    if (buf.isNotEmpty) tokens.add(buf.toString());
    return tokens;
  }

  TerminalLine _out(String t) => TerminalLine(text: t, kind: TerminalLineKind.stdout);
  TerminalLine _err(String t) => TerminalLine(text: t, kind: TerminalLineKind.stderr);
  TerminalLine _ok(String t) => TerminalLine(text: t, kind: TerminalLineKind.success);
  TerminalLine _info(String t) => TerminalLine(text: t, kind: TerminalLineKind.info);
}

class _DirEntry {
  final String name;
  final bool isDir;
  final VirtualFile? file;

  const _DirEntry({required this.name, required this.isDir, this.file});
}

extension _IterableFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
