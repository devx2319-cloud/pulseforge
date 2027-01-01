import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/fitness_models.dart';
import '../services/fitness_store.dart';
import '../services/step_sensor_service.dart';
import '../theme/app_theme.dart';
import '../widgets/fitness_charts.dart';
import 'activity_history_screen.dart';

class StepsScreen extends StatelessWidget {
  final FitnessStore store;

  const StepsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([store, store.stepSensor]),
      builder: (context, _) {
        final todayKey = formatDateKey(DateTime.now());
        final wellness = store.wellnessFor(todayKey);
        final sensor = store.stepSensor;
        final steps = wellness.steps;
        final goal = store.profile.stepsGoal;
        final pct = goal > 0 ? (steps / goal).clamp(0.0, 1.0) : 0.0;
        final weightKg = store.latestBodyMetric?.weightKg ?? 72.0;
        final distKm = StepMetricsMath.distanceKm(steps, store.profile.heightCm);
        final kcal = StepMetricsMath.caloriesBurned(steps, weightKg);
        final activeMin = StepMetricsMath.activeMinutes(steps);
        final strideCm =
            (StepMetricsMath.strideMeters(store.profile.heightCm) * 100)
                .round();
        final accent = AppColors.accentFor(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Live Step Sensor'),
            actions: [
              IconButton(
                tooltip: 'Week / Month History',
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
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: _SensorStatusPill(sensor: sensor),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                children: [
                  // Hero radial step gauge
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        colors: Theme.of(context).brightness == Brightness.dark
                            ? [const Color(0xFF14241C), const Color(0xFF121C29)]
                            : [const Color(0xFFECFCCB), const Color(0xFFE0F2FE)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: (sensor.isLiveActive ? AppColors.emerald : accent)
                            .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 210,
                          height: 210,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(210, 210),
                                painter: _StepGaugePainter(
                                  progress: pct,
                                  color: AppColors.emerald,
                                  trackColor: AppColors.borderFor(context),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    sensor.motion == PedestrianMotion.walking
                                        ? Icons.directions_run_rounded
                                        : Icons.directions_walk_rounded,
                                    color: AppColors.emerald,
                                    size: 26,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    NumberFormat('#,###').format(steps),
                                    style: const TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.0,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  Text(
                                    'of ${NumberFormat('#,###').format(goal)} steps · ${(pct * 100).round()}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.mutedText(context),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _SensorStatTile(
                                label: 'Distance',
                                value: '${distKm.toStringAsFixed(2)} km',
                                color: AppColors.cyan,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SensorStatTile(
                                label: 'Burned',
                                value: '$kcal kcal',
                                color: AppColors.amber,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SensorStatTile(
                                label: 'Active',
                                value: '$activeMin min',
                                color: AppColors.emerald,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _SensorStatTile(
                                label: 'Cadence',
                                value: '${sensor.cadenceSpm.round()} spm',
                                color: AppColors.violet,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: sensor.isTracking
                                ? sensor.stopTracking
                                : sensor.startTracking,
                            style: FilledButton.styleFrom(
                              backgroundColor: sensor.isTracking
                                  ? AppColors.coral
                                  : AppColors.emerald,
                              foregroundColor: const Color(0xFF06150E),
                            ),
                            icon: Icon(
                              sensor.isTracking
                                  ? Icons.pause_rounded
                                  : Icons.sensors_rounded,
                            ),
                            label: Text(
                              sensor.isTracking
                                  ? 'Pause Live Sensor'
                                  : 'Start Live Step Sensor',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          sensor.statusMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.mutedText(context),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Live Accelerometer Waveform + Sensitivity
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
                          children: [
                            const Expanded(
                              child: Text(
                                'Live Motion Waveform',
                                style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800),
                              ),
                            ),
                            Text(
                              'Δ ${sensor.currentMagnitude.toStringAsFixed(2)} m/s²',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.cyan,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 68,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _MotionWavePainter(
                              samples: sensor.waveform,
                              threshold: sensor.sensitivity.threshold,
                              barColor: sensor.isLiveActive
                                  ? AppColors.emerald
                                  : AppColors.cyan,
                              gridColor: AppColors.borderFor(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              'Sensitivity:',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.mutedText(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                children: StepSensitivity.values.map((s) {
                                  return ChoiceChip(
                                    label: Text(s.label,
                                        style: const TextStyle(fontSize: 11.5)),
                                    selected: sensor.sensitivity == s,
                                    onSelected: (_) =>
                                        sensor.setSensitivity(s),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Stride estimate: $strideCm cm (based on ${store.profile.heightCm.round()} cm height) · Session sensor steps: ${sensor.sessionSteps}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.mutedText(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Quick test / manual adjustment (honestly labeled)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardFor(context),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.borderFor(context)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Desktop Test / Manual Adjust',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.mutedText(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => sensor.simulateStepBurst(10),
                              icon: const Icon(Icons.directions_walk, size: 17),
                              label: const Text('Test +10 steps'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => sensor.simulateStepBurst(100),
                              icon: const Icon(Icons.directions_run, size: 17),
                              label: const Text('Test +100 steps'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => store.updateSteps(
                                todayKey,
                                steps + 1000,
                                source: 'manual',
                              ),
                              icon: const Icon(Icons.add, size: 17),
                              label: const Text('+1,000 manual'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 7-Day Step History Bar Chart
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
                          '7-Day Step Activity',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Stored in ${store.dbEngineName}',
                          style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.mutedText(context)),
                        ),
                        const SizedBox(height: 14),
                        WeeklyBarChart(
                          bars: store.weeklyStepBars(),
                          barColor: AppColors.emerald,
                          targetLine: goal.toDouble(),
                          height: 150,
                          valueFormatter: (v) => v >= 1000
                              ? '${(v / 1000).toStringAsFixed(1)}k'
                              : v.toStringAsFixed(0),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Persisted daily_steps_log table view
                  const Text(
                    'Database Step History',
                    style:
                        TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  if (store.stepHistory.isEmpty)
                    Text(
                      'No step history saved yet.',
                      style: TextStyle(color: AppColors.mutedText(context)),
                    )
                  else
                    ...store.stepHistory.take(10).map((row) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.cardFor(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppColors.borderFor(context)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${NumberFormat('#,###').format(row.steps)} steps',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5),
                                      ),
                                      Text(
                                        '${row.dateKey} · ${row.distanceKm.toStringAsFixed(2)} km · ${row.caloriesBurned} kcal · ${row.activeMinutes} min',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.mutedText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.cyan.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    row.source,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.cyan,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SensorStatusPill extends StatelessWidget {
  final StepSensorService sensor;

  const _SensorStatusPill({required this.sensor});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (sensor.mode) {
      SensorMode.hardwarePedometer => ('LIVE HW', AppColors.emerald),
      SensorMode.accelerometer when sensor.isTracking =>
        ('LIVE ACCEL', AppColors.emerald),
      SensorMode.permissionDenied => ('NO PERM', AppColors.amber),
      SensorMode.unavailable => ('NO SENSOR', AppColors.coral),
      SensorMode.error => ('ERROR', AppColors.coral),
      _ => ('PAUSED', AppColors.mutedText(context)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
                fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

class _SensorStatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SensorStatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: AppColors.mutedText(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepGaugePainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  _StepGaugePainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 15.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StepGaugePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _MotionWavePainter extends CustomPainter {
  final List<double> samples;
  final double threshold;
  final Color barColor;
  final Color gridColor;

  _MotionWavePainter({
    required this.samples,
    required this.threshold,
    required this.barColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const maxVal = 6.0;
    final thresholdY =
        size.height * (1 - (threshold / maxVal).clamp(0.0, 1.0));
    final dashPaint = Paint()
      ..color = AppColors.amber.withValues(alpha: 0.65)
      ..strokeWidth = 1.2;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(
          Offset(x, thresholdY), Offset(x + 5, thresholdY), dashPaint);
    }

    if (samples.isEmpty) return;
    final slotW = size.width / samples.length;
    final barW = math.max(slotW * 0.62, 2.0);
    for (var i = 0; i < samples.length; i++) {
      final norm = (samples[i] / maxVal).clamp(0.06, 1.0);
      final h = size.height * norm;
      final isPeak = samples[i] >= threshold;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          i * slotW + (slotW - barW) / 2,
          size.height - h,
          barW,
          h,
        ),
        const Radius.circular(3),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isPeak
              ? AppColors.amber
              : (samples[i] > 0.1
                  ? barColor
                  : gridColor.withValues(alpha: 0.6)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MotionWavePainter oldDelegate) => true;
}
