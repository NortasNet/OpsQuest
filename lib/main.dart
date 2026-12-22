import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/models.dart';
import 'core/progress_store.dart';
import 'core/theme.dart';
import 'engine/levels_loader.dart';
import 'ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: OpsColors.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final store = ProgressStore();
  await store.load();
  final levels = await LevelsLoader.loadAll();

  runApp(OpsQuestApp(store: store, levels: levels));
}

class OpsQuestApp extends StatelessWidget {
  final ProgressStore store;
  final List<LevelDef> levels;

  const OpsQuestApp({
    super.key,
    required this.store,
    required this.levels,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OpsQuest',
      debugShowCheckedModeBanner: false,
      theme: buildOpsTheme(),
      home: HomeScreen(levels: levels, store: store),
    );
  }
}
