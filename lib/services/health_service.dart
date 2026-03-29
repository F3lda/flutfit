import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/exercise_type.dart';
import '../models/workout_session.dart';

/// Syncs completed workouts to Apple Health (iOS) and Google Health Connect (Android).
class HealthService {
  static const _enabledKey = 'health_sync_enabled';

  /// Whether the user has opted in to health sync.
  Future<bool> get isEnabled async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  /// Toggle health sync on/off. When enabling, requests permissions.
  /// Returns true if sync was successfully enabled.
  Future<bool> setEnabled(bool enabled) async {
    if (enabled) {
      final authorized = await _requestPermissions();
      if (!authorized) return false;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, enabled);
    return true;
  }

  /// Health data types we write.
  List<HealthDataType> get _types => [
        HealthDataType.WORKOUT,
      ];

  /// Request write permissions for workout data.
  Future<bool> _requestPermissions() async {
    try {
      debugPrint('Health: requesting authorization for types=$_types');
      final requested = await Health().requestAuthorization(
        _types,
        permissions: [HealthDataAccess.WRITE],
      );
      debugPrint('Health: authorization result=$requested');
      return requested;
    } catch (e, st) {
      debugPrint('Health permission request failed: $e');
      debugPrint('$st');
      return false;
    }
  }

  /// Check if we currently have permissions.
  Future<bool> hasPermissions() async {
    try {
      final result = await Health().hasPermissions(
        _types,
        permissions: [HealthDataAccess.WRITE],
      );
      debugPrint('Health: hasPermissions result=$result');
      return result ?? false;
    } catch (e) {
      debugPrint('Health: hasPermissions error=$e');
      return false;
    }
  }

  /// Sync a completed workout session to the health platform.
  /// When [force] is true, skips the enabled check (for manual sync).
  Future<bool> syncWorkout(WorkoutSession session, {bool force = false}) async {
    if (!session.isComplete) return false;

    if (!force) {
      final enabled = await isEnabled;
      if (!enabled) return false;
    }

    // Ensure we have permissions before writing
    if (force) {
      final hasPerm = await hasPermissions();
      if (!hasPerm) {
        final authorized = await _requestPermissions();
        if (!authorized) return false;
      }
    }

    try {
      final activityType = _toHealthWorkoutType(session.exerciseType);
      final calories = _estimateCalories(session);
      debugPrint('Health: writing workout — type=$activityType, '
          'start=${session.startTime}, end=${session.endTime}, '
          'calories=$calories, reps=${session.totalReps}');
      final success = await Health().writeWorkoutData(
        activityType: activityType,
        start: session.startTime,
        end: session.endTime!,
        totalEnergyBurned: calories > 0 ? calories : null,
        totalEnergyBurnedUnit:
            calories > 0 ? HealthDataUnit.KILOCALORIE : null,
      );
      debugPrint('Health: writeWorkoutData result=$success');
      return success;
    } catch (e, st) {
      debugPrint('Health sync failed: $e');
      debugPrint('$st');
      return false;
    }
  }

  /// Map exercise types to Health workout activity types.
  /// Uses STRENGTH_TRAINING which is supported on both iOS and Android.
  HealthWorkoutActivityType _toHealthWorkoutType(ExerciseType type) {
    switch (type) {
      case ExerciseType.squats:
        return HealthWorkoutActivityType.STRENGTH_TRAINING;
      case ExerciseType.pushups:
        return HealthWorkoutActivityType.STRENGTH_TRAINING;
      case ExerciseType.pullups:
        return HealthWorkoutActivityType.STRENGTH_TRAINING;
    }
  }

  /// Rough calorie estimate based on exercise type and rep count.
  /// Uses average MET values for bodyweight exercises.
  int _estimateCalories(WorkoutSession session) {
    const caloriesPerRep = {
      ExerciseType.squats: 0.32,
      ExerciseType.pushups: 0.36,
      ExerciseType.pullups: 0.50,
    };
    final perRep = caloriesPerRep[session.exerciseType] ?? 0.35;
    return (session.totalReps * perRep).round();
  }
}
