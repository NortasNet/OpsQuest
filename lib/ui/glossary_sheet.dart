import 'package:flutter/material.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

class GlossarySheet extends StatelessWidget {
  final Strings strings;
  const GlossarySheet({super.key, required this.strings});

  @override
  Widget build(BuildContext context) {
    final ru = strings.isRu;
    final sections = [
      _GlossarySection(
        title: ru ? 'Linux и файлы' : 'Linux & Files',
        color: OpsColors.emerald,
        items: [
          ('ls -la', ru ? 'Список файлов с правами и размерами' : 'List files with permissions & sizes'),
          ('grep ERROR file', ru ? 'Найти строки со словом ERROR' : 'Filter lines matching ERROR'),
          ('df -h / du -sh', ru ? 'Свободное место и размеры папок' : 'Disk free space & folder sizes'),
          ('chmod +x script.sh', ru ? 'Разрешить запуск скрипта' : 'Make script executable'),
          ('rm / truncate', ru ? 'Удалить или обнулить большой файл' : 'Delete or empty a large file'),
        ],
      ),
      _GlossarySection(
        title: ru ? 'Процессы и systemd' : 'Processes & systemd',
        color: OpsColors.cyan,
        items: [
          ('systemctl status <svc>', ru ? 'Проверить статус сервиса' : 'Check unit health & port'),
          ('journalctl -u <svc>', ru ? 'Читать логи systemd-сервиса' : 'Read logs for a systemd unit'),
          ('systemctl restart <svc>', ru ? 'Перезапустить сервис после правки' : 'Restart unit after config edit'),
          ('ps aux', ru ? 'Найти процессы, грузящие CPU/RAM' : 'Find processes using CPU/RAM'),
          ('kill -9 <pid>', ru ? 'Принудительно завершить процесс' : 'Force kill a hung process'),
        ],
      ),
      _GlossarySection(
        title: ru ? 'Сети и Nginx' : 'Networking & Nginx',
        color: OpsColors.amber,
        items: [
          ('ss -tulpn', ru ? 'Какие порты слушаются и кем' : 'Show listening ports & processes'),
          ('curl http://localhost', ru ? 'Проверить HTTP-ответ сервиса' : 'Check HTTP status from CLI'),
          ('nginx -t && nginx -s reload', ru ? 'Проверить и мягко обновить Nginx' : 'Validate & reload Nginx'),
          ('dig domain / ping host', ru ? 'Проверить DNS и доступность хоста' : 'Test DNS & reachability'),
        ],
      ),
      _GlossarySection(
        title: 'Docker & Compose',
        color: OpsColors.violet,
        items: [
          ('docker ps -a', ru ? 'Все контейнеры, включая упавшие' : 'All containers including exited'),
          ('docker logs <name>', ru ? 'Причина падения контейнера' : 'Inspect container crash logs'),
          ('docker run -d -p H:C -e K=V', ru ? 'Запуск в фоне с портом и ENV' : 'Run detached with port & ENV'),
          ('docker stats / inspect', ru ? 'Лимиты памяти и полная инфа' : 'Memory usage & full config'),
          ('docker compose up -d', ru ? 'Применить docker-compose.yml' : 'Apply docker-compose.yml'),
          ('docker image prune', ru ? 'Очистить висячие старые образы' : 'Remove dangling images'),
        ],
      ),
    ];

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: OpsColors.borderBright,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: OpsColors.emerald, size: 22),
              const SizedBox(width: 8),
              Text(strings.cheatSheet, style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: OpsColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.separated(
              itemCount: sections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final sec = sections[idx];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: OpsColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: OpsColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec.title,
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: sec.color),
                      ),
                      const SizedBox(height: 10),
                      for (final item in sec.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: OpsColors.terminalBg,
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(color: OpsColors.border),
                                ),
                                child: Text(
                                  item.$1,
                                  style: monoStyle.copyWith(fontSize: 11.2, color: sec.color),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    item.$2,
                                    style: const TextStyle(fontSize: 12.2, color: OpsColors.textSecondary),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GlossarySection {
  final String title;
  final Color color;
  final List<(String, String)> items;
  const _GlossarySection({required this.title, required this.color, required this.items});
}
