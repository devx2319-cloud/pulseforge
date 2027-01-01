import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/seed_data.dart';
import '../models/fitness_models.dart';
import '../services/fitness_store.dart';
import '../services/step_sensor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/fitness_charts.dart';
import 'active_workout_screen.dart';
import 'activity_history_screen.dart';
import 'steps_screen.dart';

class TodayScreen extends StatelessWidget {
  final FitnessStore store;
  final void Function(int tabIndex) onNavigateTab;

  const TodayScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayKey = formatDateKey(now);
    final wellness = store.wellnessFor(todayKey);
    final macros = store.macroTotalsForDate(todayKey);
    final cardioToday = store.cardioForDate(todayKey);
    final cardioKcal = store.cardioCaloriesForDate(todayKey);
    final streak = store.overallActiveStreak;
    final accent = AppColors.accentFor(context);
    final greeting = now.hour < 12
        ? 'Good morning'
        : (now.hour < 17 ? 'Good afternoon' : 'Good evening');

    final waterPct = (wellness.waterMl / store.profile.waterGoalMl).clamp(0.0, 1.0);
    final stepsPct = (wellness.steps / store.profile.stepsGoal).clamp(0.0, 1.0);
    final habitsDone = wellness.completedHabitsCount;
    final totalHabits = SeedData.defaultHabits.length;
    final rem = store.timeUntilMidnight;
    final resetLabel = '${rem.inHours}h ${rem.inMinutes % 60}m';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Header row
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${DateFormat('EEEE, d MMM').format(now).toUpperCase()} · RESETS IN ${resetLabel.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: AppColors.mutedText(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$greeting, ${store.profile.displayName}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Day / Week / Month History',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ActivityHistoryScreen(
                    store: store,
                    initialRange: HistoryRange.week,
                  ),
                ),
              ),
              icon: const Icon(Icons.calendar_month_rounded),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.amber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department,
                      color: AppColors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '$streak d',
                    style: const TextStyle(
                      color: AppColors.amber,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (store.rolloverNotice != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.wb_twilight_rounded,
                    color: AppColors.cyan, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    store.rolloverNotice!,
                    style: const TextStyle(fontSize: 12, height: 1.3),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: store.dismissRolloverNotice,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),

        // Quick Action Hero Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: Theme.of(context).brightness == Brightness.dark
                  ? [const Color(0xFF1A2922), const Color(0xFF13202E)]
                  : [const Color(0xFFECFCCB), const Color(0xFFE0F2FE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: accent.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.activeWorkout != null
                          ? 'WORKOUT IN PROGRESS'
                          : 'READY TO TRAIN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      store.activeWorkout != null
                          ? store.activeWorkout!.name
                          : 'Log a workout or pick a guided split',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            if (store.activeWorkout == null) {
                              store.startRoutineWorkout(
                                  SeedData.defaultRoutines.first);
                            }
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ActiveWorkoutScreen(store: store),
                              ),
                            );
                          },
                          icon: Icon(
                            store.activeWorkout != null
                                ? Icons.play_arrow_rounded
                                : Icons.fitness_center,
                            size: 18,
                          ),
                          label: Text(
                            store.activeWorkout != null
                                ? 'Resume'
                                : 'Start Workout',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => onNavigateTab(1),
                          child: const Text('All Plans'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Calories & Macros Card
        InkWell(
          onTap: () => onNavigateTab(2),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.cardFor(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderFor(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nutrition Today',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${(macros['calories'] ?? 0).round()} eaten · +$cardioKcal burned',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.mutedText(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    CalorieRingChart(
                      consumed: (macros['calories'] ?? 0).round(),
                      goal: store.profile.dailyCalorieGoal,
                      burned: cardioKcal,
                      size: 120,
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        children: [
                          MacroProgressBar(
                            label: 'Protein',
                            current: macros['protein'] ?? 0,
                            goal: store.profile.proteinGoalG,
                            color: AppColors.emerald,
                          ),
                          const SizedBox(height: 10),
                          MacroProgressBar(
                            label: 'Carbs',
                            current: macros['carbs'] ?? 0,
                            goal: store.profile.carbsGoalG,
                            color: AppColors.cyan,
                          ),
                          const SizedBox(height: 10),
                          MacroProgressBar(
                            label: 'Fat',
                            current: macros['fat'] ?? 0,
                            goal: store.profile.fatGoalG,
                            color: AppColors.amber,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Water & Steps Grid
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardFor(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderFor(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.water_drop_rounded,
                            color: AppColors.cyan, size: 18),
                        const SizedBox(width: 6),
                        const Text('Water',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        Text(
                          '${(waterPct * 100).round()}%',
                          style: const TextStyle(
                            color: AppColors.cyan,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(wellness.waterMl / 1000).toStringAsFixed(2)} L',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Goal ${(store.profile.waterGoalMl / 1000).toStringAsFixed(1)} L',
                      style: TextStyle(
                          fontSize: 11.5, color: AppColors.mutedText(context)),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: waterPct,
                        minHeight: 7,
                        backgroundColor: AppColors.borderFor(context),
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.cyan),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _CompactChipBtn(
                            label: '+250ml',
                            onTap: () => store.addWater(todayKey, 250),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _CompactChipBtn(
                            label: '+500ml',
                            onTap: () => store.addWater(todayKey, 500),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StepsScreen(store: store),
                  ),
                ),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardFor(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: store.stepSensor.isLiveActive
                          ? AppColors.emerald.withValues(alpha: 0.65)
                          : AppColors.borderFor(context),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            store.stepSensor.isLiveActive
                                ? Icons.sensors_rounded
                                : Icons.directions_walk_rounded,
                            color: AppColors.emerald,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          const Text('Steps',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const Spacer(),
                          Text(
                            store.stepSensor.isLiveActive
                                ? 'LIVE'
                                : '${(stepsPct * 100).round()}%',
                            style: const TextStyle(
                              color: AppColors.emerald,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        NumberFormat('#,###').format(wellness.steps),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${StepMetricsMath.distanceKm(wellness.steps, store.profile.heightCm).toStringAsFixed(1)} km · ${StepMetricsMath.caloriesBurned(wellness.steps, store.latestBodyMetric?.weightKg ?? 72.0)} kcal',
                        style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.mutedText(context)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: stepsPct,
                          minHeight: 7,
                          backgroundColor: AppColors.borderFor(context),
                          valueColor:
                              const AlwaysStoppedAnimation(AppColors.emerald),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _CompactChipBtn(
                              label: 'Sensor',
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => StepsScreen(store: store),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _CompactChipBtn(
                              label: 'Edit',
                              onTap: () => _showStepsDialog(
                                  context, todayKey, wellness.steps),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Sleep & Cardio Row
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: 'Sleep',
                value: wellness.sleepHours > 0
                    ? '${wellness.sleepHours.toStringAsFixed(1)} h'
                    : 'Not logged',
                subtitle: wellness.sleepQuality > 0
                    ? 'Quality ${'★' * wellness.sleepQuality}'
                    : 'Tap to log last night',
                icon: Icons.bedtime_rounded,
                color: AppColors.violet,
                onTap: () => _showSleepDialog(context, todayKey, wellness),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatMiniCard(
                label: 'Cardio',
                value: '$cardioKcal kcal',
                subtitle: cardioToday.isEmpty
                    ? 'Tap to add run/walk'
                    : '${cardioToday.length} session(s) today',
                icon: Icons.directions_run_rounded,
                color: AppColors.coral,
                onTap: () => _showAddCardioSheet(context, todayKey),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Today's Cardio Sessions List (if any)
        if (cardioToday.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Cardio Sessions Today',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              TextButton.icon(
                onPressed: () => _showAddCardioSheet(context, todayKey),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...cardioToday.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.cardFor(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderFor(context)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.directions_run_rounded,
                          color: AppColors.coral),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.activity,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${c.durationMin} min'
                              '${c.distanceKm > 0 ? ' · ${c.distanceKm.toStringAsFixed(1)} km' : ''}'
                              '${c.paceMinPerKm != null ? ' · ${c.paceMinPerKm!.toStringAsFixed(1)} min/km' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.mutedText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${c.caloriesBurned} kcal',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.coral,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => store.deleteCardioLog(c.id),
                      ),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 10),
        ],

        // Daily Habits Checklist & Streaks
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Daily Habits',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              '$habitsDone / $totalHabits completed',
              style: TextStyle(
                fontSize: 12.5,
                color: accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardFor(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Column(
            children: SeedData.defaultHabits.asMap().entries.map((entry) {
              final i = entry.key;
              final h = entry.value;
              final done = wellness.habitsCompleted[h.id] ?? false;
              final habitStreak = store.currentHabitStreak(h.id);
              return Column(
                children: [
                  InkWell(
                    onTap: () => store.toggleHabit(todayKey, h.id),
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: done ? accent : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color:
                                    done ? accent : AppColors.borderFor(context),
                                width: 1.8,
                              ),
                            ),
                            child: done
                                ? const Icon(Icons.check,
                                    size: 16, color: Color(0xFF0A1200))
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  h.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                                Text(
                                  h.subtitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.mutedText(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (habitStreak > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.amber.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '🔥 $habitStreak',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.amber,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (i < SeedData.defaultHabits.length - 1)
                    Divider(
                        height: 1,
                        color: AppColors.borderFor(context),
                        indent: 50),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Future<void> _showStepsDialog(
      BuildContext context, String dateKey, int currentSteps) async {
    final ctrl = TextEditingController(text: currentSteps.toString());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Steps'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Total steps today'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim()) ?? currentSteps;
              store.updateSteps(dateKey, val);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSleepDialog(
      BuildContext context, String dateKey, DailyWellness current) async {
    double hours = current.sleepHours > 0 ? current.sleepHours : 7.5;
    int quality = current.sleepQuality > 0 ? current.sleepQuality : 4;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Log Sleep',
                    style:
                        TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Duration',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    Text(
                      '${hours.toStringAsFixed(1)} hours',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.violet,
                      ),
                    ),
                  ],
                ),
                Slider(
                  min: 2,
                  max: 12,
                  divisions: 40,
                  value: hours,
                  onChanged: (v) => setState(() => hours = v),
                ),
                const SizedBox(height: 8),
                const Text('Sleep Quality',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    final active = star <= quality;
                    return IconButton(
                      onPressed: () => setState(() => quality = star),
                      icon: Icon(
                        active ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: active
                            ? AppColors.amber
                            : AppColors.mutedText(context),
                        size: 32,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      store.logSleep(dateKey, hours, quality);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save Sleep'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddCardioSheet(BuildContext context, String dateKey) async {
    String activity = SeedData.cardioMetValues.keys.first;
    final durCtrl = TextEditingController(text: '30');
    final distCtrl = TextEditingController(text: '4.0');
    final notesCtrl = TextEditingController();
    final weightKg = store.latestBodyMetric?.weightKg ?? 72.0;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final dur = int.tryParse(durCtrl.text) ?? 30;
          final estKcal = SeedData.estimateCardioCalories(
            activity: activity,
            durationMin: dur,
            weightKg: weightKg,
          );
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Log Cardio Session',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: SeedData.cardioMetValues.keys.map((name) {
                      return ChoiceChip(
                        label: Text(name),
                        selected: activity == name,
                        onSelected: (_) => setState(() => activity = name),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: durCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Duration (min)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: distCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Distance (km, opt)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.coral.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_fire_department,
                            color: AppColors.coral, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Estimated burn: ~$estKcal kcal',
                          style: const TextStyle(
                            color: AppColors.coral,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final minutes = (int.tryParse(durCtrl.text) ?? 30)
                            .clamp(1, 600);
                        final dist =
                            double.tryParse(distCtrl.text.trim()) ?? 0.0;
                        store.addCardioLog(
                          activity: activity,
                          dateKey: dateKey,
                          durationMin: minutes,
                          distanceKm: dist,
                          caloriesBurned: SeedData.estimateCardioCalories(
                            activity: activity,
                            durationMin: minutes,
                            weightKg: weightKg,
                          ),
                          notes: notesCtrl.text.trim(),
                        );
                        Navigator.pop(ctx);
                      },
                      child: const Text('Save Cardio'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CompactChipBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _CompactChipBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderFor(context)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
