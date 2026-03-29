import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/exercise_type.dart';
import '../models/rep_data.dart';
import '../models/workout_session.dart';
import '../providers/providers.dart';
import '../widgets/controllable_model_viewer.dart';
import '../widgets/rep_timeline.dart';
import '../widgets/stats_overlay.dart';

class WorkoutReviewScreen extends ConsumerStatefulWidget {
  final WorkoutSession session;

  const WorkoutReviewScreen({super.key, required this.session});

  @override
  ConsumerState<WorkoutReviewScreen> createState() =>
      _WorkoutReviewScreenState();
}

class _WorkoutReviewScreenState extends ConsumerState<WorkoutReviewScreen> {
  final _modelKey = GlobalKey<ControllableModelViewerState>();

  bool _isPlaying = false;
  int _currentRepIndex = -1;
  double _progress = 0.0;
  Timer? _replayTimer;
  double _playbackSpeed = 1.0;
  int _animatingRepIndex = -1; // which rep is currently being animated
  bool _healthSyncing = false;
  bool _healthSynced = false;

  WorkoutSession get session => widget.session;

  @override
  void dispose() {
    _replayTimer?.cancel();
    super.dispose();
  }

  static const _animBaseDurationMs = 2000.0; // GLB animation length at 1x

  /// Compute the actual animation duration for a rep in real-time ms.
  /// Uses the smallest gap (to next or from previous rep) so the last
  /// rep in a close cluster matches the rhythm of the others.
  double _repAnimDurationMs(int repIndex) {
    final repMs = session.reps[repIndex].timestamp
        .difference(session.startTime)
        .inMilliseconds
        .toDouble();

    double minGap = _animBaseDurationMs;

    // Gap to next rep
    if (repIndex < session.reps.length - 1) {
      final nextRepMs = session.reps[repIndex + 1].timestamp
          .difference(session.startTime)
          .inMilliseconds
          .toDouble();
      minGap = (nextRepMs - repMs).clamp(500, minGap);
    }

    // Gap from previous rep
    if (repIndex > 0) {
      final prevRepMs = session.reps[repIndex - 1].timestamp
          .difference(session.startTime)
          .inMilliseconds
          .toDouble();
      final prevGap = (repMs - prevRepMs).clamp(500, _animBaseDurationMs);
      if (prevGap < minGap) minGap = prevGap.toDouble();
    }

    return minGap;
  }

  /// Find which rep's animation window we're inside.
  /// The animation is centered on the rep timestamp:
  ///   start = repTime - duration/2
  ///   end   = repTime + duration/2
  /// When windows overlap, picks the closest rep.
  int _nearRepIndex(double progressVal) {
    if (session.reps.isEmpty) return -1;
    final totalMs = session.totalDuration.inMilliseconds;
    if (totalMs <= 0) return -1;
    final currentMs = progressVal * totalMs;

    int bestIdx = -1;
    double bestDist = double.infinity;

    for (int i = 0; i < session.reps.length; i++) {
      final repMs = session.reps[i].timestamp
          .difference(session.startTime)
          .inMilliseconds
          .toDouble();
      final dur = _repAnimDurationMs(i);
      final halfDur = dur / 2;

      if (currentMs >= repMs - halfDur && currentMs <= repMs + halfDur) {
        final dist = (currentMs - repMs).abs();
        if (dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
        }
      }
    }
    return bestIdx;
  }

  int _repIndexAtProgress(double progressVal) {
    final totalMs = session.totalDuration.inMilliseconds;
    if (totalMs <= 0) return -1;
    final currentMs = progressVal * totalMs;
    int repIdx = -1;
    for (int i = 0; i < session.reps.length; i++) {
      final repMs = session.reps[i].timestamp
          .difference(session.startTime)
          .inMilliseconds;
      if (currentMs >= repMs) {
        repIdx = i;
      } else {
        break;
      }
    }
    return repIdx;
  }

  /// Animation speed: scale 2s base animation to fit the rep's actual
  /// animation duration. Clamped to 0.5x–4x.
  double _animSpeedForRep(int repIndex) {
    final dur = _repAnimDurationMs(repIndex);
    return (_animBaseDurationMs / dur).clamp(0.5, 4.0);
  }

  void _syncModelAnimation(int newAnimRepIndex) {
    final model = _modelKey.currentState;
    if (model == null) return;

    if (!_isPlaying) {
      model.resetToStart();
      return;
    }

    if (newAnimRepIndex >= 0 && newAnimRepIndex != _animatingRepIndex) {
      // New rep — restart animation scaled to rep speed
      final speed = _animSpeedForRep(newAnimRepIndex);
      model.resetToStart();
      Future.delayed(const Duration(milliseconds: 50), () {
        model.play(speed: speed);
      });
    } else if (newAnimRepIndex < 0 && _animatingRepIndex >= 0) {
      // Left all rep windows — back to standing
      model.resetToStart();
    }
  }

