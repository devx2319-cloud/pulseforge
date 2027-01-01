import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pulseforge/data/seed_data.dart';
import 'package:pulseforge/main.dart';
import 'package:pulseforge/models/fitness_models.dart';
import 'package:pulseforge/services/fitness_store.dart';
import 'package:pulseforge/services/step_sensor_service.dart';

void main() {
  test('Epley 1RM, step metrics, and cardio MET estimates work accurately', () {
    expect(estimate1RM(100, 1), 100);
    expect(estimate1RM(100, 10), closeTo(133.33, 0.1));
    final kcal = SeedData.estimateCardioCalories(
      activity: 'Running',
      durationMin: 30,
      weightKg: 70,
    );
    expect(kcal, greaterThan(250));

    expect(StepMetricsMath.distanceKm(10000, 175), closeTo(7.26, 0.1));
    expect(StepMetricsMath.caloriesBurned(10000, 70), greaterThan(350));
    expect(StepMetricsMath.activeMinutes(6500), 65);
  });

  test('Midnight rollover archives yesterday and starts a fresh zeroed day', () async {
    SharedPreferences.setMockInitialValues({});
    final store = FitnessStore();
    await store.load();

    final todayKey = formatDateKey(DateTime.now());
    final beforeSteps = store.wellnessFor(todayKey).steps;
    expect(beforeSteps, greaterThan(0));

    // Simulate clock advancing to tomorrow
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final rolled = await store.checkAndHandleDayRollover(nowOverride: tomorrow);
    expect(rolled, isTrue);

    final tomorrowKey = formatDateKey(tomorrow);
    expect(store.lastActiveDateKey, tomorrowKey);
    expect(store.wellnessFor(tomorrowKey).steps, 0);
    expect(store.wellnessFor(tomorrowKey).waterMl, 0);
    // Yesterday's activity remains safely preserved in history
    expect(store.wellnessFor(todayKey).steps, beforeSteps);
    expect(store.rolloverNotice, isNotNull);

    // Weekly and monthly summaries aggregate multi-day data
    final week = store.weeklySummary();
    expect(week.daysCount, 7);
    expect(week.totalSteps, greaterThan(0));
    final month = store.monthlySummary(tomorrow.year, tomorrow.month);
    expect(month.daysCount, greaterThanOrEqualTo(28));
    store.dispose();
  });

  testWidgets('PulseForge renders dashboard, tabs, sensor screen, and logs water',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = FitnessStore();
    addTearDown(store.dispose);
    await store.load();

    await tester.pumpWidget(PulseForgeApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Nutrition Today'), findsOneWidget);

    // Tap +250ml water button (scroll into view on compact test viewport)
    final before = store.wellnessFor(formatDateKey(DateTime.now())).waterMl;
    await tester.ensureVisible(find.text('+250ml'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+250ml'));
    await tester.pumpAndSettle();
    expect(
      store.wellnessFor(formatDateKey(DateTime.now())).waterMl,
      before + 250,
    );

    // Open Live Step Sensor screen & verify simulated step burst increments count
    final stepsBefore = store.wellnessFor(formatDateKey(DateTime.now())).steps;
    await tester.ensureVisible(find.text('Sensor'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sensor'));
    await tester.pumpAndSettle();
    expect(find.text('Live Step Sensor'), findsOneWidget);
    expect(find.text('Live Motion Waveform'), findsOneWidget);
    await tester.drag(find.text('Live Motion Waveform'), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test +10 steps'));
    await tester.pumpAndSettle();
    expect(
      store.wellnessFor(formatDateKey(DateTime.now())).steps,
      stepsBefore + 10,
    );

    // Open Day / Week / Month Activity History from StepsScreen
    await tester.tap(find.byTooltip('Week / Month History'));
    await tester.pumpAndSettle();
    expect(find.text('Activity History'), findsOneWidget);
    expect(find.text('Monthly Activity Heatmap'), findsOneWidget);
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(find.text('7-Day Step Chart'), findsOneWidget);
    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(find.text('Today In Progress'), findsOneWidget);

    // Back twice to Today dashboard
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Scroll down to Daily Habits inside Today ListView
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Daily Habits'), findsOneWidget);

    // Navigate to Train tab
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    expect(find.text('Plans'), findsOneWidget);
    expect(find.text('Exercises'), findsOneWidget);

    // Navigate to Eat tab
    await tester.tap(find.text('Eat'));
    await tester.pumpAndSettle();
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);

    // Navigate to Progress tab
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('Weight Trend'), findsOneWidget);

    // Navigate to Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Sync'), findsOneWidget);
    expect(find.text('Database & Sensor Engine'), findsOneWidget);
  });
}
