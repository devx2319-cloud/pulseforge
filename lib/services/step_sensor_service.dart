import 'package:flutter/foundation.dart';

import 'step_sensor_stub.dart'
    if (dart.library.io) 'step_sensor_io.dart'
    if (dart.library.js_interop) 'step_sensor_web.dart';
import 'step_sensor_types.dart';

export 'step_sensor_types.dart';

/// Manages the live step counter sensor across Android (hardware pedometer +
/// accelerometer fallback) and Web (browser accelerometer peak detection).
class StepSensorService extends ChangeNotifier {
  final StepSensorBackend _backend = createStepSensorBackend();

  bool _isTracking = false;
  SensorMode _mode = SensorMode.idle;
  PedestrianMotion _motion = PedestrianMotion.unknown;
  StepSensitivity _sensitivity = StepSensitivity.medium;
  String _statusMessage = 'Tap Start Sensor to detect real walking steps';
  int _sessionSteps = 0;
  int? _hardwareRawCount;
  double _currentMagnitude = 0.0;
  double _cadenceSpm = 0.0;
  final List<double> _waveform = List<double>.filled(36, 0.0, growable: true);
  DateTime _lastUiNotify = DateTime.fromMillisecondsSinceEpoch(0);

  void Function(int deltaSteps, String source)? onStepsDetected;

  bool get isTracking => _isTracking;
  SensorMode get mode => _mode;
  PedestrianMotion get motion => _motion;
  StepSensitivity get sensitivity => _sensitivity;
  String get statusMessage => _statusMessage;
  int get sessionSteps => _sessionSteps;
  int? get hardwareRawCount => _hardwareRawCount;
  double get currentMagnitude => _currentMagnitude;
  double get cadenceSpm => _cadenceSpm;
  List<double> get waveform => List.unmodifiable(_waveform);

  bool get isLiveActive =>
      _isTracking &&
      (_mode == SensorMode.hardwarePedometer ||
          _mode == SensorMode.accelerometer);

  Future<void> startTracking() async {
    if (_isTracking) return;
    _isTracking = true;
    _statusMessage = 'Initializing motion sensor...';
    notifyListeners();

    await _backend.start(
      sensitivity: _sensitivity,
      onStep: (delta, rawCount) {
        if (rawCount != null) _hardwareRawCount = rawCount;
        if (delta > 0) {
          _sessionSteps += delta;
          final source = _mode == SensorMode.hardwarePedometer
              ? 'pedometer'
              : 'accelerometer';
          onStepsDetected?.call(delta, source);
          notifyListeners();
        }
      },
      onMotion: (magnitudeDelta, cadenceSpm) {
        _currentMagnitude = magnitudeDelta;
        _cadenceSpm = cadenceSpm;
        _waveform.add(magnitudeDelta.clamp(0.0, 8.0));
        if (_waveform.length > 36) {
          _waveform.removeAt(0);
        }
        final now = DateTime.now();
        if (now.difference(_lastUiNotify).inMilliseconds >= 120) {
          _lastUiNotify = now;
          notifyListeners();
        }
      },
      onStatus: (mode, message) {
        _mode = mode;
        _statusMessage = message;
        if (mode == SensorMode.permissionDenied ||
            mode == SensorMode.unavailable ||
            mode == SensorMode.error) {
          _isTracking = false;
        }
        notifyListeners();
      },
      onMotionState: (motion) {
        if (_motion != motion) {
          _motion = motion;
          notifyListeners();
        }
      },
    );
  }

  Future<void> stopTracking() async {
    _isTracking = false;
    _motion = PedestrianMotion.stopped;
    _cadenceSpm = 0;
    _statusMessage = 'Sensor paused — tap Start Sensor to resume';
    await _backend.stop();
    notifyListeners();
  }

  void setSensitivity(StepSensitivity value) {
    _sensitivity = value;
    _backend.updateSensitivity(value);
    notifyListeners();
  }

  /// Resets the in-session counter when the calendar day rolls over at midnight.
  void resetDailySession() {
    _sessionSteps = 0;
    _cadenceSpm = 0;
    notifyListeners();
  }

  /// Clearly-labeled simulated pulse for testing on desktops without sensors.
  void simulateStepBurst(int count) {
    _sessionSteps += count;
    _motion = PedestrianMotion.walking;
    _cadenceSpm = 108;
    for (var i = 0; i < 6; i++) {
      _waveform.add(i.isEven ? 3.2 : 0.8);
      if (_waveform.length > 36) _waveform.removeAt(0);
    }
    onStepsDetected?.call(count, 'simulated');
    notifyListeners();
  }

  @override
  void dispose() {
    _backend.stop();
    super.dispose();
  }
}
