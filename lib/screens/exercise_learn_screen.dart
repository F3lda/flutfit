import 'package:flutter/material.dart';

import '../models/exercise_type.dart';
import '../widgets/controllable_model_viewer.dart';

class ExerciseLearnScreen extends StatefulWidget {
  const ExerciseLearnScreen({super.key});

  @override
  State<ExerciseLearnScreen> createState() => _ExerciseLearnScreenState();
}

class _ExerciseLearnScreenState extends State<ExerciseLearnScreen> {
  ExerciseType _selected = ExerciseType.squats;
  bool _isPlaying = false;
  double _speed = 1.0;
  bool _looping = true;

  /// Incremented every time a new playback session starts, so that previous
  /// _loopCheck chains detect they are stale and stop.
  int _playGeneration = 0;

  final _modelKey = GlobalKey<ControllableModelViewerState>();

  String get _animationName {
    switch (_selected) {
      case ExerciseType.squats:
        return 'Squat';
      case ExerciseType.pushups:
        return 'Pushup';
      case ExerciseType.pullups:
        return 'Pullup';
    }
  }

  void _play() {
    _playGeneration++;
    _modelKey.currentState?.play(speed: _speed);
    setState(() => _isPlaying = true);

    if (_looping) {
      _startLoopPolling();
    } else {
      _waitForAnimationEnd();
    }
  }

  void _pause() {
    _playGeneration++;
    _modelKey.currentState?.pause();
    setState(() => _isPlaying = false);
  }

  void _togglePlayback() {
    if (_isPlaying) {
      _pause();
    } else {
      _play();
    }
  }

  /// When looping is off, wait for the animation to finish and reset the
  /// play button back to the play icon.
  void _waitForAnimationEnd() {
    final gen = _playGeneration;
    final durationMs = (2000 / _speed).round();
    Future.delayed(Duration(milliseconds: durationMs + 200), () {
      if (!mounted || _playGeneration != gen) return;
      setState(() => _isPlaying = false);
    });
  }

  /// Poll to restart animation when it ends (for looping).
  void _startLoopPolling() {
    final gen = _playGeneration;
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted || !_isPlaying || !_looping) return;
      if (_playGeneration != gen) return;
      _loopCheck(gen);
    });
  }

  void _loopCheck(int gen) async {
    // Wait for approximately the animation duration, then replay
    final durationMs = (2000 / _speed).round();
    await Future.delayed(Duration(milliseconds: durationMs + 200));
    if (!mounted || !_isPlaying || !_looping) return;
    if (_playGeneration != gen) return;
    _modelKey.currentState?.play(speed: _speed);
    _loopCheck(gen);
  }

  void _selectExercise(ExerciseType exercise) {
    if (_selected == exercise) return;
    _playGeneration++;
    setState(() {
      _selected = exercise;
      _isPlaying = false;
    });
    _modelKey.currentState?.resetToStart();
  }

  void _cycleSpeed() {
    const speeds = [0.25, 0.5, 1.0, 1.5, 2.0];
    final idx = speeds.indexOf(_speed);
    final next = speeds[(idx + 1) % speeds.length];
    setState(() => _speed = next);
    if (_isPlaying) {
      _play();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A2E),
        foregroundColor: Colors.white,
        title: const Text('Learn Exercises'),
        elevation: 0,
      ),
      body: SafeArea(
        top: false, // AppBar handles top
        child: Column(
        children: [
          // Exercise selector tabs
          _buildExerciseTabs(),

          // 3D Model viewer
          Expanded(child: _buildModelSection()),

          // Exercise description
          _buildDescription(),

          // Playback controls
          _buildControls(),

          const SizedBox(height: 8),
        ],
      ),
      ),
    );
  }

  Widget _buildExerciseTabs() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: ExerciseType.values.map((ex) {
          final isActive = _selected == ex;
          return Expanded(
            child: GestureDetector(
              onTap: () => _selectExercise(ex),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: isActive
                      ? ex.color.withOpacity(0.25)
                      : Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive ? ex.color : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ex.icon,
                      color: isActive ? ex.color : Colors.grey.shade500,
                      size: 24,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ex.subtitle,
                      style: TextStyle(
                        color: isActive ? ex.color : Colors.grey.shade500,
                        fontSize: 12,
                        fontWeight:
                            isActive ? FontWeight.w600 : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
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
          ControllableModelViewer(
            key: _modelKey,
            animationName: _animationName,
            fieldOfView: '45deg',
          ),
          // Exercise label overlay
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
                  Icon(_selected.icon, color: _selected.color, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    _selected.subtitle,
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
        ],
      ),
    );
  }

  Widget _buildDescription() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: _selected.color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _selected.description,
              style: TextStyle(
                color: Colors.grey.shade300,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Loop toggle
          IconButton(
            icon: Icon(
              _looping ? Icons.repeat_on : Icons.repeat,
              color: _looping ? _selected.color : Colors.grey.shade500,
            ),
            iconSize: 28,
            onPressed: () {
              setState(() => _looping = !_looping);
              if (!_looping && _isPlaying) {
                _waitForAnimationEnd();
              }
            },
            tooltip: _looping ? 'Loop on' : 'Loop off',
          ),

          const SizedBox(width: 16),

          // Play/Pause
          IconButton(
            icon: Icon(
              _isPlaying
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_filled,
              color: _selected.color,
            ),
            iconSize: 56,
            onPressed: _togglePlayback,
          ),

          const SizedBox(width: 16),

          // Speed toggle
          GestureDetector(
            onTap: _cycleSpeed,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${_speed}x',
                style: TextStyle(
                  color: Colors.grey.shade300,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
