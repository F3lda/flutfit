# FlutFit — Technical Documentation

## Table of Contents

1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Models](#models)
4. [Services](#services)
5. [State Management](#state-management)
6. [Database](#database)
7. [Screens](#screens)
8. [Widgets](#widgets)
9. [3D Model & Animations](#3d-model--animations)
10. [Build & Development](#build--development)

---

## Overview

FlutFit is a Flutter fitness application that uses the phone's IMU (accelerometer) sensors to count exercise repetitions while the phone is in the user's pocket. It provides real-time audio feedback via text-to-speech and a 3D animated post-workout review.

**Supported exercises:** Squats (Dřepy), Push-ups (Kliky), Pull-ups (Shyby)

**Key capabilities:**
- Accelerometer-based rep counting with gravity calibration
- Real-time TTS audio feedback with milestone announcements
- 3D animated workout review with timeline scrubbing
- Exercise learning mode with animated 3D demonstrations
- Persistent workout history with SQLite
- Persistent user preferences (target reps) with SharedPreferences
- Fully offline — no network required

---

## Architecture

The app follows a layered architecture:

```
┌─────────────────────────────────────┐
│             Screens (UI)            │
├─────────────────────────────────────┤
│         Widgets (Reusable UI)       │
├─────────────────────────────────────┤
│      Providers (State Management)   │
├─────────────────────────────────────┤
│    Services (Business Logic)        │
├─────────────────────────────────────┤
│   Database / Models (Data Layer)    │
└─────────────────────────────────────┘
```

**State management** is handled by Riverpod with `StateNotifier` for the workout lifecycle and `FutureProvider` for async data (history).

**Dependency injection** is done via Riverpod providers — services are created as singletons and injected where needed.

**Orientation** is locked to portrait mode in `main.dart` to ensure consistent sensor axis mapping across devices.

---

## Models

### ExerciseType (`lib/models/exercise_type.dart`)

An enum defining the three supported exercises. Each value carries:

| Property        | Description                                      |
|-----------------|--------------------------------------------------|
| `label`         | Czech display name (e.g., "Dřepy")               |
| `subtitle`      | English name (e.g., "Squats")                    |
| `icon`          | Material icon                                    |
| `color`         | Theme color (green, blue, orange)                |
| `description`   | Form tips shown in the learn screen              |
| `dominantAxis`  | Primary accelerometer axis for detection (X/Z)   |

### RepData (`lib/models/rep_data.dart`)

Represents a single detected repetition:

| Field                  | Type       | Description                              |
|------------------------|------------|------------------------------------------|
| `repNumber`            | `int`      | 1-based sequential counter               |
| `timestamp`            | `DateTime` | When the rep was detected                |
| `durationFromPrevious` | `Duration` | Time since previous rep (zero for first) |
| `peakAcceleration`     | `double`   | Maximum acceleration during rep (m/s²)   |

The `paceRelativeTo(Duration avgDuration)` method returns a `RepPace` enum:
- `consistent` — within 15% of average
- `slowing` — 15–40% slower than average
- `significantlySlower` — more than 40% slower

### WorkoutSession (`lib/models/workout_session.dart`)

Represents a complete workout session:

| Field          | Type             | Description                     |
|----------------|------------------|---------------------------------|
| `id`           | `String`         | UUID                            |
| `exerciseType` | `ExerciseType`   | Which exercise                  |
| `startTime`    | `DateTime`       | Session start                   |
| `endTime`      | `DateTime?`      | Session end (null if active)    |
| `reps`         | `List<RepData>`  | All detected reps               |
| `targetReps`   | `int?`           | Optional goal                   |

**Computed properties:** `totalDuration`, `totalReps`, `averageRepDuration`, `fastestRep`, `slowestRep`, `averagePeakAcceleration`, `isComplete`.

---

## Services

### SensorService (`lib/services/sensor_service.dart`)

Provides a stream of filtered accelerometer readings.

- **Sampling rate:** ~50 Hz (20 ms interval)
- **Gravity calibration:** Collects 100 samples (~2 seconds) while user stands still; averages them to establish the gravity baseline vector
- **Low-pass filter:** Alpha = 0.5; applied per-axis to smooth noise; gravity vector is subtracted to isolate motion
- **Debug properties:** `debugRawMagnitude`, `debugFilteredMagnitude`, `debugSampleCount` — displayed on the active workout screen for diagnostics

### RepDetector (`lib/services/rep_detector.dart`)

Implements threshold-based peak detection on the filtered accelerometer stream.

**Algorithm:**
1. Calculate magnitude of the acceleration vector
2. When magnitude crosses above the threshold, begin tracking the peak
3. When magnitude drops below the threshold, the peak cycle is complete
4. Apply debounce check (minimum time since last detected rep)
5. If valid, emit a `RepData` event via stream

**Per-exercise configuration:**

| Exercise  | Threshold (m/s²) | Debounce | Notes                              |
|-----------|-------------------|----------|------------------------------------|
| Squats    | 1.2               | 800 ms   | Vertical motion, phone in pocket   |
| Push-ups  | 1.0               | 700 ms   | Forward/back tilt + vertical       |
| Pull-ups  | 1.2               | 900 ms   | Vertical motion, inverted phone    |

### AudioFeedbackService (`lib/services/audio_feedback_service.dart`)

Text-to-speech announcements during workouts.

- **Language:** Czech (cs-CZ) with English fallback
- **Speech rate:** 0.5x
- **Announcements:**
  - Countdown: "3", "2", "1"
  - Start: "Start!"
  - Each rep: announces rep number
  - Milestone at halfway point (if target set)
  - "Last 5!" when 5 reps remaining
  - "Done! Great job!" when target reached
  - Finish: "Workout complete! X reps total."

### WorkoutLogger (`lib/services/workout_logger.dart`)

Thin wrapper around the database for workout persistence.

- `startSession(session)` — inserts a new session record
- `logRep(sessionId, repData)` — inserts an individual rep record
- `endSession(sessionId, endTime)` — updates the session's end time
- `getAllSessions()` — fetches all sessions with their reps, ordered by start time
- `getSession(id)` — fetches a single session with reps

---

## State Management

### Providers (`lib/providers/providers.dart`)

#### Singleton providers

| Provider                | Type                       | Description                     |
|-------------------------|----------------------------|---------------------------------|
| `databaseProvider`      | `AppDatabase`              | SQLite database instance        |
| `workoutLoggerProvider` | `WorkoutLogger`            | Database persistence service    |
| `sensorServiceProvider` | `SensorService`            | Accelerometer stream            |
| `audioFeedbackProvider` | `AudioFeedbackService`     | TTS service                     |

#### WorkoutPhase enum

```
idle → countdown → calibrating → active → finished
```

#### WorkoutState

Immutable state class holding:
- `phase` — current workout phase
- `session` — active `WorkoutSession` (null when idle)
- `countdownValue` — 3, 2, 1 during countdown
- `reps` — list of detected `RepData`

#### WorkoutNotifier

`StateNotifier<WorkoutState>` that orchestrates the full workout lifecycle:

1. **`startWorkout(ExerciseType, {int? targetReps})`** — transitions to countdown phase, starts 3-2-1 timer
2. **Calibration** — collects 100 accelerometer samples to measure gravity baseline
3. **Active tracking** — subscribes to `RepDetector` stream, logs each rep, announces via TTS, auto-stops at target
4. **`stopWorkout()`** — finalizes session, announces total, transitions to finished phase
5. **`reset()`** — returns to idle state

#### workoutHistoryProvider

`FutureProvider<List<WorkoutSession>>` that fetches all past sessions from the database.

---

## Database

### Schema (`lib/database/app_database.dart`)

Uses Drift (SQLite) ORM with two tables:

**WorkoutSessions:**

| Column        | Type      | Constraints     |
|---------------|-----------|-----------------|
| `id`          | `text`    | Primary key     |
| `exerciseType`| `integer` | Enum index      |
| `startTime`   | `dateTime`| Not null        |
| `endTime`     | `dateTime`| Nullable        |
| `targetReps`  | `integer` | Nullable        |

**RepDatas:**

| Column                   | Type      | Constraints                        |
|--------------------------|-----------|------------------------------------|
| `id`                     | `integer` | Auto-increment primary key         |
| `sessionId`              | `text`    | Foreign key → WorkoutSessions.id   |
| `repNumber`              | `integer` | Not null                           |
| `timestamp`              | `dateTime`| Not null                           |
| `durationFromPreviousMs` | `integer` | Not null                           |
| `peakAcceleration`       | `real`    | Not null                           |

**Database file location:** `<app_documents_directory>/flutfit.sqlite`

### User Preferences

Target reps are persisted using `shared_preferences` with the key `target_reps`. The value is saved on each change and restored when the exercise selection screen opens.

---

## Screens

### ExerciseSelectionScreen (`lib/screens/exercise_selection_screen.dart`)

The main menu and entry point of the app.

- Displays three exercise cards in a scrollable list
- Optional target reps text field (persisted via SharedPreferences)
- Navigation to Learn Exercises and Workout History via app bar icons
- "Start Workout" button (disabled until an exercise is selected)

### WorkoutActiveScreen (`lib/screens/workout_active_screen.dart`)

The live workout display. Transitions through phases:

1. **Countdown** — large animated 3-2-1 numbers with scale effect
2. **Calibrating** — spinner with "Stand still for a moment" message
3. **Active** — large rep counter, optional progress bar (when target set), sensor debug readout
4. **Finished** — auto-navigates to WorkoutReviewScreen

Features:
- Wakelock enabled (screen stays on)
- Black background (battery saving on OLED)
- Stop button and double-tap to stop
- Sensor debug info: sample count, raw/filtered magnitude, threshold

### WorkoutReviewScreen (`lib/screens/workout_review_screen.dart`)

Post-workout 3D replay and analysis.

**Sections:**
1. **3D Model Viewer** — animated humanoid replaying each rep synced to actual timing
2. **Playback controls** — play/pause, skip prev/next rep, seek slider, speed toggle (0.5x, 1x, 2x, 4x)
3. **Rep Timeline** — visual scrubber with color-coded rep markers (by pace)
4. **Stats Overlay** — total reps, duration, avg time/rep, avg intensity, fastest/slowest rep, tempo graph

The animation playback is synchronized to actual rep durations — each rep triggers the 3D animation scaled to match the real time it took.

### ExerciseLearnScreen (`lib/screens/exercise_learn_screen.dart`)

Educational 3D animation viewer for learning proper exercise form.

- Tab selector for each exercise (with color-coded highlight)
- 3D model viewer with the selected exercise animation
- Playback controls: play/pause, loop toggle, speed control (0.25x–2x)
- Exercise description card with form tips
- Resets animation when switching exercises

### WorkoutHistoryScreen (`lib/screens/workout_history_screen.dart`)

Browsable list of all past workouts.

- Cards show: exercise icon/name, date/time, total reps, duration
- Tap any card to open WorkoutReviewScreen for that session
- Empty state message when no workouts exist
- Sorted newest-first

---

## Widgets

### ControllableModelViewer (`lib/widgets/controllable_model_viewer.dart`)

Wrapper around `model_viewer_plus` that exposes programmatic animation control via JavaScript injection through the underlying `WebViewController`.

**Public methods:**
- `play({double speed})` — plays the animation once at the given speed; internally polls to pause at the end
- `pause()` — pauses at the current frame
- `resetToStart()` — resets to frame 0 and pauses (standing pose)

Uses a single persistent WebView instance — no reloads needed when switching animations.

### ExerciseCard (`lib/widgets/exercise_card.dart`)

Animated selection card displaying an exercise with icon, label, subtitle, description preview, and selection checkmark.

### RepTimeline (`lib/widgets/rep_timeline.dart`)

Visual timeline scrubber for the review screen.

- Rep markers color-coded by pace: green (consistent), orange (slowing), red (significantly slower)
- Selected rep highlighted with larger size and glow effect
- Playback progress fill bar
- Clickable markers to seek to specific reps

### StatsOverlay (`lib/widgets/stats_overlay.dart`)

Post-workout statistics display with two parts:

1. **Stats grid** — total reps, duration, avg time/rep, avg intensity, fastest/slowest rep
2. **Tempo graph** — `CustomPaint` line chart showing rep duration over time (fatigue curve), normalized to min/max durations

---

## 3D Model & Animations

The app uses a GLB (binary glTF) humanoid model located at `assets/models/humanoid.glb`.

The model contains three embedded animations:
- `Squat` — squat movement
- `Pushup` — push-up movement
- `Pullup` — pull-up movement

The 3D model is rendered using the `model_viewer_plus` Flutter package, which uses a WebView with Google's `<model-viewer>` web component. Animation control is done via JavaScript injection.

### Source

The 3D humanoid model is based on the [3D Human Model](https://github.com/hmthanh/3d-human-model/) project by Thanh Hoang-Minh, which provides GLB-format humanoid models built with Three.js and Wolf3D components.

---

## Build & Development

### Prerequisites

- Flutter SDK >= 3.2.0, < 4.0.0
- Dart SDK (bundled with Flutter)

### Setup

```bash
# Install dependencies
flutter pub get

# Generate Drift database code and Riverpod providers
dart run build_runner build --delete-conflicting-outputs

# Run on connected device
flutter run
```

### Dependencies

**Runtime:**

| Package                 | Version    | Purpose                          |
|-------------------------|------------|----------------------------------|
| `flutter_riverpod`      | ^2.6.1     | State management                 |
| `riverpod_annotation`   | ^2.6.1     | Riverpod annotations             |
| `sensors_plus`          | ^6.1.1     | Accelerometer access             |
| `flutter_tts`           | ^4.2.0     | Text-to-speech                   |
| `drift`                 | ^2.22.1    | SQLite ORM                       |
| `sqlite3_flutter_libs`  | ^0.5.28    | SQLite native libraries          |
| `path_provider`         | ^2.1.5     | File system paths                |
| `path`                  | 1.9.0      | Path manipulation                |
| `model_viewer_plus`     | ^1.8.1     | 3D model rendering (WebGL)       |
| `shared_preferences`    | ^2.3.4     | Key-value persistence            |
| `uuid`                  | ^4.5.1     | Session ID generation            |
| `intl`                  | ^0.19.0    | Date formatting                  |
| `wakelock_plus`         | ^1.2.10    | Prevent screen sleep             |

**Dev:**

| Package              | Version    | Purpose                     |
|----------------------|------------|-----------------------------|
| `flutter_lints`      | ^5.0.0     | Lint rules                  |
| `drift_dev`          | ^2.22.1    | Drift code generation       |
| `build_runner`       | ^2.4.13    | Code generation runner      |
| `riverpod_generator` | ^2.6.2     | Riverpod code generation    |
| `riverpod_lint`      | ^2.6.2     | Riverpod lint rules         |

### Notes

- Portrait orientation is locked for consistent sensor axis mapping
- Screen stays on during workout via `wakelock_plus`; black background saves battery on OLED screens
- The gravity calibration phase collects 100 accelerometer samples (~2 seconds)
- Rep detection debounce ranges from 700–900 ms depending on exercise type
- Audio uses Czech (cs-CZ) language with English fallback at 0.5x speech rate
