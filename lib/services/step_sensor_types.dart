enum SensorMode {
  idle,
  hardwarePedometer,
  accelerometer,
  permissionDenied,
  unavailable,
  error,
}

enum PedestrianMotion { unknown, walking, stopped }

enum StepSensitivity {
  low(label: 'Low', threshold: 2.8),
  medium(label: 'Balanced', threshold: 1.9),
  high(label: 'High', threshold: 1.3);

  final String label;
  final double threshold;
  const StepSensitivity({required this.label, required this.threshold});
}

class StepSensorReading {
  final int sessionSteps;
  final int? hardwareRawCount;
  final double magnitudeDelta;
  final double cadenceSpm;
  final PedestrianMotion motion;
  final SensorMode mode;
  final String statusMessage;

  const StepSensorReading({
    required this.sessionSteps,
    this.hardwareRawCount,
    required this.magnitudeDelta,
    required this.cadenceSpm,
    required this.motion,
    required this.mode,
    required this.statusMessage,
  });
}

abstract class StepSensorBackend {
  Future<void> start({
    required StepSensitivity sensitivity,
    required void Function(int deltaSteps, int? hardwareRawCount) onStep,
    required void Function(double magnitudeDelta, double cadenceSpm) onMotion,
    required void Function(SensorMode mode, String message) onStatus,
    required void Function(PedestrianMotion motion) onMotionState,
  });

  void updateSensitivity(StepSensitivity sensitivity);

  Future<void> stop();
}

/// Computes step distance, calories burned, and active minutes from height/weight.
class StepMetricsMath {
  static double strideMeters(double heightCm) =>
      (heightCm.clamp(120, 230) * 0.415) / 100.0;

  static double distanceKm(int steps, double heightCm) =>
      (steps * strideMeters(heightCm)) / 1000.0;

  static int caloriesBurned(int steps, double weightKg) =>
      (steps * 0.042 * (weightKg.clamp(35, 220) / 70.0)).round();

  static int activeMinutes(int steps) => (steps / 100).floor();
}
