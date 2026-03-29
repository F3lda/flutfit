// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $WorkoutSessionsTable extends WorkoutSessions
    with TableInfo<$WorkoutSessionsTable, WorkoutSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkoutSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _exerciseTypeMeta =
      const VerificationMeta('exerciseType');
  @override
  late final GeneratedColumnWithTypeConverter<ExerciseType, int> exerciseType =
      GeneratedColumn<int>('exercise_type', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<ExerciseType>(
              $WorkoutSessionsTable.$converterexerciseType);
  static const VerificationMeta _startTimeMeta =
      const VerificationMeta('startTime');
  @override
  late final GeneratedColumn<DateTime> startTime = GeneratedColumn<DateTime>(
      'start_time', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _endTimeMeta =
      const VerificationMeta('endTime');
  @override
  late final GeneratedColumn<DateTime> endTime = GeneratedColumn<DateTime>(
      'end_time', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _targetRepsMeta =
      const VerificationMeta('targetReps');
  @override
  late final GeneratedColumn<int> targetReps = GeneratedColumn<int>(
      'target_reps', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, exerciseType, startTime, endTime, targetReps];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_sessions';
  @override
  VerificationContext validateIntegrity(Insertable<WorkoutSessionRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    context.handle(_exerciseTypeMeta, const VerificationResult.success());
    if (data.containsKey('start_time')) {
      context.handle(_startTimeMeta,
          startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta));
    } else if (isInserting) {
      context.missing(_startTimeMeta);
    }
    if (data.containsKey('end_time')) {
      context.handle(_endTimeMeta,
          endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta));
    }
    if (data.containsKey('target_reps')) {
      context.handle(
          _targetRepsMeta,
          targetReps.isAcceptableOrUnknown(
              data['target_reps']!, _targetRepsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSessionRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      exerciseType: $WorkoutSessionsTable.$converterexerciseType.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.int, data['${effectivePrefix}exercise_type'])!),
      startTime: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}start_time'])!,
      endTime: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}end_time']),
      targetReps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}target_reps']),
    );
  }

  @override
  $WorkoutSessionsTable createAlias(String alias) {
    return $WorkoutSessionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ExerciseType, int, int> $converterexerciseType =
      const EnumIndexConverter<ExerciseType>(ExerciseType.values);
}

