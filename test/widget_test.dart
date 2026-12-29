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

  testWidgets('PulseForge renders dashboard, tabs, sensor screen, and logs water',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = FitnessStore();
    await store.load();

    await tester.pumpWidget(PulseForgeApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Nutrition Today'), findsOneWidget);

    // Tap +250ml water button
    final before = store.wellnessFor(formatDateKey(DateTime.now())).waterMl;
    await tester.tap(find.text('+250ml'));
    await tester.pumpAndSettle();
    expect(
      store.wellnessFor(formatDateKey(DateTime.now())).waterMl,
      before + 250,
    );

    // Open Live Step Sensor screen & verify simulated step burst increments count
    final stepsBefore = store.wellnessFor(formatDateKey(DateTime.now())).steps;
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

    // Back to dashboard
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Scroll down to Daily Habits inside Today ListView
    await tester.drag(find.text('Nutrition Today'), const Offset(0, -500));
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
