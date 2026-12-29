import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

import 'step_sensor_types.dart';

StepSensorBackend createStepSensorBackend() => WebStepSensorBackend();

class WebStepSensorBackend implements StepSensorBackend {
  StreamSubscription<AccelerometerEvent>? _accelSub;
  Timer? _watchdogTimer;

  StepSensitivity _sensitivity = StepSensitivity.medium;
  double _gravityBaseline = 9.81;
  bool _aboveThreshold = false;
  DateTime _lastPeakTime = DateTime.fromMillisecondsSinceEpoch(0);
  bool _receivedAnyEvent = false;
  final List<DateTime> _recentSteps = [];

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
    _receivedAnyEvent = false;

    try {
      _accelSub = accelerometerEventStream().listen(
        (event) {
          if (!_receivedAnyEvent) {
            _receivedAnyEvent = true;
            onStatus(
              SensorMode.accelerometer,
              'Browser accelerometer sensor active — walk or move device',
            );
          }

          final mag = math.sqrt(
              event.x * event.x + event.y * event.y + event.z * event.z);
          if (mag == 0) return;

          _gravityBaseline = _gravityBaseline * 0.88 + mag * 0.12;
          final delta = (mag - _gravityBaseline).abs();
          final now = DateTime.now();

          if (delta > _sensitivity.threshold &&
              !_aboveThreshold &&
              now.difference(_lastPeakTime).inMilliseconds >= 320) {
            _aboveThreshold = true;
            _lastPeakTime = now;
            _recentSteps.add(now);
            onStep(1, null);
            onMotionState(PedestrianMotion.walking);
          } else if (delta < _sensitivity.threshold * 0.55) {
            _aboveThreshold = false;
            if (now.difference(_lastPeakTime).inSeconds >= 3) {
              onMotionState(PedestrianMotion.stopped);
            }
          }

          _recentSteps.removeWhere((t) => now.difference(t).inSeconds > 20);
          final cadence = (_recentSteps.length / 20.0) * 60.0;
          onMotion(delta, cadence);
        },
        onError: (_) {
          onStatus(
            SensorMode.unavailable,
            'Device motion sensor not available in this browser.',
          );
        },
      );

      // Desktop browsers silently emit zero events when no accelerometer exists.
      _watchdogTimer = Timer(const Duration(milliseconds: 2500), () {
        if (!_receivedAnyEvent) {
          onStatus(
            SensorMode.unavailable,
            'No accelerometer detected (typical on desktops). On a phone/tablet browser or the Android app, real walking steps count automatically.',
          );
        }
      });

      onStatus(
        SensorMode.accelerometer,
        'Checking browser motion sensor...',
      );
    } catch (_) {
      onStatus(
        SensorMode.unavailable,
        'Browser motion sensors unavailable on this device.',
      );
    }
  }

  @override
  void updateSensitivity(StepSensitivity sensitivity) {
    _sensitivity = sensitivity;
  }

  @override
  Future<void> stop() async {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    await _accelSub?.cancel();
    _accelSub = null;
  }
}
