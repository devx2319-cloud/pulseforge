import 'package:intl/intl.dart';

String formatDateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return DateTime.now();
  return DateTime(
    int.tryParse(parts[0]) ?? DateTime.now().year,
    int.tryParse(parts[1]) ?? DateTime.now().month,
    int.tryParse(parts[2]) ?? DateTime.now().day,
  );
}

double kgToLb(double kg) => kg * 2.20462;
double lbToKg(double lb) => lb / 2.20462;

/// Epley estimated 1RM formula.
double estimate1RM(double weightKg, int reps) {
  if (weightKg <= 0 || reps <= 0) return 0;
  if (reps == 1) return weightKg;
  return weightKg * (1 + reps / 30.0);
}

enum SetType { normal, warmup, drop, failure }

enum MealType { breakfast, lunch, dinner, snack }

extension MealTypeLabel on MealType {
  String get label {
    switch (this) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.lunch:
        return 'Lunch';
      case MealType.dinner:
        return 'Dinner';
      case MealType.snack:
        return 'Snacks';
    }
  }

  String get key => name;

  static MealType fromKey(String? raw) {
    return MealType.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => MealType.snack,
    );
  }
}

class UserProfile {
  final String displayName;
  final String email;
  final String unitSystem; // 'kg' or 'lb'
  final double heightCm;
  final int dailyCalorieGoal;
  final int proteinGoalG;
  final int carbsGoalG;
  final int fatGoalG;
  final int waterGoalMl;
  final int stepsGoal;
  final double sleepGoalHours;
  final double targetWeightKg;
  final bool darkMode;
  final DateTime updatedAt;

  const UserProfile({
    this.displayName = 'Athlete',
    this.email = '',
    this.unitSystem = 'kg',
    this.heightCm = 174,
    this.dailyCalorieGoal = 2200,
    this.proteinGoalG = 140,
    this.carbsGoalG = 230,
    this.fatGoalG = 70,
    this.waterGoalMl = 3000,
    this.stepsGoal = 10000,
    this.sleepGoalHours = 7.5,
    this.targetWeightKg = 72.0,
    this.darkMode = true,
    required this.updatedAt,
  });

  bool get useLbs => unitSystem == 'lb';

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? unitSystem,
    double? heightCm,
    int? dailyCalorieGoal,
    int? proteinGoalG,
    int? carbsGoalG,
    int? fatGoalG,
    int? waterGoalMl,
    int? stepsGoal,
    double? sleepGoalHours,
    double? targetWeightKg,
    bool? darkMode,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      unitSystem: unitSystem ?? this.unitSystem,
      heightCm: heightCm ?? this.heightCm,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      proteinGoalG: proteinGoalG ?? this.proteinGoalG,
      carbsGoalG: carbsGoalG ?? this.carbsGoalG,
      fatGoalG: fatGoalG ?? this.fatGoalG,
      waterGoalMl: waterGoalMl ?? this.waterGoalMl,
      stepsGoal: stepsGoal ?? this.stepsGoal,
      sleepGoalHours: sleepGoalHours ?? this.sleepGoalHours,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      darkMode: darkMode ?? this.darkMode,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'displayName': displayName,
        'email': email,
        'unitSystem': unitSystem,
        'heightCm': heightCm,
        'dailyCalorieGoal': dailyCalorieGoal,
        'proteinGoalG': proteinGoalG,
        'carbsGoalG': carbsGoalG,
        'fatGoalG': fatGoalG,
        'waterGoalMl': waterGoalMl,
        'stepsGoal': stepsGoal,
        'sleepGoalHours': sleepGoalHours,
        'targetWeightKg': targetWeightKg,
        'darkMode': darkMode,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        displayName: map['displayName'] as String? ?? 'Athlete',
        email: map['email'] as String? ?? '',
        unitSystem: map['unitSystem'] as String? ?? 'kg',
        heightCm: (map['heightCm'] as num?)?.toDouble() ?? 174,
        dailyCalorieGoal: (map['dailyCalorieGoal'] as num?)?.toInt() ?? 2200,
        proteinGoalG: (map['proteinGoalG'] as num?)?.toInt() ?? 140,
        carbsGoalG: (map['carbsGoalG'] as num?)?.toInt() ?? 230,
        fatGoalG: (map['fatGoalG'] as num?)?.toInt() ?? 70,
        waterGoalMl: (map['waterGoalMl'] as num?)?.toInt() ?? 3000,
        stepsGoal: (map['stepsGoal'] as num?)?.toInt() ?? 10000,
        sleepGoalHours: (map['sleepGoalHours'] as num?)?.toDouble() ?? 7.5,
        targetWeightKg: (map['targetWeightKg'] as num?)?.toDouble() ?? 72.0,
        darkMode: map['darkMode'] as bool? ?? true,
        updatedAt: DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ExerciseDef {
  final String id;
  final String name;
  final String muscleGroup;
  final List<String> secondaryMuscles;
  final String equipment;
  final String difficulty;
  final List<String> instructions;
  final String tip;
  final bool isBodyweight;

  const ExerciseDef({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.secondaryMuscles = const [],
    required this.equipment,
    required this.difficulty,
    required this.instructions,
    required this.tip,
    this.isBodyweight = false,
  });
}

class WorkoutSet {
  final double weightKg;
  final int reps;
  final bool isCompleted;
  final SetType type;
  final bool isPR;

