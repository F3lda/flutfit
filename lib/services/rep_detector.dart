import 'dart:async';

import '../models/exercise_type.dart';
import '../models/rep_data.dart';
import 'sensor_service.dart';

/// Configuration for peak detection per exercise type.
class DetectionConfig {
  final double threshold; // minimum acceleration to count as peak
  final Duration debounce; // minimum time between reps
  final Axis3D primaryAxis;

  const DetectionConfig({
    required this.threshold,
    required this.debounce,
    required this.primaryAxis,
  });

  static DetectionConfig forExercise(ExerciseType type) {
    switch (type) {
      case ExerciseType.squats:
        return const DetectionConfig(
          threshold: 1.2,
          debounce: Duration(milliseconds: 800),
          primaryAxis: Axis3D.z,
        );
      case ExerciseType.pushups:
        return const DetectionConfig(
          threshold: 1.0,
          debounce: Duration(milliseconds: 700),
          primaryAxis: Axis3D.x,
        );
      case ExerciseType.pullups:
        return const DetectionConfig(
          threshold: 1.2,
          debounce: Duration(milliseconds: 900),
          primaryAxis: Axis3D.z,
        );
    }
  }
}

/// Threshold-based peak detection for exercise rep counting.
class RepDetector {
  final ExerciseType exerciseType;
  final SensorService sensorService;
  final DetectionConfig config;

  final _repController = StreamController<RepData>.broadcast();
  StreamSubscription<SensorReading>? _sub;

  int _repCount = 0;
  DateTime? _lastRepTime;
  double _currentPeak = 0;
  bool _aboveThreshold = false;

  RepDetector({
    required this.exerciseType,
    required this.sensorService,
  }) : config = DetectionConfig.forExercise(exerciseType);

  /// Stream of detected reps.
  Stream<RepData> get repStream => _repController.stream;

  int get repCount => _repCount;

  void start() {
    _repCount = 0;
    _lastRepTime = null;
    _currentPeak = 0;
    _aboveThreshold = false;

    _sub = sensorService.stream.listen(_processReading);
  }

  void _processReading(SensorReading reading) {
    // Use magnitude (orientation-independent) — phone position in pocket varies
    final value = reading.magnitude;

    if (value > config.threshold) {
      // We're above threshold — track the peak
      _aboveThreshold = true;
      if (value > _currentPeak) {
        _currentPeak = value;
      }
    } else if (_aboveThreshold) {
      // We just dropped below threshold — a peak cycle is complete
      _aboveThreshold = false;

      final now = DateTime.now();

      // Debounce check
      if (_lastRepTime != null &&
          now.difference(_lastRepTime!) < config.debounce) {
        _currentPeak = 0;
        return;
      }

      _repCount++;
      final duration = _lastRepTime != null
          ? now.difference(_lastRepTime!)
          : Duration.zero;

      final rep = RepData(
        repNumber: _repCount,
        timestamp: now,
        durationFromPrevious: duration,
        peakAcceleration: _currentPeak,
      );

      _lastRepTime = now;
      _currentPeak = 0;
      _repController.add(rep);
    }
  }

  double _getAxisValue(SensorReading reading, Axis3D axis) {
    switch (axis) {
      case Axis3D.x:
        return reading.x;
      case Axis3D.y:
        return reading.y;
      case Axis3D.z:
        return reading.z;
    }
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  void dispose() {
    stop();
    _repController.close();
  }
}
