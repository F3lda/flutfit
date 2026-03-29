import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

/// Raw 3-axis accelerometer reading with timestamp.
class SensorReading {
  final double x, y, z;
  final DateTime timestamp;

  const SensorReading({
    required this.x,
    required this.y,
    required this.z,
    required this.timestamp,
  });

  double get magnitude => sqrt(x * x + y * y + z * z);
}

/// Provides a filtered stream of accelerometer data.
class SensorService {
  StreamSubscription<AccelerometerEvent>? _sub;
  final _controller = StreamController<SensorReading>.broadcast();

  // Low-pass filter state
  double _fx = 0, _fy = 0, _fz = 0;
  bool _filterInitialized = false;
  static const double _alpha = 0.5; // smoothing factor (0 = very smooth, 1 = raw)

  /// Gravity vector captured during calibration.
  SensorReading? gravityVector;

  /// Latest raw magnitude for debugging.
  double debugRawMagnitude = 0;
  double debugFilteredMagnitude = 0;
  int debugSampleCount = 0;

  Stream<SensorReading> get stream => _controller.stream;

  /// Start listening to the raw accelerometer and subtract calibrated gravity.
  void start() {
    final g = gravityVector;
    final gx = g?.x ?? 0;
    final gy = g?.y ?? 0;
    final gz = g?.z ?? 0;

    _filterInitialized = false;
    debugSampleCount = 0;

    _sub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 20), // ~50 Hz
    ).listen((event) {
      // Subtract gravity baseline captured during calibration
      final rx = event.x - gx;
      final ry = event.y - gy;
      final rz = event.z - gz;

      // Initialize filter to first sample to avoid ramp-up from zero
      if (!_filterInitialized) {
        _fx = rx;
        _fy = ry;
        _fz = rz;
        _filterInitialized = true;
      } else {
        _fx = _alpha * rx + (1 - _alpha) * _fx;
        _fy = _alpha * ry + (1 - _alpha) * _fy;
        _fz = _alpha * rz + (1 - _alpha) * _fz;
      }

      debugRawMagnitude = sqrt(rx * rx + ry * ry + rz * rz);
      debugFilteredMagnitude = sqrt(_fx * _fx + _fy * _fy + _fz * _fz);
      debugSampleCount++;

      _controller.add(SensorReading(
        x: _fx,
        y: _fy,
        z: _fz,
        timestamp: DateTime.now(),
      ));
    });
  }

  /// Calibrate gravity vector (call while user stands still).
  Future<SensorReading> calibrate() async {
    final samples = <AccelerometerEvent>[];
    final completer = Completer<SensorReading>();

    final sub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 20),
    ).listen((event) {
      samples.add(event);
      if (samples.length >= 100) {
        // ~2 seconds at 50 Hz
        final avgX = samples.fold<double>(0, (s, e) => s + e.x) / samples.length;
        final avgY = samples.fold<double>(0, (s, e) => s + e.y) / samples.length;
        final avgZ = samples.fold<double>(0, (s, e) => s + e.z) / samples.length;
        gravityVector = SensorReading(
          x: avgX,
          y: avgY,
          z: avgZ,
          timestamp: DateTime.now(),
        );
        completer.complete(gravityVector!);
      }
    });

    final result = await completer.future;
    await sub.cancel();
    return result;
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  void dispose() {
    stop();
    _controller.close();
  }
}
