import 'package:flutter/material.dart';

import '../models/fitness_models.dart';
import '../services/fitness_store.dart';
import '../theme/app_theme.dart';
import '../widgets/fitness_charts.dart';
import 'activity_history_screen.dart';

class MetricsScreen extends StatefulWidget {
  final FitnessStore store;

  const MetricsScreen({super.key, required this.store});

  @override
  State<MetricsScreen> createState() => _MetricsScreenState();
}

class _MetricsScreenState extends State<MetricsScreen> {
  String _selectedExerciseId = 'bench_press';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final latest = store.latestBodyMetric;
    final bmi = store.currentBmi;
    final accent = AppColors.accentFor(context);

    final weightPoints = store.bodyMetrics.reversed
        .map((m) => (
              label: m.dateKey.substring(5),
              value: store.displayWeightValue(m.weightKg),
            ))
        .toList();

    final sleepBars = List.generate(7, (idx) {
      final d = DateTime.now().subtract(Duration(days: 6 - idx));
      final w = store.wellnessFor(formatDateKey(d));
      const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      return (label: days[d.weekday - 1], value: w.sleepHours);
    });

    final prKeys = store.personalRecords.keys.toList();
    if (prKeys.isNotEmpty && !prKeys.contains(_selectedExerciseId)) {
      _selectedExerciseId = prKeys.first;
    }
    final progressionPoints = store.exerciseProgression(_selectedExerciseId);

