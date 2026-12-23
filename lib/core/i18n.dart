import 'package:flutter/foundation.dart';

enum AppLanguage { ru, en }

extension AppLanguageX on AppLanguage {
  String get code => this == AppLanguage.ru ? 'ru' : 'en';
  String get label => this == AppLanguage.ru ? 'RU' : 'EN';
  String get fullLabel => this == AppLanguage.ru ? 'Русский' : 'English';

  static AppLanguage fromCode(String? code) {
    return code == 'en' ? AppLanguage.en : AppLanguage.ru;
  }
}

class LocalizedText {
  final String ru;
  final String en;

  const LocalizedText({required this.ru, required this.en});

  factory LocalizedText.fromJson(dynamic json) {
    if (json is String) return LocalizedText(ru: json, en: json);
    if (json is Map<String, dynamic>) {
      return LocalizedText(
        ru: (json['ru'] ?? json['en'] ?? '').toString(),
        en: (json['en'] ?? json['ru'] ?? '').toString(),
      );
    }
    return const LocalizedText(ru: '', en: '');
  }

  String resolve(AppLanguage lang) => lang == AppLanguage.ru ? ru : en;

  Map<String, dynamic> toJson() => {'ru': ru, 'en': en};
}

class Strings {
  final AppLanguage lang;
  const Strings(this.lang);

  bool get isRu => lang == AppLanguage.ru;

  String get appTitle => 'OpsQuest';
  String get appSubtitle => isRu
      ? 'Интерактивный симулятор DevOps и сисадминства'
      : 'Interactive DevOps & SysAdmin Simulator';

  // Difficulty
  String get difficulty => isRu ? 'Сложность' : 'Difficulty';
  String get easyName => isRu ? 'Стажёр' : 'Trainee';
  String get easyDesc => isRu
      ? 'Подсветка поломки, конструктор команд, объяснения после каждой команды, без таймера.'
      : 'Highlighted faults, command builder chips, instant explanations, no timer.';
  String get normalName => isRu ? 'Практик' : 'Practitioner';
  String get normalDesc => isRu
      ? 'Только симптомы и цель, подсказки по запросу (-1★), мягкие чипсы, без таймера.'
      : 'Symptoms & goal only, optional hints (-1★), light chips, no timer.';
  String get hardName => isRu ? 'Инженер (On-Call)' : 'On-Call Engineer';
  String get hardDesc => isRu
      ? 'Боевое дежурство: чистый терминал, SLA-таймер, минимум подсказок, +50% XP.'
      : 'Real on-call mode: raw terminal, SLA timer, minimal hints, +50% XP.';

  // Home
  String get continuePlay => isRu ? 'Продолжить' : 'Continue';
  String get startJourney => isRu ? 'Начать обучение' : 'Start Playing';
  String get allMissions => isRu ? 'Все миссии' : 'All Missions';
  String get cheatSheet => isRu ? 'Шпаргалка' : 'Cheat Sheet';
  String get modules => isRu ? 'Модули' : 'Modules';
  String get completed => isRu ? 'Пройдено' : 'Completed';
  String get totalXp => 'XP';
  String get rank => isRu ? 'Ранг' : 'Rank';
  String get howItWorks => isRu ? 'Как это работает' : 'How It Works';
  String get howItWorksBody => isRu
      ? 'На каждом уровне ты видишь живую схему инфраструктуры и терминал. Изучи симптомы, введи команды (или собирай их нажатием на чипсы), отредактируй конфиги через кнопку файла и оживи все узлы на схеме!'
      : 'Each mission pairs a live infrastructure map with a terminal. Diagnose symptoms, run commands (or tap chips to build them), edit configs in the mobile editor, and turn every node green!';
  String get resetProgress => isRu ? 'Сбросить прогресс' : 'Reset Progress';
  String get resetConfirm => isRu
      ? 'Весь прогресс, звёзды и XP будут сброшены. Продолжить?'
      : 'All progress, stars, and XP will be cleared. Continue?';
  String get cancel => isRu ? 'Отмена' : 'Cancel';
  String get reset => isRu ? 'Сбросить' : 'Reset';
  String get openSourceNote => isRu
      ? 'Open Source · Уровни хранятся в JSON, можно добавлять свои через Pull Request на GitHub.'
      : 'Open Source · Levels are JSON packs — add your own via Pull Request on GitHub.';

  // Ranks
  String rankForXp(int xp) {
    if (xp < 300) return isRu ? 'Стажёр Linux' : 'Linux Trainee';
    if (xp < 700) return isRu ? 'Джуниор сисадмин' : 'Jr. SysAdmin';
    if (xp < 1200) return isRu ? 'Инженер сетей' : 'NetOps Engineer';
    if (xp < 1800) return isRu ? 'Docker-мастер' : 'Docker Captain';
    return isRu ? 'SRE On-Call Lead' : 'SRE On-Call Lead';
  }

