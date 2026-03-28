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
  StreamSubscription<UserAccelerometerEvent>? _sub;
  final _controller = StreamController<SensorReading>.broadcast();

  // Low-pass filter state
  double _fx = 0, _fy = 0, _fz = 0;
  static const double _alpha = 0.5; // smoothing factor (0 = very smooth, 1 = raw)

  /// Gravity vector captured during calibration.
  SensorReading? gravityVector;

  Stream<SensorReading> get stream => _controller.stream;

  /// Start listening to the user accelerometer (gravity removed by platform).
  void start() {
    _sub = userAccelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 20), // ~50 Hz
    ).listen((event) {
      // Low-pass filter
      _fx = _alpha * event.x + (1 - _alpha) * _fx;
      _fy = _alpha * event.y + (1 - _alpha) * _fy;
      _fz = _alpha * event.z + (1 - _alpha) * _fz;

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
