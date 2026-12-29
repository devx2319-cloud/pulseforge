import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pulseforge/data/seed_data.dart';
import 'package:pulseforge/main.dart';
import 'package:pulseforge/models/fitness_models.dart';
import 'package:pulseforge/services/fitness_store.dart';

void main() {
  test('Epley 1RM and cardio MET estimates work accurately', () {
    expect(estimate1RM(100, 1), 100);
    expect(estimate1RM(100, 10), closeTo(133.33, 0.1));
    final kcal = SeedData.estimateCardioCalories(
      activity: 'Running',
      durationMin: 30,
      weightKg: 70,
    );
    expect(kcal, greaterThan(250));
  });

  testWidgets('PulseForge renders dashboard, tabs, and logs water',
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
  });
}
