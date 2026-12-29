import 'local_database_types.dart';

LocalDatabase createLocalDatabase() => StubLocalDatabase();

class StubLocalDatabase implements LocalDatabase {
  @override
  String get engineName => 'In-Memory';

  @override
  Future<void> open() async {}

  @override
  Future<String?> readSnapshot(String key) async => null;

  @override
  Future<void> writeSnapshot(String key, String jsonValue) async {}

  @override
  Future<void> upsertDailySteps(DailyStepsRecord record) async {}

  @override
  Future<List<DailyStepsRecord>> fetchStepHistory({int limit = 30}) async => [];

  @override
  Future<void> insertActivityEvent(ActivityEventRecord event) async {}

  @override
  Future<List<ActivityEventRecord>> fetchRecentEvents({int limit = 25}) async => [];

  @override
  Future<Map<String, int>> tableRowCounts() async => {};

  @override
  Future<void> clearAll() async {}
}
