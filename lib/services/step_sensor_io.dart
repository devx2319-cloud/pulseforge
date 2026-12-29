import 'dart:async';
import 'dart:math' as math;

import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'step_sensor_types.dart';

StepSensorBackend createStepSensorBackend() => IoStepSensorBackend();

class IoStepSensorBackend implements StepSensorBackend {
  StreamSubscription<StepCount>? _pedometerSub;
  StreamSubscription<PedestrianStatus>? _statusSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;

  StepSensitivity _sensitivity = StepSensitivity.medium;
  int? _lastRawCount;
  double _gravityBaseline = 9.81;
  bool _aboveThreshold = false;
  DateTime _lastPeakTime = DateTime.fromMillisecondsSinceEpoch(0);
  final List<DateTime> _recentSteps = [];
  bool _usingHardwareCounter = false;

  @override
  Future<void> start({
    required StepSensitivity sensitivity,
    required void Function(int deltaSteps, int? hardwareRawCount) onStep,
    required void Function(double magnitudeDelta, double cadenceSpm) onMotion,
    required void Function(SensorMode mode, String message) onStatus,
    required void Function(PedestrianMotion motion) onMotionState,
  }) async {
    await stop();
    _sensitivity = sensitivity;
    _usingHardwareCounter = false;

    final perm = await Permission.activityRecognition.request();
    if (!perm.isGranted) {
      onStatus(
        SensorMode.permissionDenied,
        'Activity Recognition permission denied. Enable it in Settings or use manual adjust.',
      );
      return;
    }

    // 1. Try Android hardware step counter sensor first.
    try {
      _pedometerSub = Pedometer.stepCountStream.listen(
        (event) {
          _usingHardwareCounter = true;
          final raw = event.steps;
          if (_lastRawCount == null) {
            _lastRawCount = raw;
            onStep(0, raw);
            onStatus(
              SensorMode.hardwarePedometer,
              'Hardware step sensor active',
            );
            return;
          }
          final delta = raw - _lastRawCount!;
          _lastRawCount = raw;
          if (delta > 0 && delta < 500) {
            _recordStepTimestamps(delta);
            onStep(delta, raw);
          }
        },
        onError: (Object err) {
          _usingHardwareCounter = false;
          onStatus(
            SensorMode.accelerometer,
            'Using accelerometer fallback ($err)',
          );
        },
      );
      onStatus(SensorMode.hardwarePedometer, 'Listening to hardware step sensor');
    } catch (_) {
      _usingHardwareCounter = false;
    }

    // 2. Pedestrian status (walking / stopped).
    try {
      _statusSub = Pedometer.pedestrianStatusStream.listen(
        (event) {
          final m = switch (event.status) {
            'walking' => PedestrianMotion.walking,
            'stopped' => PedestrianMotion.stopped,
            _ => PedestrianMotion.unknown,
          };
          onMotionState(m);
        },
        onError: (_) {},
      );
    } catch (_) {}

    // 3. Accelerometer stream for live waveform + fallback peak detection.
    try {
      _accelSub = accelerometerEventStream().listen(
        (event) {
          final mag = math.sqrt(
              event.x * event.x + event.y * event.y + event.z * event.z);
          _gravityBaseline = _gravityBaseline * 0.9 + mag * 0.1;
          final delta = (mag - _gravityBaseline).abs();

          if (!_usingHardwareCounter) {
            final now = DateTime.now();
            if (delta > _sensitivity.threshold &&
                !_aboveThreshold &&
                now.difference(_lastPeakTime).inMilliseconds >= 320) {
              _aboveThreshold = true;
              _lastPeakTime = now;
              _recordStepTimestamps(1);
              onStep(1, null);
              onMotionState(PedestrianMotion.walking);
            } else if (delta < _sensitivity.threshold * 0.55) {
              _aboveThreshold = false;
            }
          }

          onMotion(delta, _computeCadence());
        },
        onError: (_) {
          if (!_usingHardwareCounter) {
            onStatus(
              SensorMode.unavailable,
              'No motion sensor detected on this device.',
            );
          }
        },
      );
    } catch (_) {
      if (!_usingHardwareCounter) {
        onStatus(SensorMode.unavailable, 'Motion sensor unavailable.');
      }
    }
  }

  void _recordStepTimestamps(int count) {
    final now = DateTime.now();
    for (var i = 0; i < count; i++) {
      _recentSteps.add(now);
    }
    _recentSteps.removeWhere((t) => now.difference(t).inSeconds > 20);
  }

  double _computeCadence() {
    final now = DateTime.now();
    _recentSteps.removeWhere((t) => now.difference(t).inSeconds > 20);
    if (_recentSteps.isEmpty) return 0;
    return (_recentSteps.length / 20.0) * 60.0;
  }

  @override
  void updateSensitivity(StepSensitivity sensitivity) {
    _sensitivity = sensitivity;
  }

  @override
  Future<void> stop() async {
    await _pedometerSub?.cancel();
    await _statusSub?.cancel();
    await _accelSub?.cancel();
    _pedometerSub = null;
    _statusSub = null;
    _accelSub = null;
  }
}
