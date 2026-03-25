import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../models/audit_log.dart';
import '../models/exercise_type.dart';
import '../models/rep_data.dart';
import '../models/workout_session.dart';

part 'app_database.g.dart';

// ── Tables ──────────────────────────────────────────────────────────────────

class WorkoutSessions extends Table {
  TextColumn get id => text()();
  IntColumn get exerciseType => intEnum<ExerciseType>()();
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime().nullable()();
  IntColumn get targetReps => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class RepDatas extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sessionId =>
      text().references(WorkoutSessions, #id)();
  IntColumn get repNumber => integer()();
  DateTimeColumn get timestamp => dateTime()();
  IntColumn get durationFromPreviousMs => integer()();
  RealColumn get peakAcceleration => real()();
}

class AuditLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get actor => text().withDefault(const Constant('device_user'))();
  TextColumn get action => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get details => text().nullable()();
}

// ── Database ────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [WorkoutSessions, RepDatas, AuditLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(auditLogs);
          }
        },
      );

  // ── Audit helper ─────────────────────────────────────────────────────

  Future<void> _log({
    required String action,
    required String entityType,
    required String entityId,
    String actor = 'device_user',
    String? details,
  }) async {
    await into(auditLogs).insert(AuditLogsCompanion.insert(
      timestamp: DateTime.now(),
      actor: Value(actor),
      action: action,
      entityType: entityType,
      entityId: entityId,
      details: Value(details),
    ));
  }

  // ── Workout CRUD ──────────────────────────────────────────────────────

  Future<void> insertSession(WorkoutSession session) async {
    await into(workoutSessions).insert(WorkoutSessionsCompanion.insert(
      id: session.id,
      exerciseType: session.exerciseType,
      startTime: session.startTime,
      endTime: Value(session.endTime),
      targetReps: Value(session.targetReps),
    ));
    await _log(
      action: AuditAction.create.label,
      entityType: 'WorkoutSession',
      entityId: session.id,
      details: 'Started ${session.exerciseType.label} workout'
          '${session.targetReps != null ? " (target: ${session.targetReps} reps)" : ""}',
    );
  }

  Future<void> updateSessionEnd(String sessionId, DateTime endTime) async {
    await (update(workoutSessions)..where((t) => t.id.equals(sessionId)))
        .write(WorkoutSessionsCompanion(endTime: Value(endTime)));
    await _log(
      action: AuditAction.update.label,
      entityType: 'WorkoutSession',
      entityId: sessionId,
      details: 'Workout finished at ${endTime.toIso8601String()}',
    );
  }

  Future<void> insertRep(String sessionId, RepData rep) async {
    await into(repDatas).insert(RepDatasCompanion.insert(
      sessionId: sessionId,
      repNumber: rep.repNumber,
      timestamp: rep.timestamp,
      durationFromPreviousMs: rep.durationFromPrevious.inMilliseconds,
      peakAcceleration: rep.peakAcceleration,
    ));
    await _log(
      action: AuditAction.create.label,
      entityType: 'RepData',
      entityId: '$sessionId/rep${rep.repNumber}',
      details: 'Rep #${rep.repNumber} recorded'
          ' (peak: ${rep.peakAcceleration.toStringAsFixed(1)} m/s²)',
    );
  }

  Future<List<WorkoutSession>> getAllSessions() async {
    final rows = await (select(workoutSessions)
          ..orderBy([(t) => OrderingTerm.desc(t.startTime)]))
        .get();

    final sessions = <WorkoutSession>[];
    for (final row in rows) {
      final reps = await _getRepsForSession(row.id);
      sessions.add(WorkoutSession(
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

  Future<WorkoutSession?> getSession(String sessionId) async {
    final row = await (select(workoutSessions)
          ..where((t) => t.id.equals(sessionId)))
        .getSingleOrNull();
    if (row == null) return null;

    final reps = await _getRepsForSession(sessionId);
    return WorkoutSession(
      id: row.id,
      exerciseType: row.exerciseType,
      startTime: row.startTime,
      endTime: row.endTime,
      targetReps: row.targetReps,
      reps: reps,
    );
  }

  Future<List<RepData>> _getRepsForSession(String sessionId) async {
    final rows = await (select(repDatas)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.repNumber)]))
        .get();
    return rows
        .map((r) => RepData(
              repNumber: r.repNumber,
              timestamp: r.timestamp,
              durationFromPrevious:
                  Duration(milliseconds: r.durationFromPreviousMs),
              peakAcceleration: r.peakAcceleration,
            ))
        .toList();
  }

  // ── Audit queries ─────────────────────────────────────────────────────

  Future<List<AuditLog>> getAuditLogs({int limit = 200, int offset = 0}) async {
    final rows = await (select(auditLogs)
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)])
          ..limit(limit, offset: offset))
        .get();
    return rows.map(_rowToAuditLog).toList();
  }

  Future<List<AuditLog>> getAuditLogsForEntity(String entityType, String entityId) async {
    final rows = await (select(auditLogs)
          ..where((t) => t.entityType.equals(entityType) & t.entityId.equals(entityId))
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
        .get();
    return rows.map(_rowToAuditLog).toList();
  }

  Future<int> getAuditLogCount() async {
    final count = countAll();
    final query = selectOnly(auditLogs)..addColumns([count]);
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  AuditLog _rowToAuditLog(AuditLogData row) => AuditLog(
        id: row.id,
        timestamp: row.timestamp,
        actor: row.actor,
        action: row.action,
        entityType: row.entityType,
        entityId: row.entityId,
        details: row.details,
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'flutfit.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