  const WorkoutSet({
    required this.weightKg,
    required this.reps,
    this.isCompleted = false,
    this.type = SetType.normal,
    this.isPR = false,
  });

  double get volumeKg => isCompleted ? weightKg * reps : 0;

  WorkoutSet copyWith({
    double? weightKg,
    int? reps,
    bool? isCompleted,
    SetType? type,
    bool? isPR,
  }) =>
      WorkoutSet(
        weightKg: weightKg ?? this.weightKg,
        reps: reps ?? this.reps,
        isCompleted: isCompleted ?? this.isCompleted,
        type: type ?? this.type,
        isPR: isPR ?? this.isPR,
      );

  Map<String, dynamic> toMap() => {
        'weightKg': weightKg,
        'reps': reps,
        'isCompleted': isCompleted,
        'type': type.name,
        'isPR': isPR,
      };

  factory WorkoutSet.fromMap(Map<String, dynamic> map) => WorkoutSet(
        weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0,
        reps: (map['reps'] as num?)?.toInt() ?? 0,
        isCompleted: map['isCompleted'] as bool? ?? false,
        type: SetType.values.firstWhere(
          (e) => e.name == map['type'],
          orElse: () => SetType.normal,
        ),
        isPR: map['isPR'] as bool? ?? false,
      );
}

class LoggedExercise {
  final String exerciseId;
  final String exerciseName;
  final String muscleGroup;
  final List<WorkoutSet> sets;

  const LoggedExercise({
    required this.exerciseId,
    required this.exerciseName,
    required this.muscleGroup,
    required this.sets,
  });

  double get totalVolumeKg =>
      sets.fold(0, (sum, s) => sum + (s.isCompleted ? s.weightKg * s.reps : 0));

  LoggedExercise copyWith({List<WorkoutSet>? sets}) => LoggedExercise(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        muscleGroup: muscleGroup,
        sets: sets ?? this.sets,
      );

  Map<String, dynamic> toMap() => {
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'muscleGroup': muscleGroup,
        'sets': sets.map((s) => s.toMap()).toList(),
      };

