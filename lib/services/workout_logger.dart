import '../database/app_database.dart';
import '../models/rep_data.dart';
import '../models/workout_session.dart';

/// Persists workout data to the local Drift/SQLite database.
class WorkoutLogger {
  final AppDatabase _db;

  WorkoutLogger(this._db);

  Future<void> startSession(WorkoutSession session) async {
    await _db.insertSession(session);
  }

  Future<void> logRep(String sessionId, RepData rep) async {
    await _db.insertRep(sessionId, rep);
  }

  Future<void> endSession(String sessionId, DateTime endTime) async {
    await _db.updateSessionEnd(sessionId, endTime);
  }

  Future<List<WorkoutSession>> getAllSessions() async {
    return _db.getAllSessions();
  }

  Future<WorkoutSession?> getSession(String sessionId) async {
    return _db.getSession(sessionId);
  }
}
