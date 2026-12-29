import 'package:flutter/material.dart';

import '../services/fitness_store.dart';
import '../theme/app_theme.dart';
import '../widgets/rest_timer_sheet.dart';
import 'active_workout_screen.dart';
import 'metrics_screen.dart';
import 'nutrition_screen.dart';
import 'profile_screen.dart';
import 'today_screen.dart';
import 'train_screen.dart';

class HomeShell extends StatefulWidget {
  final FitnessStore store;

  const HomeShell({super.key, required this.store});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 760;
    final screens = [
      TodayScreen(
        store: widget.store,
        onNavigateTab: (i) => setState(() => _index = i),
      ),
      TrainScreen(store: widget.store),
      NutritionScreen(store: widget.store),
      MetricsScreen(store: widget.store),
      ProfileScreen(store: widget.store),
    ];

    const destinations = [
      (icon: Icons.today_outlined, selected: Icons.today, label: 'Today'),
      (
        icon: Icons.fitness_center_outlined,
        selected: Icons.fitness_center,
        label: 'Train'
      ),
      (
        icon: Icons.restaurant_outlined,
        selected: Icons.restaurant,
        label: 'Eat'
      ),
      (
        icon: Icons.show_chart_outlined,
        selected: Icons.show_chart,
        label: 'Progress'
      ),
      (icon: Icons.person_outline, selected: Icons.person, label: 'Profile'),
    ];

    final activeBanner = widget.store.activeWorkout != null
        ? _ActiveWorkoutMiniBar(store: widget.store)
        : null;

    if (isWide) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                labelType: NavigationRailLabelType.all,
                backgroundColor:
                    Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkSurface
                        : AppColors.lightSurface,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Icon(
                    Icons.bolt_rounded,
                    size: 32,
                    color: AppColors.accentFor(context),
                  ),
                ),
                destinations: destinations
                    .map((d) => NavigationRailDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.selected),
                          label: Text(d.label),
                        ))
                    .toList(),
              ),
              VerticalDivider(width: 1, color: AppColors.borderFor(context)),
              Expanded(
                child: Column(
                  children: [
                    ?activeBanner,
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 880),
                          child: IndexedStack(index: _index, children: screens),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ?activeBanner,
            Expanded(child: IndexedStack(index: _index, children: screens)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations
            .map((d) => NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selected),
                  label: d.label,
                ))
            .toList(),
      ),
    );
  }
}

class _ActiveWorkoutMiniBar extends StatelessWidget {
  final FitnessStore store;

  const _ActiveWorkoutMiniBar({required this.store});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(context);
    final draft = store.activeWorkout!;
    return Material(
      color: accent.withValues(alpha: 0.14),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ActiveWorkoutScreen(store: store),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: accent.withValues(alpha: 0.35)),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.play_circle_fill, color: accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${draft.name} · ${formatTimerSeconds(store.elapsedWorkoutSec)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (store.hasActiveRest)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    'Rest ${formatTimerSeconds(store.restRemainingSec)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.cyan,
                    ),
                  ),
                ),
              const Text(
                'Open',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