  factory LoggedExercise.fromMap(Map<String, dynamic> map) => LoggedExercise(
        exerciseId: map['exerciseId'] as String? ?? '',
        exerciseName: map['exerciseName'] as String? ?? '',
        muscleGroup: map['muscleGroup'] as String? ?? 'Full Body',
        sets: ((map['sets'] as List<dynamic>?) ?? [])
            .map((e) => WorkoutSet.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class WorkoutLog {
  final String id;
  final String name;
  final String? routineId;
  final String dateKey;
  final DateTime startedAt;
  final int durationSec;
  final double totalVolumeKg;
  final int totalSets;
  final int prCount;
  final String notes;
  final List<LoggedExercise> exercises;

  const WorkoutLog({
    required this.id,
    required this.name,
    this.routineId,
    required this.dateKey,
    required this.startedAt,
    required this.durationSec,
    required this.totalVolumeKg,
    required this.totalSets,
    this.prCount = 0,
    this.notes = '',
    required this.exercises,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'routineId': routineId,
        'dateKey': dateKey,
        'startedAt': startedAt.toIso8601String(),
        'durationSec': durationSec,
        'totalVolumeKg': totalVolumeKg,
        'totalSets': totalSets,
        'prCount': prCount,
        'notes': notes,
        'exercises': exercises.map((e) => e.toMap()).toList(),
      };

  factory WorkoutLog.fromMap(Map<String, dynamic> map) => WorkoutLog(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? 'Workout',
        routineId: map['routineId'] as String?,
        dateKey: map['dateKey'] as String? ?? formatDateKey(DateTime.now()),
        startedAt: DateTime.tryParse(map['startedAt'] as String? ?? '') ??
            DateTime.now(),
        durationSec: (map['durationSec'] as num?)?.toInt() ?? 0,
        totalVolumeKg: (map['totalVolumeKg'] as num?)?.toDouble() ?? 0,
        totalSets: (map['totalSets'] as num?)?.toInt() ?? 0,
        prCount: (map['prCount'] as num?)?.toInt() ?? 0,
        notes: map['notes'] as String? ?? '',
        exercises: ((map['exercises'] as List<dynamic>?) ?? [])
            .map((e) =>
                LoggedExercise.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class RoutineExerciseTemplate {
  final String exerciseId;
  final String exerciseName;
  final String muscleGroup;
  final int targetSets;
  final int targetReps;
  final int restSec;

  const RoutineExerciseTemplate({
    required this.exerciseId,
    required this.exerciseName,
    required this.muscleGroup,
    required this.targetSets,
    required this.targetReps,
    this.restSec = 90,
  });

  Map<String, dynamic> toMap() => {
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'muscleGroup': muscleGroup,
        'targetSets': targetSets,
        'targetReps': targetReps,
        'restSec': restSec,
      };

  factory RoutineExerciseTemplate.fromMap(Map<String, dynamic> map) =>
      RoutineExerciseTemplate(
        exerciseId: map['exerciseId'] as String? ?? '',
        exerciseName: map['exerciseName'] as String? ?? '',
        muscleGroup: map['muscleGroup'] as String? ?? 'Full Body',
        targetSets: (map['targetSets'] as num?)?.toInt() ?? 3,
        targetReps: (map['targetReps'] as num?)?.toInt() ?? 10,
        restSec: (map['restSec'] as num?)?.toInt() ?? 90,
      );
}

class WorkoutRoutine {
  final String id;
  final String name;
  final String category;
  final String difficulty;
  final int durationMin;
  final String description;
  final List<RoutineExerciseTemplate> exercises;
  final bool isCustom;

  const WorkoutRoutine({
    required this.id,
    required this.name,
    required this.category,
    required this.difficulty,
    required this.durationMin,
    required this.description,
    required this.exercises,
    this.isCustom = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'difficulty': difficulty,
        'durationMin': durationMin,
        'description': description,
        'exercises': exercises.map((e) => e.toMap()).toList(),
        'isCustom': isCustom,
      };

  factory WorkoutRoutine.fromMap(Map<String, dynamic> map) => WorkoutRoutine(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? 'Routine',
        category: map['category'] as String? ?? 'Strength',
        difficulty: map['difficulty'] as String? ?? 'Intermediate',
        durationMin: (map['durationMin'] as num?)?.toInt() ?? 45,
        description: map['description'] as String? ?? '',
        exercises: ((map['exercises'] as List<dynamic>?) ?? [])
            .map((e) => RoutineExerciseTemplate.fromMap(
                Map<String, dynamic>.from(e as Map)))
            .toList(),
        isCustom: map['isCustom'] as bool? ?? false,
      );
}

class PersonalRecord {
  final String exerciseId;
  final String exerciseName;
  final double bestWeightKg;
  final int bestReps;
  final double estimated1RM;
  final String achievedDateKey;

  const PersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.bestWeightKg,
    required this.bestReps,
    required this.estimated1RM,
    required this.achievedDateKey,
  });

  Map<String, dynamic> toMap() => {
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'bestWeightKg': bestWeightKg,
        'bestReps': bestReps,
        'estimated1RM': estimated1RM,
        'achievedDateKey': achievedDateKey,
      };

  factory PersonalRecord.fromMap(Map<String, dynamic> map) => PersonalRecord(
        exerciseId: map['exerciseId'] as String? ?? '',
        exerciseName: map['exerciseName'] as String? ?? '',
        bestWeightKg: (map['bestWeightKg'] as num?)?.toDouble() ?? 0,
        bestReps: (map['bestReps'] as num?)?.toInt() ?? 0,
        estimated1RM: (map['estimated1RM'] as num?)?.toDouble() ?? 0,
        achievedDateKey:
            map['achievedDateKey'] as String? ?? formatDateKey(DateTime.now()),
      );
}

class FoodItem {
  final String id;
  final String name;
  final String servingLabel;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String category;
  final bool isCustom;

  const FoodItem({
    required this.id,
    required this.name,
    required this.servingLabel,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.category,
    this.isCustom = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'servingLabel': servingLabel,
        'calories': calories,
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatG': fatG,
        'category': category,
        'isCustom': isCustom,
      };

  factory FoodItem.fromMap(Map<String, dynamic> map) => FoodItem(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? '',
        servingLabel: map['servingLabel'] as String? ?? '1 serving',
        calories: (map['calories'] as num?)?.toInt() ?? 0,
        proteinG: (map['proteinG'] as num?)?.toDouble() ?? 0,
        carbsG: (map['carbsG'] as num?)?.toDouble() ?? 0,
        fatG: (map['fatG'] as num?)?.toDouble() ?? 0,
        category: map['category'] as String? ?? 'General',
        isCustom: map['isCustom'] as bool? ?? false,
      );
}

class NutritionLog {
  final String id;
  final String foodId;
  final String foodName;
  final String dateKey;
  final MealType mealType;
  final double servings;
  final String servingLabel;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final DateTime loggedAt;

  const NutritionLog({
    required this.id,
    required this.foodId,
    required this.foodName,
    required this.dateKey,
    required this.mealType,
    required this.servings,
    required this.servingLabel,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.loggedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'foodId': foodId,
        'foodName': foodName,
        'dateKey': dateKey,
        'mealType': mealType.key,
        'servings': servings,
        'servingLabel': servingLabel,
        'calories': calories,
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatG': fatG,
        'loggedAt': loggedAt.toIso8601String(),
      };

  factory NutritionLog.fromMap(Map<String, dynamic> map) => NutritionLog(
        id: map['id'] as String? ?? '',
        foodId: map['foodId'] as String? ?? '',
        foodName: map['foodName'] as String? ?? '',
        dateKey: map['dateKey'] as String? ?? formatDateKey(DateTime.now()),
        mealType: MealTypeLabel.fromKey(map['mealType'] as String?),
        servings: (map['servings'] as num?)?.toDouble() ?? 1,
        servingLabel: map['servingLabel'] as String? ?? '1 serving',
        calories: (map['calories'] as num?)?.toInt() ?? 0,
        proteinG: (map['proteinG'] as num?)?.toDouble() ?? 0,
        carbsG: (map['carbsG'] as num?)?.toDouble() ?? 0,
        fatG: (map['fatG'] as num?)?.toDouble() ?? 0,
        loggedAt: DateTime.tryParse(map['loggedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class CardioLog {
  final String id;
  final String activity;
  final String dateKey;
  final int durationMin;
  final double distanceKm;
  final int caloriesBurned;
  final String notes;
  final DateTime loggedAt;

  const CardioLog({
    required this.id,
    required this.activity,
    required this.dateKey,
    required this.durationMin,
    required this.distanceKm,
    required this.caloriesBurned,
    this.notes = '',
    required this.loggedAt,
  });

  double? get paceMinPerKm =>
      distanceKm > 0.05 ? durationMin / distanceKm : null;

  Map<String, dynamic> toMap() => {
        'id': id,
        'activity': activity,
        'dateKey': dateKey,
        'durationMin': durationMin,
        'distanceKm': distanceKm,
        'caloriesBurned': caloriesBurned,
        'notes': notes,
        'loggedAt': loggedAt.toIso8601String(),
      };

  factory CardioLog.fromMap(Map<String, dynamic> map) => CardioLog(
        id: map['id'] as String? ?? '',
        activity: map['activity'] as String? ?? 'Running',
        dateKey: map['dateKey'] as String? ?? formatDateKey(DateTime.now()),
        durationMin: (map['durationMin'] as num?)?.toInt() ?? 0,
        distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 0,
        caloriesBurned: (map['caloriesBurned'] as num?)?.toInt() ?? 0,
        notes: map['notes'] as String? ?? '',
        loggedAt: DateTime.tryParse(map['loggedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class HabitDef {
  final String id;
  final String title;
  final String subtitle;
  final String category;

  const HabitDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
  });
}

class DailyWellness {
  final String dateKey;
  final int waterMl;
  final int steps;
  final double sleepHours;
  final int sleepQuality; // 0..5
  final Map<String, bool> habitsCompleted;

  const DailyWellness({
    required this.dateKey,
    this.waterMl = 0,
    this.steps = 0,
    this.sleepHours = 0,
    this.sleepQuality = 0,
    this.habitsCompleted = const {},
  });

  int get completedHabitsCount =>
      habitsCompleted.values.where((done) => done).length;

  DailyWellness copyWith({
    int? waterMl,
    int? steps,
    double? sleepHours,
    int? sleepQuality,
    Map<String, bool>? habitsCompleted,
  }) =>
      DailyWellness(
        dateKey: dateKey,
        waterMl: waterMl ?? this.waterMl,
        steps: steps ?? this.steps,
        sleepHours: sleepHours ?? this.sleepHours,
        sleepQuality: sleepQuality ?? this.sleepQuality,
        habitsCompleted: habitsCompleted ?? this.habitsCompleted,
      );

  Map<String, dynamic> toMap() => {
        'dateKey': dateKey,
        'waterMl': waterMl,
        'steps': steps,
        'sleepHours': sleepHours,
        'sleepQuality': sleepQuality,
        'habitsCompleted': habitsCompleted,
      };

  factory DailyWellness.fromMap(Map<String, dynamic> map) {
    final rawHabits = map['habitsCompleted'] as Map?;
    final habits = <String, bool>{};
    if (rawHabits != null) {
      rawHabits.forEach((k, v) {
        habits[k.toString()] = v == true;
      });
    }
    return DailyWellness(
      dateKey: map['dateKey'] as String? ?? formatDateKey(DateTime.now()),
      waterMl: (map['waterMl'] as num?)?.toInt() ?? 0,
      steps: (map['steps'] as num?)?.toInt() ?? 0,
      sleepHours: (map['sleepHours'] as num?)?.toDouble() ?? 0,
      sleepQuality: (map['sleepQuality'] as num?)?.toInt() ?? 0,
      habitsCompleted: habits,
    );
  }
}

class BodyMetricEntry {
  final String id;
  final String dateKey;
  final double weightKg;
  final double? bodyFatPct;
  final double? waistCm;
  final double? chestCm;
  final double? armsCm;
  final double? thighsCm;
  final double? hipsCm;
  final String note;

  const BodyMetricEntry({
    required this.id,
    required this.dateKey,
    required this.weightKg,
    this.bodyFatPct,
    this.waistCm,
    this.chestCm,
    this.armsCm,
    this.thighsCm,
    this.hipsCm,
    this.note = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'dateKey': dateKey,
        'weightKg': weightKg,
        if (bodyFatPct != null) 'bodyFatPct': bodyFatPct,
        if (waistCm != null) 'waistCm': waistCm,
        if (chestCm != null) 'chestCm': chestCm,
        if (armsCm != null) 'armsCm': armsCm,
        if (thighsCm != null) 'thighsCm': thighsCm,
        if (hipsCm != null) 'hipsCm': hipsCm,
        'note': note,
      };

  factory BodyMetricEntry.fromMap(Map<String, dynamic> map) => BodyMetricEntry(
        id: map['id'] as String? ?? '',
        dateKey: map['dateKey'] as String? ?? formatDateKey(DateTime.now()),
        weightKg: (map['weightKg'] as num?)?.toDouble() ?? 70,
        bodyFatPct: (map['bodyFatPct'] as num?)?.toDouble(),
        waistCm: (map['waistCm'] as num?)?.toDouble(),
        chestCm: (map['chestCm'] as num?)?.toDouble(),
        armsCm: (map['armsCm'] as num?)?.toDouble(),
        thighsCm: (map['thighsCm'] as num?)?.toDouble(),
        hipsCm: (map['hipsCm'] as num?)?.toDouble(),
        note: map['note'] as String? ?? '',
      );
}
