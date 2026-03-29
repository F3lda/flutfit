import 'package:uuid/uuid.dart';

import 'exercise_type.dart';
import 'rep_data.dart';

class WorkoutSession {
  final String id;
  final ExerciseType exerciseType;
  final DateTime startTime;
  DateTime? endTime;
  final List<RepData> reps;
  final int? targetReps;

  WorkoutSession({
    String? id,
    required this.exerciseType,
    required this.startTime,
    this.endTime,
    List<RepData>? reps,
    this.targetReps,
  })  : id = id ?? const Uuid().v4(),
        reps = reps ?? [];

  Duration get totalDuration =>
      (endTime ?? DateTime.now()).difference(startTime);

  int get totalReps => reps.length;

  Duration get averageRepDuration {
    if (reps.length <= 1) return Duration.zero;
    final total = reps
        .skip(1)
        .fold<int>(0, (sum, r) => sum + r.durationFromPrevious.inMilliseconds);
    return Duration(milliseconds: total ~/ (reps.length - 1));
  }

  RepData? get fastestRep {
    if (reps.length <= 1) return null;
    return reps
        .skip(1)
        .reduce((a, b) => a.durationFromPrevious < b.durationFromPrevious ? a : b);
  }

  RepData? get slowestRep {
    if (reps.length <= 1) return null;
    return reps
        .skip(1)
        .reduce((a, b) => a.durationFromPrevious > b.durationFromPrevious ? a : b);
  }

  double get averagePeakAcceleration {
    if (reps.isEmpty) return 0;
    return reps.fold<double>(0, (sum, r) => sum + r.peakAcceleration) /
        reps.length;
  }

  bool get isComplete => endTime != null;

  void addRep(RepData rep) => reps.add(rep);

  void finish() => endTime = DateTime.now();
}
