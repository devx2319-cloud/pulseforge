import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_data.dart';
import '../models/fitness_models.dart';
import 'firebase_bootstrap.dart';
import 'local_database.dart';
import 'step_sensor_service.dart';

enum SyncState { localOnly, syncing, synced, error }

class ActiveWorkoutDraft {
  String name;
  String? routineId;
  DateTime startedAt;
  List<LoggedExercise> exercises;

  ActiveWorkoutDraft({
    required this.name,
    this.routineId,
    required this.startedAt,
    required this.exercises,
  });
}

class DayActivitySnapshot {
  final String dateKey;
  final int steps;
  final double distanceKm;
  final int stepCalories;
  final int activeMinutes;
  final int waterMl;
  final double sleepHours;
  final int sleepQuality;
  final int habitsCompleted;
  final int caloriesEaten;
  final double proteinG;
  final int cardioCalories;
  final int cardioMinutes;
  final int workoutsCount;
  final double workoutVolumeKg;

  const DayActivitySnapshot({
    required this.dateKey,
    required this.steps,
    required this.distanceKm,
    required this.stepCalories,
    required this.activeMinutes,
    required this.waterMl,
    required this.sleepHours,
    required this.sleepQuality,
    required this.habitsCompleted,
    required this.caloriesEaten,
    required this.proteinG,
    required this.cardioCalories,
    required this.cardioMinutes,
    required this.workoutsCount,
    required this.workoutVolumeKg,
  });
}

class PeriodActivitySummary {
  final int daysCount;
  final int totalSteps;
  final int avgSteps;
  final int bestDaySteps;
  final String? bestDayKey;
  final int goalDaysHit;
  final int activeDays;
  final double totalDistanceKm;
  final int totalStepCalories;
  final int totalCardioCalories;
  final int totalWorkouts;
  final double avgWaterL;
  final double avgSleepHours;
  final List<DayActivitySnapshot> days;

  const PeriodActivitySummary({
    required this.daysCount,
    required this.totalSteps,
    required this.avgSteps,
    required this.bestDaySteps,
    this.bestDayKey,
    required this.goalDaysHit,
    required this.activeDays,
    required this.totalDistanceKm,
    required this.totalStepCalories,
    required this.totalCardioCalories,
    required this.totalWorkouts,
    required this.avgWaterL,
    required this.avgSleepHours,
    required this.days,
  });
}

class FitnessStore extends ChangeNotifier {
  static const _storageKey = 'pulseforge_state_v1';

  bool _loaded = false;
  UserProfile _profile = UserProfile(updatedAt: DateTime.now());
  List<WorkoutLog> _workouts = [];
  List<WorkoutRoutine> _customRoutines = [];
  List<FoodItem> _customFoods = [];
  List<NutritionLog> _nutritionLogs = [];
  List<CardioLog> _cardioLogs = [];
  Map<String, DailyWellness> _wellnessByDate = {};
  List<BodyMetricEntry> _bodyMetrics = [];
  Map<String, PersonalRecord> _personalRecords = {};

  // Local DB (SQLite on mobile, Browser Local DB on web) + Live step sensor
  LocalDatabase? _localDb;
  final StepSensorService stepSensor = StepSensorService();
  String _dbEngineName = 'Local Storage';
  List<DailyStepsRecord> _stepHistory = [];
  List<ActivityEventRecord> _activityEvents = [];
  Map<String, int> _tableCounts = {};
  DateTime _lastSensorPersist = DateTime.fromMillisecondsSinceEpoch(0);

  // Automatic daily rollover (midnight reset preserving all history)
  String _lastActiveDateKey = formatDateKey(DateTime.now());
  Timer? _midnightTimer;
  String? _rolloverNotice;

  // Cloud / auth state
  SyncState _syncState = SyncState.localOnly;
  String? _syncMessage;
  User? _firebaseUser;
  StreamSubscription<User?>? _authSub;

  // Live active workout + rest timer state
  ActiveWorkoutDraft? _activeWorkout;
  Timer? _workoutTicker;
  int _elapsedWorkoutSec = 0;

  Timer? _restTimer;
  int _restRemainingSec = 0;
  int _restTotalSec = 90;
  bool _restRunning = false;

  // Getters
  bool get isLoaded => _loaded;
  UserProfile get profile => _profile;
  List<WorkoutLog> get workouts => List.unmodifiable(_workouts);
  List<WorkoutRoutine> get customRoutines => List.unmodifiable(_customRoutines);
  List<WorkoutRoutine> get allRoutines =>
      [...SeedData.defaultRoutines, ..._customRoutines];
  List<FoodItem> get customFoods => List.unmodifiable(_customFoods);
  List<FoodItem> get allFoods => [..._customFoods, ...SeedData.defaultFoods];
  List<NutritionLog> get nutritionLogs => List.unmodifiable(_nutritionLogs);
  List<CardioLog> get cardioLogs => List.unmodifiable(_cardioLogs);
  Map<String, DailyWellness> get wellnessByDate =>
      Map.unmodifiable(_wellnessByDate);
  List<BodyMetricEntry> get bodyMetrics => List.unmodifiable(_bodyMetrics);
  Map<String, PersonalRecord> get personalRecords =>
      Map.unmodifiable(_personalRecords);

  String get dbEngineName => _dbEngineName;
  List<DailyStepsRecord> get stepHistory => List.unmodifiable(_stepHistory);
  List<ActivityEventRecord> get activityEvents =>
      List.unmodifiable(_activityEvents);
  Map<String, int> get tableCounts => Map.unmodifiable(_tableCounts);
  String get lastActiveDateKey => _lastActiveDateKey;
  String? get rolloverNotice => _rolloverNotice;

  Duration get timeUntilMidnight {
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    return nextMidnight.difference(now);
  }

  void dismissRolloverNotice() {
    _rolloverNotice = null;
    notifyListeners();
  }

  SyncState get syncState => _syncState;
  String? get syncMessage => _syncMessage;
  bool get isFirebaseReady => FirebaseBootstrap.isReady;
  User? get firebaseUser => _firebaseUser;
  bool get isSignedInToCloud => _firebaseUser != null;

  ActiveWorkoutDraft? get activeWorkout => _activeWorkout;
  int get elapsedWorkoutSec => _elapsedWorkoutSec;
  int get restRemainingSec => _restRemainingSec;
  int get restTotalSec => _restTotalSec;
  bool get isRestRunning => _restRunning;
  bool get hasActiveRest => _restRemainingSec > 0;

