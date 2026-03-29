import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../models/exercise_type.dart';
import '../models/rep_data.dart' as models;
import '../models/workout_session.dart' as models;

part 'app_database.g.dart';

// ── Tables ──────────────────────────────────────────────────────────────────

@DataClassName('WorkoutSessionRow')
class WorkoutSessions extends Table {
  TextColumn get id => text()();
  IntColumn get exerciseType => intEnum<ExerciseType>()();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  IntColumn get targetReps => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('RepDataRow')
class RepDatas extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionId =>
      text().references(WorkoutSessions, #id)();
  IntColumn get repNumber => integer()();
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get durationFromPreviousMs => integer()();
  RealColumn get peakAcceleration => real()();
}

// ── Database ────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [WorkoutSessions, RepDatas])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  // ── Workout CRUD ──────────────────────────────────────────────────────

  Future<void> insertSession(models.WorkoutSession session) async {
    await into(workoutSessions).insert(WorkoutSessionsCompanion.insert(
      id: session.id,
      exerciseType: session.exerciseType,
      startTime: session.startTime,
      endTime: Value(session.endTime),
      targetReps: Value(session.targetReps),
    ));
  }

  Future<void> updateSessionEnd(String sessionId, DateTime endTime) async {
    await (update(workoutSessions)..where((t) => t.id.equals(sessionId)))
        .write(WorkoutSessionsCompanion(endTime: Value(endTime)));
  }

  Future<void> insertRep(String sessionId, models.RepData rep) async {
    await into(repDatas).insert(RepDatasCompanion.insert(
      sessionId: sessionId,
      repNumber: rep.repNumber,
      timestamp: rep.timestamp,
      durationFromPreviousMs: rep.durationFromPrevious.inMilliseconds,
      peakAcceleration: rep.peakAcceleration,
    ));
  }

  Future<List<models.WorkoutSession>> getAllSessions() async {
    final rows = await (select(workoutSessions)
          ..orderBy([(t) => OrderingTerm.desc(t.startTime)]))
        .get();

    final sessions = <models.WorkoutSession>[];
    for (final row in rows) {
      final reps = await _getRepsForSession(row.id);
      sessions.add(models.WorkoutSession(
        id: row.id,
        exerciseType: row.exerciseType,
        startTime: row.startTime,
        endTime: row.endTime,
        targetReps: row.targetReps,
        reps: reps,
      ));
    }
    return sessions;
  }

  Future<models.WorkoutSession?> getSession(String sessionId) async {
    final row = await (select(workoutSessions)
          ..where((t) => t.id.equals(sessionId)))
        .getSingleOrNull();
    if (row == null) return null;

    final reps = await _getRepsForSession(sessionId);
    return models.WorkoutSession(
      id: row.id,
      exerciseType: row.exerciseType,
      startTime: row.startTime,
      endTime: row.endTime,
      targetReps: row.targetReps,
      reps: reps,
    );
  }

  Future<List<models.RepData>> _getRepsForSession(String sessionId) async {
    final rows = await (select(repDatas)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.repNumber)]))
        .get();
    return rows
        .map((r) => models.RepData(
              repNumber: r.repNumber,
              timestamp: r.timestamp,
              durationFromPrevious:
                  Duration(milliseconds: r.durationFromPreviousMs),
              peakAcceleration: r.peakAcceleration,
            ))
        .toList();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'flutfit.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
