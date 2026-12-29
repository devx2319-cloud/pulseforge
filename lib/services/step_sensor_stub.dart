import 'step_sensor_types.dart';

StepSensorBackend createStepSensorBackend() => StubStepSensorBackend();

class StubStepSensorBackend implements StepSensorBackend {
  @override
  Future<void> start({
    required StepSensitivity sensitivity,
    required void Function(int deltaSteps, int? hardwareRawCount) onStep,
    required void Function(double magnitudeDelta, double cadenceSpm) onMotion,
    required void Function(SensorMode mode, String message) onStatus,
    required void Function(PedestrianMotion motion) onMotionState,
  }) async {
    onStatus(SensorMode.unavailable, 'Motion sensor not supported on this platform.');
  }

  @override
  void updateSensitivity(StepSensitivity sensitivity) {}

  @override
  Future<void> stop() async {}
}
