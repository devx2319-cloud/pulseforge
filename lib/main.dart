import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'services/firebase_bootstrap.dart';
import 'services/fitness_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();

  final store = FitnessStore();
  await store.load();

  runApp(PulseForgeApp(store: store));
}

class PulseForgeApp extends StatelessWidget {
  final FitnessStore store;

  const PulseForgeApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([store, store.stepSensor]),
      builder: (context, _) {
        return MaterialApp(
          title: 'PulseForge Fitness',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: store.profile.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: HomeShell(store: store),
        );
      },
    );
  }
}
