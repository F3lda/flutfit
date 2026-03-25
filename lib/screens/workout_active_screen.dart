import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/exercise_type.dart';
import '../providers/providers.dart';
import 'workout_review_screen.dart';

class WorkoutActiveScreen extends ConsumerStatefulWidget {
  final ExerciseType exerciseType;

  const WorkoutActiveScreen({super.key, required this.exerciseType});

  @override
  ConsumerState<WorkoutActiveScreen> createState() =>
      _WorkoutActiveScreenState();
}

class _WorkoutActiveScreenState extends ConsumerState<WorkoutActiveScreen> {
  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workoutProvider);

    // Navigate to review when finished
    ref.listen<WorkoutState>(workoutProvider, (prev, next) {
      if (next.phase == WorkoutPhase.finished && next.session != null) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                WorkoutReviewScreen(session: next.session!),
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _buildBody(state),
      ),
    );
  }

  Widget _buildBody(WorkoutState state) {
    switch (state.phase) {
      case WorkoutPhase.countdown:
        return _CountdownView(
          value: state.countdownValue,
          color: widget.exerciseType.color,
        );
      case WorkoutPhase.calibrating:
        return _CalibratingView(color: widget.exerciseType.color);
      case WorkoutPhase.active:
        return _ActiveWorkoutView(
          state: state,
          exerciseType: widget.exerciseType,
          onStop: () => ref.read(workoutProvider.notifier).stopWorkout(),
        );
      case WorkoutPhase.finished:
        return const Center(
          child: CircularProgressIndicator(color: Colors.white),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _CountdownView extends StatelessWidget {
  final int value;
  final Color color;

  const _CountdownView({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Get ready!',
            style: TextStyle(color: Colors.grey.shade400, fontSize: 20),
          ),
          const SizedBox(height: 24),
          TweenAnimationBuilder<double>(
            key: ValueKey(value),
            tween: Tween(begin: 1.5, end: 1.0),
            duration: const Duration(milliseconds: 400),
            curve: Curves.elasticOut,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: Text(
                  '$value',
                  style: TextStyle(
                    color: color,
                    fontSize: 120,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Pocket your phone',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _CalibratingView extends StatelessWidget {
  final Color color;

  const _CalibratingView({required this.color});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: color),
          const SizedBox(height: 24),
          const Text(
            'Calibrating...',
            style: TextStyle(color: Colors.white, fontSize: 22),
          ),
          const SizedBox(height: 8),
          Text(
            'Stand still for a moment',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _ActiveWorkoutView extends StatelessWidget {
  final WorkoutState state;
  final ExerciseType exerciseType;
  final VoidCallback onStop;

  const _ActiveWorkoutView({
    required this.state,
    required this.exerciseType,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final repCount = state.reps.length;
    final target = state.session?.targetReps;

    return GestureDetector(
      onDoubleTap: onStop,
      child: Container(
        color: Colors.black,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Exercise name
            Text(
              exerciseType.label,
              style: TextStyle(
                color: exerciseType.color.withOpacity(0.7),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Rep counter (big number)
            Text(
              '$repCount',
              style: TextStyle(
                color: exerciseType.color,
                fontSize: 140,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),

            if (target != null) ...[
              const SizedBox(height: 8),
              Text(
                '/ $target',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 24),
              ),
              const SizedBox(height: 16),
              // Progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (repCount / target).clamp(0.0, 1.0),
                    backgroundColor: Colors.grey.shade800,
                    color: exerciseType.color,
                    minHeight: 8,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 40),

            // Last rep info
            if (state.reps.isNotEmpty)
              Text(
                'Last: ${(state.reps.last.peakAcceleration).toStringAsFixed(1)} m/s\u00B2',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),

            const SizedBox(height: 60),

            // Stop button
            FilledButton.icon(
              onPressed: onStop,
              icon: const Icon(Icons.stop, size: 24),
              label: const Text('Stop', style: TextStyle(fontSize: 16)),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                minimumSize: const Size(160, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'or double-tap screen',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