  // Initialization
  Future<void> load() async {
    // Open SQLite on Android/iOS or Browser DB on Web (fallback safely in tests).
    try {
      final db = openPlatformDatabase();
      await db.open();
      _localDb = db;
      _dbEngineName = db.engineName;
    } catch (e) {
      debugPrint('Native SQLite unavailable in this runtime, using SharedPreferences: $e');
      _localDb = null;
      _dbEngineName = 'SharedPreferences';
    }

    String? raw = await _localDb?.readSnapshot(_storageKey);
    if (raw == null || raw.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      raw = prefs.getString(_storageKey);
    }

    if (raw != null && raw.isNotEmpty) {
      try {
        _hydrateFromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('Failed to decode local fitness state, seeding fresh: $e');
        _seedStarterData();
      }
    } else {
      _seedStarterData();
      await _persistLocal();
    }

    await _syncStepTablesFromWellness();
    await checkAndHandleDayRollover();

    // Check every 30 seconds while app is open so midnight automatically archives & resets.
    _midnightTimer?.cancel();
    _midnightTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      checkAndHandleDayRollover();
    });

    // Wire real-time step sensor callback into persistent database + habits.
    stepSensor.onStepsDetected = (deltaSteps, source) {
      checkAndHandleDayRollover();
      final todayKey = formatDateKey(DateTime.now());
      final current = wellnessFor(todayKey);
      updateSteps(todayKey, current.steps + deltaSteps, source: source);
    };

    if (FirebaseBootstrap.isReady) {
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) async {
        _firebaseUser = user;
        if (user != null) {
          _profile = _profile.copyWith(
            displayName: user.displayName?.isNotEmpty == true
                ? user.displayName
                : _profile.displayName,
            email: user.email ?? _profile.email,
          );
          await syncFromCloud();
        } else {
          _syncState = SyncState.localOnly;
          _syncMessage = null;
        }
        notifyListeners();
      });
    }

    _loaded = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    stepSensor.dispose();
    _authSub?.cancel();
    _workoutTicker?.cancel();
    _restTimer?.cancel();
    super.dispose();
  }

  // ---- Serialization ----
  Map<String, dynamic> exportJsonMap() => {
        'profile': _profile.toMap(),
        'workouts': _workouts.map((w) => w.toMap()).toList(),
        'customRoutines': _customRoutines.map((r) => r.toMap()).toList(),
        'customFoods': _customFoods.map((f) => f.toMap()).toList(),
        'nutritionLogs': _nutritionLogs.map((n) => n.toMap()).toList(),
        'cardioLogs': _cardioLogs.map((c) => c.toMap()).toList(),
        'wellnessByDate':
            _wellnessByDate.map((k, v) => MapEntry(k, v.toMap())),
        'bodyMetrics': _bodyMetrics.map((m) => m.toMap()).toList(),
        'personalRecords':
            _personalRecords.map((k, v) => MapEntry(k, v.toMap())),
        'lastActiveDateKey': _lastActiveDateKey,
      };

  String exportJsonString() =>
      const JsonEncoder.withIndent('  ').convert(exportJsonMap());

  void _hydrateFromJson(Map<String, dynamic> data) {
    _lastActiveDateKey = (data['lastActiveDateKey'] as String?) ??
        formatDateKey(DateTime.now());
    if (data['profile'] is Map) {
      _profile = UserProfile.fromMap(
          Map<String, dynamic>.from(data['profile'] as Map));
    }
    _workouts = ((data['workouts'] as List<dynamic>?) ?? [])
        .map((e) => WorkoutLog.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _customRoutines = ((data['customRoutines'] as List<dynamic>?) ?? [])
        .map(
            (e) => WorkoutRoutine.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    _customFoods = ((data['customFoods'] as List<dynamic>?) ?? [])
        .map((e) => FoodItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    _nutritionLogs = ((data['nutritionLogs'] as List<dynamic>?) ?? [])
        .map((e) => NutritionLog.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    _cardioLogs = ((data['cardioLogs'] as List<dynamic>?) ?? [])
        .map((e) => CardioLog.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    final rawWellness = data['wellnessByDate'] as Map?;
    _wellnessByDate = {};
    if (rawWellness != null) {
      rawWellness.forEach((k, v) {
        _wellnessByDate[k.toString()] =
            DailyWellness.fromMap(Map<String, dynamic>.from(v as Map));
      });
    }
    _bodyMetrics = ((data['bodyMetrics'] as List<dynamic>?) ?? [])
        .map(
            (e) => BodyMetricEntry.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    final rawPrs = data['personalRecords'] as Map?;
    _personalRecords = {};
    if (rawPrs != null) {
      rawPrs.forEach((k, v) {
        _personalRecords[k.toString()] =
            PersonalRecord.fromMap(Map<String, dynamic>.from(v as Map));
      });
    }
  }

  Future<void> _persistLocal() async {
    final encoded = jsonEncode(exportJsonMap());
    if (_localDb != null) {
      await _localDb!.writeSnapshot(_storageKey, encoded);
      _tableCounts = await _localDb!.tableRowCounts();
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, encoded);
    }
  }

  Future<void> _syncStepTablesFromWellness() async {
    final db = _localDb;
    if (db == null) return;
    final weightKg = latestBodyMetric?.weightKg ?? 72.0;
    for (final entry in _wellnessByDate.entries) {
      if (entry.value.steps > 0) {
        await db.upsertDailySteps(DailyStepsRecord(
          dateKey: entry.key,
          steps: entry.value.steps,
          distanceKm: double.parse(
            StepMetricsMath.distanceKm(entry.value.steps, _profile.heightCm)
                .toStringAsFixed(2),
          ),
          caloriesBurned:
              StepMetricsMath.caloriesBurned(entry.value.steps, weightKg),
          activeMinutes: StepMetricsMath.activeMinutes(entry.value.steps),
          source: 'synced',
          updatedAt: DateTime.now().toIso8601String(),
        ));
      }
    }
    _stepHistory = await db.fetchStepHistory(limit: 30);
    _activityEvents = await db.fetchRecentEvents(limit: 25);
    _tableCounts = await db.tableRowCounts();
  }

  Future<void> _recordActivityEvent(
      String dateKey, String type, String summary, double valueNum) async {
    final db = _localDb;
    if (db == null) return;
    final event = ActivityEventRecord(
      id: 'evt_${DateTime.now().microsecondsSinceEpoch}',
      dateKey: dateKey,
      eventType: type,
      summary: summary,
      valueNum: valueNum,
      createdAt: DateTime.now().toIso8601String(),
    );
    await db.insertActivityEvent(event);
    _activityEvents = await db.fetchRecentEvents(limit: 25);
    _tableCounts = await db.tableRowCounts();
  }

  List<({String label, double value})> weeklyStepBars() {
    final today = DateTime.now();
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return List.generate(7, (idx) {
      final d = today.subtract(Duration(days: 6 - idx));
      final w = wellnessFor(formatDateKey(d));
      return (label: dayLetters[d.weekday - 1], value: w.steps.toDouble());
    });
  }

  /// Automatically archives the previous day and resets today's live counters
  /// whenever the calendar date advances (midnight rollover).
  Future<bool> checkAndHandleDayRollover({DateTime? nowOverride}) async {
    final todayKey = formatDateKey(nowOverride ?? DateTime.now());
    if (todayKey == _lastActiveDateKey) return false;

    final prevKey = _lastActiveDateKey;
    final prevWellness = wellnessFor(prevKey);
    final weightKg = latestBodyMetric?.weightKg ?? 72.0;

    // 1. Archive completed day permanently into normalized step history table.
    final archiveRecord = DailyStepsRecord(
      dateKey: prevKey,
      steps: prevWellness.steps,
      distanceKm: double.parse(
        StepMetricsMath.distanceKm(prevWellness.steps, _profile.heightCm)
            .toStringAsFixed(2),
      ),
      caloriesBurned:
          StepMetricsMath.caloriesBurned(prevWellness.steps, weightKg),
      activeMinutes: StepMetricsMath.activeMinutes(prevWellness.steps),
      source: 'archived',
      updatedAt: DateTime.now().toIso8601String(),
    );
    if (_localDb != null) {
      await _localDb!.upsertDailySteps(archiveRecord);
      _stepHistory = await _localDb!.fetchStepHistory(limit: 90);
    }

    await _recordActivityEvent(
      prevKey,
      'day_rollover',
      'Day archived: ${prevWellness.steps} steps, ${(prevWellness.waterMl / 1000).toStringAsFixed(1)}L water',
      prevWellness.steps.toDouble(),
    );

    // 2. Advance active date key and ensure fresh zeroed record for the new day.
    _lastActiveDateKey = todayKey;
    _wellnessByDate.putIfAbsent(
      todayKey,
      () => DailyWellness(dateKey: todayKey),
    );
    stepSensor.resetDailySession();

    _rolloverNotice =
        'New day started ($todayKey). Previous day ($prevKey · ${prevWellness.steps} steps) is saved in your Week/Month history.';
    await _commit();
    return true;
  }

  DayActivitySnapshot dayActivityFor(String dateKey) {
    final w = wellnessFor(dateKey);
    final weightKg = latestBodyMetric?.weightKg ?? 72.0;
    final macros = macroTotalsForDate(dateKey);
    final dayCardio = cardioForDate(dateKey);
    final dayWorkouts = _workouts.where((wo) => wo.dateKey == dateKey).toList();

    return DayActivitySnapshot(
      dateKey: dateKey,
      steps: w.steps,
      distanceKm:
          StepMetricsMath.distanceKm(w.steps, _profile.heightCm),
      stepCalories: StepMetricsMath.caloriesBurned(w.steps, weightKg),
      activeMinutes: StepMetricsMath.activeMinutes(w.steps),
      waterMl: w.waterMl,
      sleepHours: w.sleepHours,
      sleepQuality: w.sleepQuality,
      habitsCompleted: w.completedHabitsCount,
      caloriesEaten: (macros['calories'] ?? 0).round(),
      proteinG: macros['protein'] ?? 0,
      cardioCalories:
          dayCardio.fold(0, (acc, c) => acc + c.caloriesBurned),
      cardioMinutes: dayCardio.fold(0, (acc, c) => acc + c.durationMin),
      workoutsCount: dayWorkouts.length,
      workoutVolumeKg:
          dayWorkouts.fold(0, (acc, wo) => acc + wo.totalVolumeKg),
    );
  }

  PeriodActivitySummary _summarizeDays(List<DayActivitySnapshot> days) {
    final count = days.isEmpty ? 1 : days.length;
    var totalSteps = 0;
    var bestSteps = 0;
    String? bestKey;
    var goalDays = 0;
    var activeDays = 0;
    var totalDist = 0.0;
    var totalStepCal = 0;
    var totalCardioCal = 0;
    var totalWorkouts = 0;
    var totalWaterMl = 0;
    var sleepSum = 0.0;
    var sleepDays = 0;

    for (final d in days) {
      totalSteps += d.steps;
      totalDist += d.distanceKm;
      totalStepCal += d.stepCalories;
      totalCardioCal += d.cardioCalories;
      totalWorkouts += d.workoutsCount;
      totalWaterMl += d.waterMl;
      if (d.steps > bestSteps) {
        bestSteps = d.steps;
        bestKey = d.dateKey;
      }
      if (d.steps >= _profile.stepsGoal) goalDays++;
      if (d.steps > 0 || d.workoutsCount > 0 || d.cardioMinutes > 0) {
        activeDays++;
      }
      if (d.sleepHours > 0) {
        sleepSum += d.sleepHours;
        sleepDays++;
      }
    }

    return PeriodActivitySummary(
      daysCount: days.length,
      totalSteps: totalSteps,
      avgSteps: (totalSteps / count).round(),
      bestDaySteps: bestSteps,
      bestDayKey: bestKey,
      goalDaysHit: goalDays,
      activeDays: activeDays,
      totalDistanceKm: totalDist,
      totalStepCalories: totalStepCal,
      totalCardioCalories: totalCardioCal,
      totalWorkouts: totalWorkouts,
      avgWaterL: (totalWaterMl / count) / 1000.0,
      avgSleepHours: sleepDays > 0 ? sleepSum / sleepDays : 0.0,
      days: days,
    );
  }

  PeriodActivitySummary weeklySummary({DateTime? endingOn}) {
    final end = endingOn ?? DateTime.now();
    final days = List.generate(7, (idx) {
      final d = end.subtract(Duration(days: 6 - idx));
      return dayActivityFor(formatDateKey(d));
    });
    return _summarizeDays(days);
  }

  PeriodActivitySummary monthlySummary(int year, int month) {
    final totalDays = DateTime(year, month + 1, 0).day;
    final days = List.generate(totalDays, (idx) {
      final d = DateTime(year, month, idx + 1);
      return dayActivityFor(formatDateKey(d));
    });
    return _summarizeDays(days);
  }

  List<({String label, double value})> monthlyStepTrend(int year, int month) {
    final summary = monthlySummary(year, month);
    return summary.days
        .map((d) => (
              label: d.dateKey.substring(8),
              value: d.steps.toDouble(),
            ))
        .toList();
  }

  Future<void> _commit() async {
    notifyListeners();
    await _persistLocal();
  }

  // ---- Firestore Cloud Sync Helpers ----
  DocumentReference<Map<String, dynamic>>? get _userDoc {
    final user = _firebaseUser;
    if (!FirebaseBootstrap.isReady || user == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(user.uid);
  }

  Future<void> _pushDoc(String collection, String docId, Map<String, dynamic> data) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      _syncState = SyncState.syncing;
      notifyListeners();
      await userDoc.collection(collection).doc(docId).set(data, SetOptions(merge: true));
      _syncState = SyncState.synced;
      _syncMessage = 'Synced just now';
      notifyListeners();
    } catch (e) {
      _syncState = SyncState.error;
      _syncMessage = 'Sync queued offline';
      debugPrint('Firestore push error ($collection/$docId): $e');
      notifyListeners();
    }
  }

  Future<void> _deleteDoc(String collection, String docId) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    try {
      await userDoc.collection(collection).doc(docId).delete();
    } catch (e) {
      debugPrint('Firestore delete error ($collection/$docId): $e');
    }
  }

  Future<void> syncFromCloud() async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    _syncState = SyncState.syncing;
    _syncMessage = 'Syncing...';
    notifyListeners();
    try {
      final profileSnap = await userDoc.get();
      if (profileSnap.exists && profileSnap.data() != null) {
        _profile = UserProfile.fromMap(profileSnap.data()!);
      } else {
        await userDoc.set(_profile.toMap(), SetOptions(merge: true));
      }

      final workoutsSnap = await userDoc.collection('workouts').get();
      if (workoutsSnap.docs.isNotEmpty) {
        _workouts = workoutsSnap.docs
            .map((d) => WorkoutLog.fromMap({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      }

      final routinesSnap = await userDoc.collection('routines').get();
      if (routinesSnap.docs.isNotEmpty) {
        _customRoutines = routinesSnap.docs
            .map((d) => WorkoutRoutine.fromMap({...d.data(), 'id': d.id}))
            .toList();
      }

      final foodsSnap = await userDoc.collection('custom_foods').get();
      if (foodsSnap.docs.isNotEmpty) {
        _customFoods = foodsSnap.docs
            .map((d) => FoodItem.fromMap({...d.data(), 'id': d.id}))
            .toList();
      }

      final nutritionSnap = await userDoc.collection('nutrition_logs').get();
      if (nutritionSnap.docs.isNotEmpty) {
        _nutritionLogs = nutritionSnap.docs
            .map((d) => NutritionLog.fromMap({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
      }

      final cardioSnap = await userDoc.collection('cardio_logs').get();
      if (cardioSnap.docs.isNotEmpty) {
        _cardioLogs = cardioSnap.docs
            .map((d) => CardioLog.fromMap({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
      }

      final wellnessSnap = await userDoc.collection('daily_wellness').get();
      if (wellnessSnap.docs.isNotEmpty) {
        _wellnessByDate = {
          for (final d in wellnessSnap.docs)
            d.id: DailyWellness.fromMap({...d.data(), 'dateKey': d.id})
        };
      }

      final metricsSnap = await userDoc.collection('body_metrics').get();
      if (metricsSnap.docs.isNotEmpty) {
        _bodyMetrics = metricsSnap.docs
            .map((d) => BodyMetricEntry.fromMap({...d.data(), 'id': d.id}))
            .toList()
          ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
      }

      final prSnap = await userDoc.collection('personal_records').get();
      if (prSnap.docs.isNotEmpty) {
        _personalRecords = {
          for (final d in prSnap.docs)
            d.id: PersonalRecord.fromMap({...d.data(), 'exerciseId': d.id})
        };
      }

      await _persistLocal();
      _syncState = SyncState.synced;
      _syncMessage = 'All data synced';
    } catch (e) {
      _syncState = SyncState.error;
      _syncMessage = 'Offline mode (sync failed)';
      debugPrint('Cloud sync error: $e');
    }
    notifyListeners();
  }

  Future<void> pushAllToCloud() async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    _syncState = SyncState.syncing;
    _syncMessage = 'Uploading local data...';
    notifyListeners();
    try {
      await userDoc.set(_profile.toMap(), SetOptions(merge: true));
      final batch = FirebaseFirestore.instance.batch();
      for (final w in _workouts) {
        batch.set(userDoc.collection('workouts').doc(w.id), w.toMap());
      }
      for (final r in _customRoutines) {
        batch.set(userDoc.collection('routines').doc(r.id), r.toMap());
      }
      for (final f in _customFoods) {
        batch.set(userDoc.collection('custom_foods').doc(f.id), f.toMap());
      }
      for (final n in _nutritionLogs) {
        batch.set(userDoc.collection('nutrition_logs').doc(n.id), n.toMap());
      }
      for (final c in _cardioLogs) {
        batch.set(userDoc.collection('cardio_logs').doc(c.id), c.toMap());
      }
      _wellnessByDate.forEach((k, v) {
        batch.set(userDoc.collection('daily_wellness').doc(k), v.toMap());
      });
      for (final m in _bodyMetrics) {
        batch.set(userDoc.collection('body_metrics').doc(m.id), m.toMap());
      }
      _personalRecords.forEach((k, v) {
        batch.set(userDoc.collection('personal_records').doc(k), v.toMap());
      });
      await batch.commit();
      _syncState = SyncState.synced;
      _syncMessage = 'Backup complete';
    } catch (e) {
      _syncState = SyncState.error;
      _syncMessage = 'Upload failed: $e';
    }
    notifyListeners();
  }

  // ---- Firebase Auth Actions ----
  Future<String?> signInWithEmail(String email, String password) async {
    if (!FirebaseBootstrap.isReady) {
      return 'Connect your free Firebase project first (see FIREBASE_SETUP.md).';
    }
    try {
      await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign-in failed.';
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signUpWithEmail(
      String name, String email, String password) async {
    if (!FirebaseBootstrap.isReady) {
      return 'Connect your free Firebase project first (see FIREBASE_SETUP.md).';
    }
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      await cred.user?.updateDisplayName(name.trim());
      _profile = _profile.copyWith(
        displayName: name.trim(),
        email: email.trim(),
        updatedAt: DateTime.now(),
      );
      await _commit();
      await pushAllToCloud();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Account creation failed.';
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> continueAsGuestCloud() async {
    if (!FirebaseBootstrap.isReady) {
      return 'Connect your free Firebase project first (see FIREBASE_SETUP.md).';
    }
    try {
      await FirebaseAuth.instance.signInAnonymously();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    if (!FirebaseBootstrap.isReady) {
      return 'Connect your free Firebase project first (see FIREBASE_SETUP.md).';
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Could not send reset email.';
    }
  }

  Future<void> signOutCloud() async {
    if (FirebaseBootstrap.isReady) {
      await FirebaseAuth.instance.signOut();
    }
    _firebaseUser = null;
    _syncState = SyncState.localOnly;
    _syncMessage = null;
    notifyListeners();
  }

  // ---- Profile & Goals ----
  Future<void> updateProfile(UserProfile updated) async {
    _profile = updated.copyWith(updatedAt: DateTime.now());
    await _commit();
    final userDoc = _userDoc;
    if (userDoc != null) {
      try {
        await userDoc.set(_profile.toMap(), SetOptions(merge: true));
      } catch (e) {
        debugPrint('Profile sync error: $e');
      }
    }
  }

  Future<void> toggleDarkMode() async {
    await updateProfile(_profile.copyWith(darkMode: !_profile.darkMode));
  }

  // ---- Formatting Helpers ----
  String formatWeight(double weightKg, {int decimals = 1}) {
    if (_profile.useLbs) {
      return '${kgToLb(weightKg).toStringAsFixed(decimals)} lb';
    }
    final str = weightKg == weightKg.roundToDouble()
        ? weightKg.toStringAsFixed(0)
        : weightKg.toStringAsFixed(decimals);
    return '$str kg';
  }

  double displayWeightValue(double weightKg) =>
      _profile.useLbs ? kgToLb(weightKg) : weightKg;

  double inputWeightToKg(double input) =>
      _profile.useLbs ? lbToKg(input) : input;

  String get weightUnit => _profile.useLbs ? 'lb' : 'kg';

  // ---- Wellness (Water, Steps, Sleep, Habits) ----
  DailyWellness wellnessFor(String dateKey) =>
      _wellnessByDate[dateKey] ?? DailyWellness(dateKey: dateKey);

  Future<void> addWater(String dateKey, int deltaMl) async {
    final current = wellnessFor(dateKey);
    final nextMl = (current.waterMl + deltaMl).clamp(0, 20000);
    final habits = Map<String, bool>.from(current.habitsCompleted);
    if (nextMl >= _profile.waterGoalMl) {
      habits['water'] = true;
    }
    final updated = current.copyWith(waterMl: nextMl, habitsCompleted: habits);
    _wellnessByDate[dateKey] = updated;
    await _commit();
    await _pushDoc('daily_wellness', dateKey, updated.toMap());
  }

  Future<void> updateSteps(
    String dateKey,
    int steps, {
    String source = 'manual',
  }) async {
    final current = wellnessFor(dateKey);
    final clamped = steps.clamp(0, 250000);
    final crossedGoal =
        current.steps < _profile.stepsGoal && clamped >= _profile.stepsGoal;
    final habits = Map<String, bool>.from(current.habitsCompleted);
    if (clamped >= _profile.stepsGoal) {
      habits['steps'] = true;
    }
    final updated = current.copyWith(steps: clamped, habitsCompleted: habits);
    _wellnessByDate[dateKey] = updated;

    final weightKg = latestBodyMetric?.weightKg ?? 72.0;
    final record = DailyStepsRecord(
      dateKey: dateKey,
      steps: clamped,
      distanceKm: double.parse(
        StepMetricsMath.distanceKm(clamped, _profile.heightCm).toStringAsFixed(2),
      ),
      caloriesBurned: StepMetricsMath.caloriesBurned(clamped, weightKg),
      activeMinutes: StepMetricsMath.activeMinutes(clamped),
      source: source,
      updatedAt: DateTime.now().toIso8601String(),
    );

    final isLiveSensorTick = source == 'pedometer' || source == 'accelerometer';
    final now = DateTime.now();
    final shouldPersist = !isLiveSensorTick ||
        crossedGoal ||
        now.difference(_lastSensorPersist).inSeconds >= 2;

    notifyListeners();
    if (shouldPersist) {
      _lastSensorPersist = now;
      if (_localDb != null) {
        await _localDb!.upsertDailySteps(record);
        _stepHistory = await _localDb!.fetchStepHistory(limit: 30);
      }
      if (crossedGoal) {
        await _recordActivityEvent(
          dateKey,
          'steps_goal',
          'Hit daily step goal ($clamped steps)',
          clamped.toDouble(),
        );
      } else if (!isLiveSensorTick) {
        await _recordActivityEvent(
          dateKey,
          'steps_$source',
          'Logged $clamped steps ($source)',
          clamped.toDouble(),
        );
      }
      await _persistLocal();
      await _pushDoc('daily_wellness', dateKey, updated.toMap());
    }
  }

  Future<void> logSleep(String dateKey, double hours, int quality) async {
    final current = wellnessFor(dateKey);
    final habits = Map<String, bool>.from(current.habitsCompleted);
    if (hours >= 7.0) {
      habits['sleep'] = true;
    }
    final updated = current.copyWith(
      sleepHours: hours.clamp(0, 24),
      sleepQuality: quality.clamp(1, 5),
      habitsCompleted: habits,
    );
    _wellnessByDate[dateKey] = updated;
    await _commit();
    await _pushDoc('daily_wellness', dateKey, updated.toMap());
  }

  Future<void> toggleHabit(String dateKey, String habitId) async {
    final current = wellnessFor(dateKey);
    final habits = Map<String, bool>.from(current.habitsCompleted);
    habits[habitId] = !(habits[habitId] ?? false);
    final updated = current.copyWith(habitsCompleted: habits);
    _wellnessByDate[dateKey] = updated;
    await _commit();
    await _pushDoc('daily_wellness', dateKey, updated.toMap());
  }

  int currentHabitStreak(String habitId) {
    var streak = 0;
    final today = DateTime.now();
    for (var i = 0; i < 60; i++) {
      final key = formatDateKey(today.subtract(Duration(days: i)));
      final done = _wellnessByDate[key]?.habitsCompleted[habitId] ?? false;
      if (done) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }
    return streak;
  }

  int get overallActiveStreak {
    var streak = 0;
    final today = DateTime.now();
    for (var i = 0; i < 90; i++) {
      final key = formatDateKey(today.subtract(Duration(days: i)));
      final w = _wellnessByDate[key];
      final hasWorkout = _workouts.any((wo) => wo.dateKey == key);
      final hasCardio = _cardioLogs.any((c) => c.dateKey == key);
      final hasHabits = (w?.completedHabitsCount ?? 0) >= 2;
      if (hasWorkout || hasCardio || hasHabits) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }
    return streak;
  }

  // ---- Cardio ----
  List<CardioLog> cardioForDate(String dateKey) =>
      _cardioLogs.where((c) => c.dateKey == dateKey).toList();

  int cardioCaloriesForDate(String dateKey) => cardioForDate(dateKey)
      .fold(0, (acc, c) => acc + c.caloriesBurned);

  Future<void> addCardioLog({
    required String activity,
    required String dateKey,
    required int durationMin,
    required double distanceKm,
    required int caloriesBurned,
    String notes = '',
  }) async {
    final log = CardioLog(
      id: 'cardio_${DateTime.now().microsecondsSinceEpoch}',
      activity: activity,
      dateKey: dateKey,
      durationMin: durationMin,
      distanceKm: distanceKm,
      caloriesBurned: caloriesBurned,
      notes: notes,
      loggedAt: DateTime.now(),
    );
    _cardioLogs.insert(0, log);
    final current = wellnessFor(dateKey);
    final habits = Map<String, bool>.from(current.habitsCompleted);
    if (durationMin >= 20) habits['workout'] = true;
    final updatedWellness = current.copyWith(habitsCompleted: habits);
    _wellnessByDate[dateKey] = updatedWellness;
    await _commit();
    await _pushDoc('cardio_logs', log.id, log.toMap());
    await _pushDoc('daily_wellness', dateKey, updatedWellness.toMap());
  }

  Future<void> deleteCardioLog(String id) async {
    _cardioLogs.removeWhere((c) => c.id == id);
    await _commit();
    await _deleteDoc('cardio_logs', id);
  }

  // ---- Nutrition ----
  List<NutritionLog> nutritionForDate(String dateKey) =>
      _nutritionLogs.where((n) => n.dateKey == dateKey).toList();

  Map<String, double> macroTotalsForDate(String dateKey) {
    final logs = nutritionForDate(dateKey);
    double cals = 0, protein = 0, carbs = 0, fat = 0;
    for (final l in logs) {
      cals += l.calories;
      protein += l.proteinG;
      carbs += l.carbsG;
      fat += l.fatG;
    }
    return {'calories': cals, 'protein': protein, 'carbs': carbs, 'fat': fat};
  }

  Future<void> logFoodItem({
    required FoodItem food,
    required String dateKey,
    required MealType mealType,
    double servings = 1.0,
  }) async {
    final entry = NutritionLog(
      id: 'meal_${DateTime.now().microsecondsSinceEpoch}',
      foodId: food.id,
      foodName: food.name,
      dateKey: dateKey,
      mealType: mealType,
      servings: servings,
      servingLabel: food.servingLabel,
      calories: (food.calories * servings).round(),
      proteinG: double.parse((food.proteinG * servings).toStringAsFixed(1)),
      carbsG: double.parse((food.carbsG * servings).toStringAsFixed(1)),
      fatG: double.parse((food.fatG * servings).toStringAsFixed(1)),
      loggedAt: DateTime.now(),
    );
    _nutritionLogs.insert(0, entry);

    final macros = macroTotalsForDate(dateKey);
    if ((macros['protein'] ?? 0) >= _profile.proteinGoalG) {
      final w = wellnessFor(dateKey);
      final habits = Map<String, bool>.from(w.habitsCompleted)
        ..['protein'] = true;
      _wellnessByDate[dateKey] = w.copyWith(habitsCompleted: habits);
      await _pushDoc('daily_wellness', dateKey, _wellnessByDate[dateKey]!.toMap());
    }

    await _commit();
    await _pushDoc('nutrition_logs', entry.id, entry.toMap());
  }

  Future<void> deleteNutritionLog(String id) async {
    _nutritionLogs.removeWhere((n) => n.id == id);
    await _commit();
    await _deleteDoc('nutrition_logs', id);
  }

  Future<void> addCustomFood(FoodItem food) async {
    _customFoods.insert(0, food);
    await _commit();
    await _pushDoc('custom_foods', food.id, food.toMap());
  }

  // ---- Custom Routines ----
  Future<void> addCustomRoutine(WorkoutRoutine routine) async {
    _customRoutines.insert(0, routine);
    await _commit();
    await _pushDoc('routines', routine.id, routine.toMap());
  }

  Future<void> deleteCustomRoutine(String id) async {
    _customRoutines.removeWhere((r) => r.id == id);
    await _commit();
    await _deleteDoc('routines', id);
  }

  // ---- Active Workout Session & Rest Timer ----
  void startEmptyWorkout([String name = 'Freestyle Workout']) {
    _activeWorkout = ActiveWorkoutDraft(
      name: name,
      startedAt: DateTime.now(),
      exercises: [],
    );
    _startWorkoutTicker();
    notifyListeners();
  }

  void startRoutineWorkout(WorkoutRoutine routine) {
    final loggedExercises = routine.exercises.map((t) {
      final lastWeight = _lastUsedWeightForExercise(t.exerciseId);
      return LoggedExercise(
        exerciseId: t.exerciseId,
        exerciseName: t.exerciseName,
        muscleGroup: t.muscleGroup,
        sets: List.generate(
          t.targetSets,
          (_) => WorkoutSet(weightKg: lastWeight, reps: t.targetReps),
        ),
      );
    }).toList();

    _activeWorkout = ActiveWorkoutDraft(
      name: routine.name,
      routineId: routine.id,
      startedAt: DateTime.now(),
      exercises: loggedExercises,
    );
    _startWorkoutTicker();
    notifyListeners();
  }

  double _lastUsedWeightForExercise(String exerciseId) {
    for (final w in _workouts) {
      for (final ex in w.exercises) {
        if (ex.exerciseId == exerciseId) {
          for (final s in ex.sets.reversed) {
            if (s.weightKg > 0) return s.weightKg;
          }
        }
      }
    }
    final def = SeedData.exerciseById(exerciseId);
    if (def?.isBodyweight == true) return 0;
    return 20;
  }

  void _startWorkoutTicker() {
    _workoutTicker?.cancel();
    _elapsedWorkoutSec = 0;
    _workoutTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_activeWorkout != null) {
        _elapsedWorkoutSec =
            DateTime.now().difference(_activeWorkout!.startedAt).inSeconds;
        notifyListeners();
      }
    });
  }

  void renameActiveWorkout(String name) {
    if (_activeWorkout == null) return;
    _activeWorkout!.name = name.trim().isEmpty ? 'Workout' : name.trim();
    notifyListeners();
  }

  void addExerciseToActiveWorkout(ExerciseDef def) {
    if (_activeWorkout == null) return;
    final lastWeight = _lastUsedWeightForExercise(def.id);
    _activeWorkout!.exercises.add(LoggedExercise(
      exerciseId: def.id,
      exerciseName: def.name,
      muscleGroup: def.muscleGroup,
      sets: [
        WorkoutSet(weightKg: lastWeight, reps: def.isBodyweight ? 12 : 10),
        WorkoutSet(weightKg: lastWeight, reps: def.isBodyweight ? 12 : 10),
        WorkoutSet(weightKg: lastWeight, reps: def.isBodyweight ? 12 : 10),
      ],
    ));
    notifyListeners();
  }

  void removeExerciseFromActiveWorkout(int index) {
    if (_activeWorkout == null) return;
    _activeWorkout!.exercises.removeAt(index);
    notifyListeners();
  }

  void addSetToExercise(int exerciseIndex) {
    if (_activeWorkout == null) return;
    final ex = _activeWorkout!.exercises[exerciseIndex];
    final prev = ex.sets.isNotEmpty
        ? ex.sets.last
        : const WorkoutSet(weightKg: 0, reps: 10);
    final nextSets = [
      ...ex.sets,
      WorkoutSet(weightKg: prev.weightKg, reps: prev.reps)
    ];
    _activeWorkout!.exercises[exerciseIndex] = ex.copyWith(sets: nextSets);
    notifyListeners();
  }

  void removeSetFromExercise(int exerciseIndex, int setIndex) {
    if (_activeWorkout == null) return;
    final ex = _activeWorkout!.exercises[exerciseIndex];
    final nextSets = List<WorkoutSet>.from(ex.sets)..removeAt(setIndex);
    _activeWorkout!.exercises[exerciseIndex] = ex.copyWith(sets: nextSets);
    notifyListeners();
  }

  void updateActiveSet(
    int exerciseIndex,
    int setIndex, {
    double? weightKg,
    int? reps,
    bool? isCompleted,
    SetType? type,
    bool autoStartRest = true,
  }) {
    if (_activeWorkout == null) return;
    final ex = _activeWorkout!.exercises[exerciseIndex];
    final oldSet = ex.sets[setIndex];
    var nextSet = oldSet.copyWith(
      weightKg: weightKg,
      reps: reps,
      isCompleted: isCompleted,
      type: type,
    );

    if (isCompleted == true && !oldSet.isCompleted) {
      final existingPr = _personalRecords[ex.exerciseId];
      final e1rm = estimate1RM(nextSet.weightKg, nextSet.reps);
      final isPr = (nextSet.weightKg > 0 &&
              (existingPr == null || e1rm > existingPr.estimated1RM + 0.1)) ||
          (nextSet.weightKg == 0 &&
              nextSet.reps > 0 &&
              (existingPr == null || nextSet.reps > existingPr.bestReps));
      nextSet = nextSet.copyWith(isPR: isPr);
      if (autoStartRest) startRestTimer(_restTotalSec);
    } else if (isCompleted == false) {
      nextSet = nextSet.copyWith(isPR: false);
    }

    final nextSets = List<WorkoutSet>.from(ex.sets);
    nextSets[setIndex] = nextSet;
    _activeWorkout!.exercises[exerciseIndex] = ex.copyWith(sets: nextSets);
    notifyListeners();
  }

  Future<WorkoutLog?> finishActiveWorkout({String notes = ''}) async {
    final draft = _activeWorkout;
    if (draft == null) return null;

    final now = DateTime.now();
    final dateKey = formatDateKey(now);
    final duration = now.difference(draft.startedAt).inSeconds.clamp(60, 86400);

    double totalVolume = 0;
    int totalSets = 0;
    int prCount = 0;
    final completedExercises = <LoggedExercise>[];
    final updatedPrs = <PersonalRecord>[];

    for (final ex in draft.exercises) {
      final doneSets = ex.sets.where((s) => s.isCompleted).toList();
      if (doneSets.isEmpty) continue;
      final evaluatedSets = <WorkoutSet>[];
      var bestPr = _personalRecords[ex.exerciseId];

      for (final s in doneSets) {
        totalVolume += s.weightKg * s.reps;
        totalSets++;
        final e1rm = estimate1RM(s.weightKg, s.reps);
        bool isPr = false;
        if (s.weightKg > 0 &&
            (bestPr == null || e1rm > bestPr.estimated1RM + 0.1)) {
          isPr = true;
          prCount++;
          bestPr = PersonalRecord(
            exerciseId: ex.exerciseId,
            exerciseName: ex.exerciseName,
            bestWeightKg: s.weightKg,
            bestReps: s.reps,
            estimated1RM: e1rm,
            achievedDateKey: dateKey,
          );
        } else if (s.weightKg == 0 &&
            s.reps > 0 &&
            (bestPr == null || s.reps > bestPr.bestReps)) {
          isPr = true;
          prCount++;
          bestPr = PersonalRecord(
            exerciseId: ex.exerciseId,
            exerciseName: ex.exerciseName,
            bestWeightKg: 0,
            bestReps: s.reps,
            estimated1RM: 0,
            achievedDateKey: dateKey,
          );
        }
        evaluatedSets.add(s.copyWith(isPR: isPr));
      }

      if (bestPr != null &&
          bestPr.achievedDateKey == dateKey &&
          (_personalRecords[ex.exerciseId] == null ||
              bestPr.estimated1RM >
                  _personalRecords[ex.exerciseId]!.estimated1RM ||
              bestPr.bestReps > _personalRecords[ex.exerciseId]!.bestReps)) {
        _personalRecords[ex.exerciseId] = bestPr;
        updatedPrs.add(bestPr);
      }

      completedExercises.add(ex.copyWith(sets: evaluatedSets));
    }

    if (completedExercises.isEmpty) {
      discardActiveWorkout();
      return null;
    }

    final log = WorkoutLog(
      id: 'wo_${DateTime.now().microsecondsSinceEpoch}',
      name: draft.name,
      routineId: draft.routineId,
      dateKey: dateKey,
      startedAt: draft.startedAt,
      durationSec: duration,
      totalVolumeKg: double.parse(totalVolume.toStringAsFixed(1)),
      totalSets: totalSets,
      prCount: prCount,
      notes: notes,
      exercises: completedExercises,
    );

    _workouts.insert(0, log);
    final w = wellnessFor(dateKey);
    final habits = Map<String, bool>.from(w.habitsCompleted)
      ..['workout'] = true;
    final updatedWellness = w.copyWith(habitsCompleted: habits);
    _wellnessByDate[dateKey] = updatedWellness;

    _activeWorkout = null;
    _workoutTicker?.cancel();
    _elapsedWorkoutSec = 0;
    stopRestTimer();

    await _commit();
    await _pushDoc('workouts', log.id, log.toMap());
    await _pushDoc('daily_wellness', dateKey, updatedWellness.toMap());
    for (final pr in updatedPrs) {
      await _pushDoc('personal_records', pr.exerciseId, pr.toMap());
    }
    return log;
  }

  void discardActiveWorkout() {
    _activeWorkout = null;
    _workoutTicker?.cancel();
    _elapsedWorkoutSec = 0;
    stopRestTimer();
    notifyListeners();
  }

  Future<void> deleteWorkout(String id) async {
    _workouts.removeWhere((w) => w.id == id);
    await _commit();
    await _deleteDoc('workouts', id);
  }

  // ---- Rest Timer ----
  void startRestTimer(int seconds) {
    _restTimer?.cancel();
    _restTotalSec = seconds.clamp(15, 600);
    _restRemainingSec = _restTotalSec;
    _restRunning = true;
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restRemainingSec <= 1) {
        _restRemainingSec = 0;
        _restRunning = false;
        timer.cancel();
      } else {
        _restRemainingSec--;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void adjustRestTimer(int deltaSeconds) {
    if (_restRemainingSec <= 0 && deltaSeconds < 0) return;
    _restRemainingSec = (_restRemainingSec + deltaSeconds).clamp(0, 600);
    if (_restRemainingSec > _restTotalSec) _restTotalSec = _restRemainingSec;
    if (_restRemainingSec == 0) {
      _restRunning = false;
      _restTimer?.cancel();
    }
    notifyListeners();
  }

  void togglePauseRestTimer() {
    if (_restRemainingSec <= 0) return;
    if (_restRunning) {
      _restTimer?.cancel();
      _restRunning = false;
    } else {
      _restRunning = true;
      _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_restRemainingSec <= 1) {
          _restRemainingSec = 0;
          _restRunning = false;
          timer.cancel();
        } else {
          _restRemainingSec--;
        }
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void stopRestTimer() {
    _restTimer?.cancel();
    _restRemainingSec = 0;
    _restRunning = false;
    notifyListeners();
  }

  // ---- Body Metrics ----
  BodyMetricEntry? get latestBodyMetric =>
      _bodyMetrics.isNotEmpty ? _bodyMetrics.first : null;

  double? get currentBmi {
    final latest = latestBodyMetric;
    if (latest == null || _profile.heightCm < 50) return null;
    final hMeters = _profile.heightCm / 100.0;
    return latest.weightKg / (hMeters * hMeters);
  }

  Future<void> addBodyMetric({
    required String dateKey,
    required double weightKg,
    double? bodyFatPct,
    double? waistCm,
    double? chestCm,
    double? armsCm,
    double? thighsCm,
    double? hipsCm,
    String note = '',
  }) async {
    final entry = BodyMetricEntry(
      id: 'bm_${DateTime.now().microsecondsSinceEpoch}',
      dateKey: dateKey,
      weightKg: double.parse(weightKg.toStringAsFixed(1)),
      bodyFatPct: bodyFatPct,
      waistCm: waistCm,
      chestCm: chestCm,
      armsCm: armsCm,
      thighsCm: thighsCm,
      hipsCm: hipsCm,
      note: note,
    );
    _bodyMetrics.insert(0, entry);
    _bodyMetrics.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    await _commit();
    await _pushDoc('body_metrics', entry.id, entry.toMap());
  }

  Future<void> deleteBodyMetric(String id) async {
    _bodyMetrics.removeWhere((m) => m.id == id);
    await _commit();
    await _deleteDoc('body_metrics', id);
  }

  // ---- Chart / Analytics Queries ----
  List<({String label, double value})> exerciseProgression(String exerciseId) {
    final points = <({String dateKey, double value})>[];
    for (final w in _workouts.reversed) {
      for (final ex in w.exercises) {
        if (ex.exerciseId == exerciseId) {
          double best = 0;
          for (final s in ex.sets) {
            final metric = s.weightKg > 0
                ? estimate1RM(s.weightKg, s.reps)
                : s.reps.toDouble();
            if (metric > best) best = metric;
          }
          if (best > 0) {
            points.add((dateKey: w.dateKey, value: best));
          }
        }
      }
    }
    return points
        .map((p) => (label: p.dateKey.substring(5), value: p.value))
        .toList();
  }

  List<({String label, double value})> weeklyVolumeBars() {
    final today = DateTime.now();
    final result = <({String label, double value})>[];
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    for (var i = 6; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final key = formatDateKey(d);
      final vol = _workouts
          .where((w) => w.dateKey == key)
          .fold<double>(0, (acc, w) => acc + w.totalVolumeKg);
      result.add((label: dayLetters[d.weekday - 1], value: vol));
    }
    return result;
  }

  double get weeklyVolumeKg {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _workouts
        .where((w) => w.startedAt.isAfter(cutoff))
        .fold(0, (acc, w) => acc + w.totalVolumeKg);
  }

  // ---- Reset / Starter Data ----
  Future<void> clearAllData() async {
    _workouts = [];
    _customRoutines = [];
    _customFoods = [];
    _nutritionLogs = [];
    _cardioLogs = [];
    _wellnessByDate = {};
    _bodyMetrics = [];
    _personalRecords = {};
    await _commit();
  }

  Future<void> restoreStarterDemoData() async {
    _seedStarterData();
    await _commit();
  }

  void _seedStarterData() {
    final now = DateTime.now();
    String dk(int daysAgo) => formatDateKey(now.subtract(Duration(days: daysAgo)));

    _profile = UserProfile(
      displayName: 'Athlete',
      unitSystem: 'kg',
      heightCm: 175,
      dailyCalorieGoal: 2250,
      proteinGoalG: 145,
      carbsGoalG: 235,
      fatGoalG: 70,
      waterGoalMl: 3000,
      stepsGoal: 10000,
      sleepGoalHours: 7.5,
      targetWeightKg: 72.0,
      darkMode: true,
      updatedAt: now,
    );

    _bodyMetrics = [
      BodyMetricEntry(id: 'bm_0', dateKey: dk(0), weightKg: 75.2, bodyFatPct: 16.4, waistCm: 83.5, chestCm: 101, armsCm: 36.2, note: 'Morning weigh-in'),
      BodyMetricEntry(id: 'bm_1', dateKey: dk(7), weightKg: 75.7, bodyFatPct: 16.8, waistCm: 84.0, chestCm: 100.5, armsCm: 36.0),
      BodyMetricEntry(id: 'bm_2', dateKey: dk(14), weightKg: 76.1, bodyFatPct: 17.1, waistCm: 84.6),
      BodyMetricEntry(id: 'bm_3', dateKey: dk(21), weightKg: 76.5, bodyFatPct: 17.5, waistCm: 85.2),
      BodyMetricEntry(id: 'bm_4', dateKey: dk(28), weightKg: 77.0, bodyFatPct: 18.0, waistCm: 86.0),
    ];

    _workouts = [
      WorkoutLog(
        id: 'wo_demo_1',
        name: 'Push Day (Chest & Shoulders)',
        routineId: 'ppl_push',
        dateKey: dk(1),
        startedAt: now.subtract(const Duration(days: 1, hours: 2)),
        durationSec: 3120,
        totalVolumeKg: 4320,
        totalSets: 12,
        prCount: 1,
        notes: 'Strong lockouts on bench press.',
        exercises: const [
          LoggedExercise(
            exerciseId: 'bench_press',
            exerciseName: 'Barbell Bench Press',
            muscleGroup: 'Chest',
            sets: [
              WorkoutSet(weightKg: 60, reps: 10, isCompleted: true, type: SetType.warmup),
              WorkoutSet(weightKg: 75, reps: 8, isCompleted: true),
              WorkoutSet(weightKg: 77.5, reps: 8, isCompleted: true, isPR: true),
              WorkoutSet(weightKg: 75, reps: 7, isCompleted: true),
            ],
          ),
          LoggedExercise(
            exerciseId: 'incline_db_press',
            exerciseName: 'Incline Dumbbell Press',
            muscleGroup: 'Chest',
            sets: [
              WorkoutSet(weightKg: 25, reps: 10, isCompleted: true),
              WorkoutSet(weightKg: 25, reps: 10, isCompleted: true),
              WorkoutSet(weightKg: 25, reps: 9, isCompleted: true),
            ],
          ),
          LoggedExercise(
            exerciseId: 'lateral_raise',
            exerciseName: 'Dumbbell Lateral Raise',
            muscleGroup: 'Shoulders',
            sets: [
              WorkoutSet(weightKg: 10, reps: 15, isCompleted: true),
              WorkoutSet(weightKg: 10, reps: 14, isCompleted: true),
              WorkoutSet(weightKg: 10, reps: 12, isCompleted: true),
            ],
          ),
        ],
      ),
      WorkoutLog(
        id: 'wo_demo_2',
        name: 'Pull Day (Back & Biceps)',
        routineId: 'ppl_pull',
        dateKey: dk(3),
        startedAt: now.subtract(const Duration(days: 3, hours: 3)),
        durationSec: 2940,
        totalVolumeKg: 3890,
        totalSets: 10,
        prCount: 1,
        exercises: const [
          LoggedExercise(
            exerciseId: 'barbell_row',
            exerciseName: 'Bent-Over Barbell Row',
            muscleGroup: 'Back',
            sets: [
              WorkoutSet(weightKg: 60, reps: 10, isCompleted: true),
              WorkoutSet(weightKg: 70, reps: 8, isCompleted: true, isPR: true),
              WorkoutSet(weightKg: 70, reps: 8, isCompleted: true),
            ],
          ),
          LoggedExercise(
            exerciseId: 'pull_ups',
            exerciseName: 'Pull-Ups',
            muscleGroup: 'Back',
            sets: [
              WorkoutSet(weightKg: 0, reps: 10, isCompleted: true),
              WorkoutSet(weightKg: 0, reps: 9, isCompleted: true),
              WorkoutSet(weightKg: 0, reps: 8, isCompleted: true),
            ],
          ),
          LoggedExercise(
            exerciseId: 'hammer_curl',
            exerciseName: 'Dumbbell Hammer Curl',
            muscleGroup: 'Arms',
            sets: [
              WorkoutSet(weightKg: 14, reps: 12, isCompleted: true),
              WorkoutSet(weightKg: 14, reps: 11, isCompleted: true),
            ],
          ),
        ],
      ),
      WorkoutLog(
        id: 'wo_demo_3',
        name: 'Leg Day Power',
        routineId: 'ppl_legs',
        dateKey: dk(5),
        startedAt: now.subtract(const Duration(days: 5, hours: 4)),
        durationSec: 3480,
        totalVolumeKg: 5180,
        totalSets: 10,
        prCount: 1,
        exercises: const [
          LoggedExercise(
            exerciseId: 'barbell_squat',
            exerciseName: 'Barbell Back Squat',
            muscleGroup: 'Legs',
            sets: [
              WorkoutSet(weightKg: 80, reps: 8, isCompleted: true),
              WorkoutSet(weightKg: 95, reps: 6, isCompleted: true),
              WorkoutSet(weightKg: 100, reps: 6, isCompleted: true, isPR: true),
            ],
          ),
          LoggedExercise(
            exerciseId: 'romanian_deadlift',
            exerciseName: 'Romanian Deadlift (RDL)',
            muscleGroup: 'Legs',
            sets: [
              WorkoutSet(weightKg: 70, reps: 10, isCompleted: true),
              WorkoutSet(weightKg: 75, reps: 10, isCompleted: true),
              WorkoutSet(weightKg: 75, reps: 10, isCompleted: true),
            ],
          ),
        ],
      ),
      WorkoutLog(
        id: 'wo_demo_4',
        name: 'Push Day (Chest & Shoulders)',
        routineId: 'ppl_push',
        dateKey: dk(8),
        startedAt: now.subtract(const Duration(days: 8, hours: 2)),
        durationSec: 3000,
        totalVolumeKg: 3980,
        totalSets: 9,
        prCount: 0,
        exercises: const [
          LoggedExercise(
            exerciseId: 'bench_press',
            exerciseName: 'Barbell Bench Press',
            muscleGroup: 'Chest',
            sets: [
              WorkoutSet(weightKg: 72.5, reps: 8, isCompleted: true),
              WorkoutSet(weightKg: 75, reps: 7, isCompleted: true),
            ],
          ),
        ],
      ),
    ];

    _personalRecords = {
      'bench_press': PersonalRecord(
        exerciseId: 'bench_press',
        exerciseName: 'Barbell Bench Press',
        bestWeightKg: 77.5,
        bestReps: 8,
        estimated1RM: estimate1RM(77.5, 8),
        achievedDateKey: dk(1),
      ),
      'barbell_row': PersonalRecord(
        exerciseId: 'barbell_row',
        exerciseName: 'Bent-Over Barbell Row',
        bestWeightKg: 70,
        bestReps: 8,
        estimated1RM: estimate1RM(70, 8),
        achievedDateKey: dk(3),
      ),
      'barbell_squat': PersonalRecord(
        exerciseId: 'barbell_squat',
        exerciseName: 'Barbell Back Squat',
        bestWeightKg: 100,
        bestReps: 6,
        estimated1RM: estimate1RM(100, 6),
        achievedDateKey: dk(5),
      ),
      'pull_ups': PersonalRecord(
        exerciseId: 'pull_ups',
        exerciseName: 'Pull-Ups',
        bestWeightKg: 0,
        bestReps: 10,
        estimated1RM: 0,
        achievedDateKey: dk(3),
      ),
    };

    _nutritionLogs = [
      NutritionLog(
        id: 'n_demo_1',
        foodId: 'f_oats',
        foodName: 'Rolled Oats (dry)',
        dateKey: dk(0),
        mealType: MealType.breakfast,
        servings: 1,
        servingLabel: '50g',
        calories: 190,
        proteinG: 6.5,
        carbsG: 33,
        fatG: 3.5,
        loggedAt: now.subtract(const Duration(hours: 5)),
      ),
      NutritionLog(
        id: 'n_demo_2',
        foodId: 'f_eggs',
        foodName: 'Boiled Eggs (2 large)',
        dateKey: dk(0),
        mealType: MealType.breakfast,
        servings: 1,
        servingLabel: '2 eggs (100g)',
        calories: 155,
        proteinG: 13,
        carbsG: 1.1,
        fatG: 11,
        loggedAt: now.subtract(const Duration(hours: 5)),
      ),
      NutritionLog(
        id: 'n_demo_3',
        foodId: 'f_chicken',
        foodName: 'Grilled Chicken Breast',
        dateKey: dk(0),
        mealType: MealType.lunch,
        servings: 1,
        servingLabel: '150g cooked',
        calories: 248,
        proteinG: 46,
        carbsG: 0,
        fatG: 5.4,
        loggedAt: now.subtract(const Duration(hours: 2)),
      ),
      NutritionLog(
        id: 'n_demo_4',
        foodId: 'f_rice',
        foodName: 'Steamed Basmati Rice',
        dateKey: dk(0),
        mealType: MealType.lunch,
        servings: 1,
        servingLabel: '1 bowl (180g)',
        calories: 225,
        proteinG: 4.5,
        carbsG: 49,
        fatG: 0.6,
        loggedAt: now.subtract(const Duration(hours: 2)),
      ),
      NutritionLog(
        id: 'n_demo_5',
        foodId: 'f_dal',
        foodName: 'Dal Tadka (Yellow Lentils)',
        dateKey: dk(0),
        mealType: MealType.lunch,
        servings: 1,
        servingLabel: '1 bowl (200g)',
        calories: 185,
        proteinG: 10,
        carbsG: 26,
        fatG: 4.5,
        loggedAt: now.subtract(const Duration(hours: 2)),
      ),
      NutritionLog(
        id: 'n_demo_6',
        foodId: 'f_whey',
        foodName: 'Whey Protein Shake',
        dateKey: dk(0),
        mealType: MealType.snack,
        servings: 1,
        servingLabel: '1 scoop (30g)',
        calories: 120,
        proteinG: 24,
        carbsG: 3,
        fatG: 1.5,
        loggedAt: now.subtract(const Duration(hours: 1)),
      ),
    ];

    _cardioLogs = [
      CardioLog(
        id: 'c_demo_1',
        activity: 'Running',
        dateKey: dk(0),
        durationMin: 28,
        distanceKm: 4.5,
        caloriesBurned: 344,
        notes: 'Easy Zone 2 morning jog',
        loggedAt: now.subtract(const Duration(hours: 6)),
      ),
      CardioLog(
        id: 'c_demo_2',
        activity: 'Cycling',
        dateKey: dk(2),
        durationMin: 40,
        distanceKm: 14.2,
        caloriesBurned: 395,
        loggedAt: now.subtract(const Duration(days: 2)),
      ),
    ];

    _wellnessByDate = {
      dk(0): DailyWellness(
        dateKey: dk(0),
        waterMl: 1750,
        steps: 6840,
        sleepHours: 7.4,
        sleepQuality: 4,
        habitsCompleted: {
          'workout': true,
          'sleep': true,
          'mobility': false,
          'water': false,
          'steps': false,
          'protein': false,
        },
      ),
      dk(1): DailyWellness(
        dateKey: dk(1),
        waterMl: 3000,
        steps: 10420,
        sleepHours: 7.8,
        sleepQuality: 5,
        habitsCompleted: {
          'workout': true,
          'protein': true,
          'water': true,
          'steps': true,
          'sleep': true,
          'mobility': true,
        },
      ),
      dk(2): DailyWellness(
        dateKey: dk(2),
        waterMl: 2750,
        steps: 9600,
        sleepHours: 6.9,
        sleepQuality: 3,
        habitsCompleted: {
          'workout': true,
          'protein': true,
          'water': false,
          'steps': false,
          'sleep': false,
          'mobility': true,
        },
      ),
      dk(3): DailyWellness(
        dateKey: dk(3),
        waterMl: 3250,
        steps: 11200,
        sleepHours: 8.1,
        sleepQuality: 5,
        habitsCompleted: {
          'workout': true,
          'protein': true,
          'water': true,
          'steps': true,
          'sleep': true,
          'mobility': false,
        },
      ),
      dk(4): DailyWellness(
        dateKey: dk(4),
        waterMl: 2500,
        steps: 8250,
        sleepHours: 7.2,
        sleepQuality: 4,
        habitsCompleted: {
          'workout': false,
          'protein': true,
          'water': false,
          'steps': false,
          'sleep': true,
          'mobility': true,
        },
      ),
      dk(5): DailyWellness(
        dateKey: dk(5),
        waterMl: 3000,
        steps: 10100,
        sleepHours: 7.6,
        sleepQuality: 4,
        habitsCompleted: {
          'workout': true,
          'protein': true,
          'water': true,
          'steps': true,
          'sleep': true,
          'mobility': true,
        },
      ),
      dk(6): DailyWellness(
        dateKey: dk(6),
        waterMl: 2250,
        steps: 7800,
        sleepHours: 6.8,
        sleepQuality: 3,
        habitsCompleted: {
          'workout': false,
          'protein': true,
          'water': false,
          'steps': false,
          'sleep': false,
          'mobility': true,
        },
      ),
    };

    // Fill out full 30-day history for Month calendar heatmap & trend views.
    const patternSteps = [
      9200, 10850, 6400, 11400, 8100, 12300, 7250, 9800,
      10400, 5600, 10950, 8700, 11800, 7900, 10200, 6800,
      9500, 12600, 8450, 10150, 7300, 11050, 6100,
    ];
    for (var i = 7; i < 30; i++) {
      final st = patternSteps[(i - 7) % patternSteps.length];
      final water = 2000 + ((i * 250) % 1500);
      final sleep = 6.5 + ((i * 3) % 18) / 10.0;
      _wellnessByDate[dk(i)] = DailyWellness(
        dateKey: dk(i),
        waterMl: water,
        steps: st,
        sleepHours: double.parse(sleep.toStringAsFixed(1)),
        sleepQuality: sleep >= 7.5 ? 5 : (sleep >= 7.0 ? 4 : 3),
        habitsCompleted: {
          'workout': i % 2 == 0,
          'protein': i % 3 != 0,
          'water': water >= 2750,
          'steps': st >= 10000,
          'sleep': sleep >= 7.0,
          'mobility': i % 2 == 1,
        },
      );
    }
    _lastActiveDateKey = dk(0);
  }
}
