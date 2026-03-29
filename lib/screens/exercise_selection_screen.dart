import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/exercise_type.dart';
import '../providers/providers.dart';
import '../widgets/exercise_card.dart';
import 'exercise_learn_screen.dart';
import 'workout_active_screen.dart';
import 'workout_history_screen.dart';

class ExerciseSelectionScreen extends ConsumerStatefulWidget {
  const ExerciseSelectionScreen({super.key});

  @override
  ConsumerState<ExerciseSelectionScreen> createState() =>
      _ExerciseSelectionScreenState();
}

class _ExerciseSelectionScreenState
    extends ConsumerState<ExerciseSelectionScreen> {
  static const _targetRepsKey = 'target_reps';

  ExerciseType? _selected;
  int? _targetReps;
  bool _healthSyncEnabled = false;
  final _targetController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadTargetReps();
    _loadHealthSyncState();
  }

  Future<void> _loadHealthSyncState() async {
    final enabled = await ref.read(healthServiceProvider).isEnabled;
    if (mounted) setState(() => _healthSyncEnabled = enabled);
  }

  Future<void> _toggleHealthSync(bool value) async {
    final health = ref.read(healthServiceProvider);
    final success = await health.setEnabled(value);
    if (mounted) {
      setState(() => _healthSyncEnabled = success && value);
      if (!success && value) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Health permissions were not granted.'),
          ),
        );
      }
    }
  }

  Future<void> _loadTargetReps() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_targetRepsKey);
    if (saved != null && mounted) {
      setState(() {
        _targetReps = saved;
        _targetController.text = saved.toString();
      });
    }
  }

  Future<void> _saveTargetReps(int? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value != null) {
      await prefs.setInt(_targetRepsKey, value);
    } else {
      await prefs.remove(_targetRepsKey);
    }
  }

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FlutFit',
                          style: Theme.of(context)
                              .textTheme
                              .headlineLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Choose your exercise',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: Colors.grey.shade600,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.school_outlined),
                    tooltip: 'Learn Exercises',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ExerciseLearnScreen(),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.history),
                    tooltip: 'Workout History',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WorkoutHistoryScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Exercise cards
            Expanded(
              child: ListView(
                children: [
                  ...ExerciseType.values.map((ex) => ExerciseCard(
                        exercise: ex,
                        selected: _selected == ex,
                        onTap: () => setState(() => _selected = ex),
                      )),
                  const SizedBox(height: 8),

                  // Target reps input
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(Icons.flag, color: Colors.grey.shade600),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _targetController,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Target reps (optional)',
                                  hintText: 'Unlimited',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                                onChanged: (v) {
                                  final parsed = int.tryParse(v);
                                  setState(() => _targetReps = parsed);
                                  _saveTargetReps(parsed);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Health sync toggle
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      child: SwitchListTile(
                        secondary: Icon(
                          Platform.isIOS
                              ? Icons.favorite
                              : Icons.monitor_heart,
                          color: _healthSyncEnabled
                              ? Colors.redAccent
                              : Colors.grey.shade600,
                        ),
                        title: Text(
                          Platform.isIOS
                              ? 'Sync to Apple Health'
                              : 'Sync to Health Connect',
                        ),
                        subtitle: const Text(
                          'Save workouts to your health app',
                        ),
                        value: _healthSyncEnabled,
                        onChanged: _toggleHealthSync,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Start button
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _selected == null ? null : _startWorkout,
                icon: const Icon(Icons.play_arrow, size: 28),
                label: const Text(
                  'Start Workout',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _selected?.color,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startWorkout() {
    final exercise = _selected!;
    ref.read(workoutProvider.notifier).startWorkout(
          exercise,
          targetReps: _targetReps,
        );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkoutActiveScreen(exerciseType: exercise),
      ),
    );
  }
}