  void _togglePlayback() {
    if (session.reps.isEmpty) return;
    setState(() {
      _isPlaying = !_isPlaying;
    });
    if (_isPlaying) {
      if (_progress >= 0.98) {
        _currentRepIndex = -1;
        _progress = 0.0;
        _animatingRepIndex = -1;
      }
      _startReplay();
    } else {
      _replayTimer?.cancel();
      _animatingRepIndex = -1;
      _modelKey.currentState?.resetToStart();
    }
  }

  void _startReplay() {
    final totalMs = session.totalDuration.inMilliseconds;
    if (totalMs <= 0) return;

    const tickMs = 50;
    _replayTimer?.cancel();
    _replayTimer = Timer.periodic(const Duration(milliseconds: tickMs), (_) {
      final increment = (tickMs * _playbackSpeed) / totalMs;
      final newProgress = (_progress + increment).clamp(0.0, 1.0);
      final newAnimRepIdx = _nearRepIndex(newProgress);

      _syncModelAnimation(newAnimRepIdx);

      setState(() {
        _progress = newProgress;
        _currentRepIndex = _repIndexAtProgress(newProgress);
        _animatingRepIndex = newAnimRepIdx;
      });

      if (newProgress >= 1.0) {
        _replayTimer?.cancel();
        _animatingRepIndex = -1;
        setState(() => _isPlaying = false);
        _modelKey.currentState?.resetToStart();
      }
    });
  }

  void _seekToPosition(double progressVal) {
    final newAnimRepIdx = _nearRepIndex(progressVal);
    _syncModelAnimation(newAnimRepIdx);
    setState(() {
      _progress = progressVal.clamp(0.0, 1.0);
      _currentRepIndex = _repIndexAtProgress(_progress);
      _animatingRepIndex = newAnimRepIdx;
    });
    if (_isPlaying) {
      _startReplay();
    }
  }

  void _seekToRep(int repNumber) {
    final repIdx = session.reps.indexWhere((r) => r.repNumber == repNumber);
    if (repIdx < 0) return;
    final totalMs = session.totalDuration.inMilliseconds;
    if (totalMs <= 0) return;
    final repMs = session.reps[repIdx].timestamp
        .difference(session.startTime)
        .inMilliseconds;
    _seekToPosition(repMs / totalMs);
  }

  RepData? get _currentRep =>
      _currentRepIndex >= 0 && _currentRepIndex < session.reps.length
          ? session.reps[_currentRepIndex]
          : null;

