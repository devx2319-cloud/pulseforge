import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'local_database_types.dart';

LocalDatabase createLocalDatabase() => WebLocalDatabase();

class WebLocalDatabase implements LocalDatabase {
  static const _stepsKey = 'pulseforge_tbl_daily_steps_v1';
  static const _eventsKey = 'pulseforge_tbl_activity_events_v1';

  SharedPreferences? _prefs;
  final Map<String, DailyStepsRecord> _steps = {};
  final List<ActivityEventRecord> _events = [];

  @override
  String get engineName => 'Local DB (Browser Storage)';

  @override
  Future<void> open() async {
    _prefs ??= await SharedPreferences.getInstance();
    final rawSteps = _prefs!.getString(_stepsKey);
    if (rawSteps != null && rawSteps.isNotEmpty) {
      final map = jsonDecode(rawSteps) as Map<String, dynamic>;
      _steps.clear();
      map.forEach((k, v) {
        _steps[k] =
            DailyStepsRecord.fromMap(Map<String, dynamic>.from(v as Map));
      });
    }
    final rawEvents = _prefs!.getString(_eventsKey);
    if (rawEvents != null && rawEvents.isNotEmpty) {
      final list = jsonDecode(rawEvents) as List<dynamic>;
      _events
        ..clear()
        ..addAll(list.map((e) =>
            ActivityEventRecord.fromMap(Map<String, dynamic>.from(e as Map))));
    }
  }

  Future<void> _persistSteps() async {
    final map = _steps.map((k, v) => MapEntry(k, v.toMap()));
    await _prefs?.setString(_stepsKey, jsonEncode(map));
  }

  Future<void> _persistEvents() async {
    await _prefs?.setString(
        _eventsKey, jsonEncode(_events.map((e) => e.toMap()).toList()));
  }

  @override
  Future<String?> readSnapshot(String key) async {
    return _prefs?.getString(key);
  }

  @override
  Future<void> writeSnapshot(String key, String jsonValue) async {
    await _prefs?.setString(key, jsonValue);
  }

  @override
  Future<void> upsertDailySteps(DailyStepsRecord record) async {
    _steps[record.dateKey] = record;
    await _persistSteps();
  }

  @override
  Future<List<DailyStepsRecord>> fetchStepHistory({int limit = 30}) async {
    final list = _steps.values.toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return list.take(limit).toList();
  }

  @override
  Future<void> insertActivityEvent(ActivityEventRecord event) async {
    _events.insert(0, event);
    if (_events.length > 200) {
      _events.removeRange(200, _events.length);
    }
    await _persistEvents();
  }

  @override
  Future<List<ActivityEventRecord>> fetchRecentEvents({int limit = 25}) async {
    return _events.take(limit).toList();
  }

  @override
  Future<Map<String, int>> tableRowCounts() async => {
        'daily_steps_log': _steps.length,
        'activity_events': _events.length,
        'app_state': _prefs?.getString('pulseforge_state_v1') != null ? 1 : 0,
      };

  @override
  Future<void> clearAll() async {
    _steps.clear();
    _events.clear();
    await _prefs?.remove(_stepsKey);
    await _prefs?.remove(_eventsKey);
    await _prefs?.remove('pulseforge_state_v1');
  }
}