    final deltaTarget = latest != null
        ? latest.weightKg - store.profile.targetWeightKg
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Progress & Body',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5),
              ),
            ),
            IconButton(
              tooltip: 'Monthly Calendar History',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ActivityHistoryScreen(
                    store: store,
                    initialRange: HistoryRange.month,
                  ),
                ),
              ),
              icon: const Icon(Icons.calendar_month_rounded),
            ),
            FilledButton.icon(
              onPressed: () => _showLogMetricSheet(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Log Body'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // KPI Summary Grid
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: 'Current Weight',
                value: latest != null ? store.formatWeight(latest.weightKg) : '—',
                subtitle: deltaTarget != null
                    ? '${deltaTarget >= 0 ? '+' : ''}${store.displayWeightValue(deltaTarget).toStringAsFixed(1)} ${store.weightUnit} vs goal'
                    : 'Tap Log Body',
                icon: Icons.monitor_weight_outlined,
                color: accent,
                onTap: () => _showLogMetricSheet(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatMiniCard(
                label: 'BMI / Body Fat',
                value: bmi != null ? bmi.toStringAsFixed(1) : '—',
                subtitle: latest?.bodyFatPct != null
                    ? '${latest!.bodyFatPct!.toStringAsFixed(1)}% body fat · ${_bmiLabel(bmi)}'
                    : _bmiLabel(bmi),
                icon: Icons.accessibility_new_rounded,
                color: AppColors.cyan,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StatMiniCard(
                label: '7-Day Volume',
                value: store.formatWeight(store.weeklyVolumeKg, decimals: 0),
                subtitle: '${store.workouts.length} total sessions',
                icon: Icons.fitness_center,
                color: AppColors.amber,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatMiniCard(
                label: 'Personal Records',
                value: '${store.personalRecords.length}',
                subtitle: 'Tracked lifts & holds',
                icon: Icons.emoji_events_outlined,
                color: AppColors.violet,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Weight Trend Chart
        _ChartCard(
          title: 'Weight Trend',
          subtitle: 'Target: ${store.formatWeight(store.profile.targetWeightKg)}',
          child: TrendLineChart(
            points: weightPoints,
            lineColor: accent,
            unitSuffix: '',
          ),
        ),
        const SizedBox(height: 14),

        // Weekly Workout Volume Bar Chart
        _ChartCard(
          title: 'Weekly Workout Volume',
          subtitle: 'Total lifted per day (${store.weightUnit})',
          child: WeeklyBarChart(
            bars: store
                .weeklyVolumeBars()
                .map((b) => (
                      label: b.label,
                      value: store.displayWeightValue(b.value),
                    ))
                .toList(),
            barColor: AppColors.amber,
            valueFormatter: (v) =>
                v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : v.toStringAsFixed(0),
          ),
        ),
        const SizedBox(height: 14),

        // Strength PR Progression
        if (prKeys.isNotEmpty) ...[
          _ChartCard(
            title: 'Strength Progression (est. 1RM)',
            subtitle: 'Select a lift to view trend',
            trailing: DropdownButton<String>(
              value: _selectedExerciseId,
              underline: const SizedBox.shrink(),
              items: prKeys
                  .map((id) => DropdownMenuItem(
                        value: id,
                        child: Text(
                          store.personalRecords[id]!.exerciseName,
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedExerciseId = v);
              },
            ),
            child: TrendLineChart(
              points: progressionPoints
                  .map((p) => (
                        label: p.label,
                        value: store.displayWeightValue(p.value),
                      ))
                  .toList(),
              lineColor: AppColors.cyan,
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Sleep Trend
        _ChartCard(
          title: 'Sleep (Last 7 Days)',
          subtitle: 'Goal: ${store.profile.sleepGoalHours} hrs / night',
          child: WeeklyBarChart(
            bars: sleepBars,
            barColor: AppColors.violet,
            targetLine: store.profile.sleepGoalHours,
            height: 140,
            valueFormatter: (v) => '${v.toStringAsFixed(1)}h',
          ),
        ),
        const SizedBox(height: 16),

        // Measurements History
        const Text(
          'Body Measurements Log',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (store.bodyMetrics.isEmpty)
          Text(
            'No entries yet.',
            style: TextStyle(color: AppColors.mutedText(context)),
          )
        else
          ...store.bodyMetrics.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cardFor(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderFor(context)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${store.formatWeight(m.weightKg)}'
                              '${m.bodyFatPct != null ? ' · ${m.bodyFatPct!.toStringAsFixed(1)}% BF' : ''}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                m.dateKey,
                                if (m.waistCm != null) 'Waist ${m.waistCm}cm',
                                if (m.chestCm != null) 'Chest ${m.chestCm}cm',
                                if (m.armsCm != null) 'Arms ${m.armsCm}cm',
                              ].join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.mutedText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 19),
                        onPressed: () => store.deleteBodyMetric(m.id),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  String _bmiLabel(double? bmi) {
    if (bmi == null) return 'Add height in Profile';
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Healthy range';
    if (bmi < 30) return 'Overweight';
    return 'Obese range';
  }

  Future<void> _showLogMetricSheet(BuildContext context) async {
    final latest = widget.store.latestBodyMetric;
    final wInit = latest != null
        ? widget.store.displayWeightValue(latest.weightKg).toStringAsFixed(1)
        : '72.0';
    final weightCtrl = TextEditingController(text: wInit);
    final bfCtrl = TextEditingController(
        text: latest?.bodyFatPct?.toStringAsFixed(1) ?? '');
    final waistCtrl =
        TextEditingController(text: latest?.waistCm?.toStringAsFixed(1) ?? '');
    final chestCtrl =
        TextEditingController(text: latest?.chestCm?.toStringAsFixed(1) ?? '');
    final armsCtrl =
        TextEditingController(text: latest?.armsCm?.toStringAsFixed(1) ?? '');
    final noteCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardFor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Log Body Metrics',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: weightCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Weight (${widget.store.weightUnit})',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: bfCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Body Fat % (opt)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: waistCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Waist (cm)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: chestCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Chest (cm)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: armsCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Arms (cm)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration:
                    const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final parsed = double.tryParse(weightCtrl.text.trim());
                    if (parsed == null || parsed <= 0) return;
                    final weightKg = widget.store.inputWeightToKg(parsed);
                    widget.store.addBodyMetric(
                      dateKey: formatDateKey(DateTime.now()),
                      weightKg: weightKg,
                      bodyFatPct: double.tryParse(bfCtrl.text.trim()),
                      waistCm: double.tryParse(waistCtrl.text.trim()),
                      chestCm: double.tryParse(chestCtrl.text.trim()),
                      armsCm: double.tryParse(armsCtrl.text.trim()),
                      note: noteCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save Measurement'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                          fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                          fontSize: 12, color: AppColors.mutedText(context)),
                    ),
                  ],
                ),
              ),
              if (trailing != null) Flexible(child: trailing!),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
