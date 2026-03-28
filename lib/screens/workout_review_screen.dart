import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../models/exercise_type.dart';
import '../models/rep_data.dart';
import '../models/workout_session.dart';
import '../providers/providers.dart';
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
  bool _isPlaying = false;
  int _currentRepIndex = -1;
  double _progress = 0.0;
  Timer? _replayTimer;
  double _playbackSpeed = 1.0;
  bool _nearRep = false;

  WorkoutSession get session => widget.session;

  @override
  void dispose() {
    _replayTimer?.cancel();
    super.dispose();
  }

  /// Check if current timeline position is within a window around any rep.
  bool _isNearAnyRep(double progressVal) {
    if (session.reps.isEmpty) return false;
    final totalMs = session.totalDuration.inMilliseconds;
    if (totalMs <= 0) return false;
    final currentMs = progressVal * totalMs;

    // Window: 1 second before to 1 second after a rep
    const windowMs = 1000;
    for (final rep in session.reps) {
      final repMs =
          rep.timestamp.difference(session.startTime).inMilliseconds;
      if ((currentMs - repMs).abs() < windowMs) return true;
    }
    return false;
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

  void _togglePlayback() {
    if (session.reps.isEmpty) return;
    setState(() {
      _isPlaying = !_isPlaying;
    });
    if (_isPlaying) {
      // If at or near end, restart from beginning
      if (_progress >= 0.98) {
        _currentRepIndex = -1;
        _progress = 0.0;
        _nearRep = false;
      }
      _startReplay();
    } else {
      _replayTimer?.cancel();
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

      setState(() {
        _progress = newProgress;
        _currentRepIndex = _repIndexAtProgress(newProgress);
        _nearRep = _isNearAnyRep(newProgress);
      });

      if (newProgress >= 1.0) {
        _replayTimer?.cancel();
        setState(() {
          _isPlaying = false;
          _nearRep = false;
        });
      }
    });
  }

  void _seekToPosition(double progressVal) {
    setState(() {
      _progress = progressVal.clamp(0.0, 1.0);
      _currentRepIndex = _repIndexAtProgress(_progress);
      _nearRep = _isNearAnyRep(_progress);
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
                      Navigator.of(context).popUntil((r) => r.isFirst);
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
              child: _ModelViewerSection(
                session: session,
                currentRep: _currentRep,
                currentRepIndex: _currentRepIndex,
                isPlaying: _isPlaying,
                nearRep: _nearRep,
              ),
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
          // Progress bar — seeks to exact position, not just rep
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

          // Controls row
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

              // Prev rep
              IconButton(
                icon: const Icon(Icons.skip_previous, color: Colors.white70),
                iconSize: 28,
                onPressed: currentRepIndex > 0
                    ? () => onSeekToRep(
                        session.reps[currentRepIndex - 1].repNumber)
                    : currentRepIndex == 0 || progress > 0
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

class _ModelViewerSection extends StatelessWidget {
  final WorkoutSession session;
  final RepData? currentRep;
  final int currentRepIndex;
  final bool isPlaying;
  final bool nearRep;

  const _ModelViewerSection({
    required this.session,
    required this.currentRep,
    required this.currentRepIndex,
    required this.isPlaying,
    required this.nearRep,
  });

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
    // Determine if the model should be animating:
    // - Always animate if not in playback mode (idle browsing)
    // - During playback, only animate near rep points
    final shouldAnimate = !isPlaying || nearRep;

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
          // 3D Model — use Key to force rebuild only when animation
          // state actually changes (avoids constant WebView reloads)
          KeyedSubtree(
            key: ValueKey('model_anim_$shouldAnimate'),
            child: ModelViewer(
              src: 'assets/models/humanoid.glb',
              alt: '3D exercise figure',
              autoPlay: shouldAnimate,
              autoRotate: !isPlaying,
              cameraControls: true,
              backgroundColor: const Color(0xFF16213E),
              animationName: _animationName,
            ),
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
          if (currentRep != null)
            Positioned(
              top: 12,
              left: 16,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Container(
                  key: ValueKey(currentRep!.repNumber),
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
                        'Rep #${currentRep!.repNumber}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${currentRep!.peakAcceleration.toStringAsFixed(1)} m/s\u00B2',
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

          // "Resting" indicator between reps during playback
          if (isPlaying && !nearRep)
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Resting...',
                  style: TextStyle(color: Colors.white38, fontSize: 14),
                ),
              ),
            ),

          // Placeholder hint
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
