import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/models.dart';
import 'core/progress_store.dart';
import 'core/theme.dart';
import 'core/theory_models.dart';
import 'engine/levels_loader.dart';
import 'engine/theory_loader.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0B1219),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final store = ProgressStore();
  await store.load();
  final levels = await LevelsLoader.loadAll();
  final lessons = await TheoryLoader.loadAll();

  runApp(OpsQuestApp(store: store, levels: levels, lessons: lessons));
}

class OpsQuestApp extends StatelessWidget {
  final ProgressStore store;
  final List<LevelDef> levels;
  final List<TheoryLesson> lessons;

  const OpsQuestApp({
    super.key,
    required this.store,
    required this.levels,
    required this.lessons,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OpsQuest',
      debugShowCheckedModeBanner: false,
      theme: buildOpsTheme(),
      home: MainShell(levels: levels, lessons: lessons, store: store),
    );
  }
}