class WorkoutSessionRow extends DataClass
    implements Insertable<WorkoutSessionRow> {
  final String id;
  final ExerciseType exerciseType;
  final DateTime startTime;
  final DateTime? endTime;
  final int? targetReps;
  const WorkoutSessionRow(
      {required this.id,
      required this.exerciseType,
      required this.startTime,
      this.endTime,
      this.targetReps});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['exercise_type'] = Variable<int>(
          $WorkoutSessionsTable.$converterexerciseType.toSql(exerciseType));
    }
    map['start_time'] = Variable<DateTime>(startTime);
    if (!nullToAbsent || endTime != null) {
      map['end_time'] = Variable<DateTime>(endTime);
    }
    if (!nullToAbsent || targetReps != null) {
      map['target_reps'] = Variable<int>(targetReps);
    }
    return map;
  }

  WorkoutSessionsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSessionsCompanion(
      id: Value(id),
      exerciseType: Value(exerciseType),
      startTime: Value(startTime),
      endTime: endTime == null && nullToAbsent
          ? const Value.absent()
          : Value(endTime),
      targetReps: targetReps == null && nullToAbsent
          ? const Value.absent()
          : Value(targetReps),
    );
  }

  factory WorkoutSessionRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSessionRow(
      id: serializer.fromJson<String>(json['id']),
      exerciseType: $WorkoutSessionsTable.$converterexerciseType
          .fromJson(serializer.fromJson<int>(json['exerciseType'])),
      startTime: serializer.fromJson<DateTime>(json['startTime']),
      endTime: serializer.fromJson<DateTime?>(json['endTime']),
      targetReps: serializer.fromJson<int?>(json['targetReps']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'exerciseType': serializer.toJson<int>(
          $WorkoutSessionsTable.$converterexerciseType.toJson(exerciseType)),
      'startTime': serializer.toJson<DateTime>(startTime),
      'endTime': serializer.toJson<DateTime?>(endTime),
      'targetReps': serializer.toJson<int?>(targetReps),
    };
  }

  WorkoutSessionRow copyWith(
          {String? id,
          ExerciseType? exerciseType,
          DateTime? startTime,
          Value<DateTime?> endTime = const Value.absent(),
          Value<int?> targetReps = const Value.absent()}) =>
      WorkoutSessionRow(
        id: id ?? this.id,
        exerciseType: exerciseType ?? this.exerciseType,
        startTime: startTime ?? this.startTime,
        endTime: endTime.present ? endTime.value : this.endTime,
        targetReps: targetReps.present ? targetReps.value : this.targetReps,
      );
  WorkoutSessionRow copyWithCompanion(WorkoutSessionsCompanion data) {
    return WorkoutSessionRow(
      id: data.id.present ? data.id.value : this.id,
      exerciseType: data.exerciseType.present
          ? data.exerciseType.value
          : this.exerciseType,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      targetReps:
          data.targetReps.present ? data.targetReps.value : this.targetReps,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSessionRow(')
          ..write('id: $id, ')
          ..write('exerciseType: $exerciseType, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('targetReps: $targetReps')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, exerciseType, startTime, endTime, targetReps);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSessionRow &&
          other.id == this.id &&
          other.exerciseType == this.exerciseType &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.targetReps == this.targetReps);
}

class WorkoutSessionsCompanion extends UpdateCompanion<WorkoutSessionRow> {
  final Value<String> id;
  final Value<ExerciseType> exerciseType;
  final Value<DateTime> startTime;
  final Value<DateTime?> endTime;
  final Value<int?> targetReps;
  final Value<int> rowid;
  const WorkoutSessionsCompanion({
    this.id = const Value.absent(),
    this.exerciseType = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.targetReps = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutSessionsCompanion.insert({
    required String id,
    required ExerciseType exerciseType,
    required DateTime startTime,
    this.endTime = const Value.absent(),
    this.targetReps = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        exerciseType = Value(exerciseType),
        startTime = Value(startTime);
  static Insertable<WorkoutSessionRow> custom({
    Expression<String>? id,
    Expression<int>? exerciseType,
    Expression<DateTime>? startTime,
    Expression<DateTime>? endTime,
    Expression<int>? targetReps,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (exerciseType != null) 'exercise_type': exerciseType,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (targetReps != null) 'target_reps': targetReps,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutSessionsCompanion copyWith(
      {Value<String>? id,
      Value<ExerciseType>? exerciseType,
      Value<DateTime>? startTime,
      Value<DateTime?>? endTime,
      Value<int?>? targetReps,
      Value<int>? rowid}) {
    return WorkoutSessionsCompanion(
      id: id ?? this.id,
      exerciseType: exerciseType ?? this.exerciseType,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      targetReps: targetReps ?? this.targetReps,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (exerciseType.present) {
      map['exercise_type'] = Variable<int>($WorkoutSessionsTable
          .$converterexerciseType
          .toSql(exerciseType.value));
    }
    if (startTime.present) {
      map['start_time'] = Variable<DateTime>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<DateTime>(endTime.value);
    }
    if (targetReps.present) {
      map['target_reps'] = Variable<int>(targetReps.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSessionsCompanion(')
          ..write('id: $id, ')
          ..write('exerciseType: $exerciseType, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('targetReps: $targetReps, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RepDatasTable extends RepDatas
    with TableInfo<$RepDatasTable, RepDataRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RepDatasTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _sessionIdMeta =
      const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
      'session_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES workout_sessions (id)'));
  static const VerificationMeta _repNumberMeta =
      const VerificationMeta('repNumber');
  @override
  late final GeneratedColumn<int> repNumber = GeneratedColumn<int>(
      'rep_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _timestampMeta =
      const VerificationMeta('timestamp');
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
      'timestamp', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _durationFromPreviousMsMeta =
      const VerificationMeta('durationFromPreviousMs');
  @override
  late final GeneratedColumn<int> durationFromPreviousMs = GeneratedColumn<int>(
      'duration_from_previous_ms', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _peakAccelerationMeta =
      const VerificationMeta('peakAcceleration');
  @override
  late final GeneratedColumn<double> peakAcceleration = GeneratedColumn<double>(
      'peak_acceleration', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        sessionId,
        repNumber,
        timestamp,
        durationFromPreviousMs,
        peakAcceleration
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rep_datas';
  @override
  VerificationContext validateIntegrity(Insertable<RepDataRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(_sessionIdMeta,
          sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta));
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('rep_number')) {
      context.handle(_repNumberMeta,
          repNumber.isAcceptableOrUnknown(data['rep_number']!, _repNumberMeta));
    } else if (isInserting) {
      context.missing(_repNumberMeta);
    }
    if (data.containsKey('timestamp')) {
      context.handle(_timestampMeta,
          timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta));
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('duration_from_previous_ms')) {
      context.handle(
          _durationFromPreviousMsMeta,
          durationFromPreviousMs.isAcceptableOrUnknown(
              data['duration_from_previous_ms']!, _durationFromPreviousMsMeta));
    } else if (isInserting) {
      context.missing(_durationFromPreviousMsMeta);
    }
    if (data.containsKey('peak_acceleration')) {
      context.handle(
          _peakAccelerationMeta,
          peakAcceleration.isAcceptableOrUnknown(
              data['peak_acceleration']!, _peakAccelerationMeta));
    } else if (isInserting) {
      context.missing(_peakAccelerationMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RepDataRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RepDataRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sessionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}session_id'])!,
      repNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rep_number'])!,
      timestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}timestamp'])!,
      durationFromPreviousMs: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}duration_from_previous_ms'])!,
      peakAcceleration: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}peak_acceleration'])!,
    );
  }

  @override
  $RepDatasTable createAlias(String alias) {
    return $RepDatasTable(attachedDatabase, alias);
  }
}

class RepDataRow extends DataClass implements Insertable<RepDataRow> {
  final int id;
  final String sessionId;
  final int repNumber;
  final DateTime timestamp;
  final int durationFromPreviousMs;
  final double peakAcceleration;
  const RepDataRow(
      {required this.id,
      required this.sessionId,
      required this.repNumber,
      required this.timestamp,
      required this.durationFromPreviousMs,
      required this.peakAcceleration});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['rep_number'] = Variable<int>(repNumber);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['duration_from_previous_ms'] = Variable<int>(durationFromPreviousMs);
    map['peak_acceleration'] = Variable<double>(peakAcceleration);
    return map;
  }

  RepDatasCompanion toCompanion(bool nullToAbsent) {
    return RepDatasCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      repNumber: Value(repNumber),
      timestamp: Value(timestamp),
      durationFromPreviousMs: Value(durationFromPreviousMs),
      peakAcceleration: Value(peakAcceleration),
    );
  }

  factory RepDataRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RepDataRow(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      repNumber: serializer.fromJson<int>(json['repNumber']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      durationFromPreviousMs:
          serializer.fromJson<int>(json['durationFromPreviousMs']),
      peakAcceleration: serializer.fromJson<double>(json['peakAcceleration']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'repNumber': serializer.toJson<int>(repNumber),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'durationFromPreviousMs': serializer.toJson<int>(durationFromPreviousMs),
      'peakAcceleration': serializer.toJson<double>(peakAcceleration),
    };
  }

  RepDataRow copyWith(
          {int? id,
          String? sessionId,
          int? repNumber,
          DateTime? timestamp,
          int? durationFromPreviousMs,
          double? peakAcceleration}) =>
      RepDataRow(
        id: id ?? this.id,
        sessionId: sessionId ?? this.sessionId,
        repNumber: repNumber ?? this.repNumber,
        timestamp: timestamp ?? this.timestamp,
        durationFromPreviousMs:
            durationFromPreviousMs ?? this.durationFromPreviousMs,
        peakAcceleration: peakAcceleration ?? this.peakAcceleration,
      );
  RepDataRow copyWithCompanion(RepDatasCompanion data) {
    return RepDataRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      repNumber: data.repNumber.present ? data.repNumber.value : this.repNumber,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      durationFromPreviousMs: data.durationFromPreviousMs.present
          ? data.durationFromPreviousMs.value
          : this.durationFromPreviousMs,
      peakAcceleration: data.peakAcceleration.present
          ? data.peakAcceleration.value
          : this.peakAcceleration,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RepDataRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('repNumber: $repNumber, ')
          ..write('timestamp: $timestamp, ')
          ..write('durationFromPreviousMs: $durationFromPreviousMs, ')
          ..write('peakAcceleration: $peakAcceleration')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sessionId, repNumber, timestamp,
      durationFromPreviousMs, peakAcceleration);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RepDataRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.repNumber == this.repNumber &&
          other.timestamp == this.timestamp &&
          other.durationFromPreviousMs == this.durationFromPreviousMs &&
          other.peakAcceleration == this.peakAcceleration);
}

class RepDatasCompanion extends UpdateCompanion<RepDataRow> {
  final Value<int> id;
  final Value<String> sessionId;
  final Value<int> repNumber;
  final Value<DateTime> timestamp;
  final Value<int> durationFromPreviousMs;
  final Value<double> peakAcceleration;
  const RepDatasCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.repNumber = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.durationFromPreviousMs = const Value.absent(),
    this.peakAcceleration = const Value.absent(),
  });
  RepDatasCompanion.insert({
    this.id = const Value.absent(),
    required String sessionId,
    required int repNumber,
    required DateTime timestamp,
    required int durationFromPreviousMs,
    required double peakAcceleration,
  })  : sessionId = Value(sessionId),
        repNumber = Value(repNumber),
        timestamp = Value(timestamp),
        durationFromPreviousMs = Value(durationFromPreviousMs),
        peakAcceleration = Value(peakAcceleration);
  static Insertable<RepDataRow> custom({
    Expression<int>? id,
    Expression<String>? sessionId,
    Expression<int>? repNumber,
    Expression<DateTime>? timestamp,
    Expression<int>? durationFromPreviousMs,
    Expression<double>? peakAcceleration,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (repNumber != null) 'rep_number': repNumber,
      if (timestamp != null) 'timestamp': timestamp,
      if (durationFromPreviousMs != null)
        'duration_from_previous_ms': durationFromPreviousMs,
      if (peakAcceleration != null) 'peak_acceleration': peakAcceleration,
    });
  }

  RepDatasCompanion copyWith(
      {Value<int>? id,
      Value<String>? sessionId,
      Value<int>? repNumber,
      Value<DateTime>? timestamp,
      Value<int>? durationFromPreviousMs,
      Value<double>? peakAcceleration}) {
    return RepDatasCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      repNumber: repNumber ?? this.repNumber,
      timestamp: timestamp ?? this.timestamp,
      durationFromPreviousMs:
          durationFromPreviousMs ?? this.durationFromPreviousMs,
      peakAcceleration: peakAcceleration ?? this.peakAcceleration,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (repNumber.present) {
      map['rep_number'] = Variable<int>(repNumber.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (durationFromPreviousMs.present) {
      map['duration_from_previous_ms'] =
          Variable<int>(durationFromPreviousMs.value);
    }
    if (peakAcceleration.present) {
      map['peak_acceleration'] = Variable<double>(peakAcceleration.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RepDatasCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('repNumber: $repNumber, ')
          ..write('timestamp: $timestamp, ')
          ..write('durationFromPreviousMs: $durationFromPreviousMs, ')
          ..write('peakAcceleration: $peakAcceleration')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $WorkoutSessionsTable workoutSessions =
      $WorkoutSessionsTable(this);
  late final $RepDatasTable repDatas = $RepDatasTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [workoutSessions, repDatas];
}

typedef $$WorkoutSessionsTableCreateCompanionBuilder = WorkoutSessionsCompanion
    Function({
  required String id,
  required ExerciseType exerciseType,
  required DateTime startTime,
  Value<DateTime?> endTime,
  Value<int?> targetReps,
  Value<int> rowid,
});
typedef $$WorkoutSessionsTableUpdateCompanionBuilder = WorkoutSessionsCompanion
    Function({
  Value<String> id,
  Value<ExerciseType> exerciseType,
  Value<DateTime> startTime,
  Value<DateTime?> endTime,
  Value<int?> targetReps,
  Value<int> rowid,
});

final class $$WorkoutSessionsTableReferences extends BaseReferences<
    _$AppDatabase, $WorkoutSessionsTable, WorkoutSessionRow> {
  $$WorkoutSessionsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RepDatasTable, List<RepDataRow>>
      _repDatasRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.repDatas,
              aliasName: $_aliasNameGenerator(
                  db.workoutSessions.id, db.repDatas.sessionId));

  $$RepDatasTableProcessedTableManager get repDatasRefs {
    final manager = $$RepDatasTableTableManager($_db, $_db.repDatas)
        .filter((f) => f.sessionId.id($_item.id));

    final cache = $_typedResult.readTableOrNull(_repDatasRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$WorkoutSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $WorkoutSessionsTable> {
  $$WorkoutSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ExerciseType, ExerciseType, int>
      get exerciseType => $composableBuilder(
          column: $table.exerciseType,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get startTime => $composableBuilder(
      column: $table.startTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get endTime => $composableBuilder(
      column: $table.endTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get targetReps => $composableBuilder(
      column: $table.targetReps, builder: (column) => ColumnFilters(column));

  Expression<bool> repDatasRefs(
      Expression<bool> Function($$RepDatasTableFilterComposer f) f) {
    final $$RepDatasTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.repDatas,
        getReferencedColumn: (t) => t.sessionId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RepDatasTableFilterComposer(
              $db: $db,
              $table: $db.repDatas,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$WorkoutSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $WorkoutSessionsTable> {
  $$WorkoutSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get exerciseType => $composableBuilder(
      column: $table.exerciseType,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startTime => $composableBuilder(
      column: $table.startTime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get endTime => $composableBuilder(
      column: $table.endTime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get targetReps => $composableBuilder(
      column: $table.targetReps, builder: (column) => ColumnOrderings(column));
}

class $$WorkoutSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WorkoutSessionsTable> {
  $$WorkoutSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ExerciseType, int> get exerciseType =>
      $composableBuilder(
          column: $table.exerciseType, builder: (column) => column);

  GeneratedColumn<DateTime> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<DateTime> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumn<int> get targetReps => $composableBuilder(
      column: $table.targetReps, builder: (column) => column);

  Expression<T> repDatasRefs<T extends Object>(
      Expression<T> Function($$RepDatasTableAnnotationComposer a) f) {
    final $$RepDatasTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.repDatas,
        getReferencedColumn: (t) => t.sessionId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RepDatasTableAnnotationComposer(
              $db: $db,
              $table: $db.repDatas,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$WorkoutSessionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WorkoutSessionsTable,
    WorkoutSessionRow,
    $$WorkoutSessionsTableFilterComposer,
    $$WorkoutSessionsTableOrderingComposer,
    $$WorkoutSessionsTableAnnotationComposer,
    $$WorkoutSessionsTableCreateCompanionBuilder,
    $$WorkoutSessionsTableUpdateCompanionBuilder,
    (WorkoutSessionRow, $$WorkoutSessionsTableReferences),
    WorkoutSessionRow,
    PrefetchHooks Function({bool repDatasRefs})> {
  $$WorkoutSessionsTableTableManager(
      _$AppDatabase db, $WorkoutSessionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkoutSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorkoutSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorkoutSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<ExerciseType> exerciseType = const Value.absent(),
            Value<DateTime> startTime = const Value.absent(),
            Value<DateTime?> endTime = const Value.absent(),
            Value<int?> targetReps = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WorkoutSessionsCompanion(
            id: id,
            exerciseType: exerciseType,
            startTime: startTime,
            endTime: endTime,
            targetReps: targetReps,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required ExerciseType exerciseType,
            required DateTime startTime,
            Value<DateTime?> endTime = const Value.absent(),
            Value<int?> targetReps = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WorkoutSessionsCompanion.insert(
            id: id,
            exerciseType: exerciseType,
            startTime: startTime,
            endTime: endTime,
            targetReps: targetReps,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$WorkoutSessionsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({repDatasRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (repDatasRefs) db.repDatas],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (repDatasRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$WorkoutSessionsTableReferences
                            ._repDatasRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$WorkoutSessionsTableReferences(db, table, p0)
                                .repDatasRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.sessionId == item.id),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$WorkoutSessionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WorkoutSessionsTable,
    WorkoutSessionRow,
    $$WorkoutSessionsTableFilterComposer,
    $$WorkoutSessionsTableOrderingComposer,
    $$WorkoutSessionsTableAnnotationComposer,
    $$WorkoutSessionsTableCreateCompanionBuilder,
    $$WorkoutSessionsTableUpdateCompanionBuilder,
    (WorkoutSessionRow, $$WorkoutSessionsTableReferences),
    WorkoutSessionRow,
    PrefetchHooks Function({bool repDatasRefs})>;
typedef $$RepDatasTableCreateCompanionBuilder = RepDatasCompanion Function({
  Value<int> id,
  required String sessionId,
  required int repNumber,
  required DateTime timestamp,
  required int durationFromPreviousMs,
  required double peakAcceleration,
});
typedef $$RepDatasTableUpdateCompanionBuilder = RepDatasCompanion Function({
  Value<int> id,
  Value<String> sessionId,
  Value<int> repNumber,
  Value<DateTime> timestamp,
  Value<int> durationFromPreviousMs,
  Value<double> peakAcceleration,
});

final class $$RepDatasTableReferences
    extends BaseReferences<_$AppDatabase, $RepDatasTable, RepDataRow> {
  $$RepDatasTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WorkoutSessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.workoutSessions.createAlias(
          $_aliasNameGenerator(db.repDatas.sessionId, db.workoutSessions.id));

  $$WorkoutSessionsTableProcessedTableManager get sessionId {
    final manager =
        $$WorkoutSessionsTableTableManager($_db, $_db.workoutSessions)
            .filter((f) => f.id($_item.sessionId));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$RepDatasTableFilterComposer
    extends Composer<_$AppDatabase, $RepDatasTable> {
  $$RepDatasTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get repNumber => $composableBuilder(
      column: $table.repNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationFromPreviousMs => $composableBuilder(
      column: $table.durationFromPreviousMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get peakAcceleration => $composableBuilder(
      column: $table.peakAcceleration,
      builder: (column) => ColumnFilters(column));

  $$WorkoutSessionsTableFilterComposer get sessionId {
    final $$WorkoutSessionsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sessionId,
        referencedTable: $db.workoutSessions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WorkoutSessionsTableFilterComposer(
              $db: $db,
              $table: $db.workoutSessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RepDatasTableOrderingComposer
    extends Composer<_$AppDatabase, $RepDatasTable> {
  $$RepDatasTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get repNumber => $composableBuilder(
      column: $table.repNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationFromPreviousMs => $composableBuilder(
      column: $table.durationFromPreviousMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get peakAcceleration => $composableBuilder(
      column: $table.peakAcceleration,
      builder: (column) => ColumnOrderings(column));

  $$WorkoutSessionsTableOrderingComposer get sessionId {
    final $$WorkoutSessionsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sessionId,
        referencedTable: $db.workoutSessions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WorkoutSessionsTableOrderingComposer(
              $db: $db,
              $table: $db.workoutSessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RepDatasTableAnnotationComposer
    extends Composer<_$AppDatabase, $RepDatasTable> {
  $$RepDatasTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get repNumber =>
      $composableBuilder(column: $table.repNumber, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<int> get durationFromPreviousMs => $composableBuilder(
      column: $table.durationFromPreviousMs, builder: (column) => column);

  GeneratedColumn<double> get peakAcceleration => $composableBuilder(
      column: $table.peakAcceleration, builder: (column) => column);

  $$WorkoutSessionsTableAnnotationComposer get sessionId {
    final $$WorkoutSessionsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sessionId,
        referencedTable: $db.workoutSessions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WorkoutSessionsTableAnnotationComposer(
              $db: $db,
              $table: $db.workoutSessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RepDatasTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RepDatasTable,
    RepDataRow,
    $$RepDatasTableFilterComposer,
    $$RepDatasTableOrderingComposer,
    $$RepDatasTableAnnotationComposer,
    $$RepDatasTableCreateCompanionBuilder,
    $$RepDatasTableUpdateCompanionBuilder,
    (RepDataRow, $$RepDatasTableReferences),
    RepDataRow,
    PrefetchHooks Function({bool sessionId})> {
  $$RepDatasTableTableManager(_$AppDatabase db, $RepDatasTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RepDatasTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RepDatasTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RepDatasTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> sessionId = const Value.absent(),
            Value<int> repNumber = const Value.absent(),
            Value<DateTime> timestamp = const Value.absent(),
            Value<int> durationFromPreviousMs = const Value.absent(),
            Value<double> peakAcceleration = const Value.absent(),
          }) =>
              RepDatasCompanion(
            id: id,
            sessionId: sessionId,
            repNumber: repNumber,
            timestamp: timestamp,
            durationFromPreviousMs: durationFromPreviousMs,
            peakAcceleration: peakAcceleration,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String sessionId,
            required int repNumber,
            required DateTime timestamp,
            required int durationFromPreviousMs,
            required double peakAcceleration,
          }) =>
              RepDatasCompanion.insert(
            id: id,
            sessionId: sessionId,
            repNumber: repNumber,
            timestamp: timestamp,
            durationFromPreviousMs: durationFromPreviousMs,
            peakAcceleration: peakAcceleration,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) =>
                  (e.readTable(table), $$RepDatasTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (sessionId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sessionId,
                    referencedTable:
                        $$RepDatasTableReferences._sessionIdTable(db),
                    referencedColumn:
                        $$RepDatasTableReferences._sessionIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$RepDatasTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RepDatasTable,
    RepDataRow,
    $$RepDatasTableFilterComposer,
    $$RepDatasTableOrderingComposer,
    $$RepDatasTableAnnotationComposer,
    $$RepDatasTableCreateCompanionBuilder,
    $$RepDatasTableUpdateCompanionBuilder,
    (RepDataRow, $$RepDatasTableReferences),
    RepDataRow,
    PrefetchHooks Function({bool sessionId})>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$WorkoutSessionsTableTableManager get workoutSessions =>
      $$WorkoutSessionsTableTableManager(_db, _db.workoutSessions);
  $$RepDatasTableTableManager get repDatas =>
      $$RepDatasTableTableManager(_db, _db.repDatas);
}
