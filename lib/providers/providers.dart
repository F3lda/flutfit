import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart' show AppDatabase;
import '../models/exercise_type.dart';
import '../models/rep_data.dart';
import '../models/workout_session.dart';
import '../services/audio_feedback_service.dart';
import '../services/health_service.dart';
import '../services/rep_detector.dart';
import '../services/sensor_service.dart';
import '../services/workout_logger.dart';

// ── Core singletons ─────────────────────────────────────────────────────────

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final workoutLoggerProvider = Provider<WorkoutLogger>((ref) {
  return WorkoutLogger(ref.watch(databaseProvider));
});

final sensorServiceProvider = Provider<SensorService>((ref) {
  final service = SensorService();
  ref.onDispose(() => service.dispose());
  return service;
});

final audioFeedbackProvider = Provider<AudioFeedbackService>((ref) {
  final service = AudioFeedbackService();
  ref.onDispose(() => service.dispose());
  return service;
});

final healthServiceProvider = Provider<HealthService>((ref) {
  return HealthService();
});

// ── Workout state ───────────────────────────────────────────────────────────

enum WorkoutPhase { idle, countdown, calibrating, active, finished }

class WorkoutState {
  final WorkoutPhase phase;
  final WorkoutSession? session;
  final int countdownValue;
  final List<RepData> reps;

  const WorkoutState({
    this.phase = WorkoutPhase.idle,
    this.session,
    this.countdownValue = 3,
    this.reps = const [],
  });

  WorkoutState copyWith({
    WorkoutPhase? phase,
    WorkoutSession? session,
    int? countdownValue,
    List<RepData>? reps,
  }) =>
      WorkoutState(
        phase: phase ?? this.phase,
        session: session ?? this.session,
        countdownValue: countdownValue ?? this.countdownValue,
        reps: reps ?? this.reps,
      );
}

class WorkoutNotifier extends StateNotifier<WorkoutState> {
  final SensorService _sensor;
  final AudioFeedbackService _audio;
  final WorkoutLogger _logger;
  final HealthService _health;
  RepDetector? _detector;
  StreamSubscription<RepData>? _repSub;
  Timer? _countdownTimer;

  WorkoutNotifier({
    required SensorService sensor,
    required AudioFeedbackService audio,
    required WorkoutLogger logger,
    required HealthService health,
  })  : _sensor = sensor,
        _audio = audio,
        _logger = logger,
        _health = health,
        super(const WorkoutState());

  /// Start a workout with countdown → calibration → active tracking.
  Future<void> startWorkout(ExerciseType type, {int? targetReps}) async {
    await _audio.init();
    _audio.targetReps = targetReps;

    final session = WorkoutSession(
      exerciseType: type,
      startTime: DateTime.now(),
      targetReps: targetReps,
    );

    state = WorkoutState(
      phase: WorkoutPhase.countdown,
      session: session,
      countdownValue: 3,
    );

    // Countdown 3-2-1
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final current = state.countdownValue;
      await _audio.announceCountdown(current);

      if (current <= 1) {
        timer.cancel();
        _countdownTimer = null;
        await _startCalibration(session);
      } else {
        state = state.copyWith(countdownValue: current - 1);
      }
    });
  }

  Future<void> _startCalibration(WorkoutSession session) async {
    state = state.copyWith(phase: WorkoutPhase.calibrating);

    // Calibrate gravity vector for 2 seconds
    await _sensor.calibrate();

    await _audio.announceStart();
    await _startTracking(session);
  }

  Future<void> _startTracking(WorkoutSession session) async {
    await _logger.startSession(session);

    _detector = RepDetector(
      exerciseType: session.exerciseType,
      sensorService: _sensor,
    );

    _sensor.start();
    _detector!.start();

    state = state.copyWith(phase: WorkoutPhase.active, reps: []);

    _repSub = _detector!.repStream.listen((rep) async {
      session.addRep(rep);
      state = state.copyWith(reps: List.from(session.reps));

      await _audio.announceRep(rep);
      await _logger.logRep(session.id, rep);

      // Check if target reached
      if (session.targetReps != null &&
          rep.repNumber >= session.targetReps!) {
        await stopWorkout();
      }
    });
  }

  Future<WorkoutSession?> stopWorkout() async {
    _countdownTimer?.cancel();
    _repSub?.cancel();
    _detector?.stop();
    _detector?.dispose();
    _sensor.stop();

    final session = state.session;
    if (session != null) {
      session.finish();
      await _logger.endSession(session.id, session.endTime!);
      await _audio.announceFinish(session.totalReps);

      // Sync to Apple Health / Google Health Connect (fire-and-forget)
      _health.syncWorkout(session);
    }

    state = state.copyWith(phase: WorkoutPhase.finished);
    return session;
  }

  void reset() {
    state = const WorkoutState();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _repSub?.cancel();
    _detector?.dispose();
    super.dispose();
  }
}

final workoutProvider =
    StateNotifierProvider<WorkoutNotifier, WorkoutState>((ref) {
  return WorkoutNotifier(
    sensor: ref.watch(sensorServiceProvider),
    audio: ref.watch(audioFeedbackProvider),
    logger: ref.watch(workoutLoggerProvider),
    health: ref.watch(healthServiceProvider),
  );
});

// ── History ─────────────────────────────────────────────────────────────────

final workoutHistoryProvider = FutureProvider<List<WorkoutSession>>((ref) {
  return ref.watch(workoutLoggerProvider).getAllSessions();
});