  // Modules
  String moduleTitle(String moduleId) {
    return switch (moduleId) {
      'linux' => isRu ? 'Linux и ФС' : 'Linux & Files',
      'services' => isRu ? 'Процессы и systemd' : 'Processes & systemd',
      'networking' => isRu ? 'Сети и Nginx' : 'Networking & Nginx',
      'docker' => isRu ? 'Docker и Compose' : 'Docker & Compose',
      'cicd' => isRu ? 'CI/CD и инциденты' : 'CI/CD & On-Call',
      _ => moduleId,
    };
  }

  String moduleSubtitle(String moduleId) {
    return switch (moduleId) {
      'linux' => isRu
          ? 'Логи, заполненный диск и права доступа'
          : 'Logs, full disks & permissions',
      'services' => isRu
          ? 'Юниты systemd, журналы и утечка CPU'
          : 'systemd units, journals & CPU spikes',
      'networking' => isRu
          ? 'Порты, Nginx 502 и DNS-маршрутизация'
          : 'Ports, Nginx 502 & DNS routing',
      'docker' => isRu
          ? 'Контейнеры, логи, env и docker-compose'
          : 'Containers, logs, env & compose',
      'cicd' => isRu
          ? 'Откат релизов и OOMKill под нагрузкой'
          : 'Release rollbacks & OOMKill incidents',
      _ => '',
    };
  }

  // Game screen
  String get missionBrief => isRu ? 'Задача' : 'Mission';
  String get topology => isRu ? 'Схема' : 'Topology';
  String get terminal => isRu ? 'Терминал' : 'Terminal';
  String get files => isRu ? 'Файлы' : 'Files';
  String get hint => isRu ? 'Подсказка' : 'Hint';
  String get hints => isRu ? 'Подсказки' : 'Hints';
  String get noMoreHints => isRu
      ? 'Все подсказки открыты. Проверь вывод команд и файлы!'
      : 'All hints unlocked. Check command outputs and files!';
  String get resetLevel => isRu ? 'Начать уровень заново' : 'Restart Mission';
  String get runCmd => isRu ? 'Выполнить' : 'Run';
  String get cmdHint => isRu ? 'Введи команду (напр. help)...' : 'Type command (e.g. help)...';
  String get quickBuilder => isRu ? 'Быстрые команды' : 'Quick Builder';
  String get tapToInspect => isRu
      ? 'Нажми на узел, чтобы посмотреть детали'
      : 'Tap a node to inspect status & logs';
  String get chipsShow => isRu ? 'Показать чипсы' : 'Show chips';
  String get chipsHide => isRu ? 'Скрыть чипсы' : 'Hide chips';
  String get goalChecks => isRu ? 'Проверки цели' : 'Goal Checks';
  String get statusUp => 'UP';
  String get statusDown => 'DOWN';
  String get statusWarn => 'WARN';
  String get slaLeft => 'SLA';
  String get slaExpired => isRu ? 'SLA истекло!' : 'SLA breached!';
  String get slaExpiredDesc => isRu
      ? 'Время инцидента вышло, но ты можешь продолжить разбор (без бонуса SLA) или перезапустить.'
      : 'Incident timer expired. Keep fixing (no SLA bonus) or restart mission.';
  String get keepGoing => isRu ? 'Продолжить' : 'Keep going';
  String get restart => isRu ? 'Заново' : 'Restart';
  String get save => isRu ? 'Сохранить' : 'Save';
  String get fileSaved => isRu ? 'Файл сохранён' : 'File saved';
  String get editFile => isRu ? 'Редактировать' : 'Edit';
  String get readOnly => isRu ? 'Только чтение' : 'Read-only';
  String get noFiles => isRu ? 'Нет открытых файлов' : 'No config files';
  String get whatCommandDoes => isRu ? 'Разбор команды' : 'What this did';
  String get nodeInspector => isRu ? 'Узел инфраструктуры' : 'Node Inspector';
  String get ports => isRu ? 'Порты' : 'Ports';
  String get metrics => isRu ? 'Метрики' : 'Metrics';
  String get inspectLogs => isRu ? 'Логи' : 'Logs';
  String get checkStatus => isRu ? 'Статус' : 'Status';

  // Debrief
  String get incidentResolved =>
      isRu ? 'Инцидент устранён!' : 'Incident Resolved!';
  String get missionComplete =>
      isRu ? 'Миссия выполнена!' : 'Mission Complete!';
  String get commandsUsed => isRu ? 'Команд' : 'Commands';
  String get hintsUsed => isRu ? 'Подсказок' : 'Hints';
  String get timeTaken => isRu ? 'Время' : 'Time';
  String get earnedXp => isRu ? 'Получено XP' : 'XP Earned';
  String get underTheHood => isRu ? 'Что было под капотом' : 'Under the hood';
  String get realWorldTip =>
      isRu ? 'Как это бывает в реальном проде' : 'Real-world production tip';
  String get nextMission => isRu ? 'Следующая миссия' : 'Next Mission';
  String get backToMap => isRu ? 'К списку миссий' : 'Mission Map';
  String get levelDoneBadge => isRu ? 'ПРОЙДЕНО' : 'DONE';
  String get difficultyShortEasy => isRu ? 'Easy' : 'Easy';
  String get difficultyShortNormal => isRu ? 'Normal' : 'Normal';
  String get difficultyShortHard => isRu ? 'Hard' : 'Hard';

