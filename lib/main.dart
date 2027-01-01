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

class PulseForgeApp extends StatefulWidget {
  final FitnessStore store;

  const PulseForgeApp({super.key, required this.store});

  @override
  State<PulseForgeApp> createState() => _PulseForgeAppState();
}

class _PulseForgeAppState extends State<PulseForgeApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Automatically archive yesterday & reset today if the calendar day rolled over.
      widget.store.checkAndHandleDayRollover();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.store.stepSensor]),
      builder: (context, _) {
        return MaterialApp(
          title: 'PulseForge Fitness',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode:
              widget.store.profile.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: HomeShell(store: widget.store),
        );
      },
    );
  }
}
