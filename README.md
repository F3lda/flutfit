# FlutFit

A Flutter fitness app that counts exercise repetitions using the phone's IMU sensors while the phone is in the user's pocket. Audio feedback is delivered through headphones in real-time. After the workout, a 3D post-workout review shows an animated figure replaying the exercise with stats and timeline.

[![YouTube Demo](https://img.shields.io/badge/YouTube-Demo-red?logo=youtube)](https://www.youtube.com/shorts/1wFL69tdhK4)

## Features

- **Exercise Selection** — Choose between Squats (Dřepy), Push-ups (Kliky), or Pull-ups (Shyby)
- **IMU Rep Counting** — Threshold-based peak detection on accelerometer data (~50 Hz)
- **Gravity Calibration** — 2-second standing baseline subtraction to isolate motion from gravity
- **Audio Feedback** — TTS announces rep count, milestones, and encouragement via headphones (Czech with English fallback)
- **Target Reps** — Optional goal with milestone announcements (halfway, last 5, done); persisted across app restarts
- **3D Post-Workout Review** — Animated humanoid model synced to actual rep timing, with timeline scrubbing, playback speed control, and stats overlay
- **Learn Exercises** — Interactive 3D animation viewer with speed control and looping for learning proper form
- **Fatigue Analysis** — Tempo graph showing rep duration over time to visualize performance decline
- **Workout History** — Browse past workouts and replay any session with full 3D review
- **Local Persistence** — All workout data stored locally with Drift (SQLite); user preferences via SharedPreferences
- **Health Integration** — Sync workouts to Apple Health (iOS) and Google Health Connect (Android); auto-sync toggle and manual sync button on the review screen
- **Offline** — Fully offline, no network required

## Tech Stack

| Component          | Technology                    |
|--------------------|-------------------------------|
| Framework          | Flutter / Dart                |
| State management   | Riverpod                      |
| Sensors            | `sensors_plus`                |
| Audio              | `flutter_tts`                 |
| Local DB           | Drift (SQLite)                |
| Preferences        | `shared_preferences`          |
| 3D rendering       | `model_viewer_plus`           |
| Health integration | `health` (HealthKit / Health Connect) |
| Screen wakelock    | `wakelock_plus`               |

## Getting Started

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs  # Generate Drift & Riverpod code
flutter run
```

## Project Structure

```
lib/
├── main.dart                  # App entry point, theme, orientation lock
├── models/
│   ├── exercise_type.dart     # ExerciseType enum with detection config
│   ├── rep_data.dart          # Individual rep data (timing, acceleration, pace)
│   └── workout_session.dart   # Workout session with computed stats
├── services/
│   ├── sensor_service.dart    # Accelerometer stream with gravity calibration
│   ├── rep_detector.dart      # Peak detection algorithm for rep counting
│   ├── audio_feedback_service.dart  # TTS announcements & milestones
│   ├── health_service.dart    # Apple Health / Google Health Connect sync
│   └── workout_logger.dart    # Database persistence wrapper
├── providers/
│   └── providers.dart         # Riverpod state management (WorkoutNotifier)
├── screens/
│   ├── exercise_selection_screen.dart  # Main menu & exercise picker
│   ├── workout_active_screen.dart      # Live workout with countdown & calibration
│   ├── workout_review_screen.dart      # 3D replay with timeline & stats
│   ├── exercise_learn_screen.dart      # Learn exercise animations
│   └── workout_history_screen.dart     # Past workouts list
├── widgets/
│   ├── exercise_card.dart              # Exercise selection card
│   ├── controllable_model_viewer.dart  # 3D model playback controller
│   ├── rep_timeline.dart               # Timeline scrubber with pace colors
│   └── stats_overlay.dart              # Stats grid & fatigue tempo graph
└── database/
    ├── app_database.dart      # Drift schema & CRUD operations
    └── app_database.g.dart    # Generated Drift code
```

## Workout Flow

1. **Select exercise** and optionally set a target rep count
2. **3-2-1 countdown** with audio announcements
3. **Calibration** — stand still for ~2 seconds while gravity baseline is measured
4. **Active workout** — phone goes in pocket; reps are counted via accelerometer and announced via TTS
5. **Auto-stop** when target reached (or manual stop)
6. **3D Review** — animated humanoid replays each rep at actual tempo, with timeline scrubbing and stats
7. **Health sync** — optionally sync the workout to Apple Health / Google Health Connect (auto or manual)

## Rep Detection

Each exercise has tuned detection parameters:

| Exercise  | Threshold (m/s²) | Debounce | Primary Axis |
|-----------|-------------------|----------|--------------|
| Squats    | 1.2               | 800 ms   | Z            |
| Push-ups  | 1.0               | 700 ms   | X            |
| Pull-ups  | 1.2               | 900 ms   | Z            |

The sensor service applies a low-pass filter (alpha = 0.5) and subtracts the calibrated gravity vector to isolate body motion.

## 3D Model

The app uses a GLB humanoid model (`assets/models/humanoid.glb`) with embedded exercise animations (Squat, Pushup, Pullup). The 3D model is based on the [3D Human Model](https://github.com/hmthanh/3d-human-model/) project by Thanh Hoang-Minh.

## Health Integration

FlutFit can sync completed workouts to **Apple Health** (iOS) and **Google Health Connect** (Android) as strength-training sessions with estimated calorie burn.

- **Auto-sync** — Enable the toggle on the main screen; every completed workout is synced automatically
- **Manual sync** — Tap the heart icon in the workout review header to sync a single session on demand

### Platform Setup

**Android:**
- Requires Health Connect app installed on the device
- `minSdk` is set to 26
- `MainActivity` extends `FlutterFragmentActivity` (required for Health Connect's permission dialog)

**iOS:**
- HealthKit entitlement and usage descriptions are pre-configured
- Permission prompt appears on first sync

## Notes

- Portrait orientation is locked for consistent sensor axis mapping
- Screen stays on during workout via `wakelock_plus`; black background saves battery
- Rep pace is color-coded: green (consistent), orange (slowing), red (significantly slower)
- Audio feedback uses Czech (cs-CZ) language with English fallback
