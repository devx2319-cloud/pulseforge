import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/seed_data.dart';
import '../models/fitness_models.dart';
import '../services/fitness_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fitness_charts.dart';

enum HistoryRange { day, week, month }

class ActivityHistoryScreen extends StatefulWidget {
  final FitnessStore store;
  final HistoryRange initialRange;

  const ActivityHistoryScreen({
    super.key,
    required this.store,
    this.initialRange = HistoryRange.week,
  });

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  late HistoryRange _range;
  DateTime _selectedDay = DateTime.now();
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    _range = widget.initialRange;
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final rem = store.timeUntilMidnight;
    final hoursLeft = rem.inHours;
    final minsLeft = rem.inMinutes % 60;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Activity History'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    'Resets ${hoursLeft}h ${minsLeft}m',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                children: [
                  SegmentedButton<HistoryRange>(
                    segments: const [
                      ButtonSegment(
                        value: HistoryRange.day,
                        icon: Icon(Icons.today, size: 17),
                        label: Text('Day'),
                      ),
                      ButtonSegment(
                        value: HistoryRange.week,
                        icon: Icon(Icons.view_week_outlined, size: 17),
                        label: Text('Week'),
                      ),
                      ButtonSegment(
                        value: HistoryRange.month,
                        icon: Icon(Icons.calendar_month_outlined, size: 17),
                        label: Text('Month'),
                      ),
                    ],
                    selected: {_range},
                    onSelectionChanged: (sel) =>
                        setState(() => _range = sel.first),
                  ),
                  const SizedBox(height: 14),
                  if (_range == HistoryRange.day) _buildDayView(context, store),
                  if (_range == HistoryRange.week)
                    _buildWeekView(context, store),
                  if (_range == HistoryRange.month)
                    _buildMonthView(context, store),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDayView(BuildContext context, FitnessStore store) {
    final key = formatDateKey(_selectedDay);
    final isToday = key == formatDateKey(DateTime.now());
    final snap = store.dayActivityFor(key);
    final stepPct =
        (snap.steps / store.profile.stepsGoal).clamp(0.0, 1.0);
    final totalHabits = SeedData.defaultHabits.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DateSwitcher(
          label: isToday
              ? 'Today · ${DateFormat('EEE, d MMM').format(_selectedDay)}'
              : DateFormat('EEEE, d MMM yyyy').format(_selectedDay),
          onPrev: () => setState(() =>
              _selectedDay = _selectedDay.subtract(const Duration(days: 1))),
          onNext: isToday
              ? null
              : () => setState(() =>
                  _selectedDay = _selectedDay.add(const Duration(days: 1))),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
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
                  Text(
                    isToday ? 'Today In Progress' : 'Archived Daily Record',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isToday ? AppColors.emerald : AppColors.cyan,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    '${(stepPct * 100).round()}% of goal',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.mutedText(context)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${NumberFormat('#,###').format(snap.steps)} steps',
                style:
                    const TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: stepPct,
                  minHeight: 8,
                  backgroundColor: AppColors.borderFor(context),
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.emerald),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${snap.distanceKm.toStringAsFixed(2)} km · ${snap.stepCalories} step kcal · ${snap.activeMinutes} active min',
                style: TextStyle(
                    fontSize: 12.5, color: AppColors.mutedText(context)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: 'Water',
                value: '${(snap.waterMl / 1000).toStringAsFixed(2)} L',
                subtitle: 'Goal ${(store.profile.waterGoalMl / 1000).toStringAsFixed(1)} L',
                icon: Icons.water_drop_rounded,
                color: AppColors.cyan,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatMiniCard(
                label: 'Sleep',
                value: snap.sleepHours > 0
                    ? '${snap.sleepHours.toStringAsFixed(1)} h'
                    : '—',
                subtitle: snap.sleepQuality > 0
                    ? 'Quality ${'★' * snap.sleepQuality}'
                    : 'Not logged',
                icon: Icons.bedtime_rounded,
                color: AppColors.violet,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: 'Habits',
                value: '${snap.habitsCompleted} / $totalHabits',
                subtitle: 'Daily checklist',
                icon: Icons.check_circle_outline,
                color: AppColors.accentFor(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatMiniCard(
                label: 'Workouts',
                value: '${snap.workoutsCount}',
                subtitle: snap.workoutVolumeKg > 0
                    ? store.formatWeight(snap.workoutVolumeKg, decimals: 0)
                    : 'Rest day',
                icon: Icons.fitness_center,
                color: AppColors.amber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: 'Calories Eaten',
                value: '${snap.caloriesEaten} kcal',
                subtitle: '${snap.proteinG.round()}g protein',
                icon: Icons.restaurant_outlined,
                color: AppColors.emerald,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatMiniCard(
                label: 'Cardio Burned',
                value: '${snap.cardioCalories} kcal',
                subtitle: '${snap.cardioMinutes} min total',
                icon: Icons.directions_run_rounded,
                color: AppColors.coral,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeekView(BuildContext context, FitnessStore store) {
    final summary = store.weeklySummary();
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final bars = summary.days.map((d) {
      final dt = parseDateKey(d.dateKey);
      return (label: dayLetters[dt.weekday - 1], value: d.steps.toDouble());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SummaryGrid(
          items: [
            (
              'Total Steps',
              NumberFormat('#,###').format(summary.totalSteps),
              '${summary.totalDistanceKm.toStringAsFixed(1)} km walked',
              Icons.directions_walk_rounded,
              AppColors.emerald
            ),
            (
              'Daily Avg',
              NumberFormat('#,###').format(summary.avgSteps),
              '${summary.goalDaysHit} / 7 goals hit',
              Icons.trending_up_rounded,
              AppColors.cyan
            ),
            (
              'Best Day',
              NumberFormat('#,###').format(summary.bestDaySteps),
              summary.bestDayKey ?? '—',
              Icons.emoji_events_outlined,
              AppColors.amber
            ),
            (
              'Active Burn',
              '${NumberFormat('#,###').format(summary.totalStepCalories + summary.totalCardioCalories)} kcal',
              '${summary.totalWorkouts} workouts · ${summary.avgSleepHours.toStringAsFixed(1)}h sleep',
              Icons.local_fire_department_rounded,
              AppColors.coral
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardFor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '7-Day Step Chart',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              Text(
                'Daily goal: ${NumberFormat('#,###').format(store.profile.stepsGoal)} steps',
                style: TextStyle(
                    fontSize: 12, color: AppColors.mutedText(context)),
              ),
              const SizedBox(height: 14),
              WeeklyBarChart(
                bars: bars,
                barColor: AppColors.emerald,
                targetLine: store.profile.stepsGoal.toDouble(),
                height: 165,
                valueFormatter: (v) => v >= 1000
                    ? '${(v / 1000).toStringAsFixed(1)}k'
                    : v.toStringAsFixed(0),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Daily Breakdown (tap any day)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...summary.days.reversed.map((d) => _DayRowCard(
              snapshot: d,
              stepGoal: store.profile.stepsGoal,
              onTap: () => setState(() {
                _selectedDay = parseDateKey(d.dateKey);
                _range = HistoryRange.day;
              }),
            )),
      ],
    );
  }

  Widget _buildMonthView(BuildContext context, FitnessStore store) {
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;
    final summary =
        store.monthlySummary(_selectedMonth.year, _selectedMonth.month);
    final trendPoints =
        store.monthlyStepTrend(_selectedMonth.year, _selectedMonth.month);
    final firstDay = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final leadingBlanks = firstDay.weekday - 1; // Mon=0..Sun=6

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DateSwitcher(
          label: DateFormat('MMMM yyyy').format(_selectedMonth),
          onPrev: () => setState(() {
            _selectedMonth =
                DateTime(_selectedMonth.year, _selectedMonth.month - 1);
          }),
          onNext: isCurrentMonth
              ? null
              : () => setState(() {
                    _selectedMonth = DateTime(
                        _selectedMonth.year, _selectedMonth.month + 1);
                  }),
        ),
        const SizedBox(height: 12),
        _SummaryGrid(
          items: [
            (
              'Month Steps',
              NumberFormat('#,###').format(summary.totalSteps),
              '${summary.totalDistanceKm.toStringAsFixed(1)} km total',
              Icons.directions_walk_rounded,
              AppColors.emerald
            ),
            (
              'Avg / Day',
              NumberFormat('#,###').format(summary.avgSteps),
              '${summary.goalDaysHit} goal days hit',
              Icons.insights_rounded,
              AppColors.cyan
            ),
            (
              'Best Day',
              NumberFormat('#,###').format(summary.bestDaySteps),
              summary.bestDayKey ?? '—',
              Icons.emoji_events_outlined,
              AppColors.amber
            ),
            (
              'Workouts & Sleep',
              '${summary.totalWorkouts} sessions',
              'Avg ${summary.avgSleepHours.toStringAsFixed(1)}h · ${summary.avgWaterL.toStringAsFixed(1)}L/d',
              Icons.fitness_center,
              AppColors.violet
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Calendar Activity Heatmap
        Container(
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
                    'Monthly Activity Heatmap',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${summary.activeDays}/${summary.daysCount} active',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                    .map((d) => SizedBox(
                          width: 34,
                          child: Center(
                            child: Text(
                              d,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingBlanks + summary.days.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (_, idx) {
                  if (idx < leadingBlanks) return const SizedBox.shrink();
                  final day = summary.days[idx - leadingBlanks];
                  final dayNum = idx - leadingBlanks + 1;
                  final ratio = store.profile.stepsGoal > 0
                      ? day.steps / store.profile.stepsGoal
                      : 0.0;
                  final isToday = day.dateKey == formatDateKey(now);
                  final fill = ratio >= 1.0
                      ? AppColors.emerald
                      : (ratio >= 0.7
                          ? AppColors.emerald.withValues(alpha: 0.65)
                          : (ratio >= 0.35
                              ? AppColors.emerald.withValues(alpha: 0.35)
                              : (ratio > 0
                                  ? AppColors.emerald.withValues(alpha: 0.16)
                                  : AppColors.borderFor(context)
                                      .withValues(alpha: 0.45))));

                  return InkWell(
                    onTap: () => setState(() {
                      _selectedDay = parseDateKey(day.dateKey);
                      _range = HistoryRange.day;
                    }),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(10),
                        border: isToday
                            ? Border.all(
                                color: AppColors.accentFor(context), width: 2)
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: ratio >= 0.7
                                ? const Color(0xFF04140D)
                                : null,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('Less ',
                      style: TextStyle(
                          fontSize: 10.5, color: AppColors.mutedText(context))),
                  ...[0.0, 0.2, 0.45, 0.72, 1.0].map((a) => Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: a == 0
                              ? AppColors.borderFor(context)
                              : AppColors.emerald.withValues(alpha: a),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      )),
                  Text(' Goal',
                      style: TextStyle(
                          fontSize: 10.5, color: AppColors.mutedText(context))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 30-day Step Trend Chart
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardFor(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderFor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Monthly Step Trend',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              Text(
                'Tap any calendar date above to view full daily details',
                style: TextStyle(
                    fontSize: 11.5, color: AppColors.mutedText(context)),
              ),
              const SizedBox(height: 12),
              TrendLineChart(
                points: trendPoints,
                lineColor: AppColors.emerald,
                height: 170,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DateSwitcher extends StatelessWidget {
  final String label;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  const _DateSwitcher({
    required this.label,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.cardFor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Row(
        children: [
          IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Center(
              child: Text(
                label,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ),
          ),
          IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final List<(String, String, String, IconData, Color)> items;

  const _SummaryGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: items[0].$1,
                value: items[0].$2,
                subtitle: items[0].$3,
                icon: items[0].$4,
                color: items[0].$5,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatMiniCard(
                label: items[1].$1,
                value: items[1].$2,
                subtitle: items[1].$3,
                icon: items[1].$4,
                color: items[1].$5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: items[2].$1,
                value: items[2].$2,
                subtitle: items[2].$3,
                icon: items[2].$4,
                color: items[2].$5,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatMiniCard(
                label: items[3].$1,
                value: items[3].$2,
                subtitle: items[3].$3,
                icon: items[3].$4,
                color: items[3].$5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DayRowCard extends StatelessWidget {
  final DayActivitySnapshot snapshot;
  final int stepGoal;
  final VoidCallback onTap;

  const _DayRowCard({
    required this.snapshot,
    required this.stepGoal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dt = parseDateKey(snapshot.dateKey);
    final hit = snapshot.steps >= stepGoal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.cardFor(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hit
                  ? AppColors.emerald.withValues(alpha: 0.45)
                  : AppColors.borderFor(context),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEE, d MMM').format(dt),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    Text(
                      '${snapshot.distanceKm.toStringAsFixed(1)} km · ${(snapshot.waterMl / 1000).toStringAsFixed(1)}L water · ${snapshot.sleepHours > 0 ? '${snapshot.sleepHours.toStringAsFixed(1)}h' : '—'} sleep',
                      style: TextStyle(
                          fontSize: 11.5, color: AppColors.mutedText(context)),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    NumberFormat('#,###').format(snapshot.steps),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: hit ? AppColors.emerald : null,
                    ),
                  ),
                  Text(
                    hit ? 'Goal hit ✓' : '${snapshot.habitsCompleted}/6 habits',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: hit
                          ? AppColors.emerald
                          : AppColors.mutedText(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