  // Navigation & Academy / Theory
  String get navPlay => isRu ? 'Игра' : 'Play';
  String get navTheory => isRu ? 'Теория' : 'Academy';
  String get navCheat => isRu ? 'Команды' : 'Commands';
  String get academyTitle => isRu ? 'Академия Ops' : 'Ops Academy';
  String get academySubtitle => isRu
      ? 'Краткая теория, схемы, частые грабли и мини-квизы'
      : 'Bite-sized theory, visual diagrams, pitfalls & quizzes';
  String get readTimeMin => isRu ? 'мин' : 'min';
  String get lessonRead => isRu ? 'Изучено' : 'Mastered';
  String get markRead => isRu ? 'Завершить урок (+XP)' : 'Complete Lesson (+XP)';
  String get analogyLabel => isRu ? 'Простая аналогия' : 'Simple analogy';
  String get pitfallsLabel => isRu ? 'Частые грабли' : 'Common pitfalls';
  String get avoidLabel => isRu ? 'Не делай так' : 'Avoid';
  String get doLabel => isRu ? 'Делай так' : 'Do instead';
  String get quickQuiz => isRu ? 'Проверь себя' : 'Quick check';
  String get practiceNow => isRu ? 'Практика по теме' : 'Practice mission';
  String get copiedCmd => isRu ? 'Команда скопирована' : 'Command copied';
  String get openTheory => isRu ? 'Теория' : 'Theory';
  String get lessonsProgress => isRu ? 'Уроки' : 'Lessons';
  String get quizCorrect => isRu ? 'Верно!' : 'Correct!';
  String get quizWrong => isRu ? 'Почти! Попробуй ещё' : 'Not quite — try again';
  String get lessonXpToast => isRu ? 'Урок изучен!' : 'Lesson mastered!';
  String get filterAll => isRu ? 'Все' : 'All';
  String get visualMap => isRu ? 'Визуальная схема' : 'Visual diagram';
  String get searchLessons =>
      isRu ? 'Поиск темы или команды (напр. terraform, k8s, ssh)...' : 'Search topic or command (e.g. terraform, k8s, ssh)...';
  String get savedOnly => isRu ? 'Закладки' : 'Saved';
  String get nothingFound => isRu ? 'Ничего не найдено' : 'No matching lessons';
  String get roadmapSubtitle => isRu
      ? 'Полный путь по roadmap.sh/devops: от Linux до K8s и SRE'
      : 'Full roadmap.sh/devops path: Linux to K8s & SRE';
  String get bookmarkAdded => isRu ? 'Добавлено в закладки' : 'Saved to bookmarks';
  String get bookmarkRemoved => isRu ? 'Убрано из закладок' : 'Removed from bookmarks';

  String stageTitle(int stage) => switch (stage) {
        1 => isRu ? 'Этап 1 · ОС Linux и Bash' : 'Stage 1 · Linux OS & Bash',
        2 => isRu ? 'Этап 2 · Процессы, systemd и Git' : 'Stage 2 · Services & Git',
        3 => isRu ? 'Этап 3 · Сети, безопасность и веб' : 'Stage 3 · Networking & Security',
        4 => isRu ? 'Этап 4 · Docker и контейнеры' : 'Stage 4 · Docker & Containers',
        5 => isRu ? 'Этап 5 · Облака, IaC и секреты' : 'Stage 5 · Cloud, IaC & Secrets',
        6 => isRu ? 'Этап 6 · CI/CD, Kubernetes и GitOps' : 'Stage 6 · CI/CD, K8s & GitOps',
        7 => isRu ? 'Этап 7 · Мониторинг, логи и SRE' : 'Stage 7 · Observability & SRE',
        8 => isRu ? 'Этап 8 · Код, БД и железо' : 'Stage 8 · Scripting, DB & Storage',
        _ => 'Stage $stage',
      };

  String stageShort(int stage) => switch (stage) {
        1 => '1. Linux',
        2 => isRu ? '2. Git и Svc' : '2. Git & Svc',
        3 => isRu ? '3. Сети' : '3. Net & Sec',
        4 => '4. Docker',
        5 => isRu ? '5. Облака' : '5. Cloud/IaC',
        6 => '6. CI & K8s',
        7 => isRu ? '7. SRE/Логи' : '7. Obs/SRE',
        8 => isRu ? '8. Код/БД' : '8. Code/DB',
        _ => '$stage',
      };
}

class AppLocaleController extends ChangeNotifier {
  AppLanguage _lang;
  AppLocaleController(this._lang);

  AppLanguage get lang => _lang;
  Strings get s => Strings(_lang);

  void toggle() {
    _lang = _lang == AppLanguage.ru ? AppLanguage.en : AppLanguage.ru;
    notifyListeners();
  }

  void setLanguage(AppLanguage next) {
    if (_lang == next) return;
    _lang = next;
    notifyListeners();
  }
}
