# FlutFit

A Flutter fitness XR app that counts exercise repetitions using the phone's IMU sensors while the phone is in the user's pocket. Audio feedback is delivered through headphones in real-time. After the workout, a 3D post-workout review shows an animated figure replaying the exercise with stats and timeline.

## Features

- **Exercise Selection** — Choose between Squats (Dřepy), Push-ups (Kliky), or Pull-ups (Shyby)
- **IMU Rep Counting** — Threshold-based peak detection on accelerometer data (~50 Hz)
- **Audio Feedback** — TTS announces rep count, milestones, and encouragement via headphones
- **3D Post-Workout Review** — Animated humanoid model with timeline scrubbing and stats overlay
- **Local Persistence** — Workout history stored with Drift (SQLite)

## Tech Stack

| Component | Technology |
|-----------|-----------|
| Framework | Flutter / Dart |
| State management | Riverpod |
| Sensors | `sensors_plus` |
| Audio | `flutter_tts` |
| Local DB | Drift (SQLite) |
| 3D rendering | `model_viewer_plus` |

## Getting Started

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs  # Generate Drift code
flutter run
```

## Project Structure

```
lib/
├── main.dart
├── models/          # ExerciseType, RepData, WorkoutSession
├── services/        # SensorService, RepDetector, AudioFeedback, WorkoutLogger
├── providers/       # Riverpod state management
├── screens/         # Selection, Active Workout, Review
├── widgets/         # ExerciseCard, RepTimeline, StatsOverlay
└── database/        # Drift schema & DB operations
```

## 3D Models

Place `.glb` model files in `assets/models/`. The app expects at minimum a `humanoid.glb` with exercise animations.

## Notes

- The app calibrates the gravity vector during a 2-second countdown before workout starts
- Screen stays on during workout via `wakelock_plus`, background is black to save battery
- Rep detection uses debounce (0.5-0.9s depending on exercise) to avoid double-counting
- Portrait orientation is locked for consistent sensor axis mapping
