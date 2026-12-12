import 'package:flutter/material.dart';

import 'screens/study_session_screen.dart';
import 'services/backend_service.dart';
import 'services/local_cache.dart';
import 'theme/editorial_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cache = await LocalCache.open();
  final backend = HybridBackendService(cache: cache);
  runApp(MyNotesStudyApp(backend: backend));
}

class MyNotesStudyApp extends StatelessWidget {
  const MyNotesStudyApp({super.key, required this.backend});

  final StudyBackend backend;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kandly · Estudio Neurocognitivo',
      debugShowCheckedModeBanner: false,
      theme: buildEditorialTheme(),
      home: StudySessionScreen(backend: backend),
    );
  }
}
