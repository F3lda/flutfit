import 'package:flutter_tts/flutter_tts.dart';

import '../models/rep_data.dart';

/// Provides audio feedback during workouts via TTS.
class AudioFeedbackService {
  final FlutterTts _tts = FlutterTts();
  int? _targetReps;

  Future<void> init() async {
    await _tts.setLanguage('cs-CZ'); // Czech for exercise names
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    // Fallback to English if Czech is not available
    final languages = await _tts.getLanguages;
    if (languages is List && !languages.contains('cs-CZ')) {
      await _tts.setLanguage('en-US');
    }
  }

  set targetReps(int? value) => _targetReps = value;

  Future<void> announceCountdown(int seconds) async {
    await _tts.speak('$seconds');
  }

  Future<void> announceStart() async {
    await _tts.speak('Start!');
  }

  Future<void> announceRep(RepData rep) async {
    final count = rep.repNumber;

    // Always announce the number
    await _tts.speak('$count');

    // Milestone announcements
    if (_targetReps != null) {
      final remaining = _targetReps! - count;
      if (count == _targetReps! ~/ 2) {
        await Future.delayed(const Duration(milliseconds: 600));
        await _tts.speak('Halfway!');
      } else if (remaining == 5 && _targetReps! > 10) {
        await Future.delayed(const Duration(milliseconds: 600));
        await _tts.speak('Last 5!');
      } else if (remaining == 0) {
        await Future.delayed(const Duration(milliseconds: 600));
        await _tts.speak('Done! Great job!');
      }
    }

    // Encourage on slowdown (if rep took 50% longer than previous)
    if (rep.repNumber > 3 && rep.durationFromPrevious.inMilliseconds > 0) {
      // We'll let the provider handle pacing checks
    }
  }

  Future<void> announceEncouragement() async {
    await _tts.speak('Keep going!');
  }

  Future<void> announceFinish(int totalReps) async {
    await _tts.speak('Workout complete! $totalReps reps total.');
  }

  Future<void> stop() async {
    await _tts.stop();
  }

  void dispose() {
    _tts.stop();
  }
}