  Future<void> _syncToHealth() async {
    setState(() => _healthSyncing = true);
    final health = ref.read(healthServiceProvider);
    debugPrint('Health: manual sync — session.isComplete=${session.isComplete}, '
        'endTime=${session.endTime}');
    final success = await health.syncWorkout(session, force: true);
    if (mounted) {
      setState(() {
        _healthSyncing = false;
        _healthSynced = success;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Workout synced to ${Platform.isIOS ? "Apple Health" : "Health Connect"}'
                : 'Sync failed. Check debug console for details.',
          ),
        ),
      );
    }
  }

  String get _animationName {
    switch (session.exerciseType) {
      case ExerciseType.squats:
        return 'Squat';
      case ExerciseType.pushups:
        return 'Pushup';
      case ExerciseType.pullups:
        return 'Pullup';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () {
                      _replayTimer?.cancel();
                      ref.read(workoutProvider.notifier).reset();
                      Navigator.of(context).pop();
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Workout Review',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  // Manual health sync button
                  if (session.isComplete)
                    IconButton(
                      icon: _healthSyncing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white70,
                              ),
                            )
                          : Icon(
                              _healthSynced
                                  ? Icons.check_circle
                                  : Icons.monitor_heart_outlined,
                              color: _healthSynced
                                  ? Colors.greenAccent
                                  : Colors.white70,
                            ),
                      tooltip: Platform.isIOS
                          ? 'Sync to Apple Health'
                          : 'Sync to Health Connect',
                      onPressed:
                          _healthSyncing || _healthSynced ? null : _syncToHealth,
                    ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: session.exerciseType.color.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      session.exerciseType.label,
                      style: TextStyle(
                        color: session.exerciseType.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 3D Model Viewer
            Expanded(
              flex: 3,
              child: _buildModelSection(),
            ),

            // Playback controls + timeline
            _PlaybackControls(
              session: session,
              isPlaying: _isPlaying,
              progress: _progress,
              currentRepIndex: _currentRepIndex,
              playbackSpeed: _playbackSpeed,
              onTogglePlayback: _togglePlayback,
              onSeekToRep: _seekToRep,
              onSeekToPosition: _seekToPosition,
              onSpeedChanged: (speed) =>
                  setState(() => _playbackSpeed = speed),
            ),

            // Stats
            Expanded(
              flex: 3,
              child: SingleChildScrollView(
                child: StatsOverlay(session: session),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModelSection() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Single persistent 3D model — controlled via JS, never reloaded
          ControllableModelViewer(
            key: _modelKey,
            animationName: _animationName,
            fieldOfView: '45deg',
          ),

          // Rep count overlay
          Positioned(
            top: 12,
            right: 16,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.repeat,
                      color: session.exerciseType.color, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    '${session.totalReps} reps',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Current rep indicator during replay
          if (_currentRep != null && _isPlaying)
            Positioned(
              top: 12,
              left: 16,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Container(
                  key: ValueKey(_currentRep!.repNumber),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: session.exerciseType.color.withOpacity(0.85),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Rep #${_currentRep!.repNumber}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_currentRep!.peakAcceleration.toStringAsFixed(1)} m/s\u00B2',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Placeholder
          if (session.totalReps == 0)
            const Center(
              child: Text(
                'No reps recorded',
                style: TextStyle(color: Colors.white38, fontSize: 16),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlaybackControls extends StatelessWidget {
  final WorkoutSession session;
  final bool isPlaying;
  final double progress;
  final int currentRepIndex;
  final double playbackSpeed;
  final VoidCallback onTogglePlayback;
  final ValueChanged<int> onSeekToRep;
  final ValueChanged<double> onSeekToPosition;
  final ValueChanged<double> onSpeedChanged;

  const _PlaybackControls({
    required this.session,
    required this.isPlaying,
    required this.progress,
    required this.currentRepIndex,
    required this.playbackSpeed,
    required this.onTogglePlayback,
    required this.onSeekToRep,
    required this.onSeekToPosition,
    required this.onSpeedChanged,
  });

  @override
  Widget build(BuildContext context) {
    final totalMs = session.totalDuration.inMilliseconds;
    final currentMs = (progress * totalMs).round();
    final currentTime = Duration(milliseconds: currentMs);
    final totalTime = session.totalDuration;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              activeTrackColor: session.exerciseType.color,
              inactiveTrackColor: Colors.grey.shade800,
              thumbColor: session.exerciseType.color,
              overlayColor: session.exerciseType.color.withOpacity(0.2),
            ),
            child: Slider(
              value: progress,
              onChanged: (val) => onSeekToPosition(val),
            ),
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _formatTime(currentTime),
                style: TextStyle(
                    color: Colors.grey.shade400,
                    fontSize: 12,
                    fontFamily: 'monospace'),
              ),

              const SizedBox(width: 16),

              // Prev rep / go to start
              IconButton(
                icon: const Icon(Icons.skip_previous, color: Colors.white70),
                iconSize: 28,
                onPressed: currentRepIndex > 0
                    ? () => onSeekToRep(
                        session.reps[currentRepIndex - 1].repNumber)
                    : progress > 0
                        ? () => onSeekToPosition(0.0)
                        : null,
              ),

              // Play/Pause
              IconButton(
                icon: Icon(
                  isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  color: session.reps.isEmpty
                      ? Colors.grey.shade700
                      : session.exerciseType.color,
                ),
                iconSize: 44,
                onPressed: session.reps.isEmpty ? null : onTogglePlayback,
              ),

              // Next rep
              IconButton(
                icon: const Icon(Icons.skip_next, color: Colors.white70),
                iconSize: 28,
                onPressed: currentRepIndex < session.reps.length - 1
                    ? () => onSeekToRep(
                        session.reps[currentRepIndex + 1].repNumber)
                    : null,
              ),

              const SizedBox(width: 16),

              // Speed toggle
              GestureDetector(
                onTap: () {
                  const speeds = [0.5, 1.0, 2.0, 4.0];
                  final idx = speeds.indexOf(playbackSpeed);
                  final next = speeds[(idx + 1) % speeds.length];
                  onSpeedChanged(next);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade800,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${playbackSpeed}x',
                    style: TextStyle(
                        color: Colors.grey.shade300,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              Text(
                _formatTime(totalTime),
                style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                    fontFamily: 'monospace'),
              ),
            ],
          ),

          const SizedBox(height: 4),

          RepTimeline(
            session: session,
            onRepSelected: onSeekToRep,
            activeRepNumber:
                currentRepIndex >= 0 && currentRepIndex < session.reps.length
                    ? session.reps[currentRepIndex].repNumber
                    : null,
            progress: progress,
          ),
        ],
      ),
    );
  }

  String _formatTime(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
