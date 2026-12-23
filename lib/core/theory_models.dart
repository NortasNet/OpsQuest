import 'i18n.dart';

class TheoryLesson {
  final String id;
  final String track; // linux, services, git, networking, security, docker, cloud, iac, cicd, k8s, obs, code, db, sre
  final int stage; // 1..8 roadmap stage
  final String code; // short badge like LNX-01
  final int readMinutes;
  final int xpReward;
  final LocalizedText title;
  final LocalizedText summary;
  final LocalizedText analogy;
  final String? diagramType;
  final List<String> tags;
  final List<TheorySection> sections;
  final List<TheoryPitfall> pitfalls;
  final List<TheoryQuiz> quiz;
  final List<String> relatedLevelIds;

  const TheoryLesson({
    required this.id,
    required this.track,
    this.stage = 1,
    required this.code,
    required this.readMinutes,
    required this.xpReward,
    required this.title,
    required this.summary,
    required this.analogy,
    this.diagramType,
    this.tags = const [],
    required this.sections,
    required this.pitfalls,
    required this.quiz,
    this.relatedLevelIds = const [],
  });

  factory TheoryLesson.fromJson(Map<String, dynamic> j) => TheoryLesson(
        id: j['id'].toString(),
        track: j['track'].toString(),
        stage: (j['stage'] as num?)?.toInt() ?? 1,
        code: (j['code'] ?? 'OPS').toString(),
        readMinutes: (j['readMinutes'] as num?)?.toInt() ?? 3,
        xpReward: (j['xp'] as num?)?.toInt() ?? 40,
        title: LocalizedText.fromJson(j['title']),
        summary: LocalizedText.fromJson(j['summary']),
        analogy: LocalizedText.fromJson(j['analogy']),
        diagramType: j['diagram']?.toString(),
        tags: (j['tags'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        sections: (j['sections'] as List<dynamic>? ?? const [])
            .map((e) => TheorySection.fromJson(e as Map<String, dynamic>))
            .toList(),
        pitfalls: (j['pitfalls'] as List<dynamic>? ?? const [])
            .map((e) => TheoryPitfall.fromJson(e as Map<String, dynamic>))
            .toList(),
        quiz: (j['quiz'] as List<dynamic>? ?? const [])
            .map((e) => TheoryQuiz.fromJson(e as Map<String, dynamic>))
            .toList(),
        relatedLevelIds: (j['relatedLevels'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
}

class TheorySection {
  final LocalizedText heading;
  final LocalizedText body;
  final List<TheoryCodeSample> commands;

  const TheorySection({
    required this.heading,
    required this.body,
    this.commands = const [],
  });

  factory TheorySection.fromJson(Map<String, dynamic> j) => TheorySection(
        heading: LocalizedText.fromJson(j['heading']),
        body: LocalizedText.fromJson(j['body']),
        commands: (j['commands'] as List<dynamic>? ?? const [])
            .map((e) => TheoryCodeSample.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class TheoryCodeSample {
  final String cmd;
  final LocalizedText note;

  const TheoryCodeSample({required this.cmd, required this.note});

  factory TheoryCodeSample.fromJson(Map<String, dynamic> j) => TheoryCodeSample(
        cmd: j['cmd'].toString(),
        note: LocalizedText.fromJson(j['note']),
      );
}

class TheoryPitfall {
  final LocalizedText bad;
  final LocalizedText good;

  const TheoryPitfall({required this.bad, required this.good});

  factory TheoryPitfall.fromJson(Map<String, dynamic> j) => TheoryPitfall(
        bad: LocalizedText.fromJson(j['bad']),
        good: LocalizedText.fromJson(j['good']),
      );
}

class TheoryQuiz {
  final LocalizedText question;
  final List<LocalizedText> options;
  final int correctIndex;
  final LocalizedText explanation;

  const TheoryQuiz({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  factory TheoryQuiz.fromJson(Map<String, dynamic> j) => TheoryQuiz(
        question: LocalizedText.fromJson(j['question']),
        options: (j['options'] as List<dynamic>? ?? const [])
            .map(LocalizedText.fromJson)
            .toList(),
        correctIndex: (j['correctIndex'] as num?)?.toInt() ?? 0,
        explanation: LocalizedText.fromJson(j['explanation']),
      );
}
