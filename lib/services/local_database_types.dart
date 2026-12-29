class DailyStepsRecord {
  final String dateKey;
  final int steps;
  final double distanceKm;
  final int caloriesBurned;
  final int activeMinutes;
  final String source; // 'pedometer' | 'accelerometer' | 'manual' | 'simulated'
  final String updatedAt;

  const DailyStepsRecord({
    required this.dateKey,
    required this.steps,
    required this.distanceKm,
    required this.caloriesBurned,
    required this.activeMinutes,
    required this.source,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'date_key': dateKey,
        'steps': steps,
        'distance_km': distanceKm,
        'calories_burned': caloriesBurned,
        'active_min': activeMinutes,
        'source': source,
        'updated_at': updatedAt,
      };

  factory DailyStepsRecord.fromMap(Map<String, dynamic> map) => DailyStepsRecord(
        dateKey: map['date_key'] as String? ?? '',
        steps: (map['steps'] as num?)?.toInt() ?? 0,
        distanceKm: (map['distance_km'] as num?)?.toDouble() ?? 0.0,
        caloriesBurned: (map['calories_burned'] as num?)?.toInt() ?? 0,
        activeMinutes: (map['active_min'] as num?)?.toInt() ?? 0,
        source: map['source'] as String? ?? 'manual',
        updatedAt: map['updated_at'] as String? ?? '',
      );
}

class ActivityEventRecord {
  final String id;
  final String dateKey;
  final String eventType;
  final String summary;
  final double valueNum;
  final String createdAt;

  const ActivityEventRecord({
    required this.id,
    required this.dateKey,
    required this.eventType,
    required this.summary,
    required this.valueNum,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'date_key': dateKey,
        'event_type': eventType,
        'summary': summary,
        'value_num': valueNum,
        'created_at': createdAt,
      };

  factory ActivityEventRecord.fromMap(Map<String, dynamic> map) =>
      ActivityEventRecord(
        id: map['id'] as String? ?? '',
        dateKey: map['date_key'] as String? ?? '',
        eventType: map['event_type'] as String? ?? '',
        summary: map['summary'] as String? ?? '',
        valueNum: (map['value_num'] as num?)?.toDouble() ?? 0.0,
        createdAt: map['created_at'] as String? ?? '',
      );
}

abstract class LocalDatabase {
  String get engineName;

  Future<void> open();
  Future<String?> readSnapshot(String key);
  Future<void> writeSnapshot(String key, String jsonValue);
  Future<void> upsertDailySteps(DailyStepsRecord record);
  Future<List<DailyStepsRecord>> fetchStepHistory({int limit = 30});
  Future<void> insertActivityEvent(ActivityEventRecord event);
  Future<List<ActivityEventRecord>> fetchRecentEvents({int limit = 25});
  Future<Map<String, int>> tableRowCounts();
  Future<void> clearAll();
}
