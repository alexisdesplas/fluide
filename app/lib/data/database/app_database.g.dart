// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CircuitsTable extends Circuits with TableInfo<$CircuitsTable, Circuit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CircuitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Muscle, String> muscle = GeneratedColumn<String>(
    'muscle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Muscle>($CircuitsTable.$convertermuscle);
  @override
  late final GeneratedColumnWithTypeConverter<Equipment, String> equipment = GeneratedColumn<String>(
    'equipment',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Equipment>($CircuitsTable.$converterequipment);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> moves = GeneratedColumn<String>(
    'moves',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<List<String>>($CircuitsTable.$convertermoves);
  static const VerificationMeta _roundsMeta = const VerificationMeta('rounds');
  @override
  late final GeneratedColumn<int> rounds = GeneratedColumn<int>(
    'rounds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workSecondsMeta = const VerificationMeta('workSeconds');
  @override
  late final GeneratedColumn<int> workSeconds = GeneratedColumn<int>(
    'work_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _restSecondsMeta = const VerificationMeta('restSeconds');
  @override
  late final GeneratedColumn<int> restSeconds = GeneratedColumn<int>(
    'rest_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta('weightKg');
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
    'weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    muscle,
    equipment,
    moves,
    rounds,
    workSeconds,
    restSeconds,
    reps,
    weightKg,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'circuits';
  @override
  VerificationContext validateIntegrity(Insertable<Circuit> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('rounds')) {
      context.handle(_roundsMeta, rounds.isAcceptableOrUnknown(data['rounds']!, _roundsMeta));
    }
    if (data.containsKey('work_seconds')) {
      context.handle(_workSecondsMeta, workSeconds.isAcceptableOrUnknown(data['work_seconds']!, _workSecondsMeta));
    }
    if (data.containsKey('rest_seconds')) {
      context.handle(_restSecondsMeta, restSeconds.isAcceptableOrUnknown(data['rest_seconds']!, _restSecondsMeta));
    }
    if (data.containsKey('reps')) {
      context.handle(_repsMeta, reps.isAcceptableOrUnknown(data['reps']!, _repsMeta));
    }
    if (data.containsKey('weight_kg')) {
      context.handle(_weightKgMeta, weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Circuit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Circuit(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      muscle: $CircuitsTable.$convertermuscle.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}muscle'])!,
      ),
      equipment: $CircuitsTable.$converterequipment.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}equipment'])!,
      ),
      moves: $CircuitsTable.$convertermoves.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}moves'])!,
      ),
      rounds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rounds']),
      workSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_seconds']),
      restSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rest_seconds']),
      reps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reps']),
      weightKg: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}weight_kg']),
    );
  }

  @override
  $CircuitsTable createAlias(String alias) {
    return $CircuitsTable(attachedDatabase, alias);
  }

  static TypeConverter<Muscle, String> $convertermuscle = const EnumKeyConverter(Muscle.values);
  static TypeConverter<Equipment, String> $converterequipment = const EnumKeyConverter(Equipment.values);
  static TypeConverter<List<String>, String> $convertermoves = const StringListConverter();
}

class Circuit extends DataClass implements Insertable<Circuit> {
  final String id;
  final String name;
  final Muscle muscle;
  final Equipment equipment;
  final List<String> moves;
  final int? rounds;
  final int? workSeconds;
  final int? restSeconds;
  final int? reps;
  final double? weightKg;
  const Circuit({
    required this.id,
    required this.name,
    required this.muscle,
    required this.equipment,
    required this.moves,
    this.rounds,
    this.workSeconds,
    this.restSeconds,
    this.reps,
    this.weightKg,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    {
      map['muscle'] = Variable<String>($CircuitsTable.$convertermuscle.toSql(muscle));
    }
    {
      map['equipment'] = Variable<String>($CircuitsTable.$converterequipment.toSql(equipment));
    }
    {
      map['moves'] = Variable<String>($CircuitsTable.$convertermoves.toSql(moves));
    }
    if (!nullToAbsent || rounds != null) {
      map['rounds'] = Variable<int>(rounds);
    }
    if (!nullToAbsent || workSeconds != null) {
      map['work_seconds'] = Variable<int>(workSeconds);
    }
    if (!nullToAbsent || restSeconds != null) {
      map['rest_seconds'] = Variable<int>(restSeconds);
    }
    if (!nullToAbsent || reps != null) {
      map['reps'] = Variable<int>(reps);
    }
    if (!nullToAbsent || weightKg != null) {
      map['weight_kg'] = Variable<double>(weightKg);
    }
    return map;
  }

  CircuitsCompanion toCompanion(bool nullToAbsent) {
    return CircuitsCompanion(
      id: Value(id),
      name: Value(name),
      muscle: Value(muscle),
      equipment: Value(equipment),
      moves: Value(moves),
      rounds: rounds == null && nullToAbsent ? const Value.absent() : Value(rounds),
      workSeconds: workSeconds == null && nullToAbsent ? const Value.absent() : Value(workSeconds),
      restSeconds: restSeconds == null && nullToAbsent ? const Value.absent() : Value(restSeconds),
      reps: reps == null && nullToAbsent ? const Value.absent() : Value(reps),
      weightKg: weightKg == null && nullToAbsent ? const Value.absent() : Value(weightKg),
    );
  }

  factory Circuit.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Circuit(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      muscle: serializer.fromJson<Muscle>(json['muscle']),
      equipment: serializer.fromJson<Equipment>(json['equipment']),
      moves: serializer.fromJson<List<String>>(json['moves']),
      rounds: serializer.fromJson<int?>(json['rounds']),
      workSeconds: serializer.fromJson<int?>(json['workSeconds']),
      restSeconds: serializer.fromJson<int?>(json['restSeconds']),
      reps: serializer.fromJson<int?>(json['reps']),
      weightKg: serializer.fromJson<double?>(json['weightKg']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'muscle': serializer.toJson<Muscle>(muscle),
      'equipment': serializer.toJson<Equipment>(equipment),
      'moves': serializer.toJson<List<String>>(moves),
      'rounds': serializer.toJson<int?>(rounds),
      'workSeconds': serializer.toJson<int?>(workSeconds),
      'restSeconds': serializer.toJson<int?>(restSeconds),
      'reps': serializer.toJson<int?>(reps),
      'weightKg': serializer.toJson<double?>(weightKg),
    };
  }

  Circuit copyWith({
    String? id,
    String? name,
    Muscle? muscle,
    Equipment? equipment,
    List<String>? moves,
    Value<int?> rounds = const Value.absent(),
    Value<int?> workSeconds = const Value.absent(),
    Value<int?> restSeconds = const Value.absent(),
    Value<int?> reps = const Value.absent(),
    Value<double?> weightKg = const Value.absent(),
  }) => Circuit(
    id: id ?? this.id,
    name: name ?? this.name,
    muscle: muscle ?? this.muscle,
    equipment: equipment ?? this.equipment,
    moves: moves ?? this.moves,
    rounds: rounds.present ? rounds.value : this.rounds,
    workSeconds: workSeconds.present ? workSeconds.value : this.workSeconds,
    restSeconds: restSeconds.present ? restSeconds.value : this.restSeconds,
    reps: reps.present ? reps.value : this.reps,
    weightKg: weightKg.present ? weightKg.value : this.weightKg,
  );
  Circuit copyWithCompanion(CircuitsCompanion data) {
    return Circuit(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      muscle: data.muscle.present ? data.muscle.value : this.muscle,
      equipment: data.equipment.present ? data.equipment.value : this.equipment,
      moves: data.moves.present ? data.moves.value : this.moves,
      rounds: data.rounds.present ? data.rounds.value : this.rounds,
      workSeconds: data.workSeconds.present ? data.workSeconds.value : this.workSeconds,
      restSeconds: data.restSeconds.present ? data.restSeconds.value : this.restSeconds,
      reps: data.reps.present ? data.reps.value : this.reps,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Circuit(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('muscle: $muscle, ')
          ..write('equipment: $equipment, ')
          ..write('moves: $moves, ')
          ..write('rounds: $rounds, ')
          ..write('workSeconds: $workSeconds, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('reps: $reps, ')
          ..write('weightKg: $weightKg')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, muscle, equipment, moves, rounds, workSeconds, restSeconds, reps, weightKg);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Circuit &&
          other.id == this.id &&
          other.name == this.name &&
          other.muscle == this.muscle &&
          other.equipment == this.equipment &&
          other.moves == this.moves &&
          other.rounds == this.rounds &&
          other.workSeconds == this.workSeconds &&
          other.restSeconds == this.restSeconds &&
          other.reps == this.reps &&
          other.weightKg == this.weightKg);
}

class CircuitsCompanion extends UpdateCompanion<Circuit> {
  final Value<String> id;
  final Value<String> name;
  final Value<Muscle> muscle;
  final Value<Equipment> equipment;
  final Value<List<String>> moves;
  final Value<int?> rounds;
  final Value<int?> workSeconds;
  final Value<int?> restSeconds;
  final Value<int?> reps;
  final Value<double?> weightKg;
  final Value<int> rowid;
  const CircuitsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.muscle = const Value.absent(),
    this.equipment = const Value.absent(),
    this.moves = const Value.absent(),
    this.rounds = const Value.absent(),
    this.workSeconds = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.reps = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CircuitsCompanion.insert({
    required String id,
    required String name,
    required Muscle muscle,
    required Equipment equipment,
    required List<String> moves,
    this.rounds = const Value.absent(),
    this.workSeconds = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.reps = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       muscle = Value(muscle),
       equipment = Value(equipment),
       moves = Value(moves);
  static Insertable<Circuit> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? muscle,
    Expression<String>? equipment,
    Expression<String>? moves,
    Expression<int>? rounds,
    Expression<int>? workSeconds,
    Expression<int>? restSeconds,
    Expression<int>? reps,
    Expression<double>? weightKg,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (muscle != null) 'muscle': muscle,
      if (equipment != null) 'equipment': equipment,
      if (moves != null) 'moves': moves,
      if (rounds != null) 'rounds': rounds,
      if (workSeconds != null) 'work_seconds': workSeconds,
      if (restSeconds != null) 'rest_seconds': restSeconds,
      if (reps != null) 'reps': reps,
      if (weightKg != null) 'weight_kg': weightKg,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CircuitsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<Muscle>? muscle,
    Value<Equipment>? equipment,
    Value<List<String>>? moves,
    Value<int?>? rounds,
    Value<int?>? workSeconds,
    Value<int?>? restSeconds,
    Value<int?>? reps,
    Value<double?>? weightKg,
    Value<int>? rowid,
  }) {
    return CircuitsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      muscle: muscle ?? this.muscle,
      equipment: equipment ?? this.equipment,
      moves: moves ?? this.moves,
      rounds: rounds ?? this.rounds,
      workSeconds: workSeconds ?? this.workSeconds,
      restSeconds: restSeconds ?? this.restSeconds,
      reps: reps ?? this.reps,
      weightKg: weightKg ?? this.weightKg,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (muscle.present) {
      map['muscle'] = Variable<String>($CircuitsTable.$convertermuscle.toSql(muscle.value));
    }
    if (equipment.present) {
      map['equipment'] = Variable<String>($CircuitsTable.$converterequipment.toSql(equipment.value));
    }
    if (moves.present) {
      map['moves'] = Variable<String>($CircuitsTable.$convertermoves.toSql(moves.value));
    }
    if (rounds.present) {
      map['rounds'] = Variable<int>(rounds.value);
    }
    if (workSeconds.present) {
      map['work_seconds'] = Variable<int>(workSeconds.value);
    }
    if (restSeconds.present) {
      map['rest_seconds'] = Variable<int>(restSeconds.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CircuitsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('muscle: $muscle, ')
          ..write('equipment: $equipment, ')
          ..write('moves: $moves, ')
          ..write('rounds: $rounds, ')
          ..write('workSeconds: $workSeconds, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('reps: $reps, ')
          ..write('weightKg: $weightKg, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MuscleSettingsTable extends MuscleSettings with TableInfo<$MuscleSettingsTable, MuscleSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MuscleSettingsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<Muscle, String> muscle = GeneratedColumn<String>(
    'muscle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Muscle>($MuscleSettingsTable.$convertermuscle);
  @override
  late final GeneratedColumnWithTypeConverter<MuscleStatus, String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<MuscleStatus>($MuscleSettingsTable.$converterstatus);
  static const VerificationMeta _targetSetsMeta = const VerificationMeta('targetSets');
  @override
  late final GeneratedColumn<int> targetSets = GeneratedColumn<int>(
    'target_sets',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TrainingGoal, String> goal = GeneratedColumn<String>(
    'goal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<TrainingGoal>($MuscleSettingsTable.$convertergoal);
  static const VerificationMeta _circuitIdMeta = const VerificationMeta('circuitId');
  @override
  late final GeneratedColumn<String> circuitId = GeneratedColumn<String>(
    'circuit_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES circuits (id)'),
  );
  @override
  List<GeneratedColumn> get $columns => [muscle, status, targetSets, goal, circuitId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'muscle_settings';
  @override
  VerificationContext validateIntegrity(Insertable<MuscleSetting> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('target_sets')) {
      context.handle(_targetSetsMeta, targetSets.isAcceptableOrUnknown(data['target_sets']!, _targetSetsMeta));
    } else if (isInserting) {
      context.missing(_targetSetsMeta);
    }
    if (data.containsKey('circuit_id')) {
      context.handle(_circuitIdMeta, circuitId.isAcceptableOrUnknown(data['circuit_id']!, _circuitIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {muscle};
  @override
  MuscleSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MuscleSetting(
      muscle: $MuscleSettingsTable.$convertermuscle.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}muscle'])!,
      ),
      status: $MuscleSettingsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      ),
      targetSets: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}target_sets'])!,
      goal: $MuscleSettingsTable.$convertergoal.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}goal'])!,
      ),
      circuitId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}circuit_id']),
    );
  }

  @override
  $MuscleSettingsTable createAlias(String alias) {
    return $MuscleSettingsTable(attachedDatabase, alias);
  }

  static TypeConverter<Muscle, String> $convertermuscle = const EnumKeyConverter(Muscle.values);
  static TypeConverter<MuscleStatus, String> $converterstatus = const EnumKeyConverter(MuscleStatus.values);
  static TypeConverter<TrainingGoal, String> $convertergoal = const EnumKeyConverter(TrainingGoal.values);
}

class MuscleSetting extends DataClass implements Insertable<MuscleSetting> {
  final Muscle muscle;
  final MuscleStatus status;
  final int targetSets;
  final TrainingGoal goal;
  final String? circuitId;
  const MuscleSetting({
    required this.muscle,
    required this.status,
    required this.targetSets,
    required this.goal,
    this.circuitId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['muscle'] = Variable<String>($MuscleSettingsTable.$convertermuscle.toSql(muscle));
    }
    {
      map['status'] = Variable<String>($MuscleSettingsTable.$converterstatus.toSql(status));
    }
    map['target_sets'] = Variable<int>(targetSets);
    {
      map['goal'] = Variable<String>($MuscleSettingsTable.$convertergoal.toSql(goal));
    }
    if (!nullToAbsent || circuitId != null) {
      map['circuit_id'] = Variable<String>(circuitId);
    }
    return map;
  }

  MuscleSettingsCompanion toCompanion(bool nullToAbsent) {
    return MuscleSettingsCompanion(
      muscle: Value(muscle),
      status: Value(status),
      targetSets: Value(targetSets),
      goal: Value(goal),
      circuitId: circuitId == null && nullToAbsent ? const Value.absent() : Value(circuitId),
    );
  }

  factory MuscleSetting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MuscleSetting(
      muscle: serializer.fromJson<Muscle>(json['muscle']),
      status: serializer.fromJson<MuscleStatus>(json['status']),
      targetSets: serializer.fromJson<int>(json['targetSets']),
      goal: serializer.fromJson<TrainingGoal>(json['goal']),
      circuitId: serializer.fromJson<String?>(json['circuitId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'muscle': serializer.toJson<Muscle>(muscle),
      'status': serializer.toJson<MuscleStatus>(status),
      'targetSets': serializer.toJson<int>(targetSets),
      'goal': serializer.toJson<TrainingGoal>(goal),
      'circuitId': serializer.toJson<String?>(circuitId),
    };
  }

  MuscleSetting copyWith({
    Muscle? muscle,
    MuscleStatus? status,
    int? targetSets,
    TrainingGoal? goal,
    Value<String?> circuitId = const Value.absent(),
  }) => MuscleSetting(
    muscle: muscle ?? this.muscle,
    status: status ?? this.status,
    targetSets: targetSets ?? this.targetSets,
    goal: goal ?? this.goal,
    circuitId: circuitId.present ? circuitId.value : this.circuitId,
  );
  MuscleSetting copyWithCompanion(MuscleSettingsCompanion data) {
    return MuscleSetting(
      muscle: data.muscle.present ? data.muscle.value : this.muscle,
      status: data.status.present ? data.status.value : this.status,
      targetSets: data.targetSets.present ? data.targetSets.value : this.targetSets,
      goal: data.goal.present ? data.goal.value : this.goal,
      circuitId: data.circuitId.present ? data.circuitId.value : this.circuitId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MuscleSetting(')
          ..write('muscle: $muscle, ')
          ..write('status: $status, ')
          ..write('targetSets: $targetSets, ')
          ..write('goal: $goal, ')
          ..write('circuitId: $circuitId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(muscle, status, targetSets, goal, circuitId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MuscleSetting &&
          other.muscle == this.muscle &&
          other.status == this.status &&
          other.targetSets == this.targetSets &&
          other.goal == this.goal &&
          other.circuitId == this.circuitId);
}

class MuscleSettingsCompanion extends UpdateCompanion<MuscleSetting> {
  final Value<Muscle> muscle;
  final Value<MuscleStatus> status;
  final Value<int> targetSets;
  final Value<TrainingGoal> goal;
  final Value<String?> circuitId;
  final Value<int> rowid;
  const MuscleSettingsCompanion({
    this.muscle = const Value.absent(),
    this.status = const Value.absent(),
    this.targetSets = const Value.absent(),
    this.goal = const Value.absent(),
    this.circuitId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MuscleSettingsCompanion.insert({
    required Muscle muscle,
    required MuscleStatus status,
    required int targetSets,
    required TrainingGoal goal,
    this.circuitId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : muscle = Value(muscle),
       status = Value(status),
       targetSets = Value(targetSets),
       goal = Value(goal);
  static Insertable<MuscleSetting> custom({
    Expression<String>? muscle,
    Expression<String>? status,
    Expression<int>? targetSets,
    Expression<String>? goal,
    Expression<String>? circuitId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (muscle != null) 'muscle': muscle,
      if (status != null) 'status': status,
      if (targetSets != null) 'target_sets': targetSets,
      if (goal != null) 'goal': goal,
      if (circuitId != null) 'circuit_id': circuitId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MuscleSettingsCompanion copyWith({
    Value<Muscle>? muscle,
    Value<MuscleStatus>? status,
    Value<int>? targetSets,
    Value<TrainingGoal>? goal,
    Value<String?>? circuitId,
    Value<int>? rowid,
  }) {
    return MuscleSettingsCompanion(
      muscle: muscle ?? this.muscle,
      status: status ?? this.status,
      targetSets: targetSets ?? this.targetSets,
      goal: goal ?? this.goal,
      circuitId: circuitId ?? this.circuitId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (muscle.present) {
      map['muscle'] = Variable<String>($MuscleSettingsTable.$convertermuscle.toSql(muscle.value));
    }
    if (status.present) {
      map['status'] = Variable<String>($MuscleSettingsTable.$converterstatus.toSql(status.value));
    }
    if (targetSets.present) {
      map['target_sets'] = Variable<int>(targetSets.value);
    }
    if (goal.present) {
      map['goal'] = Variable<String>($MuscleSettingsTable.$convertergoal.toSql(goal.value));
    }
    if (circuitId.present) {
      map['circuit_id'] = Variable<String>(circuitId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MuscleSettingsCompanion(')
          ..write('muscle: $muscle, ')
          ..write('status: $status, ')
          ..write('targetSets: $targetSets, ')
          ..write('goal: $goal, ')
          ..write('circuitId: $circuitId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WeekSettingsTable extends WeekSettings with TableInfo<$WeekSettingsTable, WeekSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeekSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionsPerWeekMeta = const VerificationMeta('sessionsPerWeek');
  @override
  late final GeneratedColumn<int> sessionsPerWeek = GeneratedColumn<int>(
    'sessions_per_week',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minutesPerSessionMeta = const VerificationMeta('minutesPerSession');
  @override
  late final GeneratedColumn<int> minutesPerSession = GeneratedColumn<int>(
    'minutes_per_session',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, sessionsPerWeek, minutesPerSession];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'week_settings';
  @override
  VerificationContext validateIntegrity(Insertable<WeekSetting> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sessions_per_week')) {
      context.handle(
        _sessionsPerWeekMeta,
        sessionsPerWeek.isAcceptableOrUnknown(data['sessions_per_week']!, _sessionsPerWeekMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionsPerWeekMeta);
    }
    if (data.containsKey('minutes_per_session')) {
      context.handle(
        _minutesPerSessionMeta,
        minutesPerSession.isAcceptableOrUnknown(data['minutes_per_session']!, _minutesPerSessionMeta),
      );
    } else if (isInserting) {
      context.missing(_minutesPerSessionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WeekSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeekSetting(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sessionsPerWeek: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sessions_per_week'],
      )!,
      minutesPerSession: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minutes_per_session'],
      )!,
    );
  }

  @override
  $WeekSettingsTable createAlias(String alias) {
    return $WeekSettingsTable(attachedDatabase, alias);
  }
}

class WeekSetting extends DataClass implements Insertable<WeekSetting> {
  final int id;
  final int sessionsPerWeek;
  final int minutesPerSession;
  const WeekSetting({required this.id, required this.sessionsPerWeek, required this.minutesPerSession});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['sessions_per_week'] = Variable<int>(sessionsPerWeek);
    map['minutes_per_session'] = Variable<int>(minutesPerSession);
    return map;
  }

  WeekSettingsCompanion toCompanion(bool nullToAbsent) {
    return WeekSettingsCompanion(
      id: Value(id),
      sessionsPerWeek: Value(sessionsPerWeek),
      minutesPerSession: Value(minutesPerSession),
    );
  }

  factory WeekSetting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WeekSetting(
      id: serializer.fromJson<int>(json['id']),
      sessionsPerWeek: serializer.fromJson<int>(json['sessionsPerWeek']),
      minutesPerSession: serializer.fromJson<int>(json['minutesPerSession']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionsPerWeek': serializer.toJson<int>(sessionsPerWeek),
      'minutesPerSession': serializer.toJson<int>(minutesPerSession),
    };
  }

  WeekSetting copyWith({int? id, int? sessionsPerWeek, int? minutesPerSession}) => WeekSetting(
    id: id ?? this.id,
    sessionsPerWeek: sessionsPerWeek ?? this.sessionsPerWeek,
    minutesPerSession: minutesPerSession ?? this.minutesPerSession,
  );
  WeekSetting copyWithCompanion(WeekSettingsCompanion data) {
    return WeekSetting(
      id: data.id.present ? data.id.value : this.id,
      sessionsPerWeek: data.sessionsPerWeek.present ? data.sessionsPerWeek.value : this.sessionsPerWeek,
      minutesPerSession: data.minutesPerSession.present ? data.minutesPerSession.value : this.minutesPerSession,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WeekSetting(')
          ..write('id: $id, ')
          ..write('sessionsPerWeek: $sessionsPerWeek, ')
          ..write('minutesPerSession: $minutesPerSession')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sessionsPerWeek, minutesPerSession);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WeekSetting &&
          other.id == this.id &&
          other.sessionsPerWeek == this.sessionsPerWeek &&
          other.minutesPerSession == this.minutesPerSession);
}

class WeekSettingsCompanion extends UpdateCompanion<WeekSetting> {
  final Value<int> id;
  final Value<int> sessionsPerWeek;
  final Value<int> minutesPerSession;
  const WeekSettingsCompanion({
    this.id = const Value.absent(),
    this.sessionsPerWeek = const Value.absent(),
    this.minutesPerSession = const Value.absent(),
  });
  WeekSettingsCompanion.insert({
    this.id = const Value.absent(),
    required int sessionsPerWeek,
    required int minutesPerSession,
  }) : sessionsPerWeek = Value(sessionsPerWeek),
       minutesPerSession = Value(minutesPerSession);
  static Insertable<WeekSetting> custom({
    Expression<int>? id,
    Expression<int>? sessionsPerWeek,
    Expression<int>? minutesPerSession,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionsPerWeek != null) 'sessions_per_week': sessionsPerWeek,
      if (minutesPerSession != null) 'minutes_per_session': minutesPerSession,
    });
  }

  WeekSettingsCompanion copyWith({Value<int>? id, Value<int>? sessionsPerWeek, Value<int>? minutesPerSession}) {
    return WeekSettingsCompanion(
      id: id ?? this.id,
      sessionsPerWeek: sessionsPerWeek ?? this.sessionsPerWeek,
      minutesPerSession: minutesPerSession ?? this.minutesPerSession,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionsPerWeek.present) {
      map['sessions_per_week'] = Variable<int>(sessionsPerWeek.value);
    }
    if (minutesPerSession.present) {
      map['minutes_per_session'] = Variable<int>(minutesPerSession.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeekSettingsCompanion(')
          ..write('id: $id, ')
          ..write('sessionsPerWeek: $sessionsPerWeek, ')
          ..write('minutesPerSession: $minutesPerSession')
          ..write(')'))
        .toString();
  }
}

class $PlacesTable extends Places with TableInfo<$PlacesTable, Place> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlaceKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  ).withConverter<PlaceKind>($PlacesTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<List<Equipment>, String> equipmentFamilies = GeneratedColumn<String>(
    'equipment_families',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<List<Equipment>>($PlacesTable.$converterequipmentFamilies);
  @override
  late final GeneratedColumnWithTypeConverter<List<double>?, String> dumbbellsKg = GeneratedColumn<String>(
    'dumbbells_kg',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<List<double>?>($PlacesTable.$converterdumbbellsKgn);
  @override
  late final GeneratedColumnWithTypeConverter<List<double>?, String> kettlebellsKg = GeneratedColumn<String>(
    'kettlebells_kg',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<List<double>?>($PlacesTable.$converterkettlebellsKgn);
  static const VerificationMeta _barbellMaxKgMeta = const VerificationMeta('barbellMaxKg');
  @override
  late final GeneratedColumn<double> barbellMaxKg = GeneratedColumn<double>(
    'barbell_max_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> extras = GeneratedColumn<String>(
    'extras',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<List<String>>($PlacesTable.$converterextras);
  static const VerificationMeta _lastChosenAtMeta = const VerificationMeta('lastChosenAt');
  @override
  late final GeneratedColumn<int> lastChosenAt = GeneratedColumn<int>(
    'last_chosen_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    equipmentFamilies,
    dumbbellsKg,
    kettlebellsKg,
    barbellMaxKg,
    extras,
    lastChosenAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'places';
  @override
  VerificationContext validateIntegrity(Insertable<Place> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('barbell_max_kg')) {
      context.handle(_barbellMaxKgMeta, barbellMaxKg.isAcceptableOrUnknown(data['barbell_max_kg']!, _barbellMaxKgMeta));
    }
    if (data.containsKey('last_chosen_at')) {
      context.handle(_lastChosenAtMeta, lastChosenAt.isAcceptableOrUnknown(data['last_chosen_at']!, _lastChosenAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Place map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Place(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      kind: $PlacesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      equipmentFamilies: $PlacesTable.$converterequipmentFamilies.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}equipment_families'])!,
      ),
      dumbbellsKg: $PlacesTable.$converterdumbbellsKgn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}dumbbells_kg']),
      ),
      kettlebellsKg: $PlacesTable.$converterkettlebellsKgn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kettlebells_kg']),
      ),
      barbellMaxKg: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}barbell_max_kg']),
      extras: $PlacesTable.$converterextras.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}extras'])!,
      ),
      lastChosenAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}last_chosen_at']),
    );
  }

  @override
  $PlacesTable createAlias(String alias) {
    return $PlacesTable(attachedDatabase, alias);
  }

  static TypeConverter<PlaceKind, String> $converterkind = const EnumKeyConverter(PlaceKind.values);
  static TypeConverter<List<Equipment>, String> $converterequipmentFamilies = const EquipmentListConverter();
  static TypeConverter<List<double>, String> $converterdumbbellsKg = const DoubleListConverter();
  static TypeConverter<List<double>?, String?> $converterdumbbellsKgn = NullAwareTypeConverter.wrap(
    $converterdumbbellsKg,
  );
  static TypeConverter<List<double>, String> $converterkettlebellsKg = const DoubleListConverter();
  static TypeConverter<List<double>?, String?> $converterkettlebellsKgn = NullAwareTypeConverter.wrap(
    $converterkettlebellsKg,
  );
  static TypeConverter<List<String>, String> $converterextras = const StringListConverter();
}

class Place extends DataClass implements Insertable<Place> {
  final String id;
  final PlaceKind kind;
  final List<Equipment> equipmentFamilies;
  final List<double>? dumbbellsKg;
  final List<double>? kettlebellsKg;
  final double? barbellMaxKg;
  final List<String> extras;

  /// La dernière fois que le lieu a été choisi sur Today, en millisecondes : le plus récent est présélectionné
  /// (E05-REQ-06). `null` : jamais choisi.
  final int? lastChosenAt;
  const Place({
    required this.id,
    required this.kind,
    required this.equipmentFamilies,
    this.dumbbellsKg,
    this.kettlebellsKg,
    this.barbellMaxKg,
    required this.extras,
    this.lastChosenAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['kind'] = Variable<String>($PlacesTable.$converterkind.toSql(kind));
    }
    {
      map['equipment_families'] = Variable<String>($PlacesTable.$converterequipmentFamilies.toSql(equipmentFamilies));
    }
    if (!nullToAbsent || dumbbellsKg != null) {
      map['dumbbells_kg'] = Variable<String>($PlacesTable.$converterdumbbellsKgn.toSql(dumbbellsKg));
    }
    if (!nullToAbsent || kettlebellsKg != null) {
      map['kettlebells_kg'] = Variable<String>($PlacesTable.$converterkettlebellsKgn.toSql(kettlebellsKg));
    }
    if (!nullToAbsent || barbellMaxKg != null) {
      map['barbell_max_kg'] = Variable<double>(barbellMaxKg);
    }
    {
      map['extras'] = Variable<String>($PlacesTable.$converterextras.toSql(extras));
    }
    if (!nullToAbsent || lastChosenAt != null) {
      map['last_chosen_at'] = Variable<int>(lastChosenAt);
    }
    return map;
  }

  PlacesCompanion toCompanion(bool nullToAbsent) {
    return PlacesCompanion(
      id: Value(id),
      kind: Value(kind),
      equipmentFamilies: Value(equipmentFamilies),
      dumbbellsKg: dumbbellsKg == null && nullToAbsent ? const Value.absent() : Value(dumbbellsKg),
      kettlebellsKg: kettlebellsKg == null && nullToAbsent ? const Value.absent() : Value(kettlebellsKg),
      barbellMaxKg: barbellMaxKg == null && nullToAbsent ? const Value.absent() : Value(barbellMaxKg),
      extras: Value(extras),
      lastChosenAt: lastChosenAt == null && nullToAbsent ? const Value.absent() : Value(lastChosenAt),
    );
  }

  factory Place.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Place(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<PlaceKind>(json['kind']),
      equipmentFamilies: serializer.fromJson<List<Equipment>>(json['equipmentFamilies']),
      dumbbellsKg: serializer.fromJson<List<double>?>(json['dumbbellsKg']),
      kettlebellsKg: serializer.fromJson<List<double>?>(json['kettlebellsKg']),
      barbellMaxKg: serializer.fromJson<double?>(json['barbellMaxKg']),
      extras: serializer.fromJson<List<String>>(json['extras']),
      lastChosenAt: serializer.fromJson<int?>(json['lastChosenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<PlaceKind>(kind),
      'equipmentFamilies': serializer.toJson<List<Equipment>>(equipmentFamilies),
      'dumbbellsKg': serializer.toJson<List<double>?>(dumbbellsKg),
      'kettlebellsKg': serializer.toJson<List<double>?>(kettlebellsKg),
      'barbellMaxKg': serializer.toJson<double?>(barbellMaxKg),
      'extras': serializer.toJson<List<String>>(extras),
      'lastChosenAt': serializer.toJson<int?>(lastChosenAt),
    };
  }

  Place copyWith({
    String? id,
    PlaceKind? kind,
    List<Equipment>? equipmentFamilies,
    Value<List<double>?> dumbbellsKg = const Value.absent(),
    Value<List<double>?> kettlebellsKg = const Value.absent(),
    Value<double?> barbellMaxKg = const Value.absent(),
    List<String>? extras,
    Value<int?> lastChosenAt = const Value.absent(),
  }) => Place(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    equipmentFamilies: equipmentFamilies ?? this.equipmentFamilies,
    dumbbellsKg: dumbbellsKg.present ? dumbbellsKg.value : this.dumbbellsKg,
    kettlebellsKg: kettlebellsKg.present ? kettlebellsKg.value : this.kettlebellsKg,
    barbellMaxKg: barbellMaxKg.present ? barbellMaxKg.value : this.barbellMaxKg,
    extras: extras ?? this.extras,
    lastChosenAt: lastChosenAt.present ? lastChosenAt.value : this.lastChosenAt,
  );
  Place copyWithCompanion(PlacesCompanion data) {
    return Place(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      equipmentFamilies: data.equipmentFamilies.present ? data.equipmentFamilies.value : this.equipmentFamilies,
      dumbbellsKg: data.dumbbellsKg.present ? data.dumbbellsKg.value : this.dumbbellsKg,
      kettlebellsKg: data.kettlebellsKg.present ? data.kettlebellsKg.value : this.kettlebellsKg,
      barbellMaxKg: data.barbellMaxKg.present ? data.barbellMaxKg.value : this.barbellMaxKg,
      extras: data.extras.present ? data.extras.value : this.extras,
      lastChosenAt: data.lastChosenAt.present ? data.lastChosenAt.value : this.lastChosenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Place(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('equipmentFamilies: $equipmentFamilies, ')
          ..write('dumbbellsKg: $dumbbellsKg, ')
          ..write('kettlebellsKg: $kettlebellsKg, ')
          ..write('barbellMaxKg: $barbellMaxKg, ')
          ..write('extras: $extras, ')
          ..write('lastChosenAt: $lastChosenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, kind, equipmentFamilies, dumbbellsKg, kettlebellsKg, barbellMaxKg, extras, lastChosenAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Place &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.equipmentFamilies == this.equipmentFamilies &&
          other.dumbbellsKg == this.dumbbellsKg &&
          other.kettlebellsKg == this.kettlebellsKg &&
          other.barbellMaxKg == this.barbellMaxKg &&
          other.extras == this.extras &&
          other.lastChosenAt == this.lastChosenAt);
}

class PlacesCompanion extends UpdateCompanion<Place> {
  final Value<String> id;
  final Value<PlaceKind> kind;
  final Value<List<Equipment>> equipmentFamilies;
  final Value<List<double>?> dumbbellsKg;
  final Value<List<double>?> kettlebellsKg;
  final Value<double?> barbellMaxKg;
  final Value<List<String>> extras;
  final Value<int?> lastChosenAt;
  final Value<int> rowid;
  const PlacesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.equipmentFamilies = const Value.absent(),
    this.dumbbellsKg = const Value.absent(),
    this.kettlebellsKg = const Value.absent(),
    this.barbellMaxKg = const Value.absent(),
    this.extras = const Value.absent(),
    this.lastChosenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlacesCompanion.insert({
    required String id,
    required PlaceKind kind,
    required List<Equipment> equipmentFamilies,
    this.dumbbellsKg = const Value.absent(),
    this.kettlebellsKg = const Value.absent(),
    this.barbellMaxKg = const Value.absent(),
    required List<String> extras,
    this.lastChosenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       equipmentFamilies = Value(equipmentFamilies),
       extras = Value(extras);
  static Insertable<Place> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? equipmentFamilies,
    Expression<String>? dumbbellsKg,
    Expression<String>? kettlebellsKg,
    Expression<double>? barbellMaxKg,
    Expression<String>? extras,
    Expression<int>? lastChosenAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (equipmentFamilies != null) 'equipment_families': equipmentFamilies,
      if (dumbbellsKg != null) 'dumbbells_kg': dumbbellsKg,
      if (kettlebellsKg != null) 'kettlebells_kg': kettlebellsKg,
      if (barbellMaxKg != null) 'barbell_max_kg': barbellMaxKg,
      if (extras != null) 'extras': extras,
      if (lastChosenAt != null) 'last_chosen_at': lastChosenAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlacesCompanion copyWith({
    Value<String>? id,
    Value<PlaceKind>? kind,
    Value<List<Equipment>>? equipmentFamilies,
    Value<List<double>?>? dumbbellsKg,
    Value<List<double>?>? kettlebellsKg,
    Value<double?>? barbellMaxKg,
    Value<List<String>>? extras,
    Value<int?>? lastChosenAt,
    Value<int>? rowid,
  }) {
    return PlacesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      equipmentFamilies: equipmentFamilies ?? this.equipmentFamilies,
      dumbbellsKg: dumbbellsKg ?? this.dumbbellsKg,
      kettlebellsKg: kettlebellsKg ?? this.kettlebellsKg,
      barbellMaxKg: barbellMaxKg ?? this.barbellMaxKg,
      extras: extras ?? this.extras,
      lastChosenAt: lastChosenAt ?? this.lastChosenAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($PlacesTable.$converterkind.toSql(kind.value));
    }
    if (equipmentFamilies.present) {
      map['equipment_families'] = Variable<String>(
        $PlacesTable.$converterequipmentFamilies.toSql(equipmentFamilies.value),
      );
    }
    if (dumbbellsKg.present) {
      map['dumbbells_kg'] = Variable<String>($PlacesTable.$converterdumbbellsKgn.toSql(dumbbellsKg.value));
    }
    if (kettlebellsKg.present) {
      map['kettlebells_kg'] = Variable<String>($PlacesTable.$converterkettlebellsKgn.toSql(kettlebellsKg.value));
    }
    if (barbellMaxKg.present) {
      map['barbell_max_kg'] = Variable<double>(barbellMaxKg.value);
    }
    if (extras.present) {
      map['extras'] = Variable<String>($PlacesTable.$converterextras.toSql(extras.value));
    }
    if (lastChosenAt.present) {
      map['last_chosen_at'] = Variable<int>(lastChosenAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlacesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('equipmentFamilies: $equipmentFamilies, ')
          ..write('dumbbellsKg: $dumbbellsKg, ')
          ..write('kettlebellsKg: $kettlebellsKg, ')
          ..write('barbellMaxKg: $barbellMaxKg, ')
          ..write('extras: $extras, ')
          ..write('lastChosenAt: $lastChosenAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExerciseSettingsTable extends ExerciseSettings with TableInfo<$ExerciseSettingsTable, ExerciseSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExerciseSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta('exerciseId');
  @override
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Preference, String> preference = GeneratedColumn<String>(
    'preference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(Preference.neutral.key),
  ).withConverter<Preference>($ExerciseSettingsTable.$converterpreference);
  static const VerificationMeta _isAbsentAtGymMeta = const VerificationMeta('isAbsentAtGym');
  @override
  late final GeneratedColumn<bool> isAbsentAtGym = GeneratedColumn<bool>(
    'is_absent_at_gym',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_absent_at_gym" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _pulleyRatioMeta = const VerificationMeta('pulleyRatio');
  @override
  late final GeneratedColumn<double> pulleyRatio = GeneratedColumn<double>(
    'pulley_ratio',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stackFromLbsMeta = const VerificationMeta('stackFromLbs');
  @override
  late final GeneratedColumn<int> stackFromLbs = GeneratedColumn<int>(
    'stack_from_lbs',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stackStepLbsMeta = const VerificationMeta('stackStepLbs');
  @override
  late final GeneratedColumn<int> stackStepLbs = GeneratedColumn<int>(
    'stack_step_lbs',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Equipment?, String> equipment = GeneratedColumn<String>(
    'equipment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Equipment?>($ExerciseSettingsTable.$converterequipmentn);
  static const VerificationMeta _focusedAtMeta = const VerificationMeta('focusedAt');
  @override
  late final GeneratedColumn<int> focusedAt = GeneratedColumn<int>(
    'focused_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    exerciseId,
    preference,
    isAbsentAtGym,
    pulleyRatio,
    stackFromLbs,
    stackStepLbs,
    equipment,
    focusedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exercise_settings';
  @override
  VerificationContext validateIntegrity(Insertable<ExerciseSetting> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('exercise_id')) {
      context.handle(_exerciseIdMeta, exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta));
    } else if (isInserting) {
      context.missing(_exerciseIdMeta);
    }
    if (data.containsKey('is_absent_at_gym')) {
      context.handle(
        _isAbsentAtGymMeta,
        isAbsentAtGym.isAcceptableOrUnknown(data['is_absent_at_gym']!, _isAbsentAtGymMeta),
      );
    }
    if (data.containsKey('pulley_ratio')) {
      context.handle(_pulleyRatioMeta, pulleyRatio.isAcceptableOrUnknown(data['pulley_ratio']!, _pulleyRatioMeta));
    }
    if (data.containsKey('stack_from_lbs')) {
      context.handle(_stackFromLbsMeta, stackFromLbs.isAcceptableOrUnknown(data['stack_from_lbs']!, _stackFromLbsMeta));
    }
    if (data.containsKey('stack_step_lbs')) {
      context.handle(_stackStepLbsMeta, stackStepLbs.isAcceptableOrUnknown(data['stack_step_lbs']!, _stackStepLbsMeta));
    }
    if (data.containsKey('focused_at')) {
      context.handle(_focusedAtMeta, focusedAt.isAcceptableOrUnknown(data['focused_at']!, _focusedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {exerciseId};
  @override
  ExerciseSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExerciseSetting(
      exerciseId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}exercise_id'])!,
      preference: $ExerciseSettingsTable.$converterpreference.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}preference'])!,
      ),
      isAbsentAtGym: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_absent_at_gym'])!,
      pulleyRatio: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}pulley_ratio']),
      stackFromLbs: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}stack_from_lbs']),
      stackStepLbs: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}stack_step_lbs']),
      equipment: $ExerciseSettingsTable.$converterequipmentn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}equipment']),
      ),
      focusedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}focused_at']),
    );
  }

  @override
  $ExerciseSettingsTable createAlias(String alias) {
    return $ExerciseSettingsTable(attachedDatabase, alias);
  }

  static TypeConverter<Preference, String> $converterpreference = const EnumKeyConverter(Preference.values);
  static TypeConverter<Equipment, String> $converterequipment = const EnumKeyConverter(Equipment.values);
  static TypeConverter<Equipment?, String?> $converterequipmentn = NullAwareTypeConverter.wrap($converterequipment);
}

class ExerciseSetting extends DataClass implements Insertable<ExerciseSetting> {
  final String exerciseId;
  final Preference preference;
  final bool isAbsentAtGym;

  /// Poulie démultipliée : la charge réelle vaut la charge affichée × ce rapport. `null` : 1.
  final double? pulleyRatio;
  final int? stackFromLbs;
  final int? stackStepLbs;

  /// Matériel choisi par l'utilisateur à la place de celui du catalogue (`null` : celui du catalogue).
  /// Les charges de référence de l'exercice sont exprimées pour ce matériel.
  final Equipment? equipment;

  /// Instant où l'exercice a été choisi comme mouvement à faire progresser (E03-REQ-16), en ms UTC ; `null` : pas
  /// choisi. L'ordre du choix est celui de cet instant ; retiré, il repasse à `null` et la ligne reste.
  final int? focusedAt;
  const ExerciseSetting({
    required this.exerciseId,
    required this.preference,
    required this.isAbsentAtGym,
    this.pulleyRatio,
    this.stackFromLbs,
    this.stackStepLbs,
    this.equipment,
    this.focusedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['exercise_id'] = Variable<String>(exerciseId);
    {
      map['preference'] = Variable<String>($ExerciseSettingsTable.$converterpreference.toSql(preference));
    }
    map['is_absent_at_gym'] = Variable<bool>(isAbsentAtGym);
    if (!nullToAbsent || pulleyRatio != null) {
      map['pulley_ratio'] = Variable<double>(pulleyRatio);
    }
    if (!nullToAbsent || stackFromLbs != null) {
      map['stack_from_lbs'] = Variable<int>(stackFromLbs);
    }
    if (!nullToAbsent || stackStepLbs != null) {
      map['stack_step_lbs'] = Variable<int>(stackStepLbs);
    }
    if (!nullToAbsent || equipment != null) {
      map['equipment'] = Variable<String>($ExerciseSettingsTable.$converterequipmentn.toSql(equipment));
    }
    if (!nullToAbsent || focusedAt != null) {
      map['focused_at'] = Variable<int>(focusedAt);
    }
    return map;
  }

  ExerciseSettingsCompanion toCompanion(bool nullToAbsent) {
    return ExerciseSettingsCompanion(
      exerciseId: Value(exerciseId),
      preference: Value(preference),
      isAbsentAtGym: Value(isAbsentAtGym),
      pulleyRatio: pulleyRatio == null && nullToAbsent ? const Value.absent() : Value(pulleyRatio),
      stackFromLbs: stackFromLbs == null && nullToAbsent ? const Value.absent() : Value(stackFromLbs),
      stackStepLbs: stackStepLbs == null && nullToAbsent ? const Value.absent() : Value(stackStepLbs),
      equipment: equipment == null && nullToAbsent ? const Value.absent() : Value(equipment),
      focusedAt: focusedAt == null && nullToAbsent ? const Value.absent() : Value(focusedAt),
    );
  }

  factory ExerciseSetting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExerciseSetting(
      exerciseId: serializer.fromJson<String>(json['exerciseId']),
      preference: serializer.fromJson<Preference>(json['preference']),
      isAbsentAtGym: serializer.fromJson<bool>(json['isAbsentAtGym']),
      pulleyRatio: serializer.fromJson<double?>(json['pulleyRatio']),
      stackFromLbs: serializer.fromJson<int?>(json['stackFromLbs']),
      stackStepLbs: serializer.fromJson<int?>(json['stackStepLbs']),
      equipment: serializer.fromJson<Equipment?>(json['equipment']),
      focusedAt: serializer.fromJson<int?>(json['focusedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'exerciseId': serializer.toJson<String>(exerciseId),
      'preference': serializer.toJson<Preference>(preference),
      'isAbsentAtGym': serializer.toJson<bool>(isAbsentAtGym),
      'pulleyRatio': serializer.toJson<double?>(pulleyRatio),
      'stackFromLbs': serializer.toJson<int?>(stackFromLbs),
      'stackStepLbs': serializer.toJson<int?>(stackStepLbs),
      'equipment': serializer.toJson<Equipment?>(equipment),
      'focusedAt': serializer.toJson<int?>(focusedAt),
    };
  }

  ExerciseSetting copyWith({
    String? exerciseId,
    Preference? preference,
    bool? isAbsentAtGym,
    Value<double?> pulleyRatio = const Value.absent(),
    Value<int?> stackFromLbs = const Value.absent(),
    Value<int?> stackStepLbs = const Value.absent(),
    Value<Equipment?> equipment = const Value.absent(),
    Value<int?> focusedAt = const Value.absent(),
  }) => ExerciseSetting(
    exerciseId: exerciseId ?? this.exerciseId,
    preference: preference ?? this.preference,
    isAbsentAtGym: isAbsentAtGym ?? this.isAbsentAtGym,
    pulleyRatio: pulleyRatio.present ? pulleyRatio.value : this.pulleyRatio,
    stackFromLbs: stackFromLbs.present ? stackFromLbs.value : this.stackFromLbs,
    stackStepLbs: stackStepLbs.present ? stackStepLbs.value : this.stackStepLbs,
    equipment: equipment.present ? equipment.value : this.equipment,
    focusedAt: focusedAt.present ? focusedAt.value : this.focusedAt,
  );
  ExerciseSetting copyWithCompanion(ExerciseSettingsCompanion data) {
    return ExerciseSetting(
      exerciseId: data.exerciseId.present ? data.exerciseId.value : this.exerciseId,
      preference: data.preference.present ? data.preference.value : this.preference,
      isAbsentAtGym: data.isAbsentAtGym.present ? data.isAbsentAtGym.value : this.isAbsentAtGym,
      pulleyRatio: data.pulleyRatio.present ? data.pulleyRatio.value : this.pulleyRatio,
      stackFromLbs: data.stackFromLbs.present ? data.stackFromLbs.value : this.stackFromLbs,
      stackStepLbs: data.stackStepLbs.present ? data.stackStepLbs.value : this.stackStepLbs,
      equipment: data.equipment.present ? data.equipment.value : this.equipment,
      focusedAt: data.focusedAt.present ? data.focusedAt.value : this.focusedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExerciseSetting(')
          ..write('exerciseId: $exerciseId, ')
          ..write('preference: $preference, ')
          ..write('isAbsentAtGym: $isAbsentAtGym, ')
          ..write('pulleyRatio: $pulleyRatio, ')
          ..write('stackFromLbs: $stackFromLbs, ')
          ..write('stackStepLbs: $stackStepLbs, ')
          ..write('equipment: $equipment, ')
          ..write('focusedAt: $focusedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(exerciseId, preference, isAbsentAtGym, pulleyRatio, stackFromLbs, stackStepLbs, equipment, focusedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExerciseSetting &&
          other.exerciseId == this.exerciseId &&
          other.preference == this.preference &&
          other.isAbsentAtGym == this.isAbsentAtGym &&
          other.pulleyRatio == this.pulleyRatio &&
          other.stackFromLbs == this.stackFromLbs &&
          other.stackStepLbs == this.stackStepLbs &&
          other.equipment == this.equipment &&
          other.focusedAt == this.focusedAt);
}

class ExerciseSettingsCompanion extends UpdateCompanion<ExerciseSetting> {
  final Value<String> exerciseId;
  final Value<Preference> preference;
  final Value<bool> isAbsentAtGym;
  final Value<double?> pulleyRatio;
  final Value<int?> stackFromLbs;
  final Value<int?> stackStepLbs;
  final Value<Equipment?> equipment;
  final Value<int?> focusedAt;
  final Value<int> rowid;
  const ExerciseSettingsCompanion({
    this.exerciseId = const Value.absent(),
    this.preference = const Value.absent(),
    this.isAbsentAtGym = const Value.absent(),
    this.pulleyRatio = const Value.absent(),
    this.stackFromLbs = const Value.absent(),
    this.stackStepLbs = const Value.absent(),
    this.equipment = const Value.absent(),
    this.focusedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExerciseSettingsCompanion.insert({
    required String exerciseId,
    this.preference = const Value.absent(),
    this.isAbsentAtGym = const Value.absent(),
    this.pulleyRatio = const Value.absent(),
    this.stackFromLbs = const Value.absent(),
    this.stackStepLbs = const Value.absent(),
    this.equipment = const Value.absent(),
    this.focusedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : exerciseId = Value(exerciseId);
  static Insertable<ExerciseSetting> custom({
    Expression<String>? exerciseId,
    Expression<String>? preference,
    Expression<bool>? isAbsentAtGym,
    Expression<double>? pulleyRatio,
    Expression<int>? stackFromLbs,
    Expression<int>? stackStepLbs,
    Expression<String>? equipment,
    Expression<int>? focusedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (preference != null) 'preference': preference,
      if (isAbsentAtGym != null) 'is_absent_at_gym': isAbsentAtGym,
      if (pulleyRatio != null) 'pulley_ratio': pulleyRatio,
      if (stackFromLbs != null) 'stack_from_lbs': stackFromLbs,
      if (stackStepLbs != null) 'stack_step_lbs': stackStepLbs,
      if (equipment != null) 'equipment': equipment,
      if (focusedAt != null) 'focused_at': focusedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExerciseSettingsCompanion copyWith({
    Value<String>? exerciseId,
    Value<Preference>? preference,
    Value<bool>? isAbsentAtGym,
    Value<double?>? pulleyRatio,
    Value<int?>? stackFromLbs,
    Value<int?>? stackStepLbs,
    Value<Equipment?>? equipment,
    Value<int?>? focusedAt,
    Value<int>? rowid,
  }) {
    return ExerciseSettingsCompanion(
      exerciseId: exerciseId ?? this.exerciseId,
      preference: preference ?? this.preference,
      isAbsentAtGym: isAbsentAtGym ?? this.isAbsentAtGym,
      pulleyRatio: pulleyRatio ?? this.pulleyRatio,
      stackFromLbs: stackFromLbs ?? this.stackFromLbs,
      stackStepLbs: stackStepLbs ?? this.stackStepLbs,
      equipment: equipment ?? this.equipment,
      focusedAt: focusedAt ?? this.focusedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (preference.present) {
      map['preference'] = Variable<String>($ExerciseSettingsTable.$converterpreference.toSql(preference.value));
    }
    if (isAbsentAtGym.present) {
      map['is_absent_at_gym'] = Variable<bool>(isAbsentAtGym.value);
    }
    if (pulleyRatio.present) {
      map['pulley_ratio'] = Variable<double>(pulleyRatio.value);
    }
    if (stackFromLbs.present) {
      map['stack_from_lbs'] = Variable<int>(stackFromLbs.value);
    }
    if (stackStepLbs.present) {
      map['stack_step_lbs'] = Variable<int>(stackStepLbs.value);
    }
    if (equipment.present) {
      map['equipment'] = Variable<String>($ExerciseSettingsTable.$converterequipmentn.toSql(equipment.value));
    }
    if (focusedAt.present) {
      map['focused_at'] = Variable<int>(focusedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExerciseSettingsCompanion(')
          ..write('exerciseId: $exerciseId, ')
          ..write('preference: $preference, ')
          ..write('isAbsentAtGym: $isAbsentAtGym, ')
          ..write('pulleyRatio: $pulleyRatio, ')
          ..write('stackFromLbs: $stackFromLbs, ')
          ..write('stackStepLbs: $stackStepLbs, ')
          ..write('equipment: $equipment, ')
          ..write('focusedAt: $focusedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProgramsTable extends Programs with TableInfo<$ProgramsTable, Program> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProgramsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, isActive, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'programs';
  @override
  VerificationContext validateIntegrity(Insertable<Program> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta, isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    } else if (isInserting) {
      context.missing(_isActiveMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta, createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Program map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Program(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      isActive: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_active'])!,
      createdAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}created_at']),
    );
  }

  @override
  $ProgramsTable createAlias(String alias) {
    return $ProgramsTable(attachedDatabase, alias);
  }
}

class Program extends DataClass implements Insertable<Program> {
  final String id;
  final String name;
  final bool isActive;
  final int? createdAt;
  const Program({required this.id, required this.name, required this.isActive, this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<int>(createdAt);
    }
    return map;
  }

  ProgramsCompanion toCompanion(bool nullToAbsent) {
    return ProgramsCompanion(
      id: Value(id),
      name: Value(name),
      isActive: Value(isActive),
      createdAt: createdAt == null && nullToAbsent ? const Value.absent() : Value(createdAt),
    );
  }

  factory Program.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Program(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      createdAt: serializer.fromJson<int?>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'isActive': serializer.toJson<bool>(isActive),
      'createdAt': serializer.toJson<int?>(createdAt),
    };
  }

  Program copyWith({String? id, String? name, bool? isActive, Value<int?> createdAt = const Value.absent()}) => Program(
    id: id ?? this.id,
    name: name ?? this.name,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
  );
  Program copyWithCompanion(ProgramsCompanion data) {
    return Program(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Program(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, isActive, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Program &&
          other.id == this.id &&
          other.name == this.name &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt);
}

class ProgramsCompanion extends UpdateCompanion<Program> {
  final Value<String> id;
  final Value<String> name;
  final Value<bool> isActive;
  final Value<int?> createdAt;
  final Value<int> rowid;
  const ProgramsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProgramsCompanion.insert({
    required String id,
    required String name,
    required bool isActive,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       isActive = Value(isActive);
  static Insertable<Program> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<bool>? isActive,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProgramsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<bool>? isActive,
    Value<int?>? createdAt,
    Value<int>? rowid,
  }) {
    return ProgramsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProgramsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionTemplatesTable extends SessionTemplates with TableInfo<$SessionTemplatesTable, SessionTemplate> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionTemplatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _programIdMeta = const VerificationMeta('programId');
  @override
  late final GeneratedColumn<String> programId = GeneratedColumn<String>(
    'program_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES programs (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, programId, name, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_templates';
  @override
  VerificationContext validateIntegrity(Insertable<SessionTemplate> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('program_id')) {
      context.handle(_programIdMeta, programId.isAcceptableOrUnknown(data['program_id']!, _programIdMeta));
    } else if (isInserting) {
      context.missing(_programIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta, position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionTemplate map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionTemplate(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      programId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}program_id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      position: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}position'])!,
    );
  }

  @override
  $SessionTemplatesTable createAlias(String alias) {
    return $SessionTemplatesTable(attachedDatabase, alias);
  }
}

class SessionTemplate extends DataClass implements Insertable<SessionTemplate> {
  final String id;
  final String programId;
  final String name;
  final int position;
  const SessionTemplate({required this.id, required this.programId, required this.name, required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['program_id'] = Variable<String>(programId);
    map['name'] = Variable<String>(name);
    map['position'] = Variable<int>(position);
    return map;
  }

  SessionTemplatesCompanion toCompanion(bool nullToAbsent) {
    return SessionTemplatesCompanion(
      id: Value(id),
      programId: Value(programId),
      name: Value(name),
      position: Value(position),
    );
  }

  factory SessionTemplate.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionTemplate(
      id: serializer.fromJson<String>(json['id']),
      programId: serializer.fromJson<String>(json['programId']),
      name: serializer.fromJson<String>(json['name']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'programId': serializer.toJson<String>(programId),
      'name': serializer.toJson<String>(name),
      'position': serializer.toJson<int>(position),
    };
  }

  SessionTemplate copyWith({String? id, String? programId, String? name, int? position}) => SessionTemplate(
    id: id ?? this.id,
    programId: programId ?? this.programId,
    name: name ?? this.name,
    position: position ?? this.position,
  );
  SessionTemplate copyWithCompanion(SessionTemplatesCompanion data) {
    return SessionTemplate(
      id: data.id.present ? data.id.value : this.id,
      programId: data.programId.present ? data.programId.value : this.programId,
      name: data.name.present ? data.name.value : this.name,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionTemplate(')
          ..write('id: $id, ')
          ..write('programId: $programId, ')
          ..write('name: $name, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, programId, name, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionTemplate &&
          other.id == this.id &&
          other.programId == this.programId &&
          other.name == this.name &&
          other.position == this.position);
}

class SessionTemplatesCompanion extends UpdateCompanion<SessionTemplate> {
  final Value<String> id;
  final Value<String> programId;
  final Value<String> name;
  final Value<int> position;
  final Value<int> rowid;
  const SessionTemplatesCompanion({
    this.id = const Value.absent(),
    this.programId = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionTemplatesCompanion.insert({
    required String id,
    required String programId,
    required String name,
    required int position,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       programId = Value(programId),
       name = Value(name),
       position = Value(position);
  static Insertable<SessionTemplate> custom({
    Expression<String>? id,
    Expression<String>? programId,
    Expression<String>? name,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (programId != null) 'program_id': programId,
      if (name != null) 'name': name,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionTemplatesCompanion copyWith({
    Value<String>? id,
    Value<String>? programId,
    Value<String>? name,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return SessionTemplatesCompanion(
      id: id ?? this.id,
      programId: programId ?? this.programId,
      name: name ?? this.name,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (programId.present) {
      map['program_id'] = Variable<String>(programId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionTemplatesCompanion(')
          ..write('id: $id, ')
          ..write('programId: $programId, ')
          ..write('name: $name, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProgramWeekDaysTable extends ProgramWeekDays with TableInfo<$ProgramWeekDaysTable, ProgramWeekDay> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProgramWeekDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _programIdMeta = const VerificationMeta('programId');
  @override
  late final GeneratedColumn<String> programId = GeneratedColumn<String>(
    'program_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES programs (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _weekdayMeta = const VerificationMeta('weekday');
  @override
  late final GeneratedColumn<int> weekday = GeneratedColumn<int>(
    'weekday',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta('templateId');
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES session_templates (id) ON DELETE CASCADE'),
  );
  @override
  List<GeneratedColumn> get $columns => [programId, weekday, templateId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'program_week_days';
  @override
  VerificationContext validateIntegrity(Insertable<ProgramWeekDay> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('program_id')) {
      context.handle(_programIdMeta, programId.isAcceptableOrUnknown(data['program_id']!, _programIdMeta));
    } else if (isInserting) {
      context.missing(_programIdMeta);
    }
    if (data.containsKey('weekday')) {
      context.handle(_weekdayMeta, weekday.isAcceptableOrUnknown(data['weekday']!, _weekdayMeta));
    } else if (isInserting) {
      context.missing(_weekdayMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(_templateIdMeta, templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta));
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {programId, weekday};
  @override
  ProgramWeekDay map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProgramWeekDay(
      programId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}program_id'])!,
      weekday: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}weekday'])!,
      templateId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}template_id'])!,
    );
  }

  @override
  $ProgramWeekDaysTable createAlias(String alias) {
    return $ProgramWeekDaysTable(attachedDatabase, alias);
  }
}

class ProgramWeekDay extends DataClass implements Insertable<ProgramWeekDay> {
  final String programId;
  final int weekday;
  final String templateId;
  const ProgramWeekDay({required this.programId, required this.weekday, required this.templateId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['program_id'] = Variable<String>(programId);
    map['weekday'] = Variable<int>(weekday);
    map['template_id'] = Variable<String>(templateId);
    return map;
  }

  ProgramWeekDaysCompanion toCompanion(bool nullToAbsent) {
    return ProgramWeekDaysCompanion(
      programId: Value(programId),
      weekday: Value(weekday),
      templateId: Value(templateId),
    );
  }

  factory ProgramWeekDay.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProgramWeekDay(
      programId: serializer.fromJson<String>(json['programId']),
      weekday: serializer.fromJson<int>(json['weekday']),
      templateId: serializer.fromJson<String>(json['templateId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'programId': serializer.toJson<String>(programId),
      'weekday': serializer.toJson<int>(weekday),
      'templateId': serializer.toJson<String>(templateId),
    };
  }

  ProgramWeekDay copyWith({String? programId, int? weekday, String? templateId}) => ProgramWeekDay(
    programId: programId ?? this.programId,
    weekday: weekday ?? this.weekday,
    templateId: templateId ?? this.templateId,
  );
  ProgramWeekDay copyWithCompanion(ProgramWeekDaysCompanion data) {
    return ProgramWeekDay(
      programId: data.programId.present ? data.programId.value : this.programId,
      weekday: data.weekday.present ? data.weekday.value : this.weekday,
      templateId: data.templateId.present ? data.templateId.value : this.templateId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProgramWeekDay(')
          ..write('programId: $programId, ')
          ..write('weekday: $weekday, ')
          ..write('templateId: $templateId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(programId, weekday, templateId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProgramWeekDay &&
          other.programId == this.programId &&
          other.weekday == this.weekday &&
          other.templateId == this.templateId);
}

class ProgramWeekDaysCompanion extends UpdateCompanion<ProgramWeekDay> {
  final Value<String> programId;
  final Value<int> weekday;
  final Value<String> templateId;
  final Value<int> rowid;
  const ProgramWeekDaysCompanion({
    this.programId = const Value.absent(),
    this.weekday = const Value.absent(),
    this.templateId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProgramWeekDaysCompanion.insert({
    required String programId,
    required int weekday,
    required String templateId,
    this.rowid = const Value.absent(),
  }) : programId = Value(programId),
       weekday = Value(weekday),
       templateId = Value(templateId);
  static Insertable<ProgramWeekDay> custom({
    Expression<String>? programId,
    Expression<int>? weekday,
    Expression<String>? templateId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (programId != null) 'program_id': programId,
      if (weekday != null) 'weekday': weekday,
      if (templateId != null) 'template_id': templateId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProgramWeekDaysCompanion copyWith({
    Value<String>? programId,
    Value<int>? weekday,
    Value<String>? templateId,
    Value<int>? rowid,
  }) {
    return ProgramWeekDaysCompanion(
      programId: programId ?? this.programId,
      weekday: weekday ?? this.weekday,
      templateId: templateId ?? this.templateId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (programId.present) {
      map['program_id'] = Variable<String>(programId.value);
    }
    if (weekday.present) {
      map['weekday'] = Variable<int>(weekday.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProgramWeekDaysCompanion(')
          ..write('programId: $programId, ')
          ..write('weekday: $weekday, ')
          ..write('templateId: $templateId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TemplateItemsTable extends TemplateItems with TableInfo<$TemplateItemsTable, TemplateItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TemplateItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta('templateId');
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES session_templates (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta('exerciseId');
  @override
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _circuitIdMeta = const VerificationMeta('circuitId');
  @override
  late final GeneratedColumn<String> circuitId = GeneratedColumn<String>(
    'circuit_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES circuits (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ExerciseFormat, String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ExerciseFormat>($TemplateItemsTable.$converterformat);
  static const VerificationMeta _setsMeta = const VerificationMeta('sets');
  @override
  late final GeneratedColumn<int> sets = GeneratedColumn<int>(
    'sets',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMinMeta = const VerificationMeta('repsMin');
  @override
  late final GeneratedColumn<int> repsMin = GeneratedColumn<int>(
    'reps_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMaxMeta = const VerificationMeta('repsMax');
  @override
  late final GeneratedColumn<int> repsMax = GeneratedColumn<int>(
    'reps_max',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _restSecondsMeta = const VerificationMeta('restSeconds');
  @override
  late final GeneratedColumn<int> restSeconds = GeneratedColumn<int>(
    'rest_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceWeightKgMeta = const VerificationMeta('referenceWeightKg');
  @override
  late final GeneratedColumn<double> referenceWeightKg = GeneratedColumn<double>(
    'reference_weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceRpeMeta = const VerificationMeta('referenceRpe');
  @override
  late final GeneratedColumn<double> referenceRpe = GeneratedColumn<double>(
    'reference_rpe',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _groupKeyMeta = const VerificationMeta('groupKey');
  @override
  late final GeneratedColumn<String> groupKey = GeneratedColumn<String>(
    'group_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _roundsMeta = const VerificationMeta('rounds');
  @override
  late final GeneratedColumn<int> rounds = GeneratedColumn<int>(
    'rounds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _everySecondsMeta = const VerificationMeta('everySeconds');
  @override
  late final GeneratedColumn<int> everySeconds = GeneratedColumn<int>(
    'every_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workSecondsMeta = const VerificationMeta('workSeconds');
  @override
  late final GeneratedColumn<int> workSeconds = GeneratedColumn<int>(
    'work_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offSecondsMeta = const VerificationMeta('offSeconds');
  @override
  late final GeneratedColumn<int> offSeconds = GeneratedColumn<int>(
    'off_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeSecondsMeta = const VerificationMeta('timeSeconds');
  @override
  late final GeneratedColumn<int> timeSeconds = GeneratedColumn<int>(
    'time_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceRepsMeta = const VerificationMeta('referenceReps');
  @override
  late final GeneratedColumn<int> referenceReps = GeneratedColumn<int>(
    'reference_reps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _referenceSessionIdMeta = const VerificationMeta('referenceSessionId');
  @override
  late final GeneratedColumn<String> referenceSessionId = GeneratedColumn<String>(
    'reference_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousReferenceWeightKgMeta = const VerificationMeta('previousReferenceWeightKg');
  @override
  late final GeneratedColumn<double> previousReferenceWeightKg = GeneratedColumn<double>(
    'previous_reference_weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousReferenceRepsMeta = const VerificationMeta('previousReferenceReps');
  @override
  late final GeneratedColumn<int> previousReferenceReps = GeneratedColumn<int>(
    'previous_reference_reps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousReferenceRpeMeta = const VerificationMeta('previousReferenceRpe');
  @override
  late final GeneratedColumn<double> previousReferenceRpe = GeneratedColumn<double>(
    'previous_reference_rpe',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    templateId,
    position,
    exerciseId,
    circuitId,
    format,
    sets,
    repsMin,
    repsMax,
    restSeconds,
    referenceWeightKg,
    referenceRpe,
    groupKey,
    rounds,
    everySeconds,
    workSeconds,
    offSeconds,
    timeSeconds,
    referenceReps,
    referenceSessionId,
    previousReferenceWeightKg,
    previousReferenceReps,
    previousReferenceRpe,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'template_items';
  @override
  VerificationContext validateIntegrity(Insertable<TemplateItem> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(_templateIdMeta, templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta));
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta, position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(_exerciseIdMeta, exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta));
    }
    if (data.containsKey('circuit_id')) {
      context.handle(_circuitIdMeta, circuitId.isAcceptableOrUnknown(data['circuit_id']!, _circuitIdMeta));
    }
    if (data.containsKey('sets')) {
      context.handle(_setsMeta, sets.isAcceptableOrUnknown(data['sets']!, _setsMeta));
    }
    if (data.containsKey('reps_min')) {
      context.handle(_repsMinMeta, repsMin.isAcceptableOrUnknown(data['reps_min']!, _repsMinMeta));
    }
    if (data.containsKey('reps_max')) {
      context.handle(_repsMaxMeta, repsMax.isAcceptableOrUnknown(data['reps_max']!, _repsMaxMeta));
    }
    if (data.containsKey('rest_seconds')) {
      context.handle(_restSecondsMeta, restSeconds.isAcceptableOrUnknown(data['rest_seconds']!, _restSecondsMeta));
    }
    if (data.containsKey('reference_weight_kg')) {
      context.handle(
        _referenceWeightKgMeta,
        referenceWeightKg.isAcceptableOrUnknown(data['reference_weight_kg']!, _referenceWeightKgMeta),
      );
    }
    if (data.containsKey('reference_rpe')) {
      context.handle(_referenceRpeMeta, referenceRpe.isAcceptableOrUnknown(data['reference_rpe']!, _referenceRpeMeta));
    }
    if (data.containsKey('group_key')) {
      context.handle(_groupKeyMeta, groupKey.isAcceptableOrUnknown(data['group_key']!, _groupKeyMeta));
    }
    if (data.containsKey('rounds')) {
      context.handle(_roundsMeta, rounds.isAcceptableOrUnknown(data['rounds']!, _roundsMeta));
    }
    if (data.containsKey('every_seconds')) {
      context.handle(_everySecondsMeta, everySeconds.isAcceptableOrUnknown(data['every_seconds']!, _everySecondsMeta));
    }
    if (data.containsKey('work_seconds')) {
      context.handle(_workSecondsMeta, workSeconds.isAcceptableOrUnknown(data['work_seconds']!, _workSecondsMeta));
    }
    if (data.containsKey('off_seconds')) {
      context.handle(_offSecondsMeta, offSeconds.isAcceptableOrUnknown(data['off_seconds']!, _offSecondsMeta));
    }
    if (data.containsKey('time_seconds')) {
      context.handle(_timeSecondsMeta, timeSeconds.isAcceptableOrUnknown(data['time_seconds']!, _timeSecondsMeta));
    }
    if (data.containsKey('reference_reps')) {
      context.handle(
        _referenceRepsMeta,
        referenceReps.isAcceptableOrUnknown(data['reference_reps']!, _referenceRepsMeta),
      );
    }
    if (data.containsKey('reference_session_id')) {
      context.handle(
        _referenceSessionIdMeta,
        referenceSessionId.isAcceptableOrUnknown(data['reference_session_id']!, _referenceSessionIdMeta),
      );
    }
    if (data.containsKey('previous_reference_weight_kg')) {
      context.handle(
        _previousReferenceWeightKgMeta,
        previousReferenceWeightKg.isAcceptableOrUnknown(
          data['previous_reference_weight_kg']!,
          _previousReferenceWeightKgMeta,
        ),
      );
    }
    if (data.containsKey('previous_reference_reps')) {
      context.handle(
        _previousReferenceRepsMeta,
        previousReferenceReps.isAcceptableOrUnknown(data['previous_reference_reps']!, _previousReferenceRepsMeta),
      );
    }
    if (data.containsKey('previous_reference_rpe')) {
      context.handle(
        _previousReferenceRpeMeta,
        previousReferenceRpe.isAcceptableOrUnknown(data['previous_reference_rpe']!, _previousReferenceRpeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TemplateItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TemplateItem(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      templateId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}template_id'])!,
      position: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      exerciseId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}exercise_id']),
      circuitId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}circuit_id']),
      format: $TemplateItemsTable.$converterformat.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}format'])!,
      ),
      sets: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sets']),
      repsMin: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reps_min']),
      repsMax: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reps_max']),
      restSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rest_seconds']),
      referenceWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}reference_weight_kg'],
      ),
      referenceRpe: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}reference_rpe']),
      groupKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}group_key']),
      rounds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rounds']),
      everySeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}every_seconds']),
      workSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_seconds']),
      offSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}off_seconds']),
      timeSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}time_seconds']),
      referenceReps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reference_reps']),
      referenceSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_session_id'],
      ),
      previousReferenceWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}previous_reference_weight_kg'],
      ),
      previousReferenceReps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}previous_reference_reps'],
      ),
      previousReferenceRpe: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}previous_reference_rpe'],
      ),
    );
  }

  @override
  $TemplateItemsTable createAlias(String alias) {
    return $TemplateItemsTable(attachedDatabase, alias);
  }

  static TypeConverter<ExerciseFormat, String> $converterformat = const EnumKeyConverter(ExerciseFormat.values);
}

class TemplateItem extends DataClass implements Insertable<TemplateItem> {
  final String id;
  final String templateId;
  final int position;
  final String? exerciseId;
  final String? circuitId;
  final ExerciseFormat format;
  final int? sets;
  final int? repsMin;
  final int? repsMax;
  final int? restSeconds;
  final double? referenceWeightKg;

  /// RPE de la dernière série qui a fixé la charge de référence (E02-REQ-22). `null` : pas noté.
  final double? referenceRpe;

  /// Superset, triset ou circuit AMRAP : les éléments qui se suivent avec la même clé s'enchaînent.
  final String? groupKey;

  /// Rounds prévus d'un EMOM ou d'un Tabata ; tours visés d'un AMRAP, écrits en fin de séance (E07-REQ-20).
  final int? rounds;
  final int? everySeconds;
  final int? workSeconds;
  final int? offSeconds;
  final int? timeSeconds;

  /// Reps à viser la prochaine fois, écrites avec la charge de référence en fin de séance (E03). `null` : pas encore
  /// calculées ; la séance propose alors le haut de la fourchette.
  final int? referenceReps;

  /// La séance dont la fin a écrit la charge de référence (AD-8, W7, E06-REQ-43.3) : corrigée ou supprimée, elle répare
  /// cette charge. Sans clé étrangère, comme `sessions.program_id` : la suppression d'une séance passée répare d'abord,
  /// puis efface. `null` : la charge vient d'ailleurs (départ, choix à la main, deload, séance d'avant le schéma 15).
  final String? referenceSessionId;

  /// La charge, les reps et le RPE de référence de l'élément avant que la séance de [referenceSessionId] les écrive (W7,
  /// E06-REQ-43.5) : cette séance supprimée, ils reviennent ; corrigée, la charge recalculée part d'eux. `null` avec
  /// [referenceSessionId].
  final double? previousReferenceWeightKg;
  final int? previousReferenceReps;
  final double? previousReferenceRpe;
  const TemplateItem({
    required this.id,
    required this.templateId,
    required this.position,
    this.exerciseId,
    this.circuitId,
    required this.format,
    this.sets,
    this.repsMin,
    this.repsMax,
    this.restSeconds,
    this.referenceWeightKg,
    this.referenceRpe,
    this.groupKey,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
    this.timeSeconds,
    this.referenceReps,
    this.referenceSessionId,
    this.previousReferenceWeightKg,
    this.previousReferenceReps,
    this.previousReferenceRpe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['template_id'] = Variable<String>(templateId);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || exerciseId != null) {
      map['exercise_id'] = Variable<String>(exerciseId);
    }
    if (!nullToAbsent || circuitId != null) {
      map['circuit_id'] = Variable<String>(circuitId);
    }
    {
      map['format'] = Variable<String>($TemplateItemsTable.$converterformat.toSql(format));
    }
    if (!nullToAbsent || sets != null) {
      map['sets'] = Variable<int>(sets);
    }
    if (!nullToAbsent || repsMin != null) {
      map['reps_min'] = Variable<int>(repsMin);
    }
    if (!nullToAbsent || repsMax != null) {
      map['reps_max'] = Variable<int>(repsMax);
    }
    if (!nullToAbsent || restSeconds != null) {
      map['rest_seconds'] = Variable<int>(restSeconds);
    }
    if (!nullToAbsent || referenceWeightKg != null) {
      map['reference_weight_kg'] = Variable<double>(referenceWeightKg);
    }
    if (!nullToAbsent || referenceRpe != null) {
      map['reference_rpe'] = Variable<double>(referenceRpe);
    }
    if (!nullToAbsent || groupKey != null) {
      map['group_key'] = Variable<String>(groupKey);
    }
    if (!nullToAbsent || rounds != null) {
      map['rounds'] = Variable<int>(rounds);
    }
    if (!nullToAbsent || everySeconds != null) {
      map['every_seconds'] = Variable<int>(everySeconds);
    }
    if (!nullToAbsent || workSeconds != null) {
      map['work_seconds'] = Variable<int>(workSeconds);
    }
    if (!nullToAbsent || offSeconds != null) {
      map['off_seconds'] = Variable<int>(offSeconds);
    }
    if (!nullToAbsent || timeSeconds != null) {
      map['time_seconds'] = Variable<int>(timeSeconds);
    }
    if (!nullToAbsent || referenceReps != null) {
      map['reference_reps'] = Variable<int>(referenceReps);
    }
    if (!nullToAbsent || referenceSessionId != null) {
      map['reference_session_id'] = Variable<String>(referenceSessionId);
    }
    if (!nullToAbsent || previousReferenceWeightKg != null) {
      map['previous_reference_weight_kg'] = Variable<double>(previousReferenceWeightKg);
    }
    if (!nullToAbsent || previousReferenceReps != null) {
      map['previous_reference_reps'] = Variable<int>(previousReferenceReps);
    }
    if (!nullToAbsent || previousReferenceRpe != null) {
      map['previous_reference_rpe'] = Variable<double>(previousReferenceRpe);
    }
    return map;
  }

  TemplateItemsCompanion toCompanion(bool nullToAbsent) {
    return TemplateItemsCompanion(
      id: Value(id),
      templateId: Value(templateId),
      position: Value(position),
      exerciseId: exerciseId == null && nullToAbsent ? const Value.absent() : Value(exerciseId),
      circuitId: circuitId == null && nullToAbsent ? const Value.absent() : Value(circuitId),
      format: Value(format),
      sets: sets == null && nullToAbsent ? const Value.absent() : Value(sets),
      repsMin: repsMin == null && nullToAbsent ? const Value.absent() : Value(repsMin),
      repsMax: repsMax == null && nullToAbsent ? const Value.absent() : Value(repsMax),
      restSeconds: restSeconds == null && nullToAbsent ? const Value.absent() : Value(restSeconds),
      referenceWeightKg: referenceWeightKg == null && nullToAbsent ? const Value.absent() : Value(referenceWeightKg),
      referenceRpe: referenceRpe == null && nullToAbsent ? const Value.absent() : Value(referenceRpe),
      groupKey: groupKey == null && nullToAbsent ? const Value.absent() : Value(groupKey),
      rounds: rounds == null && nullToAbsent ? const Value.absent() : Value(rounds),
      everySeconds: everySeconds == null && nullToAbsent ? const Value.absent() : Value(everySeconds),
      workSeconds: workSeconds == null && nullToAbsent ? const Value.absent() : Value(workSeconds),
      offSeconds: offSeconds == null && nullToAbsent ? const Value.absent() : Value(offSeconds),
      timeSeconds: timeSeconds == null && nullToAbsent ? const Value.absent() : Value(timeSeconds),
      referenceReps: referenceReps == null && nullToAbsent ? const Value.absent() : Value(referenceReps),
      referenceSessionId: referenceSessionId == null && nullToAbsent ? const Value.absent() : Value(referenceSessionId),
      previousReferenceWeightKg: previousReferenceWeightKg == null && nullToAbsent
          ? const Value.absent()
          : Value(previousReferenceWeightKg),
      previousReferenceReps: previousReferenceReps == null && nullToAbsent
          ? const Value.absent()
          : Value(previousReferenceReps),
      previousReferenceRpe: previousReferenceRpe == null && nullToAbsent
          ? const Value.absent()
          : Value(previousReferenceRpe),
    );
  }

  factory TemplateItem.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TemplateItem(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String>(json['templateId']),
      position: serializer.fromJson<int>(json['position']),
      exerciseId: serializer.fromJson<String?>(json['exerciseId']),
      circuitId: serializer.fromJson<String?>(json['circuitId']),
      format: serializer.fromJson<ExerciseFormat>(json['format']),
      sets: serializer.fromJson<int?>(json['sets']),
      repsMin: serializer.fromJson<int?>(json['repsMin']),
      repsMax: serializer.fromJson<int?>(json['repsMax']),
      restSeconds: serializer.fromJson<int?>(json['restSeconds']),
      referenceWeightKg: serializer.fromJson<double?>(json['referenceWeightKg']),
      referenceRpe: serializer.fromJson<double?>(json['referenceRpe']),
      groupKey: serializer.fromJson<String?>(json['groupKey']),
      rounds: serializer.fromJson<int?>(json['rounds']),
      everySeconds: serializer.fromJson<int?>(json['everySeconds']),
      workSeconds: serializer.fromJson<int?>(json['workSeconds']),
      offSeconds: serializer.fromJson<int?>(json['offSeconds']),
      timeSeconds: serializer.fromJson<int?>(json['timeSeconds']),
      referenceReps: serializer.fromJson<int?>(json['referenceReps']),
      referenceSessionId: serializer.fromJson<String?>(json['referenceSessionId']),
      previousReferenceWeightKg: serializer.fromJson<double?>(json['previousReferenceWeightKg']),
      previousReferenceReps: serializer.fromJson<int?>(json['previousReferenceReps']),
      previousReferenceRpe: serializer.fromJson<double?>(json['previousReferenceRpe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String>(templateId),
      'position': serializer.toJson<int>(position),
      'exerciseId': serializer.toJson<String?>(exerciseId),
      'circuitId': serializer.toJson<String?>(circuitId),
      'format': serializer.toJson<ExerciseFormat>(format),
      'sets': serializer.toJson<int?>(sets),
      'repsMin': serializer.toJson<int?>(repsMin),
      'repsMax': serializer.toJson<int?>(repsMax),
      'restSeconds': serializer.toJson<int?>(restSeconds),
      'referenceWeightKg': serializer.toJson<double?>(referenceWeightKg),
      'referenceRpe': serializer.toJson<double?>(referenceRpe),
      'groupKey': serializer.toJson<String?>(groupKey),
      'rounds': serializer.toJson<int?>(rounds),
      'everySeconds': serializer.toJson<int?>(everySeconds),
      'workSeconds': serializer.toJson<int?>(workSeconds),
      'offSeconds': serializer.toJson<int?>(offSeconds),
      'timeSeconds': serializer.toJson<int?>(timeSeconds),
      'referenceReps': serializer.toJson<int?>(referenceReps),
      'referenceSessionId': serializer.toJson<String?>(referenceSessionId),
      'previousReferenceWeightKg': serializer.toJson<double?>(previousReferenceWeightKg),
      'previousReferenceReps': serializer.toJson<int?>(previousReferenceReps),
      'previousReferenceRpe': serializer.toJson<double?>(previousReferenceRpe),
    };
  }

  TemplateItem copyWith({
    String? id,
    String? templateId,
    int? position,
    Value<String?> exerciseId = const Value.absent(),
    Value<String?> circuitId = const Value.absent(),
    ExerciseFormat? format,
    Value<int?> sets = const Value.absent(),
    Value<int?> repsMin = const Value.absent(),
    Value<int?> repsMax = const Value.absent(),
    Value<int?> restSeconds = const Value.absent(),
    Value<double?> referenceWeightKg = const Value.absent(),
    Value<double?> referenceRpe = const Value.absent(),
    Value<String?> groupKey = const Value.absent(),
    Value<int?> rounds = const Value.absent(),
    Value<int?> everySeconds = const Value.absent(),
    Value<int?> workSeconds = const Value.absent(),
    Value<int?> offSeconds = const Value.absent(),
    Value<int?> timeSeconds = const Value.absent(),
    Value<int?> referenceReps = const Value.absent(),
    Value<String?> referenceSessionId = const Value.absent(),
    Value<double?> previousReferenceWeightKg = const Value.absent(),
    Value<int?> previousReferenceReps = const Value.absent(),
    Value<double?> previousReferenceRpe = const Value.absent(),
  }) => TemplateItem(
    id: id ?? this.id,
    templateId: templateId ?? this.templateId,
    position: position ?? this.position,
    exerciseId: exerciseId.present ? exerciseId.value : this.exerciseId,
    circuitId: circuitId.present ? circuitId.value : this.circuitId,
    format: format ?? this.format,
    sets: sets.present ? sets.value : this.sets,
    repsMin: repsMin.present ? repsMin.value : this.repsMin,
    repsMax: repsMax.present ? repsMax.value : this.repsMax,
    restSeconds: restSeconds.present ? restSeconds.value : this.restSeconds,
    referenceWeightKg: referenceWeightKg.present ? referenceWeightKg.value : this.referenceWeightKg,
    referenceRpe: referenceRpe.present ? referenceRpe.value : this.referenceRpe,
    groupKey: groupKey.present ? groupKey.value : this.groupKey,
    rounds: rounds.present ? rounds.value : this.rounds,
    everySeconds: everySeconds.present ? everySeconds.value : this.everySeconds,
    workSeconds: workSeconds.present ? workSeconds.value : this.workSeconds,
    offSeconds: offSeconds.present ? offSeconds.value : this.offSeconds,
    timeSeconds: timeSeconds.present ? timeSeconds.value : this.timeSeconds,
    referenceReps: referenceReps.present ? referenceReps.value : this.referenceReps,
    referenceSessionId: referenceSessionId.present ? referenceSessionId.value : this.referenceSessionId,
    previousReferenceWeightKg: previousReferenceWeightKg.present
        ? previousReferenceWeightKg.value
        : this.previousReferenceWeightKg,
    previousReferenceReps: previousReferenceReps.present ? previousReferenceReps.value : this.previousReferenceReps,
    previousReferenceRpe: previousReferenceRpe.present ? previousReferenceRpe.value : this.previousReferenceRpe,
  );
  TemplateItem copyWithCompanion(TemplateItemsCompanion data) {
    return TemplateItem(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present ? data.templateId.value : this.templateId,
      position: data.position.present ? data.position.value : this.position,
      exerciseId: data.exerciseId.present ? data.exerciseId.value : this.exerciseId,
      circuitId: data.circuitId.present ? data.circuitId.value : this.circuitId,
      format: data.format.present ? data.format.value : this.format,
      sets: data.sets.present ? data.sets.value : this.sets,
      repsMin: data.repsMin.present ? data.repsMin.value : this.repsMin,
      repsMax: data.repsMax.present ? data.repsMax.value : this.repsMax,
      restSeconds: data.restSeconds.present ? data.restSeconds.value : this.restSeconds,
      referenceWeightKg: data.referenceWeightKg.present ? data.referenceWeightKg.value : this.referenceWeightKg,
      referenceRpe: data.referenceRpe.present ? data.referenceRpe.value : this.referenceRpe,
      groupKey: data.groupKey.present ? data.groupKey.value : this.groupKey,
      rounds: data.rounds.present ? data.rounds.value : this.rounds,
      everySeconds: data.everySeconds.present ? data.everySeconds.value : this.everySeconds,
      workSeconds: data.workSeconds.present ? data.workSeconds.value : this.workSeconds,
      offSeconds: data.offSeconds.present ? data.offSeconds.value : this.offSeconds,
      timeSeconds: data.timeSeconds.present ? data.timeSeconds.value : this.timeSeconds,
      referenceReps: data.referenceReps.present ? data.referenceReps.value : this.referenceReps,
      referenceSessionId: data.referenceSessionId.present ? data.referenceSessionId.value : this.referenceSessionId,
      previousReferenceWeightKg: data.previousReferenceWeightKg.present
          ? data.previousReferenceWeightKg.value
          : this.previousReferenceWeightKg,
      previousReferenceReps: data.previousReferenceReps.present
          ? data.previousReferenceReps.value
          : this.previousReferenceReps,
      previousReferenceRpe: data.previousReferenceRpe.present
          ? data.previousReferenceRpe.value
          : this.previousReferenceRpe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TemplateItem(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('position: $position, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('circuitId: $circuitId, ')
          ..write('format: $format, ')
          ..write('sets: $sets, ')
          ..write('repsMin: $repsMin, ')
          ..write('repsMax: $repsMax, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('referenceWeightKg: $referenceWeightKg, ')
          ..write('referenceRpe: $referenceRpe, ')
          ..write('groupKey: $groupKey, ')
          ..write('rounds: $rounds, ')
          ..write('everySeconds: $everySeconds, ')
          ..write('workSeconds: $workSeconds, ')
          ..write('offSeconds: $offSeconds, ')
          ..write('timeSeconds: $timeSeconds, ')
          ..write('referenceReps: $referenceReps, ')
          ..write('referenceSessionId: $referenceSessionId, ')
          ..write('previousReferenceWeightKg: $previousReferenceWeightKg, ')
          ..write('previousReferenceReps: $previousReferenceReps, ')
          ..write('previousReferenceRpe: $previousReferenceRpe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    templateId,
    position,
    exerciseId,
    circuitId,
    format,
    sets,
    repsMin,
    repsMax,
    restSeconds,
    referenceWeightKg,
    referenceRpe,
    groupKey,
    rounds,
    everySeconds,
    workSeconds,
    offSeconds,
    timeSeconds,
    referenceReps,
    referenceSessionId,
    previousReferenceWeightKg,
    previousReferenceReps,
    previousReferenceRpe,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TemplateItem &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.position == this.position &&
          other.exerciseId == this.exerciseId &&
          other.circuitId == this.circuitId &&
          other.format == this.format &&
          other.sets == this.sets &&
          other.repsMin == this.repsMin &&
          other.repsMax == this.repsMax &&
          other.restSeconds == this.restSeconds &&
          other.referenceWeightKg == this.referenceWeightKg &&
          other.referenceRpe == this.referenceRpe &&
          other.groupKey == this.groupKey &&
          other.rounds == this.rounds &&
          other.everySeconds == this.everySeconds &&
          other.workSeconds == this.workSeconds &&
          other.offSeconds == this.offSeconds &&
          other.timeSeconds == this.timeSeconds &&
          other.referenceReps == this.referenceReps &&
          other.referenceSessionId == this.referenceSessionId &&
          other.previousReferenceWeightKg == this.previousReferenceWeightKg &&
          other.previousReferenceReps == this.previousReferenceReps &&
          other.previousReferenceRpe == this.previousReferenceRpe);
}

class TemplateItemsCompanion extends UpdateCompanion<TemplateItem> {
  final Value<String> id;
  final Value<String> templateId;
  final Value<int> position;
  final Value<String?> exerciseId;
  final Value<String?> circuitId;
  final Value<ExerciseFormat> format;
  final Value<int?> sets;
  final Value<int?> repsMin;
  final Value<int?> repsMax;
  final Value<int?> restSeconds;
  final Value<double?> referenceWeightKg;
  final Value<double?> referenceRpe;
  final Value<String?> groupKey;
  final Value<int?> rounds;
  final Value<int?> everySeconds;
  final Value<int?> workSeconds;
  final Value<int?> offSeconds;
  final Value<int?> timeSeconds;
  final Value<int?> referenceReps;
  final Value<String?> referenceSessionId;
  final Value<double?> previousReferenceWeightKg;
  final Value<int?> previousReferenceReps;
  final Value<double?> previousReferenceRpe;
  final Value<int> rowid;
  const TemplateItemsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.position = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.circuitId = const Value.absent(),
    this.format = const Value.absent(),
    this.sets = const Value.absent(),
    this.repsMin = const Value.absent(),
    this.repsMax = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.referenceWeightKg = const Value.absent(),
    this.referenceRpe = const Value.absent(),
    this.groupKey = const Value.absent(),
    this.rounds = const Value.absent(),
    this.everySeconds = const Value.absent(),
    this.workSeconds = const Value.absent(),
    this.offSeconds = const Value.absent(),
    this.timeSeconds = const Value.absent(),
    this.referenceReps = const Value.absent(),
    this.referenceSessionId = const Value.absent(),
    this.previousReferenceWeightKg = const Value.absent(),
    this.previousReferenceReps = const Value.absent(),
    this.previousReferenceRpe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TemplateItemsCompanion.insert({
    required String id,
    required String templateId,
    required int position,
    this.exerciseId = const Value.absent(),
    this.circuitId = const Value.absent(),
    required ExerciseFormat format,
    this.sets = const Value.absent(),
    this.repsMin = const Value.absent(),
    this.repsMax = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.referenceWeightKg = const Value.absent(),
    this.referenceRpe = const Value.absent(),
    this.groupKey = const Value.absent(),
    this.rounds = const Value.absent(),
    this.everySeconds = const Value.absent(),
    this.workSeconds = const Value.absent(),
    this.offSeconds = const Value.absent(),
    this.timeSeconds = const Value.absent(),
    this.referenceReps = const Value.absent(),
    this.referenceSessionId = const Value.absent(),
    this.previousReferenceWeightKg = const Value.absent(),
    this.previousReferenceReps = const Value.absent(),
    this.previousReferenceRpe = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       templateId = Value(templateId),
       position = Value(position),
       format = Value(format);
  static Insertable<TemplateItem> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<int>? position,
    Expression<String>? exerciseId,
    Expression<String>? circuitId,
    Expression<String>? format,
    Expression<int>? sets,
    Expression<int>? repsMin,
    Expression<int>? repsMax,
    Expression<int>? restSeconds,
    Expression<double>? referenceWeightKg,
    Expression<double>? referenceRpe,
    Expression<String>? groupKey,
    Expression<int>? rounds,
    Expression<int>? everySeconds,
    Expression<int>? workSeconds,
    Expression<int>? offSeconds,
    Expression<int>? timeSeconds,
    Expression<int>? referenceReps,
    Expression<String>? referenceSessionId,
    Expression<double>? previousReferenceWeightKg,
    Expression<int>? previousReferenceReps,
    Expression<double>? previousReferenceRpe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (position != null) 'position': position,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (circuitId != null) 'circuit_id': circuitId,
      if (format != null) 'format': format,
      if (sets != null) 'sets': sets,
      if (repsMin != null) 'reps_min': repsMin,
      if (repsMax != null) 'reps_max': repsMax,
      if (restSeconds != null) 'rest_seconds': restSeconds,
      if (referenceWeightKg != null) 'reference_weight_kg': referenceWeightKg,
      if (referenceRpe != null) 'reference_rpe': referenceRpe,
      if (groupKey != null) 'group_key': groupKey,
      if (rounds != null) 'rounds': rounds,
      if (everySeconds != null) 'every_seconds': everySeconds,
      if (workSeconds != null) 'work_seconds': workSeconds,
      if (offSeconds != null) 'off_seconds': offSeconds,
      if (timeSeconds != null) 'time_seconds': timeSeconds,
      if (referenceReps != null) 'reference_reps': referenceReps,
      if (referenceSessionId != null) 'reference_session_id': referenceSessionId,
      if (previousReferenceWeightKg != null) 'previous_reference_weight_kg': previousReferenceWeightKg,
      if (previousReferenceReps != null) 'previous_reference_reps': previousReferenceReps,
      if (previousReferenceRpe != null) 'previous_reference_rpe': previousReferenceRpe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TemplateItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? templateId,
    Value<int>? position,
    Value<String?>? exerciseId,
    Value<String?>? circuitId,
    Value<ExerciseFormat>? format,
    Value<int?>? sets,
    Value<int?>? repsMin,
    Value<int?>? repsMax,
    Value<int?>? restSeconds,
    Value<double?>? referenceWeightKg,
    Value<double?>? referenceRpe,
    Value<String?>? groupKey,
    Value<int?>? rounds,
    Value<int?>? everySeconds,
    Value<int?>? workSeconds,
    Value<int?>? offSeconds,
    Value<int?>? timeSeconds,
    Value<int?>? referenceReps,
    Value<String?>? referenceSessionId,
    Value<double?>? previousReferenceWeightKg,
    Value<int?>? previousReferenceReps,
    Value<double?>? previousReferenceRpe,
    Value<int>? rowid,
  }) {
    return TemplateItemsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      position: position ?? this.position,
      exerciseId: exerciseId ?? this.exerciseId,
      circuitId: circuitId ?? this.circuitId,
      format: format ?? this.format,
      sets: sets ?? this.sets,
      repsMin: repsMin ?? this.repsMin,
      repsMax: repsMax ?? this.repsMax,
      restSeconds: restSeconds ?? this.restSeconds,
      referenceWeightKg: referenceWeightKg ?? this.referenceWeightKg,
      referenceRpe: referenceRpe ?? this.referenceRpe,
      groupKey: groupKey ?? this.groupKey,
      rounds: rounds ?? this.rounds,
      everySeconds: everySeconds ?? this.everySeconds,
      workSeconds: workSeconds ?? this.workSeconds,
      offSeconds: offSeconds ?? this.offSeconds,
      timeSeconds: timeSeconds ?? this.timeSeconds,
      referenceReps: referenceReps ?? this.referenceReps,
      referenceSessionId: referenceSessionId ?? this.referenceSessionId,
      previousReferenceWeightKg: previousReferenceWeightKg ?? this.previousReferenceWeightKg,
      previousReferenceReps: previousReferenceReps ?? this.previousReferenceReps,
      previousReferenceRpe: previousReferenceRpe ?? this.previousReferenceRpe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (circuitId.present) {
      map['circuit_id'] = Variable<String>(circuitId.value);
    }
    if (format.present) {
      map['format'] = Variable<String>($TemplateItemsTable.$converterformat.toSql(format.value));
    }
    if (sets.present) {
      map['sets'] = Variable<int>(sets.value);
    }
    if (repsMin.present) {
      map['reps_min'] = Variable<int>(repsMin.value);
    }
    if (repsMax.present) {
      map['reps_max'] = Variable<int>(repsMax.value);
    }
    if (restSeconds.present) {
      map['rest_seconds'] = Variable<int>(restSeconds.value);
    }
    if (referenceWeightKg.present) {
      map['reference_weight_kg'] = Variable<double>(referenceWeightKg.value);
    }
    if (referenceRpe.present) {
      map['reference_rpe'] = Variable<double>(referenceRpe.value);
    }
    if (groupKey.present) {
      map['group_key'] = Variable<String>(groupKey.value);
    }
    if (rounds.present) {
      map['rounds'] = Variable<int>(rounds.value);
    }
    if (everySeconds.present) {
      map['every_seconds'] = Variable<int>(everySeconds.value);
    }
    if (workSeconds.present) {
      map['work_seconds'] = Variable<int>(workSeconds.value);
    }
    if (offSeconds.present) {
      map['off_seconds'] = Variable<int>(offSeconds.value);
    }
    if (timeSeconds.present) {
      map['time_seconds'] = Variable<int>(timeSeconds.value);
    }
    if (referenceReps.present) {
      map['reference_reps'] = Variable<int>(referenceReps.value);
    }
    if (referenceSessionId.present) {
      map['reference_session_id'] = Variable<String>(referenceSessionId.value);
    }
    if (previousReferenceWeightKg.present) {
      map['previous_reference_weight_kg'] = Variable<double>(previousReferenceWeightKg.value);
    }
    if (previousReferenceReps.present) {
      map['previous_reference_reps'] = Variable<int>(previousReferenceReps.value);
    }
    if (previousReferenceRpe.present) {
      map['previous_reference_rpe'] = Variable<double>(previousReferenceRpe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TemplateItemsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('position: $position, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('circuitId: $circuitId, ')
          ..write('format: $format, ')
          ..write('sets: $sets, ')
          ..write('repsMin: $repsMin, ')
          ..write('repsMax: $repsMax, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('referenceWeightKg: $referenceWeightKg, ')
          ..write('referenceRpe: $referenceRpe, ')
          ..write('groupKey: $groupKey, ')
          ..write('rounds: $rounds, ')
          ..write('everySeconds: $everySeconds, ')
          ..write('workSeconds: $workSeconds, ')
          ..write('offSeconds: $offSeconds, ')
          ..write('timeSeconds: $timeSeconds, ')
          ..write('referenceReps: $referenceReps, ')
          ..write('referenceSessionId: $referenceSessionId, ')
          ..write('previousReferenceWeightKg: $previousReferenceWeightKg, ')
          ..write('previousReferenceReps: $previousReferenceReps, ')
          ..write('previousReferenceRpe: $previousReferenceRpe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions with TableInfo<$SessionsTable, Session> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta('templateId');
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES session_templates (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _placeIdMeta = const VerificationMeta('placeId');
  @override
  late final GeneratedColumn<String> placeId = GeneratedColumn<String>(
    'place_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES places (id)'),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<int> endedAt = GeneratedColumn<int>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Feeling?, String> feeling = GeneratedColumn<String>(
    'feeling',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Feeling?>($SessionsTable.$converterfeelingn);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _isDeloadMeta = const VerificationMeta('isDeload');
  @override
  late final GeneratedColumn<bool> isDeload = GeneratedColumn<bool>(
    'is_deload',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_deload" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _programIdMeta = const VerificationMeta('programId');
  @override
  late final GeneratedColumn<String> programId = GeneratedColumn<String>(
    'program_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    templateId,
    name,
    placeId,
    startedAt,
    endedAt,
    feeling,
    note,
    isDeload,
    programId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(Insertable<Session> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(_templateIdMeta, templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('place_id')) {
      context.handle(_placeIdMeta, placeId.isAcceptableOrUnknown(data['place_id']!, _placeIdMeta));
    } else if (isInserting) {
      context.missing(_placeIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta, startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta, endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('is_deload')) {
      context.handle(_isDeloadMeta, isDeload.isAcceptableOrUnknown(data['is_deload']!, _isDeloadMeta));
    }
    if (data.containsKey('program_id')) {
      context.handle(_programIdMeta, programId.isAcceptableOrUnknown(data['program_id']!, _programIdMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Session map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Session(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      templateId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}template_id']),
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      placeId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}place_id'])!,
      startedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}started_at'])!,
      endedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ended_at']),
      feeling: $SessionsTable.$converterfeelingn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}feeling']),
      ),
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note'])!,
      isDeload: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_deload'])!,
      programId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}program_id']),
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }

  static TypeConverter<Feeling, String> $converterfeeling = const EnumKeyConverter(Feeling.values);
  static TypeConverter<Feeling?, String?> $converterfeelingn = NullAwareTypeConverter.wrap($converterfeeling);
}

class Session extends DataClass implements Insertable<Session> {
  final String id;
  final String? templateId;
  final String name;
  final String placeId;
  final int startedAt;
  final int? endedAt;
  final Feeling? feeling;
  final String note;

  /// Lancée pendant un deload (E06-REQ-05) : sa copie est divisée, et sa fin ne fait rien progresser (E06-REQ-07).
  final bool isDeload;

  /// Le programme de sa séance type, copié au lancement (AD-7, E06-REQ-57.1) : il reste quand la séance type est
  /// supprimée. Sans clé étrangère, pour qu'un programme supprimé ne l'efface pas. `null` : séance sans séance type.
  final String? programId;
  const Session({
    required this.id,
    this.templateId,
    required this.name,
    required this.placeId,
    required this.startedAt,
    this.endedAt,
    this.feeling,
    required this.note,
    required this.isDeload,
    this.programId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    map['name'] = Variable<String>(name);
    map['place_id'] = Variable<String>(placeId);
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<int>(endedAt);
    }
    if (!nullToAbsent || feeling != null) {
      map['feeling'] = Variable<String>($SessionsTable.$converterfeelingn.toSql(feeling));
    }
    map['note'] = Variable<String>(note);
    map['is_deload'] = Variable<bool>(isDeload);
    if (!nullToAbsent || programId != null) {
      map['program_id'] = Variable<String>(programId);
    }
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      templateId: templateId == null && nullToAbsent ? const Value.absent() : Value(templateId),
      name: Value(name),
      placeId: Value(placeId),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent ? const Value.absent() : Value(endedAt),
      feeling: feeling == null && nullToAbsent ? const Value.absent() : Value(feeling),
      note: Value(note),
      isDeload: Value(isDeload),
      programId: programId == null && nullToAbsent ? const Value.absent() : Value(programId),
    );
  }

  factory Session.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<String>(json['id']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      name: serializer.fromJson<String>(json['name']),
      placeId: serializer.fromJson<String>(json['placeId']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      endedAt: serializer.fromJson<int?>(json['endedAt']),
      feeling: serializer.fromJson<Feeling?>(json['feeling']),
      note: serializer.fromJson<String>(json['note']),
      isDeload: serializer.fromJson<bool>(json['isDeload']),
      programId: serializer.fromJson<String?>(json['programId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'templateId': serializer.toJson<String?>(templateId),
      'name': serializer.toJson<String>(name),
      'placeId': serializer.toJson<String>(placeId),
      'startedAt': serializer.toJson<int>(startedAt),
      'endedAt': serializer.toJson<int?>(endedAt),
      'feeling': serializer.toJson<Feeling?>(feeling),
      'note': serializer.toJson<String>(note),
      'isDeload': serializer.toJson<bool>(isDeload),
      'programId': serializer.toJson<String?>(programId),
    };
  }

  Session copyWith({
    String? id,
    Value<String?> templateId = const Value.absent(),
    String? name,
    String? placeId,
    int? startedAt,
    Value<int?> endedAt = const Value.absent(),
    Value<Feeling?> feeling = const Value.absent(),
    String? note,
    bool? isDeload,
    Value<String?> programId = const Value.absent(),
  }) => Session(
    id: id ?? this.id,
    templateId: templateId.present ? templateId.value : this.templateId,
    name: name ?? this.name,
    placeId: placeId ?? this.placeId,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    feeling: feeling.present ? feeling.value : this.feeling,
    note: note ?? this.note,
    isDeload: isDeload ?? this.isDeload,
    programId: programId.present ? programId.value : this.programId,
  );
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      templateId: data.templateId.present ? data.templateId.value : this.templateId,
      name: data.name.present ? data.name.value : this.name,
      placeId: data.placeId.present ? data.placeId.value : this.placeId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      feeling: data.feeling.present ? data.feeling.value : this.feeling,
      note: data.note.present ? data.note.value : this.note,
      isDeload: data.isDeload.present ? data.isDeload.value : this.isDeload,
      programId: data.programId.present ? data.programId.value : this.programId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('placeId: $placeId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('feeling: $feeling, ')
          ..write('note: $note, ')
          ..write('isDeload: $isDeload, ')
          ..write('programId: $programId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, templateId, name, placeId, startedAt, endedAt, feeling, note, isDeload, programId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session &&
          other.id == this.id &&
          other.templateId == this.templateId &&
          other.name == this.name &&
          other.placeId == this.placeId &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.feeling == this.feeling &&
          other.note == this.note &&
          other.isDeload == this.isDeload &&
          other.programId == this.programId);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<String> id;
  final Value<String?> templateId;
  final Value<String> name;
  final Value<String> placeId;
  final Value<int> startedAt;
  final Value<int?> endedAt;
  final Value<Feeling?> feeling;
  final Value<String> note;
  final Value<bool> isDeload;
  final Value<String?> programId;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.templateId = const Value.absent(),
    this.name = const Value.absent(),
    this.placeId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.feeling = const Value.absent(),
    this.note = const Value.absent(),
    this.isDeload = const Value.absent(),
    this.programId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    this.templateId = const Value.absent(),
    required String name,
    required String placeId,
    required int startedAt,
    this.endedAt = const Value.absent(),
    this.feeling = const Value.absent(),
    this.note = const Value.absent(),
    this.isDeload = const Value.absent(),
    this.programId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       placeId = Value(placeId),
       startedAt = Value(startedAt);
  static Insertable<Session> custom({
    Expression<String>? id,
    Expression<String>? templateId,
    Expression<String>? name,
    Expression<String>? placeId,
    Expression<int>? startedAt,
    Expression<int>? endedAt,
    Expression<String>? feeling,
    Expression<String>? note,
    Expression<bool>? isDeload,
    Expression<String>? programId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (templateId != null) 'template_id': templateId,
      if (name != null) 'name': name,
      if (placeId != null) 'place_id': placeId,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (feeling != null) 'feeling': feeling,
      if (note != null) 'note': note,
      if (isDeload != null) 'is_deload': isDeload,
      if (programId != null) 'program_id': programId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<String?>? templateId,
    Value<String>? name,
    Value<String>? placeId,
    Value<int>? startedAt,
    Value<int?>? endedAt,
    Value<Feeling?>? feeling,
    Value<String>? note,
    Value<bool>? isDeload,
    Value<String?>? programId,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      name: name ?? this.name,
      placeId: placeId ?? this.placeId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      feeling: feeling ?? this.feeling,
      note: note ?? this.note,
      isDeload: isDeload ?? this.isDeload,
      programId: programId ?? this.programId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (placeId.present) {
      map['place_id'] = Variable<String>(placeId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<int>(endedAt.value);
    }
    if (feeling.present) {
      map['feeling'] = Variable<String>($SessionsTable.$converterfeelingn.toSql(feeling.value));
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (isDeload.present) {
      map['is_deload'] = Variable<bool>(isDeload.value);
    }
    if (programId.present) {
      map['program_id'] = Variable<String>(programId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('templateId: $templateId, ')
          ..write('name: $name, ')
          ..write('placeId: $placeId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('feeling: $feeling, ')
          ..write('note: $note, ')
          ..write('isDeload: $isDeload, ')
          ..write('programId: $programId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionEntriesTable extends SessionEntries with TableInfo<$SessionEntriesTable, SessionEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sessions (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta('exerciseId');
  @override
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _circuitIdMeta = const VerificationMeta('circuitId');
  @override
  late final GeneratedColumn<String> circuitId = GeneratedColumn<String>(
    'circuit_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES circuits (id)'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ExerciseFormat, String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ExerciseFormat>($SessionEntriesTable.$converterformat);
  @override
  late final GeneratedColumnWithTypeConverter<Equipment?, String> equipmentOverride = GeneratedColumn<String>(
    'equipment_override',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Equipment?>($SessionEntriesTable.$converterequipmentOverriden);
  static const VerificationMeta _swappedFromExerciseIdMeta = const VerificationMeta('swappedFromExerciseId');
  @override
  late final GeneratedColumn<String> swappedFromExerciseId = GeneratedColumn<String>(
    'swapped_from_exercise_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isExtraMeta = const VerificationMeta('isExtra');
  @override
  late final GeneratedColumn<bool> isExtra = GeneratedColumn<bool>(
    'is_extra',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_extra" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isTempoMeta = const VerificationMeta('isTempo');
  @override
  late final GeneratedColumn<bool> isTempo = GeneratedColumn<bool>(
    'is_tempo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_tempo" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _workSecondsMeta = const VerificationMeta('workSeconds');
  @override
  late final GeneratedColumn<int> workSeconds = GeneratedColumn<int>(
    'work_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plannedSetsMeta = const VerificationMeta('plannedSets');
  @override
  late final GeneratedColumn<int> plannedSets = GeneratedColumn<int>(
    'planned_sets',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMinMeta = const VerificationMeta('repsMin');
  @override
  late final GeneratedColumn<int> repsMin = GeneratedColumn<int>(
    'reps_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMaxMeta = const VerificationMeta('repsMax');
  @override
  late final GeneratedColumn<int> repsMax = GeneratedColumn<int>(
    'reps_max',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _restSecondsMeta = const VerificationMeta('restSeconds');
  @override
  late final GeneratedColumn<int> restSeconds = GeneratedColumn<int>(
    'rest_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _plannedWeightKgMeta = const VerificationMeta('plannedWeightKg');
  @override
  late final GeneratedColumn<double> plannedWeightKg = GeneratedColumn<double>(
    'planned_weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _groupKeyMeta = const VerificationMeta('groupKey');
  @override
  late final GeneratedColumn<String> groupKey = GeneratedColumn<String>(
    'group_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _roundsMeta = const VerificationMeta('rounds');
  @override
  late final GeneratedColumn<int> rounds = GeneratedColumn<int>(
    'rounds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _everySecondsMeta = const VerificationMeta('everySeconds');
  @override
  late final GeneratedColumn<int> everySeconds = GeneratedColumn<int>(
    'every_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offSecondsMeta = const VerificationMeta('offSeconds');
  @override
  late final GeneratedColumn<int> offSeconds = GeneratedColumn<int>(
    'off_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeSecondsMeta = const VerificationMeta('timeSeconds');
  @override
  late final GeneratedColumn<int> timeSeconds = GeneratedColumn<int>(
    'time_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _templateItemIdMeta = const VerificationMeta('templateItemId');
  @override
  late final GeneratedColumn<String> templateItemId = GeneratedColumn<String>(
    'template_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES template_items (id) ON DELETE SET NULL'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SwapReason?, String> swapReason = GeneratedColumn<String>(
    'swap_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<SwapReason?>($SessionEntriesTable.$converterswapReasonn);
  static const VerificationMeta _isKeptInTemplateMeta = const VerificationMeta('isKeptInTemplate');
  @override
  late final GeneratedColumn<bool> isKeptInTemplate = GeneratedColumn<bool>(
    'is_kept_in_template',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_kept_in_template" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _plannedRepsMeta = const VerificationMeta('plannedReps');
  @override
  late final GeneratedColumn<int> plannedReps = GeneratedColumn<int>(
    'planned_reps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isReplacedByHandMeta = const VerificationMeta('isReplacedByHand');
  @override
  late final GeneratedColumn<bool> isReplacedByHand = GeneratedColumn<bool>(
    'is_replaced_by_hand',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_replaced_by_hand" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Equipment?, String> equipment = GeneratedColumn<String>(
    'equipment',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<Equipment?>($SessionEntriesTable.$converterequipmentn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    position,
    exerciseId,
    circuitId,
    format,
    equipmentOverride,
    swappedFromExerciseId,
    isExtra,
    isTempo,
    workSeconds,
    plannedSets,
    repsMin,
    repsMax,
    restSeconds,
    plannedWeightKg,
    groupKey,
    rounds,
    everySeconds,
    offSeconds,
    timeSeconds,
    templateItemId,
    swapReason,
    isKeptInTemplate,
    plannedReps,
    isReplacedByHand,
    equipment,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_entries';
  @override
  VerificationContext validateIntegrity(Insertable<SessionEntry> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(_sessionIdMeta, sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta));
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta, position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(_exerciseIdMeta, exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta));
    }
    if (data.containsKey('circuit_id')) {
      context.handle(_circuitIdMeta, circuitId.isAcceptableOrUnknown(data['circuit_id']!, _circuitIdMeta));
    }
    if (data.containsKey('swapped_from_exercise_id')) {
      context.handle(
        _swappedFromExerciseIdMeta,
        swappedFromExerciseId.isAcceptableOrUnknown(data['swapped_from_exercise_id']!, _swappedFromExerciseIdMeta),
      );
    }
    if (data.containsKey('is_extra')) {
      context.handle(_isExtraMeta, isExtra.isAcceptableOrUnknown(data['is_extra']!, _isExtraMeta));
    }
    if (data.containsKey('is_tempo')) {
      context.handle(_isTempoMeta, isTempo.isAcceptableOrUnknown(data['is_tempo']!, _isTempoMeta));
    }
    if (data.containsKey('work_seconds')) {
      context.handle(_workSecondsMeta, workSeconds.isAcceptableOrUnknown(data['work_seconds']!, _workSecondsMeta));
    }
    if (data.containsKey('planned_sets')) {
      context.handle(_plannedSetsMeta, plannedSets.isAcceptableOrUnknown(data['planned_sets']!, _plannedSetsMeta));
    }
    if (data.containsKey('reps_min')) {
      context.handle(_repsMinMeta, repsMin.isAcceptableOrUnknown(data['reps_min']!, _repsMinMeta));
    }
    if (data.containsKey('reps_max')) {
      context.handle(_repsMaxMeta, repsMax.isAcceptableOrUnknown(data['reps_max']!, _repsMaxMeta));
    }
    if (data.containsKey('rest_seconds')) {
      context.handle(_restSecondsMeta, restSeconds.isAcceptableOrUnknown(data['rest_seconds']!, _restSecondsMeta));
    }
    if (data.containsKey('planned_weight_kg')) {
      context.handle(
        _plannedWeightKgMeta,
        plannedWeightKg.isAcceptableOrUnknown(data['planned_weight_kg']!, _plannedWeightKgMeta),
      );
    }
    if (data.containsKey('group_key')) {
      context.handle(_groupKeyMeta, groupKey.isAcceptableOrUnknown(data['group_key']!, _groupKeyMeta));
    }
    if (data.containsKey('rounds')) {
      context.handle(_roundsMeta, rounds.isAcceptableOrUnknown(data['rounds']!, _roundsMeta));
    }
    if (data.containsKey('every_seconds')) {
      context.handle(_everySecondsMeta, everySeconds.isAcceptableOrUnknown(data['every_seconds']!, _everySecondsMeta));
    }
    if (data.containsKey('off_seconds')) {
      context.handle(_offSecondsMeta, offSeconds.isAcceptableOrUnknown(data['off_seconds']!, _offSecondsMeta));
    }
    if (data.containsKey('time_seconds')) {
      context.handle(_timeSecondsMeta, timeSeconds.isAcceptableOrUnknown(data['time_seconds']!, _timeSecondsMeta));
    }
    if (data.containsKey('template_item_id')) {
      context.handle(
        _templateItemIdMeta,
        templateItemId.isAcceptableOrUnknown(data['template_item_id']!, _templateItemIdMeta),
      );
    }
    if (data.containsKey('is_kept_in_template')) {
      context.handle(
        _isKeptInTemplateMeta,
        isKeptInTemplate.isAcceptableOrUnknown(data['is_kept_in_template']!, _isKeptInTemplateMeta),
      );
    }
    if (data.containsKey('planned_reps')) {
      context.handle(_plannedRepsMeta, plannedReps.isAcceptableOrUnknown(data['planned_reps']!, _plannedRepsMeta));
    }
    if (data.containsKey('is_replaced_by_hand')) {
      context.handle(
        _isReplacedByHandMeta,
        isReplacedByHand.isAcceptableOrUnknown(data['is_replaced_by_hand']!, _isReplacedByHandMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionEntry(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      sessionId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}session_id'])!,
      position: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      exerciseId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}exercise_id']),
      circuitId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}circuit_id']),
      format: $SessionEntriesTable.$converterformat.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}format'])!,
      ),
      equipmentOverride: $SessionEntriesTable.$converterequipmentOverriden.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}equipment_override']),
      ),
      swappedFromExerciseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}swapped_from_exercise_id'],
      ),
      isExtra: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_extra'])!,
      isTempo: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_tempo'])!,
      workSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}work_seconds']),
      plannedSets: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}planned_sets']),
      repsMin: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reps_min']),
      repsMax: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reps_max']),
      restSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rest_seconds']),
      plannedWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}planned_weight_kg'],
      ),
      groupKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}group_key']),
      rounds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rounds']),
      everySeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}every_seconds']),
      offSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}off_seconds']),
      timeSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}time_seconds']),
      templateItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_item_id'],
      ),
      swapReason: $SessionEntriesTable.$converterswapReasonn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}swap_reason']),
      ),
      isKeptInTemplate: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_kept_in_template'],
      ),
      plannedReps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}planned_reps']),
      isReplacedByHand: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_replaced_by_hand'],
      ),
      equipment: $SessionEntriesTable.$converterequipmentn.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}equipment']),
      ),
    );
  }

  @override
  $SessionEntriesTable createAlias(String alias) {
    return $SessionEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<ExerciseFormat, String> $converterformat = const EnumKeyConverter(ExerciseFormat.values);
  static TypeConverter<Equipment, String> $converterequipmentOverride = const EnumKeyConverter(Equipment.values);
  static TypeConverter<Equipment?, String?> $converterequipmentOverriden = NullAwareTypeConverter.wrap(
    $converterequipmentOverride,
  );
  static TypeConverter<SwapReason, String> $converterswapReason = const EnumKeyConverter(SwapReason.values);
  static TypeConverter<SwapReason?, String?> $converterswapReasonn = NullAwareTypeConverter.wrap($converterswapReason);
  static TypeConverter<Equipment, String> $converterequipment = const EnumKeyConverter(Equipment.values);
  static TypeConverter<Equipment?, String?> $converterequipmentn = NullAwareTypeConverter.wrap($converterequipment);
}

class SessionEntry extends DataClass implements Insertable<SessionEntry> {
  final String id;
  final String sessionId;
  final int position;
  final String? exerciseId;
  final String? circuitId;
  final ExerciseFormat format;
  final Equipment? equipmentOverride;
  final String? swappedFromExerciseId;
  final bool isExtra;
  final bool isTempo;
  final int? workSeconds;
  final int? plannedSets;
  final int? repsMin;
  final int? repsMax;
  final int? restSeconds;

  /// Charge de référence de la séance type au lancement, en kg affichés ; pour un AMRAP, celle réglée au départ du
  /// chrono.
  final double? plannedWeightKg;
  final String? groupKey;
  final int? rounds;
  final int? everySeconds;
  final int? offSeconds;
  final int? timeSeconds;
  final String? templateItemId;

  /// Raison du remplacement : « machine prise », « je préfère celui-ci », ou le lieu du jour, posé au lancement (E05) ;
  /// `null` sans remplacement.
  final SwapReason? swapReason;

  /// Le remplaçant prend la place de l'exercice dans sa séance type à la fin de la séance (INV-9).
  /// Nullable pour que la reprise PWA, qui construit ses entrées sans cette colonne, n'ait pas à changer :
  /// `null` se lit faux, et une insertion sans valeur prend le défaut.
  final bool? isKeptInTemplate;

  /// Reps de référence de la séance type au lancement (E03) : la première série les propose ; pour un AMRAP, celles
  /// réglées au départ du chrono.
  final int? plannedReps;

  /// L'exercice a été remplacé à la main pendant la séance (E05-REQ-23) : avec le lieu de la séance, on sait si
  /// l'adaptation suffit. Nullable comme [isKeptInTemplate], pour la reprise PWA ; `null` : on ne sait pas.
  final bool? isReplacedByHand;

  /// Le matériel en vigueur de l'exercice au lancement (E06-REQ-51.2, AD-17) : changer celui de l'exercice ensuite ne
  /// réinterprète pas les séances passées. `null` : celui du catalogue ; pour une séance d'avant le schéma 13 sans
  /// valeur, [equipmentOverride] dit le matériel de la PWA.
  final Equipment? equipment;
  const SessionEntry({
    required this.id,
    required this.sessionId,
    required this.position,
    this.exerciseId,
    this.circuitId,
    required this.format,
    this.equipmentOverride,
    this.swappedFromExerciseId,
    required this.isExtra,
    required this.isTempo,
    this.workSeconds,
    this.plannedSets,
    this.repsMin,
    this.repsMax,
    this.restSeconds,
    this.plannedWeightKg,
    this.groupKey,
    this.rounds,
    this.everySeconds,
    this.offSeconds,
    this.timeSeconds,
    this.templateItemId,
    this.swapReason,
    this.isKeptInTemplate,
    this.plannedReps,
    this.isReplacedByHand,
    this.equipment,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || exerciseId != null) {
      map['exercise_id'] = Variable<String>(exerciseId);
    }
    if (!nullToAbsent || circuitId != null) {
      map['circuit_id'] = Variable<String>(circuitId);
    }
    {
      map['format'] = Variable<String>($SessionEntriesTable.$converterformat.toSql(format));
    }
    if (!nullToAbsent || equipmentOverride != null) {
      map['equipment_override'] = Variable<String>(
        $SessionEntriesTable.$converterequipmentOverriden.toSql(equipmentOverride),
      );
    }
    if (!nullToAbsent || swappedFromExerciseId != null) {
      map['swapped_from_exercise_id'] = Variable<String>(swappedFromExerciseId);
    }
    map['is_extra'] = Variable<bool>(isExtra);
    map['is_tempo'] = Variable<bool>(isTempo);
    if (!nullToAbsent || workSeconds != null) {
      map['work_seconds'] = Variable<int>(workSeconds);
    }
    if (!nullToAbsent || plannedSets != null) {
      map['planned_sets'] = Variable<int>(plannedSets);
    }
    if (!nullToAbsent || repsMin != null) {
      map['reps_min'] = Variable<int>(repsMin);
    }
    if (!nullToAbsent || repsMax != null) {
      map['reps_max'] = Variable<int>(repsMax);
    }
    if (!nullToAbsent || restSeconds != null) {
      map['rest_seconds'] = Variable<int>(restSeconds);
    }
    if (!nullToAbsent || plannedWeightKg != null) {
      map['planned_weight_kg'] = Variable<double>(plannedWeightKg);
    }
    if (!nullToAbsent || groupKey != null) {
      map['group_key'] = Variable<String>(groupKey);
    }
    if (!nullToAbsent || rounds != null) {
      map['rounds'] = Variable<int>(rounds);
    }
    if (!nullToAbsent || everySeconds != null) {
      map['every_seconds'] = Variable<int>(everySeconds);
    }
    if (!nullToAbsent || offSeconds != null) {
      map['off_seconds'] = Variable<int>(offSeconds);
    }
    if (!nullToAbsent || timeSeconds != null) {
      map['time_seconds'] = Variable<int>(timeSeconds);
    }
    if (!nullToAbsent || templateItemId != null) {
      map['template_item_id'] = Variable<String>(templateItemId);
    }
    if (!nullToAbsent || swapReason != null) {
      map['swap_reason'] = Variable<String>($SessionEntriesTable.$converterswapReasonn.toSql(swapReason));
    }
    if (!nullToAbsent || isKeptInTemplate != null) {
      map['is_kept_in_template'] = Variable<bool>(isKeptInTemplate);
    }
    if (!nullToAbsent || plannedReps != null) {
      map['planned_reps'] = Variable<int>(plannedReps);
    }
    if (!nullToAbsent || isReplacedByHand != null) {
      map['is_replaced_by_hand'] = Variable<bool>(isReplacedByHand);
    }
    if (!nullToAbsent || equipment != null) {
      map['equipment'] = Variable<String>($SessionEntriesTable.$converterequipmentn.toSql(equipment));
    }
    return map;
  }

  SessionEntriesCompanion toCompanion(bool nullToAbsent) {
    return SessionEntriesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      position: Value(position),
      exerciseId: exerciseId == null && nullToAbsent ? const Value.absent() : Value(exerciseId),
      circuitId: circuitId == null && nullToAbsent ? const Value.absent() : Value(circuitId),
      format: Value(format),
      equipmentOverride: equipmentOverride == null && nullToAbsent ? const Value.absent() : Value(equipmentOverride),
      swappedFromExerciseId: swappedFromExerciseId == null && nullToAbsent
          ? const Value.absent()
          : Value(swappedFromExerciseId),
      isExtra: Value(isExtra),
      isTempo: Value(isTempo),
      workSeconds: workSeconds == null && nullToAbsent ? const Value.absent() : Value(workSeconds),
      plannedSets: plannedSets == null && nullToAbsent ? const Value.absent() : Value(plannedSets),
      repsMin: repsMin == null && nullToAbsent ? const Value.absent() : Value(repsMin),
      repsMax: repsMax == null && nullToAbsent ? const Value.absent() : Value(repsMax),
      restSeconds: restSeconds == null && nullToAbsent ? const Value.absent() : Value(restSeconds),
      plannedWeightKg: plannedWeightKg == null && nullToAbsent ? const Value.absent() : Value(plannedWeightKg),
      groupKey: groupKey == null && nullToAbsent ? const Value.absent() : Value(groupKey),
      rounds: rounds == null && nullToAbsent ? const Value.absent() : Value(rounds),
      everySeconds: everySeconds == null && nullToAbsent ? const Value.absent() : Value(everySeconds),
      offSeconds: offSeconds == null && nullToAbsent ? const Value.absent() : Value(offSeconds),
      timeSeconds: timeSeconds == null && nullToAbsent ? const Value.absent() : Value(timeSeconds),
      templateItemId: templateItemId == null && nullToAbsent ? const Value.absent() : Value(templateItemId),
      swapReason: swapReason == null && nullToAbsent ? const Value.absent() : Value(swapReason),
      isKeptInTemplate: isKeptInTemplate == null && nullToAbsent ? const Value.absent() : Value(isKeptInTemplate),
      plannedReps: plannedReps == null && nullToAbsent ? const Value.absent() : Value(plannedReps),
      isReplacedByHand: isReplacedByHand == null && nullToAbsent ? const Value.absent() : Value(isReplacedByHand),
      equipment: equipment == null && nullToAbsent ? const Value.absent() : Value(equipment),
    );
  }

  factory SessionEntry.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionEntry(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      position: serializer.fromJson<int>(json['position']),
      exerciseId: serializer.fromJson<String?>(json['exerciseId']),
      circuitId: serializer.fromJson<String?>(json['circuitId']),
      format: serializer.fromJson<ExerciseFormat>(json['format']),
      equipmentOverride: serializer.fromJson<Equipment?>(json['equipmentOverride']),
      swappedFromExerciseId: serializer.fromJson<String?>(json['swappedFromExerciseId']),
      isExtra: serializer.fromJson<bool>(json['isExtra']),
      isTempo: serializer.fromJson<bool>(json['isTempo']),
      workSeconds: serializer.fromJson<int?>(json['workSeconds']),
      plannedSets: serializer.fromJson<int?>(json['plannedSets']),
      repsMin: serializer.fromJson<int?>(json['repsMin']),
      repsMax: serializer.fromJson<int?>(json['repsMax']),
      restSeconds: serializer.fromJson<int?>(json['restSeconds']),
      plannedWeightKg: serializer.fromJson<double?>(json['plannedWeightKg']),
      groupKey: serializer.fromJson<String?>(json['groupKey']),
      rounds: serializer.fromJson<int?>(json['rounds']),
      everySeconds: serializer.fromJson<int?>(json['everySeconds']),
      offSeconds: serializer.fromJson<int?>(json['offSeconds']),
      timeSeconds: serializer.fromJson<int?>(json['timeSeconds']),
      templateItemId: serializer.fromJson<String?>(json['templateItemId']),
      swapReason: serializer.fromJson<SwapReason?>(json['swapReason']),
      isKeptInTemplate: serializer.fromJson<bool?>(json['isKeptInTemplate']),
      plannedReps: serializer.fromJson<int?>(json['plannedReps']),
      isReplacedByHand: serializer.fromJson<bool?>(json['isReplacedByHand']),
      equipment: serializer.fromJson<Equipment?>(json['equipment']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'position': serializer.toJson<int>(position),
      'exerciseId': serializer.toJson<String?>(exerciseId),
      'circuitId': serializer.toJson<String?>(circuitId),
      'format': serializer.toJson<ExerciseFormat>(format),
      'equipmentOverride': serializer.toJson<Equipment?>(equipmentOverride),
      'swappedFromExerciseId': serializer.toJson<String?>(swappedFromExerciseId),
      'isExtra': serializer.toJson<bool>(isExtra),
      'isTempo': serializer.toJson<bool>(isTempo),
      'workSeconds': serializer.toJson<int?>(workSeconds),
      'plannedSets': serializer.toJson<int?>(plannedSets),
      'repsMin': serializer.toJson<int?>(repsMin),
      'repsMax': serializer.toJson<int?>(repsMax),
      'restSeconds': serializer.toJson<int?>(restSeconds),
      'plannedWeightKg': serializer.toJson<double?>(plannedWeightKg),
      'groupKey': serializer.toJson<String?>(groupKey),
      'rounds': serializer.toJson<int?>(rounds),
      'everySeconds': serializer.toJson<int?>(everySeconds),
      'offSeconds': serializer.toJson<int?>(offSeconds),
      'timeSeconds': serializer.toJson<int?>(timeSeconds),
      'templateItemId': serializer.toJson<String?>(templateItemId),
      'swapReason': serializer.toJson<SwapReason?>(swapReason),
      'isKeptInTemplate': serializer.toJson<bool?>(isKeptInTemplate),
      'plannedReps': serializer.toJson<int?>(plannedReps),
      'isReplacedByHand': serializer.toJson<bool?>(isReplacedByHand),
      'equipment': serializer.toJson<Equipment?>(equipment),
    };
  }

  SessionEntry copyWith({
    String? id,
    String? sessionId,
    int? position,
    Value<String?> exerciseId = const Value.absent(),
    Value<String?> circuitId = const Value.absent(),
    ExerciseFormat? format,
    Value<Equipment?> equipmentOverride = const Value.absent(),
    Value<String?> swappedFromExerciseId = const Value.absent(),
    bool? isExtra,
    bool? isTempo,
    Value<int?> workSeconds = const Value.absent(),
    Value<int?> plannedSets = const Value.absent(),
    Value<int?> repsMin = const Value.absent(),
    Value<int?> repsMax = const Value.absent(),
    Value<int?> restSeconds = const Value.absent(),
    Value<double?> plannedWeightKg = const Value.absent(),
    Value<String?> groupKey = const Value.absent(),
    Value<int?> rounds = const Value.absent(),
    Value<int?> everySeconds = const Value.absent(),
    Value<int?> offSeconds = const Value.absent(),
    Value<int?> timeSeconds = const Value.absent(),
    Value<String?> templateItemId = const Value.absent(),
    Value<SwapReason?> swapReason = const Value.absent(),
    Value<bool?> isKeptInTemplate = const Value.absent(),
    Value<int?> plannedReps = const Value.absent(),
    Value<bool?> isReplacedByHand = const Value.absent(),
    Value<Equipment?> equipment = const Value.absent(),
  }) => SessionEntry(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    position: position ?? this.position,
    exerciseId: exerciseId.present ? exerciseId.value : this.exerciseId,
    circuitId: circuitId.present ? circuitId.value : this.circuitId,
    format: format ?? this.format,
    equipmentOverride: equipmentOverride.present ? equipmentOverride.value : this.equipmentOverride,
    swappedFromExerciseId: swappedFromExerciseId.present ? swappedFromExerciseId.value : this.swappedFromExerciseId,
    isExtra: isExtra ?? this.isExtra,
    isTempo: isTempo ?? this.isTempo,
    workSeconds: workSeconds.present ? workSeconds.value : this.workSeconds,
    plannedSets: plannedSets.present ? plannedSets.value : this.plannedSets,
    repsMin: repsMin.present ? repsMin.value : this.repsMin,
    repsMax: repsMax.present ? repsMax.value : this.repsMax,
    restSeconds: restSeconds.present ? restSeconds.value : this.restSeconds,
    plannedWeightKg: plannedWeightKg.present ? plannedWeightKg.value : this.plannedWeightKg,
    groupKey: groupKey.present ? groupKey.value : this.groupKey,
    rounds: rounds.present ? rounds.value : this.rounds,
    everySeconds: everySeconds.present ? everySeconds.value : this.everySeconds,
    offSeconds: offSeconds.present ? offSeconds.value : this.offSeconds,
    timeSeconds: timeSeconds.present ? timeSeconds.value : this.timeSeconds,
    templateItemId: templateItemId.present ? templateItemId.value : this.templateItemId,
    swapReason: swapReason.present ? swapReason.value : this.swapReason,
    isKeptInTemplate: isKeptInTemplate.present ? isKeptInTemplate.value : this.isKeptInTemplate,
    plannedReps: plannedReps.present ? plannedReps.value : this.plannedReps,
    isReplacedByHand: isReplacedByHand.present ? isReplacedByHand.value : this.isReplacedByHand,
    equipment: equipment.present ? equipment.value : this.equipment,
  );
  SessionEntry copyWithCompanion(SessionEntriesCompanion data) {
    return SessionEntry(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      position: data.position.present ? data.position.value : this.position,
      exerciseId: data.exerciseId.present ? data.exerciseId.value : this.exerciseId,
      circuitId: data.circuitId.present ? data.circuitId.value : this.circuitId,
      format: data.format.present ? data.format.value : this.format,
      equipmentOverride: data.equipmentOverride.present ? data.equipmentOverride.value : this.equipmentOverride,
      swappedFromExerciseId: data.swappedFromExerciseId.present
          ? data.swappedFromExerciseId.value
          : this.swappedFromExerciseId,
      isExtra: data.isExtra.present ? data.isExtra.value : this.isExtra,
      isTempo: data.isTempo.present ? data.isTempo.value : this.isTempo,
      workSeconds: data.workSeconds.present ? data.workSeconds.value : this.workSeconds,
      plannedSets: data.plannedSets.present ? data.plannedSets.value : this.plannedSets,
      repsMin: data.repsMin.present ? data.repsMin.value : this.repsMin,
      repsMax: data.repsMax.present ? data.repsMax.value : this.repsMax,
      restSeconds: data.restSeconds.present ? data.restSeconds.value : this.restSeconds,
      plannedWeightKg: data.plannedWeightKg.present ? data.plannedWeightKg.value : this.plannedWeightKg,
      groupKey: data.groupKey.present ? data.groupKey.value : this.groupKey,
      rounds: data.rounds.present ? data.rounds.value : this.rounds,
      everySeconds: data.everySeconds.present ? data.everySeconds.value : this.everySeconds,
      offSeconds: data.offSeconds.present ? data.offSeconds.value : this.offSeconds,
      timeSeconds: data.timeSeconds.present ? data.timeSeconds.value : this.timeSeconds,
      templateItemId: data.templateItemId.present ? data.templateItemId.value : this.templateItemId,
      swapReason: data.swapReason.present ? data.swapReason.value : this.swapReason,
      isKeptInTemplate: data.isKeptInTemplate.present ? data.isKeptInTemplate.value : this.isKeptInTemplate,
      plannedReps: data.plannedReps.present ? data.plannedReps.value : this.plannedReps,
      isReplacedByHand: data.isReplacedByHand.present ? data.isReplacedByHand.value : this.isReplacedByHand,
      equipment: data.equipment.present ? data.equipment.value : this.equipment,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionEntry(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('circuitId: $circuitId, ')
          ..write('format: $format, ')
          ..write('equipmentOverride: $equipmentOverride, ')
          ..write('swappedFromExerciseId: $swappedFromExerciseId, ')
          ..write('isExtra: $isExtra, ')
          ..write('isTempo: $isTempo, ')
          ..write('workSeconds: $workSeconds, ')
          ..write('plannedSets: $plannedSets, ')
          ..write('repsMin: $repsMin, ')
          ..write('repsMax: $repsMax, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('plannedWeightKg: $plannedWeightKg, ')
          ..write('groupKey: $groupKey, ')
          ..write('rounds: $rounds, ')
          ..write('everySeconds: $everySeconds, ')
          ..write('offSeconds: $offSeconds, ')
          ..write('timeSeconds: $timeSeconds, ')
          ..write('templateItemId: $templateItemId, ')
          ..write('swapReason: $swapReason, ')
          ..write('isKeptInTemplate: $isKeptInTemplate, ')
          ..write('plannedReps: $plannedReps, ')
          ..write('isReplacedByHand: $isReplacedByHand, ')
          ..write('equipment: $equipment')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    sessionId,
    position,
    exerciseId,
    circuitId,
    format,
    equipmentOverride,
    swappedFromExerciseId,
    isExtra,
    isTempo,
    workSeconds,
    plannedSets,
    repsMin,
    repsMax,
    restSeconds,
    plannedWeightKg,
    groupKey,
    rounds,
    everySeconds,
    offSeconds,
    timeSeconds,
    templateItemId,
    swapReason,
    isKeptInTemplate,
    plannedReps,
    isReplacedByHand,
    equipment,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionEntry &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.position == this.position &&
          other.exerciseId == this.exerciseId &&
          other.circuitId == this.circuitId &&
          other.format == this.format &&
          other.equipmentOverride == this.equipmentOverride &&
          other.swappedFromExerciseId == this.swappedFromExerciseId &&
          other.isExtra == this.isExtra &&
          other.isTempo == this.isTempo &&
          other.workSeconds == this.workSeconds &&
          other.plannedSets == this.plannedSets &&
          other.repsMin == this.repsMin &&
          other.repsMax == this.repsMax &&
          other.restSeconds == this.restSeconds &&
          other.plannedWeightKg == this.plannedWeightKg &&
          other.groupKey == this.groupKey &&
          other.rounds == this.rounds &&
          other.everySeconds == this.everySeconds &&
          other.offSeconds == this.offSeconds &&
          other.timeSeconds == this.timeSeconds &&
          other.templateItemId == this.templateItemId &&
          other.swapReason == this.swapReason &&
          other.isKeptInTemplate == this.isKeptInTemplate &&
          other.plannedReps == this.plannedReps &&
          other.isReplacedByHand == this.isReplacedByHand &&
          other.equipment == this.equipment);
}

class SessionEntriesCompanion extends UpdateCompanion<SessionEntry> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<int> position;
  final Value<String?> exerciseId;
  final Value<String?> circuitId;
  final Value<ExerciseFormat> format;
  final Value<Equipment?> equipmentOverride;
  final Value<String?> swappedFromExerciseId;
  final Value<bool> isExtra;
  final Value<bool> isTempo;
  final Value<int?> workSeconds;
  final Value<int?> plannedSets;
  final Value<int?> repsMin;
  final Value<int?> repsMax;
  final Value<int?> restSeconds;
  final Value<double?> plannedWeightKg;
  final Value<String?> groupKey;
  final Value<int?> rounds;
  final Value<int?> everySeconds;
  final Value<int?> offSeconds;
  final Value<int?> timeSeconds;
  final Value<String?> templateItemId;
  final Value<SwapReason?> swapReason;
  final Value<bool?> isKeptInTemplate;
  final Value<int?> plannedReps;
  final Value<bool?> isReplacedByHand;
  final Value<Equipment?> equipment;
  final Value<int> rowid;
  const SessionEntriesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.position = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.circuitId = const Value.absent(),
    this.format = const Value.absent(),
    this.equipmentOverride = const Value.absent(),
    this.swappedFromExerciseId = const Value.absent(),
    this.isExtra = const Value.absent(),
    this.isTempo = const Value.absent(),
    this.workSeconds = const Value.absent(),
    this.plannedSets = const Value.absent(),
    this.repsMin = const Value.absent(),
    this.repsMax = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.plannedWeightKg = const Value.absent(),
    this.groupKey = const Value.absent(),
    this.rounds = const Value.absent(),
    this.everySeconds = const Value.absent(),
    this.offSeconds = const Value.absent(),
    this.timeSeconds = const Value.absent(),
    this.templateItemId = const Value.absent(),
    this.swapReason = const Value.absent(),
    this.isKeptInTemplate = const Value.absent(),
    this.plannedReps = const Value.absent(),
    this.isReplacedByHand = const Value.absent(),
    this.equipment = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionEntriesCompanion.insert({
    required String id,
    required String sessionId,
    required int position,
    this.exerciseId = const Value.absent(),
    this.circuitId = const Value.absent(),
    required ExerciseFormat format,
    this.equipmentOverride = const Value.absent(),
    this.swappedFromExerciseId = const Value.absent(),
    this.isExtra = const Value.absent(),
    this.isTempo = const Value.absent(),
    this.workSeconds = const Value.absent(),
    this.plannedSets = const Value.absent(),
    this.repsMin = const Value.absent(),
    this.repsMax = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.plannedWeightKg = const Value.absent(),
    this.groupKey = const Value.absent(),
    this.rounds = const Value.absent(),
    this.everySeconds = const Value.absent(),
    this.offSeconds = const Value.absent(),
    this.timeSeconds = const Value.absent(),
    this.templateItemId = const Value.absent(),
    this.swapReason = const Value.absent(),
    this.isKeptInTemplate = const Value.absent(),
    this.plannedReps = const Value.absent(),
    this.isReplacedByHand = const Value.absent(),
    this.equipment = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       position = Value(position),
       format = Value(format);
  static Insertable<SessionEntry> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<int>? position,
    Expression<String>? exerciseId,
    Expression<String>? circuitId,
    Expression<String>? format,
    Expression<String>? equipmentOverride,
    Expression<String>? swappedFromExerciseId,
    Expression<bool>? isExtra,
    Expression<bool>? isTempo,
    Expression<int>? workSeconds,
    Expression<int>? plannedSets,
    Expression<int>? repsMin,
    Expression<int>? repsMax,
    Expression<int>? restSeconds,
    Expression<double>? plannedWeightKg,
    Expression<String>? groupKey,
    Expression<int>? rounds,
    Expression<int>? everySeconds,
    Expression<int>? offSeconds,
    Expression<int>? timeSeconds,
    Expression<String>? templateItemId,
    Expression<String>? swapReason,
    Expression<bool>? isKeptInTemplate,
    Expression<int>? plannedReps,
    Expression<bool>? isReplacedByHand,
    Expression<String>? equipment,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (position != null) 'position': position,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (circuitId != null) 'circuit_id': circuitId,
      if (format != null) 'format': format,
      if (equipmentOverride != null) 'equipment_override': equipmentOverride,
      if (swappedFromExerciseId != null) 'swapped_from_exercise_id': swappedFromExerciseId,
      if (isExtra != null) 'is_extra': isExtra,
      if (isTempo != null) 'is_tempo': isTempo,
      if (workSeconds != null) 'work_seconds': workSeconds,
      if (plannedSets != null) 'planned_sets': plannedSets,
      if (repsMin != null) 'reps_min': repsMin,
      if (repsMax != null) 'reps_max': repsMax,
      if (restSeconds != null) 'rest_seconds': restSeconds,
      if (plannedWeightKg != null) 'planned_weight_kg': plannedWeightKg,
      if (groupKey != null) 'group_key': groupKey,
      if (rounds != null) 'rounds': rounds,
      if (everySeconds != null) 'every_seconds': everySeconds,
      if (offSeconds != null) 'off_seconds': offSeconds,
      if (timeSeconds != null) 'time_seconds': timeSeconds,
      if (templateItemId != null) 'template_item_id': templateItemId,
      if (swapReason != null) 'swap_reason': swapReason,
      if (isKeptInTemplate != null) 'is_kept_in_template': isKeptInTemplate,
      if (plannedReps != null) 'planned_reps': plannedReps,
      if (isReplacedByHand != null) 'is_replaced_by_hand': isReplacedByHand,
      if (equipment != null) 'equipment': equipment,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<int>? position,
    Value<String?>? exerciseId,
    Value<String?>? circuitId,
    Value<ExerciseFormat>? format,
    Value<Equipment?>? equipmentOverride,
    Value<String?>? swappedFromExerciseId,
    Value<bool>? isExtra,
    Value<bool>? isTempo,
    Value<int?>? workSeconds,
    Value<int?>? plannedSets,
    Value<int?>? repsMin,
    Value<int?>? repsMax,
    Value<int?>? restSeconds,
    Value<double?>? plannedWeightKg,
    Value<String?>? groupKey,
    Value<int?>? rounds,
    Value<int?>? everySeconds,
    Value<int?>? offSeconds,
    Value<int?>? timeSeconds,
    Value<String?>? templateItemId,
    Value<SwapReason?>? swapReason,
    Value<bool?>? isKeptInTemplate,
    Value<int?>? plannedReps,
    Value<bool?>? isReplacedByHand,
    Value<Equipment?>? equipment,
    Value<int>? rowid,
  }) {
    return SessionEntriesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      position: position ?? this.position,
      exerciseId: exerciseId ?? this.exerciseId,
      circuitId: circuitId ?? this.circuitId,
      format: format ?? this.format,
      equipmentOverride: equipmentOverride ?? this.equipmentOverride,
      swappedFromExerciseId: swappedFromExerciseId ?? this.swappedFromExerciseId,
      isExtra: isExtra ?? this.isExtra,
      isTempo: isTempo ?? this.isTempo,
      workSeconds: workSeconds ?? this.workSeconds,
      plannedSets: plannedSets ?? this.plannedSets,
      repsMin: repsMin ?? this.repsMin,
      repsMax: repsMax ?? this.repsMax,
      restSeconds: restSeconds ?? this.restSeconds,
      plannedWeightKg: plannedWeightKg ?? this.plannedWeightKg,
      groupKey: groupKey ?? this.groupKey,
      rounds: rounds ?? this.rounds,
      everySeconds: everySeconds ?? this.everySeconds,
      offSeconds: offSeconds ?? this.offSeconds,
      timeSeconds: timeSeconds ?? this.timeSeconds,
      templateItemId: templateItemId ?? this.templateItemId,
      swapReason: swapReason ?? this.swapReason,
      isKeptInTemplate: isKeptInTemplate ?? this.isKeptInTemplate,
      plannedReps: plannedReps ?? this.plannedReps,
      isReplacedByHand: isReplacedByHand ?? this.isReplacedByHand,
      equipment: equipment ?? this.equipment,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (circuitId.present) {
      map['circuit_id'] = Variable<String>(circuitId.value);
    }
    if (format.present) {
      map['format'] = Variable<String>($SessionEntriesTable.$converterformat.toSql(format.value));
    }
    if (equipmentOverride.present) {
      map['equipment_override'] = Variable<String>(
        $SessionEntriesTable.$converterequipmentOverriden.toSql(equipmentOverride.value),
      );
    }
    if (swappedFromExerciseId.present) {
      map['swapped_from_exercise_id'] = Variable<String>(swappedFromExerciseId.value);
    }
    if (isExtra.present) {
      map['is_extra'] = Variable<bool>(isExtra.value);
    }
    if (isTempo.present) {
      map['is_tempo'] = Variable<bool>(isTempo.value);
    }
    if (workSeconds.present) {
      map['work_seconds'] = Variable<int>(workSeconds.value);
    }
    if (plannedSets.present) {
      map['planned_sets'] = Variable<int>(plannedSets.value);
    }
    if (repsMin.present) {
      map['reps_min'] = Variable<int>(repsMin.value);
    }
    if (repsMax.present) {
      map['reps_max'] = Variable<int>(repsMax.value);
    }
    if (restSeconds.present) {
      map['rest_seconds'] = Variable<int>(restSeconds.value);
    }
    if (plannedWeightKg.present) {
      map['planned_weight_kg'] = Variable<double>(plannedWeightKg.value);
    }
    if (groupKey.present) {
      map['group_key'] = Variable<String>(groupKey.value);
    }
    if (rounds.present) {
      map['rounds'] = Variable<int>(rounds.value);
    }
    if (everySeconds.present) {
      map['every_seconds'] = Variable<int>(everySeconds.value);
    }
    if (offSeconds.present) {
      map['off_seconds'] = Variable<int>(offSeconds.value);
    }
    if (timeSeconds.present) {
      map['time_seconds'] = Variable<int>(timeSeconds.value);
    }
    if (templateItemId.present) {
      map['template_item_id'] = Variable<String>(templateItemId.value);
    }
    if (swapReason.present) {
      map['swap_reason'] = Variable<String>($SessionEntriesTable.$converterswapReasonn.toSql(swapReason.value));
    }
    if (isKeptInTemplate.present) {
      map['is_kept_in_template'] = Variable<bool>(isKeptInTemplate.value);
    }
    if (plannedReps.present) {
      map['planned_reps'] = Variable<int>(plannedReps.value);
    }
    if (isReplacedByHand.present) {
      map['is_replaced_by_hand'] = Variable<bool>(isReplacedByHand.value);
    }
    if (equipment.present) {
      map['equipment'] = Variable<String>($SessionEntriesTable.$converterequipmentn.toSql(equipment.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionEntriesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('circuitId: $circuitId, ')
          ..write('format: $format, ')
          ..write('equipmentOverride: $equipmentOverride, ')
          ..write('swappedFromExerciseId: $swappedFromExerciseId, ')
          ..write('isExtra: $isExtra, ')
          ..write('isTempo: $isTempo, ')
          ..write('workSeconds: $workSeconds, ')
          ..write('plannedSets: $plannedSets, ')
          ..write('repsMin: $repsMin, ')
          ..write('repsMax: $repsMax, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('plannedWeightKg: $plannedWeightKg, ')
          ..write('groupKey: $groupKey, ')
          ..write('rounds: $rounds, ')
          ..write('everySeconds: $everySeconds, ')
          ..write('offSeconds: $offSeconds, ')
          ..write('timeSeconds: $timeSeconds, ')
          ..write('templateItemId: $templateItemId, ')
          ..write('swapReason: $swapReason, ')
          ..write('isKeptInTemplate: $isKeptInTemplate, ')
          ..write('plannedReps: $plannedReps, ')
          ..write('isReplacedByHand: $isReplacedByHand, ')
          ..write('equipment: $equipment, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WorkoutSetsTable extends WorkoutSets with TableInfo<$WorkoutSetsTable, WorkoutSet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkoutSetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta('entryId');
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES session_entries (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta('weightKg');
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
    'weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pulleyRatioMeta = const VerificationMeta('pulleyRatio');
  @override
  late final GeneratedColumn<double> pulleyRatio = GeneratedColumn<double>(
    'pulley_ratio',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rpeMeta = const VerificationMeta('rpe');
  @override
  late final GeneratedColumn<double> rpe = GeneratedColumn<double>(
    'rpe',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, entryId, position, weightKg, pulleyRatio, reps, rpe];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sets';
  @override
  VerificationContext validateIntegrity(Insertable<WorkoutSet> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('entry_id')) {
      context.handle(_entryIdMeta, entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta));
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(_positionMeta, position.isAcceptableOrUnknown(data['position']!, _positionMeta));
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('weight_kg')) {
      context.handle(_weightKgMeta, weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta));
    } else if (isInserting) {
      context.missing(_weightKgMeta);
    }
    if (data.containsKey('pulley_ratio')) {
      context.handle(_pulleyRatioMeta, pulleyRatio.isAcceptableOrUnknown(data['pulley_ratio']!, _pulleyRatioMeta));
    }
    if (data.containsKey('reps')) {
      context.handle(_repsMeta, reps.isAcceptableOrUnknown(data['reps']!, _repsMeta));
    } else if (isInserting) {
      context.missing(_repsMeta);
    }
    if (data.containsKey('rpe')) {
      context.handle(_rpeMeta, rpe.isAcceptableOrUnknown(data['rpe']!, _rpeMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSet(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      entryId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}entry_id'])!,
      position: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}position'])!,
      weightKg: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}weight_kg'])!,
      pulleyRatio: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}pulley_ratio']),
      reps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reps'])!,
      rpe: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}rpe']),
    );
  }

  @override
  $WorkoutSetsTable createAlias(String alias) {
    return $WorkoutSetsTable(attachedDatabase, alias);
  }
}

class WorkoutSet extends DataClass implements Insertable<WorkoutSet> {
  final String id;
  final String entryId;
  final int position;
  final double weightKg;
  final double? pulleyRatio;
  final int reps;
  final double? rpe;
  const WorkoutSet({
    required this.id,
    required this.entryId,
    required this.position,
    required this.weightKg,
    this.pulleyRatio,
    required this.reps,
    this.rpe,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['entry_id'] = Variable<String>(entryId);
    map['position'] = Variable<int>(position);
    map['weight_kg'] = Variable<double>(weightKg);
    if (!nullToAbsent || pulleyRatio != null) {
      map['pulley_ratio'] = Variable<double>(pulleyRatio);
    }
    map['reps'] = Variable<int>(reps);
    if (!nullToAbsent || rpe != null) {
      map['rpe'] = Variable<double>(rpe);
    }
    return map;
  }

  WorkoutSetsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSetsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      position: Value(position),
      weightKg: Value(weightKg),
      pulleyRatio: pulleyRatio == null && nullToAbsent ? const Value.absent() : Value(pulleyRatio),
      reps: Value(reps),
      rpe: rpe == null && nullToAbsent ? const Value.absent() : Value(rpe),
    );
  }

  factory WorkoutSet.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSet(
      id: serializer.fromJson<String>(json['id']),
      entryId: serializer.fromJson<String>(json['entryId']),
      position: serializer.fromJson<int>(json['position']),
      weightKg: serializer.fromJson<double>(json['weightKg']),
      pulleyRatio: serializer.fromJson<double?>(json['pulleyRatio']),
      reps: serializer.fromJson<int>(json['reps']),
      rpe: serializer.fromJson<double?>(json['rpe']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'entryId': serializer.toJson<String>(entryId),
      'position': serializer.toJson<int>(position),
      'weightKg': serializer.toJson<double>(weightKg),
      'pulleyRatio': serializer.toJson<double?>(pulleyRatio),
      'reps': serializer.toJson<int>(reps),
      'rpe': serializer.toJson<double?>(rpe),
    };
  }

  WorkoutSet copyWith({
    String? id,
    String? entryId,
    int? position,
    double? weightKg,
    Value<double?> pulleyRatio = const Value.absent(),
    int? reps,
    Value<double?> rpe = const Value.absent(),
  }) => WorkoutSet(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    position: position ?? this.position,
    weightKg: weightKg ?? this.weightKg,
    pulleyRatio: pulleyRatio.present ? pulleyRatio.value : this.pulleyRatio,
    reps: reps ?? this.reps,
    rpe: rpe.present ? rpe.value : this.rpe,
  );
  WorkoutSet copyWithCompanion(WorkoutSetsCompanion data) {
    return WorkoutSet(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      position: data.position.present ? data.position.value : this.position,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      pulleyRatio: data.pulleyRatio.present ? data.pulleyRatio.value : this.pulleyRatio,
      reps: data.reps.present ? data.reps.value : this.reps,
      rpe: data.rpe.present ? data.rpe.value : this.rpe,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSet(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('position: $position, ')
          ..write('weightKg: $weightKg, ')
          ..write('pulleyRatio: $pulleyRatio, ')
          ..write('reps: $reps, ')
          ..write('rpe: $rpe')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entryId, position, weightKg, pulleyRatio, reps, rpe);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSet &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.position == this.position &&
          other.weightKg == this.weightKg &&
          other.pulleyRatio == this.pulleyRatio &&
          other.reps == this.reps &&
          other.rpe == this.rpe);
}

class WorkoutSetsCompanion extends UpdateCompanion<WorkoutSet> {
  final Value<String> id;
  final Value<String> entryId;
  final Value<int> position;
  final Value<double> weightKg;
  final Value<double?> pulleyRatio;
  final Value<int> reps;
  final Value<double?> rpe;
  final Value<int> rowid;
  const WorkoutSetsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.position = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.pulleyRatio = const Value.absent(),
    this.reps = const Value.absent(),
    this.rpe = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutSetsCompanion.insert({
    required String id,
    required String entryId,
    required int position,
    required double weightKg,
    this.pulleyRatio = const Value.absent(),
    required int reps,
    this.rpe = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       entryId = Value(entryId),
       position = Value(position),
       weightKg = Value(weightKg),
       reps = Value(reps);
  static Insertable<WorkoutSet> custom({
    Expression<String>? id,
    Expression<String>? entryId,
    Expression<int>? position,
    Expression<double>? weightKg,
    Expression<double>? pulleyRatio,
    Expression<int>? reps,
    Expression<double>? rpe,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (position != null) 'position': position,
      if (weightKg != null) 'weight_kg': weightKg,
      if (pulleyRatio != null) 'pulley_ratio': pulleyRatio,
      if (reps != null) 'reps': reps,
      if (rpe != null) 'rpe': rpe,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutSetsCompanion copyWith({
    Value<String>? id,
    Value<String>? entryId,
    Value<int>? position,
    Value<double>? weightKg,
    Value<double?>? pulleyRatio,
    Value<int>? reps,
    Value<double?>? rpe,
    Value<int>? rowid,
  }) {
    return WorkoutSetsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      position: position ?? this.position,
      weightKg: weightKg ?? this.weightKg,
      pulleyRatio: pulleyRatio ?? this.pulleyRatio,
      reps: reps ?? this.reps,
      rpe: rpe ?? this.rpe,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (pulleyRatio.present) {
      map['pulley_ratio'] = Variable<double>(pulleyRatio.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (rpe.present) {
      map['rpe'] = Variable<double>(rpe.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSetsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('position: $position, ')
          ..write('weightKg: $weightKg, ')
          ..write('pulleyRatio: $pulleyRatio, ')
          ..write('reps: $reps, ')
          ..write('rpe: $rpe, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActiveWorkoutsTable extends ActiveWorkouts with TableInfo<$ActiveWorkoutsTable, ActiveWorkoutRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActiveWorkoutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES sessions (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _currentEntryIdMeta = const VerificationMeta('currentEntryId');
  @override
  late final GeneratedColumn<String> currentEntryId = GeneratedColumn<String>(
    'current_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES session_entries (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _restEndsAtMeta = const VerificationMeta('restEndsAt');
  @override
  late final GeneratedColumn<int> restEndsAt = GeneratedColumn<int>(
    'rest_ends_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _restSecondsMeta = const VerificationMeta('restSeconds');
  @override
  late final GeneratedColumn<int> restSeconds = GeneratedColumn<int>(
    'rest_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clockEntryIdMeta = const VerificationMeta('clockEntryId');
  @override
  late final GeneratedColumn<String> clockEntryId = GeneratedColumn<String>(
    'clock_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES session_entries (id) ON DELETE SET NULL'),
  );
  static const VerificationMeta _clockEndsAtMeta = const VerificationMeta('clockEndsAt');
  @override
  late final GeneratedColumn<int> clockEndsAt = GeneratedColumn<int>(
    'clock_ends_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clockWeightKgMeta = const VerificationMeta('clockWeightKg');
  @override
  late final GeneratedColumn<double> clockWeightKg = GeneratedColumn<double>(
    'clock_weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clockRepsMeta = const VerificationMeta('clockReps');
  @override
  late final GeneratedColumn<int> clockReps = GeneratedColumn<int>(
    'clock_reps',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    currentEntryId,
    restEndsAt,
    restSeconds,
    clockEntryId,
    clockEndsAt,
    clockWeightKg,
    clockReps,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'active_workouts';
  @override
  VerificationContext validateIntegrity(Insertable<ActiveWorkoutRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(_sessionIdMeta, sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta));
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('current_entry_id')) {
      context.handle(
        _currentEntryIdMeta,
        currentEntryId.isAcceptableOrUnknown(data['current_entry_id']!, _currentEntryIdMeta),
      );
    }
    if (data.containsKey('rest_ends_at')) {
      context.handle(_restEndsAtMeta, restEndsAt.isAcceptableOrUnknown(data['rest_ends_at']!, _restEndsAtMeta));
    }
    if (data.containsKey('rest_seconds')) {
      context.handle(_restSecondsMeta, restSeconds.isAcceptableOrUnknown(data['rest_seconds']!, _restSecondsMeta));
    }
    if (data.containsKey('clock_entry_id')) {
      context.handle(_clockEntryIdMeta, clockEntryId.isAcceptableOrUnknown(data['clock_entry_id']!, _clockEntryIdMeta));
    }
    if (data.containsKey('clock_ends_at')) {
      context.handle(_clockEndsAtMeta, clockEndsAt.isAcceptableOrUnknown(data['clock_ends_at']!, _clockEndsAtMeta));
    }
    if (data.containsKey('clock_weight_kg')) {
      context.handle(
        _clockWeightKgMeta,
        clockWeightKg.isAcceptableOrUnknown(data['clock_weight_kg']!, _clockWeightKgMeta),
      );
    }
    if (data.containsKey('clock_reps')) {
      context.handle(_clockRepsMeta, clockReps.isAcceptableOrUnknown(data['clock_reps']!, _clockRepsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ActiveWorkoutRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActiveWorkoutRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sessionId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}session_id'])!,
      currentEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}current_entry_id'],
      ),
      restEndsAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rest_ends_at']),
      restSeconds: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rest_seconds']),
      clockEntryId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}clock_entry_id']),
      clockEndsAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}clock_ends_at']),
      clockWeightKg: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}clock_weight_kg']),
      clockReps: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}clock_reps']),
    );
  }

  @override
  $ActiveWorkoutsTable createAlias(String alias) {
    return $ActiveWorkoutsTable(attachedDatabase, alias);
  }
}

class ActiveWorkoutRow extends DataClass implements Insertable<ActiveWorkoutRow> {
  final int id;
  final String sessionId;
  final String? currentEntryId;
  final int? restEndsAt;

  /// Durée du repos lancé, en secondes : la barre de progression s'y rapporte.
  final int? restSeconds;

  /// Chrono d'un EMOM, d'un Tabata ou d'un AMRAP (E07, AD-10) : l'entrée qui le porte (la première du circuit), pour
  /// que changer d'exercice ne l'arrête pas, et son heure de fin. `null` sans chrono ; effacés avec la séance.
  final String? clockEntryId;
  final int? clockEndsAt;

  /// Charge affichée (kg) et reps réglées pour les prochains rounds : gardées si l'app se ferme pendant le chrono (INV-3).
  final double? clockWeightKg;
  final int? clockReps;
  const ActiveWorkoutRow({
    required this.id,
    required this.sessionId,
    this.currentEntryId,
    this.restEndsAt,
    this.restSeconds,
    this.clockEntryId,
    this.clockEndsAt,
    this.clockWeightKg,
    this.clockReps,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<String>(sessionId);
    if (!nullToAbsent || currentEntryId != null) {
      map['current_entry_id'] = Variable<String>(currentEntryId);
    }
    if (!nullToAbsent || restEndsAt != null) {
      map['rest_ends_at'] = Variable<int>(restEndsAt);
    }
    if (!nullToAbsent || restSeconds != null) {
      map['rest_seconds'] = Variable<int>(restSeconds);
    }
    if (!nullToAbsent || clockEntryId != null) {
      map['clock_entry_id'] = Variable<String>(clockEntryId);
    }
    if (!nullToAbsent || clockEndsAt != null) {
      map['clock_ends_at'] = Variable<int>(clockEndsAt);
    }
    if (!nullToAbsent || clockWeightKg != null) {
      map['clock_weight_kg'] = Variable<double>(clockWeightKg);
    }
    if (!nullToAbsent || clockReps != null) {
      map['clock_reps'] = Variable<int>(clockReps);
    }
    return map;
  }

  ActiveWorkoutsCompanion toCompanion(bool nullToAbsent) {
    return ActiveWorkoutsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      currentEntryId: currentEntryId == null && nullToAbsent ? const Value.absent() : Value(currentEntryId),
      restEndsAt: restEndsAt == null && nullToAbsent ? const Value.absent() : Value(restEndsAt),
      restSeconds: restSeconds == null && nullToAbsent ? const Value.absent() : Value(restSeconds),
      clockEntryId: clockEntryId == null && nullToAbsent ? const Value.absent() : Value(clockEntryId),
      clockEndsAt: clockEndsAt == null && nullToAbsent ? const Value.absent() : Value(clockEndsAt),
      clockWeightKg: clockWeightKg == null && nullToAbsent ? const Value.absent() : Value(clockWeightKg),
      clockReps: clockReps == null && nullToAbsent ? const Value.absent() : Value(clockReps),
    );
  }

  factory ActiveWorkoutRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActiveWorkoutRow(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      currentEntryId: serializer.fromJson<String?>(json['currentEntryId']),
      restEndsAt: serializer.fromJson<int?>(json['restEndsAt']),
      restSeconds: serializer.fromJson<int?>(json['restSeconds']),
      clockEntryId: serializer.fromJson<String?>(json['clockEntryId']),
      clockEndsAt: serializer.fromJson<int?>(json['clockEndsAt']),
      clockWeightKg: serializer.fromJson<double?>(json['clockWeightKg']),
      clockReps: serializer.fromJson<int?>(json['clockReps']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'currentEntryId': serializer.toJson<String?>(currentEntryId),
      'restEndsAt': serializer.toJson<int?>(restEndsAt),
      'restSeconds': serializer.toJson<int?>(restSeconds),
      'clockEntryId': serializer.toJson<String?>(clockEntryId),
      'clockEndsAt': serializer.toJson<int?>(clockEndsAt),
      'clockWeightKg': serializer.toJson<double?>(clockWeightKg),
      'clockReps': serializer.toJson<int?>(clockReps),
    };
  }

  ActiveWorkoutRow copyWith({
    int? id,
    String? sessionId,
    Value<String?> currentEntryId = const Value.absent(),
    Value<int?> restEndsAt = const Value.absent(),
    Value<int?> restSeconds = const Value.absent(),
    Value<String?> clockEntryId = const Value.absent(),
    Value<int?> clockEndsAt = const Value.absent(),
    Value<double?> clockWeightKg = const Value.absent(),
    Value<int?> clockReps = const Value.absent(),
  }) => ActiveWorkoutRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    currentEntryId: currentEntryId.present ? currentEntryId.value : this.currentEntryId,
    restEndsAt: restEndsAt.present ? restEndsAt.value : this.restEndsAt,
    restSeconds: restSeconds.present ? restSeconds.value : this.restSeconds,
    clockEntryId: clockEntryId.present ? clockEntryId.value : this.clockEntryId,
    clockEndsAt: clockEndsAt.present ? clockEndsAt.value : this.clockEndsAt,
    clockWeightKg: clockWeightKg.present ? clockWeightKg.value : this.clockWeightKg,
    clockReps: clockReps.present ? clockReps.value : this.clockReps,
  );
  ActiveWorkoutRow copyWithCompanion(ActiveWorkoutsCompanion data) {
    return ActiveWorkoutRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      currentEntryId: data.currentEntryId.present ? data.currentEntryId.value : this.currentEntryId,
      restEndsAt: data.restEndsAt.present ? data.restEndsAt.value : this.restEndsAt,
      restSeconds: data.restSeconds.present ? data.restSeconds.value : this.restSeconds,
      clockEntryId: data.clockEntryId.present ? data.clockEntryId.value : this.clockEntryId,
      clockEndsAt: data.clockEndsAt.present ? data.clockEndsAt.value : this.clockEndsAt,
      clockWeightKg: data.clockWeightKg.present ? data.clockWeightKg.value : this.clockWeightKg,
      clockReps: data.clockReps.present ? data.clockReps.value : this.clockReps,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActiveWorkoutRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('currentEntryId: $currentEntryId, ')
          ..write('restEndsAt: $restEndsAt, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('clockEntryId: $clockEntryId, ')
          ..write('clockEndsAt: $clockEndsAt, ')
          ..write('clockWeightKg: $clockWeightKg, ')
          ..write('clockReps: $clockReps')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    currentEntryId,
    restEndsAt,
    restSeconds,
    clockEntryId,
    clockEndsAt,
    clockWeightKg,
    clockReps,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActiveWorkoutRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.currentEntryId == this.currentEntryId &&
          other.restEndsAt == this.restEndsAt &&
          other.restSeconds == this.restSeconds &&
          other.clockEntryId == this.clockEntryId &&
          other.clockEndsAt == this.clockEndsAt &&
          other.clockWeightKg == this.clockWeightKg &&
          other.clockReps == this.clockReps);
}

class ActiveWorkoutsCompanion extends UpdateCompanion<ActiveWorkoutRow> {
  final Value<int> id;
  final Value<String> sessionId;
  final Value<String?> currentEntryId;
  final Value<int?> restEndsAt;
  final Value<int?> restSeconds;
  final Value<String?> clockEntryId;
  final Value<int?> clockEndsAt;
  final Value<double?> clockWeightKg;
  final Value<int?> clockReps;
  const ActiveWorkoutsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.currentEntryId = const Value.absent(),
    this.restEndsAt = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.clockEntryId = const Value.absent(),
    this.clockEndsAt = const Value.absent(),
    this.clockWeightKg = const Value.absent(),
    this.clockReps = const Value.absent(),
  });
  ActiveWorkoutsCompanion.insert({
    this.id = const Value.absent(),
    required String sessionId,
    this.currentEntryId = const Value.absent(),
    this.restEndsAt = const Value.absent(),
    this.restSeconds = const Value.absent(),
    this.clockEntryId = const Value.absent(),
    this.clockEndsAt = const Value.absent(),
    this.clockWeightKg = const Value.absent(),
    this.clockReps = const Value.absent(),
  }) : sessionId = Value(sessionId);
  static Insertable<ActiveWorkoutRow> custom({
    Expression<int>? id,
    Expression<String>? sessionId,
    Expression<String>? currentEntryId,
    Expression<int>? restEndsAt,
    Expression<int>? restSeconds,
    Expression<String>? clockEntryId,
    Expression<int>? clockEndsAt,
    Expression<double>? clockWeightKg,
    Expression<int>? clockReps,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (currentEntryId != null) 'current_entry_id': currentEntryId,
      if (restEndsAt != null) 'rest_ends_at': restEndsAt,
      if (restSeconds != null) 'rest_seconds': restSeconds,
      if (clockEntryId != null) 'clock_entry_id': clockEntryId,
      if (clockEndsAt != null) 'clock_ends_at': clockEndsAt,
      if (clockWeightKg != null) 'clock_weight_kg': clockWeightKg,
      if (clockReps != null) 'clock_reps': clockReps,
    });
  }

  ActiveWorkoutsCompanion copyWith({
    Value<int>? id,
    Value<String>? sessionId,
    Value<String?>? currentEntryId,
    Value<int?>? restEndsAt,
    Value<int?>? restSeconds,
    Value<String?>? clockEntryId,
    Value<int?>? clockEndsAt,
    Value<double?>? clockWeightKg,
    Value<int?>? clockReps,
  }) {
    return ActiveWorkoutsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      currentEntryId: currentEntryId ?? this.currentEntryId,
      restEndsAt: restEndsAt ?? this.restEndsAt,
      restSeconds: restSeconds ?? this.restSeconds,
      clockEntryId: clockEntryId ?? this.clockEntryId,
      clockEndsAt: clockEndsAt ?? this.clockEndsAt,
      clockWeightKg: clockWeightKg ?? this.clockWeightKg,
      clockReps: clockReps ?? this.clockReps,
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
    if (currentEntryId.present) {
      map['current_entry_id'] = Variable<String>(currentEntryId.value);
    }
    if (restEndsAt.present) {
      map['rest_ends_at'] = Variable<int>(restEndsAt.value);
    }
    if (restSeconds.present) {
      map['rest_seconds'] = Variable<int>(restSeconds.value);
    }
    if (clockEntryId.present) {
      map['clock_entry_id'] = Variable<String>(clockEntryId.value);
    }
    if (clockEndsAt.present) {
      map['clock_ends_at'] = Variable<int>(clockEndsAt.value);
    }
    if (clockWeightKg.present) {
      map['clock_weight_kg'] = Variable<double>(clockWeightKg.value);
    }
    if (clockReps.present) {
      map['clock_reps'] = Variable<int>(clockReps.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActiveWorkoutsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('currentEntryId: $currentEntryId, ')
          ..write('restEndsAt: $restEndsAt, ')
          ..write('restSeconds: $restSeconds, ')
          ..write('clockEntryId: $clockEntryId, ')
          ..write('clockEndsAt: $clockEndsAt, ')
          ..write('clockWeightKg: $clockWeightKg, ')
          ..write('clockReps: $clockReps')
          ..write(')'))
        .toString();
  }
}

class $ProfilesTable extends Profiles with TableInfo<$ProfilesTable, Profile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GlobalGoal, String> globalGoal = GeneratedColumn<String>(
    'global_goal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<GlobalGoal>($ProfilesTable.$converterglobalGoal);
  @override
  late final GeneratedColumnWithTypeConverter<PhysiqueTarget, String> physiqueTarget = GeneratedColumn<String>(
    'physique_target',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PhysiqueTarget>($ProfilesTable.$converterphysiqueTarget);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, globalGoal, physiqueTarget, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(Insertable<Profile> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta, updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Profile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Profile(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      globalGoal: $ProfilesTable.$converterglobalGoal.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}global_goal'])!,
      ),
      physiqueTarget: $ProfilesTable.$converterphysiqueTarget.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}physique_target'])!,
      ),
      updatedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }

  static TypeConverter<GlobalGoal, String> $converterglobalGoal = const EnumKeyConverter(GlobalGoal.values);
  static TypeConverter<PhysiqueTarget, String> $converterphysiqueTarget = const EnumKeyConverter(PhysiqueTarget.values);
}

class Profile extends DataClass implements Insertable<Profile> {
  final int id;
  final GlobalGoal globalGoal;
  final PhysiqueTarget physiqueTarget;
  final int updatedAt;
  const Profile({required this.id, required this.globalGoal, required this.physiqueTarget, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['global_goal'] = Variable<String>($ProfilesTable.$converterglobalGoal.toSql(globalGoal));
    }
    {
      map['physique_target'] = Variable<String>($ProfilesTable.$converterphysiqueTarget.toSql(physiqueTarget));
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      globalGoal: Value(globalGoal),
      physiqueTarget: Value(physiqueTarget),
      updatedAt: Value(updatedAt),
    );
  }

  factory Profile.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Profile(
      id: serializer.fromJson<int>(json['id']),
      globalGoal: serializer.fromJson<GlobalGoal>(json['globalGoal']),
      physiqueTarget: serializer.fromJson<PhysiqueTarget>(json['physiqueTarget']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'globalGoal': serializer.toJson<GlobalGoal>(globalGoal),
      'physiqueTarget': serializer.toJson<PhysiqueTarget>(physiqueTarget),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Profile copyWith({int? id, GlobalGoal? globalGoal, PhysiqueTarget? physiqueTarget, int? updatedAt}) => Profile(
    id: id ?? this.id,
    globalGoal: globalGoal ?? this.globalGoal,
    physiqueTarget: physiqueTarget ?? this.physiqueTarget,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Profile copyWithCompanion(ProfilesCompanion data) {
    return Profile(
      id: data.id.present ? data.id.value : this.id,
      globalGoal: data.globalGoal.present ? data.globalGoal.value : this.globalGoal,
      physiqueTarget: data.physiqueTarget.present ? data.physiqueTarget.value : this.physiqueTarget,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Profile(')
          ..write('id: $id, ')
          ..write('globalGoal: $globalGoal, ')
          ..write('physiqueTarget: $physiqueTarget, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, globalGoal, physiqueTarget, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile &&
          other.id == this.id &&
          other.globalGoal == this.globalGoal &&
          other.physiqueTarget == this.physiqueTarget &&
          other.updatedAt == this.updatedAt);
}

class ProfilesCompanion extends UpdateCompanion<Profile> {
  final Value<int> id;
  final Value<GlobalGoal> globalGoal;
  final Value<PhysiqueTarget> physiqueTarget;
  final Value<int> updatedAt;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.globalGoal = const Value.absent(),
    this.physiqueTarget = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ProfilesCompanion.insert({
    this.id = const Value.absent(),
    required GlobalGoal globalGoal,
    required PhysiqueTarget physiqueTarget,
    required int updatedAt,
  }) : globalGoal = Value(globalGoal),
       physiqueTarget = Value(physiqueTarget),
       updatedAt = Value(updatedAt);
  static Insertable<Profile> custom({
    Expression<int>? id,
    Expression<String>? globalGoal,
    Expression<String>? physiqueTarget,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (globalGoal != null) 'global_goal': globalGoal,
      if (physiqueTarget != null) 'physique_target': physiqueTarget,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ProfilesCompanion copyWith({
    Value<int>? id,
    Value<GlobalGoal>? globalGoal,
    Value<PhysiqueTarget>? physiqueTarget,
    Value<int>? updatedAt,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      globalGoal: globalGoal ?? this.globalGoal,
      physiqueTarget: physiqueTarget ?? this.physiqueTarget,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (globalGoal.present) {
      map['global_goal'] = Variable<String>($ProfilesTable.$converterglobalGoal.toSql(globalGoal.value));
    }
    if (physiqueTarget.present) {
      map['physique_target'] = Variable<String>($ProfilesTable.$converterphysiqueTarget.toSql(physiqueTarget.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('globalGoal: $globalGoal, ')
          ..write('physiqueTarget: $physiqueTarget, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $PlannedWeeksTable extends PlannedWeeks with TableInfo<$PlannedWeeksTable, PlannedWeek> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlannedWeeksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _weekStartMeta = const VerificationMeta('weekStart');
  @override
  late final GeneratedColumn<String> weekStart = GeneratedColumn<String>(
    'week_start',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _plannedSessionsMeta = const VerificationMeta('plannedSessions');
  @override
  late final GeneratedColumn<int> plannedSessions = GeneratedColumn<int>(
    'planned_sessions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fluideGoalMeta = const VerificationMeta('fluideGoal');
  @override
  late final GeneratedColumn<double> fluideGoal = GeneratedColumn<double>(
    'fluide_goal',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCompleteMeta = const VerificationMeta('isComplete');
  @override
  late final GeneratedColumn<bool> isComplete = GeneratedColumn<bool>(
    'is_complete',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_complete" IN (0, 1))'),
  );
  static const VerificationMeta _isAssumedMeta = const VerificationMeta('isAssumed');
  @override
  late final GeneratedColumn<bool> isAssumed = GeneratedColumn<bool>(
    'is_assumed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_assumed" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _goalDoneSetsMeta = const VerificationMeta('goalDoneSets');
  @override
  late final GeneratedColumn<int> goalDoneSets = GeneratedColumn<int>(
    'goal_done_sets',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalTargetSetsMeta = const VerificationMeta('goalTargetSets');
  @override
  late final GeneratedColumn<int> goalTargetSets = GeneratedColumn<int>(
    'goal_target_sets',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPerfectMeta = const VerificationMeta('isPerfect');
  @override
  late final GeneratedColumn<bool> isPerfect = GeneratedColumn<bool>(
    'is_perfect',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_perfect" IN (0, 1))'),
  );
  static const VerificationMeta _weakSpotReachedMeta = const VerificationMeta('weakSpotReached');
  @override
  late final GeneratedColumn<bool> weakSpotReached = GeneratedColumn<bool>(
    'weak_spot_reached',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("weak_spot_reached" IN (0, 1))'),
  );
  static const VerificationMeta _physiqueInBandMeta = const VerificationMeta('physiqueInBand');
  @override
  late final GeneratedColumn<String> physiqueInBand = GeneratedColumn<String>(
    'physique_in_band',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    weekStart,
    plannedSessions,
    fluideGoal,
    isComplete,
    isAssumed,
    goalDoneSets,
    goalTargetSets,
    isPerfect,
    weakSpotReached,
    physiqueInBand,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'planned_weeks';
  @override
  VerificationContext validateIntegrity(Insertable<PlannedWeek> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('week_start')) {
      context.handle(_weekStartMeta, weekStart.isAcceptableOrUnknown(data['week_start']!, _weekStartMeta));
    } else if (isInserting) {
      context.missing(_weekStartMeta);
    }
    if (data.containsKey('planned_sessions')) {
      context.handle(
        _plannedSessionsMeta,
        plannedSessions.isAcceptableOrUnknown(data['planned_sessions']!, _plannedSessionsMeta),
      );
    } else if (isInserting) {
      context.missing(_plannedSessionsMeta);
    }
    if (data.containsKey('fluide_goal')) {
      context.handle(_fluideGoalMeta, fluideGoal.isAcceptableOrUnknown(data['fluide_goal']!, _fluideGoalMeta));
    }
    if (data.containsKey('is_complete')) {
      context.handle(_isCompleteMeta, isComplete.isAcceptableOrUnknown(data['is_complete']!, _isCompleteMeta));
    }
    if (data.containsKey('is_assumed')) {
      context.handle(_isAssumedMeta, isAssumed.isAcceptableOrUnknown(data['is_assumed']!, _isAssumedMeta));
    }
    if (data.containsKey('goal_done_sets')) {
      context.handle(_goalDoneSetsMeta, goalDoneSets.isAcceptableOrUnknown(data['goal_done_sets']!, _goalDoneSetsMeta));
    }
    if (data.containsKey('goal_target_sets')) {
      context.handle(
        _goalTargetSetsMeta,
        goalTargetSets.isAcceptableOrUnknown(data['goal_target_sets']!, _goalTargetSetsMeta),
      );
    }
    if (data.containsKey('is_perfect')) {
      context.handle(_isPerfectMeta, isPerfect.isAcceptableOrUnknown(data['is_perfect']!, _isPerfectMeta));
    }
    if (data.containsKey('weak_spot_reached')) {
      context.handle(
        _weakSpotReachedMeta,
        weakSpotReached.isAcceptableOrUnknown(data['weak_spot_reached']!, _weakSpotReachedMeta),
      );
    }
    if (data.containsKey('physique_in_band')) {
      context.handle(
        _physiqueInBandMeta,
        physiqueInBand.isAcceptableOrUnknown(data['physique_in_band']!, _physiqueInBandMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {weekStart};
  @override
  PlannedWeek map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlannedWeek(
      weekStart: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}week_start'])!,
      plannedSessions: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}planned_sessions'])!,
      fluideGoal: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}fluide_goal']),
      isComplete: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_complete']),
      isAssumed: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_assumed'])!,
      goalDoneSets: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}goal_done_sets']),
      goalTargetSets: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}goal_target_sets']),
      isPerfect: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_perfect']),
      weakSpotReached: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}weak_spot_reached'],
      ),
      physiqueInBand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}physique_in_band'],
      ),
    );
  }

  @override
  $PlannedWeeksTable createAlias(String alias) {
    return $PlannedWeeksTable(attachedDatabase, alias);
  }
}

class PlannedWeek extends DataClass implements Insertable<PlannedWeek> {
  final String weekStart;
  final int plannedSessions;

  /// Objectif Fluide de la semaine, de 0 à 1, chaque muscle plafonné à sa cible.
  final double? fluideGoal;

  /// Toutes les séances prévues sont faites.
  final bool? isComplete;

  /// Séances prévues supposées, pas enregistrées à l'époque : une semaine reprise de la PWA, mesurée avec Ta semaine et
  /// les cibles du moment de la mesure (E04-REQ-19.2, 19.3).
  final bool isAssumed;

  /// Séries de l'objectif Fluide, chaque muscle plafonné à sa cible, et séries cibles (E06-REQ-39.5) : le pourcentage
  /// exact de la semaine (AD-16). `null` : pas encore mesurée, ou mesurée avant le schéma 13, qui n'avait que
  /// [fluideGoal].
  final int? goalDoneSets;
  final int? goalTargetSets;

  /// Semaine parfaite (E06-REQ-34, W6) : le volume gardé, chaque muscle arrêté à 10 séries par séance puis à sa cible,
  /// atteint 90 % des cibles. Écrite avec la mesure, dans la transaction de fin de séance (E06-REQ-34.4). `null` : pas
  /// encore mesurée ; mesurée avant le schéma 14, elle vaut `fluide_goal ≥ 0,9` (le volume gardé d'alors n'est pas
  /// connu).
  final bool? isPerfect;

  /// Badges (E06-REQ-61, W1), écrits avec la mesure pour les semaines à partir de `badge_settings.since_week` ; `null`
  /// avant, ou pas encore mesurée. Point faible atteint : chaque muscle à travailler a 90 % de sa cible en volume gardé.
  final bool? weakSpotReached;

  /// Groupes du physique dans leur cible au dimanche de la semaine, clés séparées par des virgules ; `''` : aucun ;
  /// `null` : rien à calculer (pas de physique choisi, ou avant `since_week`).
  final String? physiqueInBand;
  const PlannedWeek({
    required this.weekStart,
    required this.plannedSessions,
    this.fluideGoal,
    this.isComplete,
    required this.isAssumed,
    this.goalDoneSets,
    this.goalTargetSets,
    this.isPerfect,
    this.weakSpotReached,
    this.physiqueInBand,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['week_start'] = Variable<String>(weekStart);
    map['planned_sessions'] = Variable<int>(plannedSessions);
    if (!nullToAbsent || fluideGoal != null) {
      map['fluide_goal'] = Variable<double>(fluideGoal);
    }
    if (!nullToAbsent || isComplete != null) {
      map['is_complete'] = Variable<bool>(isComplete);
    }
    map['is_assumed'] = Variable<bool>(isAssumed);
    if (!nullToAbsent || goalDoneSets != null) {
      map['goal_done_sets'] = Variable<int>(goalDoneSets);
    }
    if (!nullToAbsent || goalTargetSets != null) {
      map['goal_target_sets'] = Variable<int>(goalTargetSets);
    }
    if (!nullToAbsent || isPerfect != null) {
      map['is_perfect'] = Variable<bool>(isPerfect);
    }
    if (!nullToAbsent || weakSpotReached != null) {
      map['weak_spot_reached'] = Variable<bool>(weakSpotReached);
    }
    if (!nullToAbsent || physiqueInBand != null) {
      map['physique_in_band'] = Variable<String>(physiqueInBand);
    }
    return map;
  }

  PlannedWeeksCompanion toCompanion(bool nullToAbsent) {
    return PlannedWeeksCompanion(
      weekStart: Value(weekStart),
      plannedSessions: Value(plannedSessions),
      fluideGoal: fluideGoal == null && nullToAbsent ? const Value.absent() : Value(fluideGoal),
      isComplete: isComplete == null && nullToAbsent ? const Value.absent() : Value(isComplete),
      isAssumed: Value(isAssumed),
      goalDoneSets: goalDoneSets == null && nullToAbsent ? const Value.absent() : Value(goalDoneSets),
      goalTargetSets: goalTargetSets == null && nullToAbsent ? const Value.absent() : Value(goalTargetSets),
      isPerfect: isPerfect == null && nullToAbsent ? const Value.absent() : Value(isPerfect),
      weakSpotReached: weakSpotReached == null && nullToAbsent ? const Value.absent() : Value(weakSpotReached),
      physiqueInBand: physiqueInBand == null && nullToAbsent ? const Value.absent() : Value(physiqueInBand),
    );
  }

  factory PlannedWeek.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlannedWeek(
      weekStart: serializer.fromJson<String>(json['weekStart']),
      plannedSessions: serializer.fromJson<int>(json['plannedSessions']),
      fluideGoal: serializer.fromJson<double?>(json['fluideGoal']),
      isComplete: serializer.fromJson<bool?>(json['isComplete']),
      isAssumed: serializer.fromJson<bool>(json['isAssumed']),
      goalDoneSets: serializer.fromJson<int?>(json['goalDoneSets']),
      goalTargetSets: serializer.fromJson<int?>(json['goalTargetSets']),
      isPerfect: serializer.fromJson<bool?>(json['isPerfect']),
      weakSpotReached: serializer.fromJson<bool?>(json['weakSpotReached']),
      physiqueInBand: serializer.fromJson<String?>(json['physiqueInBand']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'weekStart': serializer.toJson<String>(weekStart),
      'plannedSessions': serializer.toJson<int>(plannedSessions),
      'fluideGoal': serializer.toJson<double?>(fluideGoal),
      'isComplete': serializer.toJson<bool?>(isComplete),
      'isAssumed': serializer.toJson<bool>(isAssumed),
      'goalDoneSets': serializer.toJson<int?>(goalDoneSets),
      'goalTargetSets': serializer.toJson<int?>(goalTargetSets),
      'isPerfect': serializer.toJson<bool?>(isPerfect),
      'weakSpotReached': serializer.toJson<bool?>(weakSpotReached),
      'physiqueInBand': serializer.toJson<String?>(physiqueInBand),
    };
  }

  PlannedWeek copyWith({
    String? weekStart,
    int? plannedSessions,
    Value<double?> fluideGoal = const Value.absent(),
    Value<bool?> isComplete = const Value.absent(),
    bool? isAssumed,
    Value<int?> goalDoneSets = const Value.absent(),
    Value<int?> goalTargetSets = const Value.absent(),
    Value<bool?> isPerfect = const Value.absent(),
    Value<bool?> weakSpotReached = const Value.absent(),
    Value<String?> physiqueInBand = const Value.absent(),
  }) => PlannedWeek(
    weekStart: weekStart ?? this.weekStart,
    plannedSessions: plannedSessions ?? this.plannedSessions,
    fluideGoal: fluideGoal.present ? fluideGoal.value : this.fluideGoal,
    isComplete: isComplete.present ? isComplete.value : this.isComplete,
    isAssumed: isAssumed ?? this.isAssumed,
    goalDoneSets: goalDoneSets.present ? goalDoneSets.value : this.goalDoneSets,
    goalTargetSets: goalTargetSets.present ? goalTargetSets.value : this.goalTargetSets,
    isPerfect: isPerfect.present ? isPerfect.value : this.isPerfect,
    weakSpotReached: weakSpotReached.present ? weakSpotReached.value : this.weakSpotReached,
    physiqueInBand: physiqueInBand.present ? physiqueInBand.value : this.physiqueInBand,
  );
  PlannedWeek copyWithCompanion(PlannedWeeksCompanion data) {
    return PlannedWeek(
      weekStart: data.weekStart.present ? data.weekStart.value : this.weekStart,
      plannedSessions: data.plannedSessions.present ? data.plannedSessions.value : this.plannedSessions,
      fluideGoal: data.fluideGoal.present ? data.fluideGoal.value : this.fluideGoal,
      isComplete: data.isComplete.present ? data.isComplete.value : this.isComplete,
      isAssumed: data.isAssumed.present ? data.isAssumed.value : this.isAssumed,
      goalDoneSets: data.goalDoneSets.present ? data.goalDoneSets.value : this.goalDoneSets,
      goalTargetSets: data.goalTargetSets.present ? data.goalTargetSets.value : this.goalTargetSets,
      isPerfect: data.isPerfect.present ? data.isPerfect.value : this.isPerfect,
      weakSpotReached: data.weakSpotReached.present ? data.weakSpotReached.value : this.weakSpotReached,
      physiqueInBand: data.physiqueInBand.present ? data.physiqueInBand.value : this.physiqueInBand,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlannedWeek(')
          ..write('weekStart: $weekStart, ')
          ..write('plannedSessions: $plannedSessions, ')
          ..write('fluideGoal: $fluideGoal, ')
          ..write('isComplete: $isComplete, ')
          ..write('isAssumed: $isAssumed, ')
          ..write('goalDoneSets: $goalDoneSets, ')
          ..write('goalTargetSets: $goalTargetSets, ')
          ..write('isPerfect: $isPerfect, ')
          ..write('weakSpotReached: $weakSpotReached, ')
          ..write('physiqueInBand: $physiqueInBand')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    weekStart,
    plannedSessions,
    fluideGoal,
    isComplete,
    isAssumed,
    goalDoneSets,
    goalTargetSets,
    isPerfect,
    weakSpotReached,
    physiqueInBand,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlannedWeek &&
          other.weekStart == this.weekStart &&
          other.plannedSessions == this.plannedSessions &&
          other.fluideGoal == this.fluideGoal &&
          other.isComplete == this.isComplete &&
          other.isAssumed == this.isAssumed &&
          other.goalDoneSets == this.goalDoneSets &&
          other.goalTargetSets == this.goalTargetSets &&
          other.isPerfect == this.isPerfect &&
          other.weakSpotReached == this.weakSpotReached &&
          other.physiqueInBand == this.physiqueInBand);
}

class PlannedWeeksCompanion extends UpdateCompanion<PlannedWeek> {
  final Value<String> weekStart;
  final Value<int> plannedSessions;
  final Value<double?> fluideGoal;
  final Value<bool?> isComplete;
  final Value<bool> isAssumed;
  final Value<int?> goalDoneSets;
  final Value<int?> goalTargetSets;
  final Value<bool?> isPerfect;
  final Value<bool?> weakSpotReached;
  final Value<String?> physiqueInBand;
  final Value<int> rowid;
  const PlannedWeeksCompanion({
    this.weekStart = const Value.absent(),
    this.plannedSessions = const Value.absent(),
    this.fluideGoal = const Value.absent(),
    this.isComplete = const Value.absent(),
    this.isAssumed = const Value.absent(),
    this.goalDoneSets = const Value.absent(),
    this.goalTargetSets = const Value.absent(),
    this.isPerfect = const Value.absent(),
    this.weakSpotReached = const Value.absent(),
    this.physiqueInBand = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlannedWeeksCompanion.insert({
    required String weekStart,
    required int plannedSessions,
    this.fluideGoal = const Value.absent(),
    this.isComplete = const Value.absent(),
    this.isAssumed = const Value.absent(),
    this.goalDoneSets = const Value.absent(),
    this.goalTargetSets = const Value.absent(),
    this.isPerfect = const Value.absent(),
    this.weakSpotReached = const Value.absent(),
    this.physiqueInBand = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : weekStart = Value(weekStart),
       plannedSessions = Value(plannedSessions);
  static Insertable<PlannedWeek> custom({
    Expression<String>? weekStart,
    Expression<int>? plannedSessions,
    Expression<double>? fluideGoal,
    Expression<bool>? isComplete,
    Expression<bool>? isAssumed,
    Expression<int>? goalDoneSets,
    Expression<int>? goalTargetSets,
    Expression<bool>? isPerfect,
    Expression<bool>? weakSpotReached,
    Expression<String>? physiqueInBand,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (weekStart != null) 'week_start': weekStart,
      if (plannedSessions != null) 'planned_sessions': plannedSessions,
      if (fluideGoal != null) 'fluide_goal': fluideGoal,
      if (isComplete != null) 'is_complete': isComplete,
      if (isAssumed != null) 'is_assumed': isAssumed,
      if (goalDoneSets != null) 'goal_done_sets': goalDoneSets,
      if (goalTargetSets != null) 'goal_target_sets': goalTargetSets,
      if (isPerfect != null) 'is_perfect': isPerfect,
      if (weakSpotReached != null) 'weak_spot_reached': weakSpotReached,
      if (physiqueInBand != null) 'physique_in_band': physiqueInBand,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlannedWeeksCompanion copyWith({
    Value<String>? weekStart,
    Value<int>? plannedSessions,
    Value<double?>? fluideGoal,
    Value<bool?>? isComplete,
    Value<bool>? isAssumed,
    Value<int?>? goalDoneSets,
    Value<int?>? goalTargetSets,
    Value<bool?>? isPerfect,
    Value<bool?>? weakSpotReached,
    Value<String?>? physiqueInBand,
    Value<int>? rowid,
  }) {
    return PlannedWeeksCompanion(
      weekStart: weekStart ?? this.weekStart,
      plannedSessions: plannedSessions ?? this.plannedSessions,
      fluideGoal: fluideGoal ?? this.fluideGoal,
      isComplete: isComplete ?? this.isComplete,
      isAssumed: isAssumed ?? this.isAssumed,
      goalDoneSets: goalDoneSets ?? this.goalDoneSets,
      goalTargetSets: goalTargetSets ?? this.goalTargetSets,
      isPerfect: isPerfect ?? this.isPerfect,
      weakSpotReached: weakSpotReached ?? this.weakSpotReached,
      physiqueInBand: physiqueInBand ?? this.physiqueInBand,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (weekStart.present) {
      map['week_start'] = Variable<String>(weekStart.value);
    }
    if (plannedSessions.present) {
      map['planned_sessions'] = Variable<int>(plannedSessions.value);
    }
    if (fluideGoal.present) {
      map['fluide_goal'] = Variable<double>(fluideGoal.value);
    }
    if (isComplete.present) {
      map['is_complete'] = Variable<bool>(isComplete.value);
    }
    if (isAssumed.present) {
      map['is_assumed'] = Variable<bool>(isAssumed.value);
    }
    if (goalDoneSets.present) {
      map['goal_done_sets'] = Variable<int>(goalDoneSets.value);
    }
    if (goalTargetSets.present) {
      map['goal_target_sets'] = Variable<int>(goalTargetSets.value);
    }
    if (isPerfect.present) {
      map['is_perfect'] = Variable<bool>(isPerfect.value);
    }
    if (weakSpotReached.present) {
      map['weak_spot_reached'] = Variable<bool>(weakSpotReached.value);
    }
    if (physiqueInBand.present) {
      map['physique_in_band'] = Variable<String>(physiqueInBand.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlannedWeeksCompanion(')
          ..write('weekStart: $weekStart, ')
          ..write('plannedSessions: $plannedSessions, ')
          ..write('fluideGoal: $fluideGoal, ')
          ..write('isComplete: $isComplete, ')
          ..write('isAssumed: $isAssumed, ')
          ..write('goalDoneSets: $goalDoneSets, ')
          ..write('goalTargetSets: $goalTargetSets, ')
          ..write('isPerfect: $isPerfect, ')
          ..write('weakSpotReached: $weakSpotReached, ')
          ..write('physiqueInBand: $physiqueInBand, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeenExplanationsTable extends SeenExplanations with TableInfo<$SeenExplanationsTable, SeenExplanation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeenExplanationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seenAtMeta = const VerificationMeta('seenAt');
  @override
  late final GeneratedColumn<int> seenAt = GeneratedColumn<int>(
    'seen_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, seenAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'seen_explanations';
  @override
  VerificationContext validateIntegrity(Insertable<SeenExplanation> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('seen_at')) {
      context.handle(_seenAtMeta, seenAt.isAcceptableOrUnknown(data['seen_at']!, _seenAtMeta));
    } else if (isInserting) {
      context.missing(_seenAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SeenExplanation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeenExplanation(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      seenAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}seen_at'])!,
    );
  }

  @override
  $SeenExplanationsTable createAlias(String alias) {
    return $SeenExplanationsTable(attachedDatabase, alias);
  }
}

class SeenExplanation extends DataClass implements Insertable<SeenExplanation> {
  final String key;
  final int seenAt;
  const SeenExplanation({required this.key, required this.seenAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['seen_at'] = Variable<int>(seenAt);
    return map;
  }

  SeenExplanationsCompanion toCompanion(bool nullToAbsent) {
    return SeenExplanationsCompanion(key: Value(key), seenAt: Value(seenAt));
  }

  factory SeenExplanation.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeenExplanation(
      key: serializer.fromJson<String>(json['key']),
      seenAt: serializer.fromJson<int>(json['seenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'key': serializer.toJson<String>(key), 'seenAt': serializer.toJson<int>(seenAt)};
  }

  SeenExplanation copyWith({String? key, int? seenAt}) =>
      SeenExplanation(key: key ?? this.key, seenAt: seenAt ?? this.seenAt);
  SeenExplanation copyWithCompanion(SeenExplanationsCompanion data) {
    return SeenExplanation(
      key: data.key.present ? data.key.value : this.key,
      seenAt: data.seenAt.present ? data.seenAt.value : this.seenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeenExplanation(')
          ..write('key: $key, ')
          ..write('seenAt: $seenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, seenAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is SeenExplanation && other.key == this.key && other.seenAt == this.seenAt);
}

class SeenExplanationsCompanion extends UpdateCompanion<SeenExplanation> {
  final Value<String> key;
  final Value<int> seenAt;
  final Value<int> rowid;
  const SeenExplanationsCompanion({
    this.key = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeenExplanationsCompanion.insert({required String key, required int seenAt, this.rowid = const Value.absent()})
    : key = Value(key),
      seenAt = Value(seenAt);
  static Insertable<SeenExplanation> custom({
    Expression<String>? key,
    Expression<int>? seenAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (seenAt != null) 'seen_at': seenAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeenExplanationsCompanion copyWith({Value<String>? key, Value<int>? seenAt, Value<int>? rowid}) {
    return SeenExplanationsCompanion(key: key ?? this.key, seenAt: seenAt ?? this.seenAt, rowid: rowid ?? this.rowid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (seenAt.present) {
      map['seen_at'] = Variable<int>(seenAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeenExplanationsCompanion(')
          ..write('key: $key, ')
          ..write('seenAt: $seenAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OriginalMuscleTargetsTable extends OriginalMuscleTargets
    with TableInfo<$OriginalMuscleTargetsTable, OriginalMuscleTarget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OriginalMuscleTargetsTable(this.attachedDatabase, [this._alias]);
  @override
  late final GeneratedColumnWithTypeConverter<Muscle, String> muscle = GeneratedColumn<String>(
    'muscle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Muscle>($OriginalMuscleTargetsTable.$convertermuscle);
  static const VerificationMeta _targetSetsMeta = const VerificationMeta('targetSets');
  @override
  late final GeneratedColumn<int> targetSets = GeneratedColumn<int>(
    'target_sets',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [muscle, targetSets];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'original_muscle_targets';
  @override
  VerificationContext validateIntegrity(Insertable<OriginalMuscleTarget> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('target_sets')) {
      context.handle(_targetSetsMeta, targetSets.isAcceptableOrUnknown(data['target_sets']!, _targetSetsMeta));
    } else if (isInserting) {
      context.missing(_targetSetsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {muscle};
  @override
  OriginalMuscleTarget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OriginalMuscleTarget(
      muscle: $OriginalMuscleTargetsTable.$convertermuscle.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}muscle'])!,
      ),
      targetSets: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}target_sets'])!,
    );
  }

  @override
  $OriginalMuscleTargetsTable createAlias(String alias) {
    return $OriginalMuscleTargetsTable(attachedDatabase, alias);
  }

  static TypeConverter<Muscle, String> $convertermuscle = const EnumKeyConverter(Muscle.values);
}

class OriginalMuscleTarget extends DataClass implements Insertable<OriginalMuscleTarget> {
  final Muscle muscle;
  final int targetSets;
  const OriginalMuscleTarget({required this.muscle, required this.targetSets});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    {
      map['muscle'] = Variable<String>($OriginalMuscleTargetsTable.$convertermuscle.toSql(muscle));
    }
    map['target_sets'] = Variable<int>(targetSets);
    return map;
  }

  OriginalMuscleTargetsCompanion toCompanion(bool nullToAbsent) {
    return OriginalMuscleTargetsCompanion(muscle: Value(muscle), targetSets: Value(targetSets));
  }

  factory OriginalMuscleTarget.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OriginalMuscleTarget(
      muscle: serializer.fromJson<Muscle>(json['muscle']),
      targetSets: serializer.fromJson<int>(json['targetSets']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'muscle': serializer.toJson<Muscle>(muscle),
      'targetSets': serializer.toJson<int>(targetSets),
    };
  }

  OriginalMuscleTarget copyWith({Muscle? muscle, int? targetSets}) =>
      OriginalMuscleTarget(muscle: muscle ?? this.muscle, targetSets: targetSets ?? this.targetSets);
  OriginalMuscleTarget copyWithCompanion(OriginalMuscleTargetsCompanion data) {
    return OriginalMuscleTarget(
      muscle: data.muscle.present ? data.muscle.value : this.muscle,
      targetSets: data.targetSets.present ? data.targetSets.value : this.targetSets,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OriginalMuscleTarget(')
          ..write('muscle: $muscle, ')
          ..write('targetSets: $targetSets')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(muscle, targetSets);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OriginalMuscleTarget && other.muscle == this.muscle && other.targetSets == this.targetSets);
}

class OriginalMuscleTargetsCompanion extends UpdateCompanion<OriginalMuscleTarget> {
  final Value<Muscle> muscle;
  final Value<int> targetSets;
  final Value<int> rowid;
  const OriginalMuscleTargetsCompanion({
    this.muscle = const Value.absent(),
    this.targetSets = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OriginalMuscleTargetsCompanion.insert({
    required Muscle muscle,
    required int targetSets,
    this.rowid = const Value.absent(),
  }) : muscle = Value(muscle),
       targetSets = Value(targetSets);
  static Insertable<OriginalMuscleTarget> custom({
    Expression<String>? muscle,
    Expression<int>? targetSets,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (muscle != null) 'muscle': muscle,
      if (targetSets != null) 'target_sets': targetSets,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OriginalMuscleTargetsCompanion copyWith({Value<Muscle>? muscle, Value<int>? targetSets, Value<int>? rowid}) {
    return OriginalMuscleTargetsCompanion(
      muscle: muscle ?? this.muscle,
      targetSets: targetSets ?? this.targetSets,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (muscle.present) {
      map['muscle'] = Variable<String>($OriginalMuscleTargetsTable.$convertermuscle.toSql(muscle.value));
    }
    if (targetSets.present) {
      map['target_sets'] = Variable<int>(targetSets.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OriginalMuscleTargetsCompanion(')
          ..write('muscle: $muscle, ')
          ..write('targetSets: $targetSets, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BlocksTable extends Blocks with TableInfo<$BlocksTable, Block> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BlocksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _startWeekMeta = const VerificationMeta('startWeek');
  @override
  late final GeneratedColumn<String> startWeek = GeneratedColumn<String>(
    'start_week',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deloadWeekMeta = const VerificationMeta('deloadWeek');
  @override
  late final GeneratedColumn<String> deloadWeek = GeneratedColumn<String>(
    'deload_week',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [startWeek, deloadWeek];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'blocks';
  @override
  VerificationContext validateIntegrity(Insertable<Block> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('start_week')) {
      context.handle(_startWeekMeta, startWeek.isAcceptableOrUnknown(data['start_week']!, _startWeekMeta));
    } else if (isInserting) {
      context.missing(_startWeekMeta);
    }
    if (data.containsKey('deload_week')) {
      context.handle(_deloadWeekMeta, deloadWeek.isAcceptableOrUnknown(data['deload_week']!, _deloadWeekMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {startWeek};
  @override
  Block map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Block(
      startWeek: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}start_week'])!,
      deloadWeek: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}deload_week']),
    );
  }

  @override
  $BlocksTable createAlias(String alias) {
    return $BlocksTable(attachedDatabase, alias);
  }
}

class Block extends DataClass implements Insertable<Block> {
  final String startWeek;

  /// Semaine du deload, écrite dès qu'il commence (E06-REQ-76.3), reprise de la PWA, ou avancée avant E06-REQ-77 ;
  /// `null` : pas encore de deload, prévu 4 semaines après [startWeek].
  final String? deloadWeek;
  const Block({required this.startWeek, this.deloadWeek});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['start_week'] = Variable<String>(startWeek);
    if (!nullToAbsent || deloadWeek != null) {
      map['deload_week'] = Variable<String>(deloadWeek);
    }
    return map;
  }

  BlocksCompanion toCompanion(bool nullToAbsent) {
    return BlocksCompanion(
      startWeek: Value(startWeek),
      deloadWeek: deloadWeek == null && nullToAbsent ? const Value.absent() : Value(deloadWeek),
    );
  }

  factory Block.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Block(
      startWeek: serializer.fromJson<String>(json['startWeek']),
      deloadWeek: serializer.fromJson<String?>(json['deloadWeek']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'startWeek': serializer.toJson<String>(startWeek),
      'deloadWeek': serializer.toJson<String?>(deloadWeek),
    };
  }

  Block copyWith({String? startWeek, Value<String?> deloadWeek = const Value.absent()}) => Block(
    startWeek: startWeek ?? this.startWeek,
    deloadWeek: deloadWeek.present ? deloadWeek.value : this.deloadWeek,
  );
  Block copyWithCompanion(BlocksCompanion data) {
    return Block(
      startWeek: data.startWeek.present ? data.startWeek.value : this.startWeek,
      deloadWeek: data.deloadWeek.present ? data.deloadWeek.value : this.deloadWeek,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Block(')
          ..write('startWeek: $startWeek, ')
          ..write('deloadWeek: $deloadWeek')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(startWeek, deloadWeek);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Block && other.startWeek == this.startWeek && other.deloadWeek == this.deloadWeek);
}

class BlocksCompanion extends UpdateCompanion<Block> {
  final Value<String> startWeek;
  final Value<String?> deloadWeek;
  final Value<int> rowid;
  const BlocksCompanion({
    this.startWeek = const Value.absent(),
    this.deloadWeek = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BlocksCompanion.insert({
    required String startWeek,
    this.deloadWeek = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : startWeek = Value(startWeek);
  static Insertable<Block> custom({
    Expression<String>? startWeek,
    Expression<String>? deloadWeek,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (startWeek != null) 'start_week': startWeek,
      if (deloadWeek != null) 'deload_week': deloadWeek,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BlocksCompanion copyWith({Value<String>? startWeek, Value<String?>? deloadWeek, Value<int>? rowid}) {
    return BlocksCompanion(
      startWeek: startWeek ?? this.startWeek,
      deloadWeek: deloadWeek ?? this.deloadWeek,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (startWeek.present) {
      map['start_week'] = Variable<String>(startWeek.value);
    }
    if (deloadWeek.present) {
      map['deload_week'] = Variable<String>(deloadWeek.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BlocksCompanion(')
          ..write('startWeek: $startWeek, ')
          ..write('deloadWeek: $deloadWeek, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BlockReviewsTable extends BlockReviews with TableInfo<$BlockReviewsTable, BlockReviewRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BlockReviewsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _startWeekMeta = const VerificationMeta('startWeek');
  @override
  late final GeneratedColumn<String> startWeek = GeneratedColumn<String>(
    'start_week',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta('openedAt');
  @override
  late final GeneratedColumn<int> openedAt = GeneratedColumn<int>(
    'opened_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [startWeek, openedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'block_reviews';
  @override
  VerificationContext validateIntegrity(Insertable<BlockReviewRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('start_week')) {
      context.handle(_startWeekMeta, startWeek.isAcceptableOrUnknown(data['start_week']!, _startWeekMeta));
    } else if (isInserting) {
      context.missing(_startWeekMeta);
    }
    if (data.containsKey('opened_at')) {
      context.handle(_openedAtMeta, openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta));
    } else if (isInserting) {
      context.missing(_openedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {startWeek};
  @override
  BlockReviewRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BlockReviewRow(
      startWeek: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}start_week'])!,
      openedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}opened_at'])!,
    );
  }

  @override
  $BlockReviewsTable createAlias(String alias) {
    return $BlockReviewsTable(attachedDatabase, alias);
  }
}

class BlockReviewRow extends DataClass implements Insertable<BlockReviewRow> {
  final String startWeek;
  final int openedAt;
  const BlockReviewRow({required this.startWeek, required this.openedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['start_week'] = Variable<String>(startWeek);
    map['opened_at'] = Variable<int>(openedAt);
    return map;
  }

  BlockReviewsCompanion toCompanion(bool nullToAbsent) {
    return BlockReviewsCompanion(startWeek: Value(startWeek), openedAt: Value(openedAt));
  }

  factory BlockReviewRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BlockReviewRow(
      startWeek: serializer.fromJson<String>(json['startWeek']),
      openedAt: serializer.fromJson<int>(json['openedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'startWeek': serializer.toJson<String>(startWeek),
      'openedAt': serializer.toJson<int>(openedAt),
    };
  }

  BlockReviewRow copyWith({String? startWeek, int? openedAt}) =>
      BlockReviewRow(startWeek: startWeek ?? this.startWeek, openedAt: openedAt ?? this.openedAt);
  BlockReviewRow copyWithCompanion(BlockReviewsCompanion data) {
    return BlockReviewRow(
      startWeek: data.startWeek.present ? data.startWeek.value : this.startWeek,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BlockReviewRow(')
          ..write('startWeek: $startWeek, ')
          ..write('openedAt: $openedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(startWeek, openedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BlockReviewRow && other.startWeek == this.startWeek && other.openedAt == this.openedAt);
}

class BlockReviewsCompanion extends UpdateCompanion<BlockReviewRow> {
  final Value<String> startWeek;
  final Value<int> openedAt;
  final Value<int> rowid;
  const BlockReviewsCompanion({
    this.startWeek = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BlockReviewsCompanion.insert({required String startWeek, required int openedAt, this.rowid = const Value.absent()})
    : startWeek = Value(startWeek),
      openedAt = Value(openedAt);
  static Insertable<BlockReviewRow> custom({
    Expression<String>? startWeek,
    Expression<int>? openedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (startWeek != null) 'start_week': startWeek,
      if (openedAt != null) 'opened_at': openedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BlockReviewsCompanion copyWith({Value<String>? startWeek, Value<int>? openedAt, Value<int>? rowid}) {
    return BlockReviewsCompanion(
      startWeek: startWeek ?? this.startWeek,
      openedAt: openedAt ?? this.openedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (startWeek.present) {
      map['start_week'] = Variable<String>(startWeek.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<int>(openedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BlockReviewsCompanion(')
          ..write('startWeek: $startWeek, ')
          ..write('openedAt: $openedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BlockAdjustmentsTable extends BlockAdjustments with TableInfo<$BlockAdjustmentsTable, BlockAdjustmentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BlockAdjustmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _startWeekMeta = const VerificationMeta('startWeek');
  @override
  late final GeneratedColumn<String> startWeek = GeneratedColumn<String>(
    'start_week',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateItemIdMeta = const VerificationMeta('templateItemId');
  @override
  late final GeneratedColumn<String> templateItemId = GeneratedColumn<String>(
    'template_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES template_items (id) ON DELETE CASCADE'),
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta('exerciseId');
  @override
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Muscle, String> muscle = GeneratedColumn<String>(
    'muscle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Muscle>($BlockAdjustmentsTable.$convertermuscle);
  static const VerificationMeta _setsFromMeta = const VerificationMeta('setsFrom');
  @override
  late final GeneratedColumn<int> setsFrom = GeneratedColumn<int>(
    'sets_from',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _setsToMeta = const VerificationMeta('setsTo');
  @override
  late final GeneratedColumn<int> setsTo = GeneratedColumn<int>(
    'sets_to',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isAcceptedMeta = const VerificationMeta('isAccepted');
  @override
  late final GeneratedColumn<bool> isAccepted = GeneratedColumn<bool>(
    'is_accepted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_accepted" IN (0, 1))'),
  );
  static const VerificationMeta _appliesOnMeta = const VerificationMeta('appliesOn');
  @override
  late final GeneratedColumn<String> appliesOn = GeneratedColumn<String>(
    'applies_on',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _appliedAtMeta = const VerificationMeta('appliedAt');
  @override
  late final GeneratedColumn<int> appliedAt = GeneratedColumn<int>(
    'applied_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _droppedAtMeta = const VerificationMeta('droppedAt');
  @override
  late final GeneratedColumn<int> droppedAt = GeneratedColumn<int>(
    'dropped_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    startWeek,
    templateItemId,
    exerciseId,
    muscle,
    setsFrom,
    setsTo,
    isAccepted,
    appliesOn,
    appliedAt,
    droppedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'block_adjustments';
  @override
  VerificationContext validateIntegrity(Insertable<BlockAdjustmentRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('start_week')) {
      context.handle(_startWeekMeta, startWeek.isAcceptableOrUnknown(data['start_week']!, _startWeekMeta));
    } else if (isInserting) {
      context.missing(_startWeekMeta);
    }
    if (data.containsKey('template_item_id')) {
      context.handle(
        _templateItemIdMeta,
        templateItemId.isAcceptableOrUnknown(data['template_item_id']!, _templateItemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateItemIdMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(_exerciseIdMeta, exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta));
    } else if (isInserting) {
      context.missing(_exerciseIdMeta);
    }
    if (data.containsKey('sets_from')) {
      context.handle(_setsFromMeta, setsFrom.isAcceptableOrUnknown(data['sets_from']!, _setsFromMeta));
    } else if (isInserting) {
      context.missing(_setsFromMeta);
    }
    if (data.containsKey('sets_to')) {
      context.handle(_setsToMeta, setsTo.isAcceptableOrUnknown(data['sets_to']!, _setsToMeta));
    } else if (isInserting) {
      context.missing(_setsToMeta);
    }
    if (data.containsKey('is_accepted')) {
      context.handle(_isAcceptedMeta, isAccepted.isAcceptableOrUnknown(data['is_accepted']!, _isAcceptedMeta));
    } else if (isInserting) {
      context.missing(_isAcceptedMeta);
    }
    if (data.containsKey('applies_on')) {
      context.handle(_appliesOnMeta, appliesOn.isAcceptableOrUnknown(data['applies_on']!, _appliesOnMeta));
    } else if (isInserting) {
      context.missing(_appliesOnMeta);
    }
    if (data.containsKey('applied_at')) {
      context.handle(_appliedAtMeta, appliedAt.isAcceptableOrUnknown(data['applied_at']!, _appliedAtMeta));
    }
    if (data.containsKey('dropped_at')) {
      context.handle(_droppedAtMeta, droppedAt.isAcceptableOrUnknown(data['dropped_at']!, _droppedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {startWeek, templateItemId};
  @override
  BlockAdjustmentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BlockAdjustmentRow(
      startWeek: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}start_week'])!,
      templateItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_item_id'],
      )!,
      exerciseId: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}exercise_id'])!,
      muscle: $BlockAdjustmentsTable.$convertermuscle.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}muscle'])!,
      ),
      setsFrom: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sets_from'])!,
      setsTo: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sets_to'])!,
      isAccepted: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_accepted'])!,
      appliesOn: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}applies_on'])!,
      appliedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}applied_at']),
      droppedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}dropped_at']),
    );
  }

  @override
  $BlockAdjustmentsTable createAlias(String alias) {
    return $BlockAdjustmentsTable(attachedDatabase, alias);
  }

  static TypeConverter<Muscle, String> $convertermuscle = const EnumKeyConverter(Muscle.values);
}

class BlockAdjustmentRow extends DataClass implements Insertable<BlockAdjustmentRow> {
  final String startWeek;
  final String templateItemId;
  final String exerciseId;
  final Muscle muscle;
  final int setsFrom;
  final int setsTo;
  final bool isAccepted;

  /// Le lundi du bloc suivant.
  final String appliesOn;

  /// Instant où [setsTo] est entré dans la séance type ; `null` : pas encore, ou refusé.
  final int? appliedAt;

  /// Instant où, le lundi venu, l'accord ne valait plus : [setsTo] n'entre pas dans la séance type. La ligne s'efface une
  /// fois l'utilisateur prévenu.
  final int? droppedAt;
  const BlockAdjustmentRow({
    required this.startWeek,
    required this.templateItemId,
    required this.exerciseId,
    required this.muscle,
    required this.setsFrom,
    required this.setsTo,
    required this.isAccepted,
    required this.appliesOn,
    this.appliedAt,
    this.droppedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['start_week'] = Variable<String>(startWeek);
    map['template_item_id'] = Variable<String>(templateItemId);
    map['exercise_id'] = Variable<String>(exerciseId);
    {
      map['muscle'] = Variable<String>($BlockAdjustmentsTable.$convertermuscle.toSql(muscle));
    }
    map['sets_from'] = Variable<int>(setsFrom);
    map['sets_to'] = Variable<int>(setsTo);
    map['is_accepted'] = Variable<bool>(isAccepted);
    map['applies_on'] = Variable<String>(appliesOn);
    if (!nullToAbsent || appliedAt != null) {
      map['applied_at'] = Variable<int>(appliedAt);
    }
    if (!nullToAbsent || droppedAt != null) {
      map['dropped_at'] = Variable<int>(droppedAt);
    }
    return map;
  }

  BlockAdjustmentsCompanion toCompanion(bool nullToAbsent) {
    return BlockAdjustmentsCompanion(
      startWeek: Value(startWeek),
      templateItemId: Value(templateItemId),
      exerciseId: Value(exerciseId),
      muscle: Value(muscle),
      setsFrom: Value(setsFrom),
      setsTo: Value(setsTo),
      isAccepted: Value(isAccepted),
      appliesOn: Value(appliesOn),
      appliedAt: appliedAt == null && nullToAbsent ? const Value.absent() : Value(appliedAt),
      droppedAt: droppedAt == null && nullToAbsent ? const Value.absent() : Value(droppedAt),
    );
  }

  factory BlockAdjustmentRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BlockAdjustmentRow(
      startWeek: serializer.fromJson<String>(json['startWeek']),
      templateItemId: serializer.fromJson<String>(json['templateItemId']),
      exerciseId: serializer.fromJson<String>(json['exerciseId']),
      muscle: serializer.fromJson<Muscle>(json['muscle']),
      setsFrom: serializer.fromJson<int>(json['setsFrom']),
      setsTo: serializer.fromJson<int>(json['setsTo']),
      isAccepted: serializer.fromJson<bool>(json['isAccepted']),
      appliesOn: serializer.fromJson<String>(json['appliesOn']),
      appliedAt: serializer.fromJson<int?>(json['appliedAt']),
      droppedAt: serializer.fromJson<int?>(json['droppedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'startWeek': serializer.toJson<String>(startWeek),
      'templateItemId': serializer.toJson<String>(templateItemId),
      'exerciseId': serializer.toJson<String>(exerciseId),
      'muscle': serializer.toJson<Muscle>(muscle),
      'setsFrom': serializer.toJson<int>(setsFrom),
      'setsTo': serializer.toJson<int>(setsTo),
      'isAccepted': serializer.toJson<bool>(isAccepted),
      'appliesOn': serializer.toJson<String>(appliesOn),
      'appliedAt': serializer.toJson<int?>(appliedAt),
      'droppedAt': serializer.toJson<int?>(droppedAt),
    };
  }

  BlockAdjustmentRow copyWith({
    String? startWeek,
    String? templateItemId,
    String? exerciseId,
    Muscle? muscle,
    int? setsFrom,
    int? setsTo,
    bool? isAccepted,
    String? appliesOn,
    Value<int?> appliedAt = const Value.absent(),
    Value<int?> droppedAt = const Value.absent(),
  }) => BlockAdjustmentRow(
    startWeek: startWeek ?? this.startWeek,
    templateItemId: templateItemId ?? this.templateItemId,
    exerciseId: exerciseId ?? this.exerciseId,
    muscle: muscle ?? this.muscle,
    setsFrom: setsFrom ?? this.setsFrom,
    setsTo: setsTo ?? this.setsTo,
    isAccepted: isAccepted ?? this.isAccepted,
    appliesOn: appliesOn ?? this.appliesOn,
    appliedAt: appliedAt.present ? appliedAt.value : this.appliedAt,
    droppedAt: droppedAt.present ? droppedAt.value : this.droppedAt,
  );
  BlockAdjustmentRow copyWithCompanion(BlockAdjustmentsCompanion data) {
    return BlockAdjustmentRow(
      startWeek: data.startWeek.present ? data.startWeek.value : this.startWeek,
      templateItemId: data.templateItemId.present ? data.templateItemId.value : this.templateItemId,
      exerciseId: data.exerciseId.present ? data.exerciseId.value : this.exerciseId,
      muscle: data.muscle.present ? data.muscle.value : this.muscle,
      setsFrom: data.setsFrom.present ? data.setsFrom.value : this.setsFrom,
      setsTo: data.setsTo.present ? data.setsTo.value : this.setsTo,
      isAccepted: data.isAccepted.present ? data.isAccepted.value : this.isAccepted,
      appliesOn: data.appliesOn.present ? data.appliesOn.value : this.appliesOn,
      appliedAt: data.appliedAt.present ? data.appliedAt.value : this.appliedAt,
      droppedAt: data.droppedAt.present ? data.droppedAt.value : this.droppedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BlockAdjustmentRow(')
          ..write('startWeek: $startWeek, ')
          ..write('templateItemId: $templateItemId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('muscle: $muscle, ')
          ..write('setsFrom: $setsFrom, ')
          ..write('setsTo: $setsTo, ')
          ..write('isAccepted: $isAccepted, ')
          ..write('appliesOn: $appliesOn, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('droppedAt: $droppedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    startWeek,
    templateItemId,
    exerciseId,
    muscle,
    setsFrom,
    setsTo,
    isAccepted,
    appliesOn,
    appliedAt,
    droppedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BlockAdjustmentRow &&
          other.startWeek == this.startWeek &&
          other.templateItemId == this.templateItemId &&
          other.exerciseId == this.exerciseId &&
          other.muscle == this.muscle &&
          other.setsFrom == this.setsFrom &&
          other.setsTo == this.setsTo &&
          other.isAccepted == this.isAccepted &&
          other.appliesOn == this.appliesOn &&
          other.appliedAt == this.appliedAt &&
          other.droppedAt == this.droppedAt);
}

class BlockAdjustmentsCompanion extends UpdateCompanion<BlockAdjustmentRow> {
  final Value<String> startWeek;
  final Value<String> templateItemId;
  final Value<String> exerciseId;
  final Value<Muscle> muscle;
  final Value<int> setsFrom;
  final Value<int> setsTo;
  final Value<bool> isAccepted;
  final Value<String> appliesOn;
  final Value<int?> appliedAt;
  final Value<int?> droppedAt;
  final Value<int> rowid;
  const BlockAdjustmentsCompanion({
    this.startWeek = const Value.absent(),
    this.templateItemId = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.muscle = const Value.absent(),
    this.setsFrom = const Value.absent(),
    this.setsTo = const Value.absent(),
    this.isAccepted = const Value.absent(),
    this.appliesOn = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.droppedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BlockAdjustmentsCompanion.insert({
    required String startWeek,
    required String templateItemId,
    required String exerciseId,
    required Muscle muscle,
    required int setsFrom,
    required int setsTo,
    required bool isAccepted,
    required String appliesOn,
    this.appliedAt = const Value.absent(),
    this.droppedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : startWeek = Value(startWeek),
       templateItemId = Value(templateItemId),
       exerciseId = Value(exerciseId),
       muscle = Value(muscle),
       setsFrom = Value(setsFrom),
       setsTo = Value(setsTo),
       isAccepted = Value(isAccepted),
       appliesOn = Value(appliesOn);
  static Insertable<BlockAdjustmentRow> custom({
    Expression<String>? startWeek,
    Expression<String>? templateItemId,
    Expression<String>? exerciseId,
    Expression<String>? muscle,
    Expression<int>? setsFrom,
    Expression<int>? setsTo,
    Expression<bool>? isAccepted,
    Expression<String>? appliesOn,
    Expression<int>? appliedAt,
    Expression<int>? droppedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (startWeek != null) 'start_week': startWeek,
      if (templateItemId != null) 'template_item_id': templateItemId,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (muscle != null) 'muscle': muscle,
      if (setsFrom != null) 'sets_from': setsFrom,
      if (setsTo != null) 'sets_to': setsTo,
      if (isAccepted != null) 'is_accepted': isAccepted,
      if (appliesOn != null) 'applies_on': appliesOn,
      if (appliedAt != null) 'applied_at': appliedAt,
      if (droppedAt != null) 'dropped_at': droppedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BlockAdjustmentsCompanion copyWith({
    Value<String>? startWeek,
    Value<String>? templateItemId,
    Value<String>? exerciseId,
    Value<Muscle>? muscle,
    Value<int>? setsFrom,
    Value<int>? setsTo,
    Value<bool>? isAccepted,
    Value<String>? appliesOn,
    Value<int?>? appliedAt,
    Value<int?>? droppedAt,
    Value<int>? rowid,
  }) {
    return BlockAdjustmentsCompanion(
      startWeek: startWeek ?? this.startWeek,
      templateItemId: templateItemId ?? this.templateItemId,
      exerciseId: exerciseId ?? this.exerciseId,
      muscle: muscle ?? this.muscle,
      setsFrom: setsFrom ?? this.setsFrom,
      setsTo: setsTo ?? this.setsTo,
      isAccepted: isAccepted ?? this.isAccepted,
      appliesOn: appliesOn ?? this.appliesOn,
      appliedAt: appliedAt ?? this.appliedAt,
      droppedAt: droppedAt ?? this.droppedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (startWeek.present) {
      map['start_week'] = Variable<String>(startWeek.value);
    }
    if (templateItemId.present) {
      map['template_item_id'] = Variable<String>(templateItemId.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (muscle.present) {
      map['muscle'] = Variable<String>($BlockAdjustmentsTable.$convertermuscle.toSql(muscle.value));
    }
    if (setsFrom.present) {
      map['sets_from'] = Variable<int>(setsFrom.value);
    }
    if (setsTo.present) {
      map['sets_to'] = Variable<int>(setsTo.value);
    }
    if (isAccepted.present) {
      map['is_accepted'] = Variable<bool>(isAccepted.value);
    }
    if (appliesOn.present) {
      map['applies_on'] = Variable<String>(appliesOn.value);
    }
    if (appliedAt.present) {
      map['applied_at'] = Variable<int>(appliedAt.value);
    }
    if (droppedAt.present) {
      map['dropped_at'] = Variable<int>(droppedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BlockAdjustmentsCompanion(')
          ..write('startWeek: $startWeek, ')
          ..write('templateItemId: $templateItemId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('muscle: $muscle, ')
          ..write('setsFrom: $setsFrom, ')
          ..write('setsTo: $setsTo, ')
          ..write('isAccepted: $isAccepted, ')
          ..write('appliesOn: $appliesOn, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('droppedAt: $droppedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BadgeSettingsTable extends BadgeSettings with TableInfo<$BadgeSettingsTable, BadgeSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BadgeSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sinceWeekMeta = const VerificationMeta('sinceWeek');
  @override
  late final GeneratedColumn<String> sinceWeek = GeneratedColumn<String>(
    'since_week',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, sinceWeek];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'badge_settings';
  @override
  VerificationContext validateIntegrity(Insertable<BadgeSetting> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('since_week')) {
      context.handle(_sinceWeekMeta, sinceWeek.isAcceptableOrUnknown(data['since_week']!, _sinceWeekMeta));
    } else if (isInserting) {
      context.missing(_sinceWeekMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BadgeSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BadgeSetting(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sinceWeek: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}since_week'])!,
    );
  }

  @override
  $BadgeSettingsTable createAlias(String alias) {
    return $BadgeSettingsTable(attachedDatabase, alias);
  }
}

class BadgeSetting extends DataClass implements Insertable<BadgeSetting> {
  final int id;
  final String sinceWeek;
  const BadgeSetting({required this.id, required this.sinceWeek});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['since_week'] = Variable<String>(sinceWeek);
    return map;
  }

  BadgeSettingsCompanion toCompanion(bool nullToAbsent) {
    return BadgeSettingsCompanion(id: Value(id), sinceWeek: Value(sinceWeek));
  }

  factory BadgeSetting.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BadgeSetting(
      id: serializer.fromJson<int>(json['id']),
      sinceWeek: serializer.fromJson<String>(json['sinceWeek']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'id': serializer.toJson<int>(id), 'sinceWeek': serializer.toJson<String>(sinceWeek)};
  }

  BadgeSetting copyWith({int? id, String? sinceWeek}) =>
      BadgeSetting(id: id ?? this.id, sinceWeek: sinceWeek ?? this.sinceWeek);
  BadgeSetting copyWithCompanion(BadgeSettingsCompanion data) {
    return BadgeSetting(
      id: data.id.present ? data.id.value : this.id,
      sinceWeek: data.sinceWeek.present ? data.sinceWeek.value : this.sinceWeek,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BadgeSetting(')
          ..write('id: $id, ')
          ..write('sinceWeek: $sinceWeek')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sinceWeek);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is BadgeSetting && other.id == this.id && other.sinceWeek == this.sinceWeek);
}

class BadgeSettingsCompanion extends UpdateCompanion<BadgeSetting> {
  final Value<int> id;
  final Value<String> sinceWeek;
  const BadgeSettingsCompanion({this.id = const Value.absent(), this.sinceWeek = const Value.absent()});
  BadgeSettingsCompanion.insert({this.id = const Value.absent(), required String sinceWeek})
    : sinceWeek = Value(sinceWeek);
  static Insertable<BadgeSetting> custom({Expression<int>? id, Expression<String>? sinceWeek}) {
    return RawValuesInsertable({if (id != null) 'id': id, if (sinceWeek != null) 'since_week': sinceWeek});
  }

  BadgeSettingsCompanion copyWith({Value<int>? id, Value<String>? sinceWeek}) {
    return BadgeSettingsCompanion(id: id ?? this.id, sinceWeek: sinceWeek ?? this.sinceWeek);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sinceWeek.present) {
      map['since_week'] = Variable<String>(sinceWeek.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BadgeSettingsCompanion(')
          ..write('id: $id, ')
          ..write('sinceWeek: $sinceWeek')
          ..write(')'))
        .toString();
  }
}

class $BadgeAnnouncementsTable extends BadgeAnnouncements with TableInfo<$BadgeAnnouncementsTable, BadgeAnnouncement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BadgeAnnouncementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _familyMeta = const VerificationMeta('family');
  @override
  late final GeneratedColumn<String> family = GeneratedColumn<String>(
    'family',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _announcedAtMeta = const VerificationMeta('announcedAt');
  @override
  late final GeneratedColumn<int> announcedAt = GeneratedColumn<int>(
    'announced_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [family, level, announcedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'badge_announcements';
  @override
  VerificationContext validateIntegrity(Insertable<BadgeAnnouncement> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('family')) {
      context.handle(_familyMeta, family.isAcceptableOrUnknown(data['family']!, _familyMeta));
    } else if (isInserting) {
      context.missing(_familyMeta);
    }
    if (data.containsKey('level')) {
      context.handle(_levelMeta, level.isAcceptableOrUnknown(data['level']!, _levelMeta));
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('announced_at')) {
      context.handle(_announcedAtMeta, announcedAt.isAcceptableOrUnknown(data['announced_at']!, _announcedAtMeta));
    } else if (isInserting) {
      context.missing(_announcedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {family, level};
  @override
  BadgeAnnouncement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BadgeAnnouncement(
      family: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}family'])!,
      level: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}level'])!,
      announcedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}announced_at'])!,
    );
  }

  @override
  $BadgeAnnouncementsTable createAlias(String alias) {
    return $BadgeAnnouncementsTable(attachedDatabase, alias);
  }
}

class BadgeAnnouncement extends DataClass implements Insertable<BadgeAnnouncement> {
  final String family;
  final int level;
  final int announcedAt;
  const BadgeAnnouncement({required this.family, required this.level, required this.announcedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['family'] = Variable<String>(family);
    map['level'] = Variable<int>(level);
    map['announced_at'] = Variable<int>(announcedAt);
    return map;
  }

  BadgeAnnouncementsCompanion toCompanion(bool nullToAbsent) {
    return BadgeAnnouncementsCompanion(family: Value(family), level: Value(level), announcedAt: Value(announcedAt));
  }

  factory BadgeAnnouncement.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BadgeAnnouncement(
      family: serializer.fromJson<String>(json['family']),
      level: serializer.fromJson<int>(json['level']),
      announcedAt: serializer.fromJson<int>(json['announcedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'family': serializer.toJson<String>(family),
      'level': serializer.toJson<int>(level),
      'announcedAt': serializer.toJson<int>(announcedAt),
    };
  }

  BadgeAnnouncement copyWith({String? family, int? level, int? announcedAt}) => BadgeAnnouncement(
    family: family ?? this.family,
    level: level ?? this.level,
    announcedAt: announcedAt ?? this.announcedAt,
  );
  BadgeAnnouncement copyWithCompanion(BadgeAnnouncementsCompanion data) {
    return BadgeAnnouncement(
      family: data.family.present ? data.family.value : this.family,
      level: data.level.present ? data.level.value : this.level,
      announcedAt: data.announcedAt.present ? data.announcedAt.value : this.announcedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BadgeAnnouncement(')
          ..write('family: $family, ')
          ..write('level: $level, ')
          ..write('announcedAt: $announcedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(family, level, announcedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BadgeAnnouncement &&
          other.family == this.family &&
          other.level == this.level &&
          other.announcedAt == this.announcedAt);
}

class BadgeAnnouncementsCompanion extends UpdateCompanion<BadgeAnnouncement> {
  final Value<String> family;
  final Value<int> level;
  final Value<int> announcedAt;
  final Value<int> rowid;
  const BadgeAnnouncementsCompanion({
    this.family = const Value.absent(),
    this.level = const Value.absent(),
    this.announcedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BadgeAnnouncementsCompanion.insert({
    required String family,
    required int level,
    required int announcedAt,
    this.rowid = const Value.absent(),
  }) : family = Value(family),
       level = Value(level),
       announcedAt = Value(announcedAt);
  static Insertable<BadgeAnnouncement> custom({
    Expression<String>? family,
    Expression<int>? level,
    Expression<int>? announcedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (family != null) 'family': family,
      if (level != null) 'level': level,
      if (announcedAt != null) 'announced_at': announcedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BadgeAnnouncementsCompanion copyWith({
    Value<String>? family,
    Value<int>? level,
    Value<int>? announcedAt,
    Value<int>? rowid,
  }) {
    return BadgeAnnouncementsCompanion(
      family: family ?? this.family,
      level: level ?? this.level,
      announcedAt: announcedAt ?? this.announcedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (family.present) {
      map['family'] = Variable<String>(family.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (announcedAt.present) {
      map['announced_at'] = Variable<int>(announcedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BadgeAnnouncementsCompanion(')
          ..write('family: $family, ')
          ..write('level: $level, ')
          ..write('announcedAt: $announcedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BlockResultsTable extends BlockResults with TableInfo<$BlockResultsTable, BlockResult> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BlockResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _startWeekMeta = const VerificationMeta('startWeek');
  @override
  late final GeneratedColumn<String> startWeek = GeneratedColumn<String>(
    'start_week',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isMaintainHeldMeta = const VerificationMeta('isMaintainHeld');
  @override
  late final GeneratedColumn<bool> isMaintainHeld = GeneratedColumn<bool>(
    'is_maintain_held',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_maintain_held" IN (0, 1))'),
  );
  static const VerificationMeta _measuredAtMeta = const VerificationMeta('measuredAt');
  @override
  late final GeneratedColumn<int> measuredAt = GeneratedColumn<int>(
    'measured_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [startWeek, isMaintainHeld, measuredAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'block_results';
  @override
  VerificationContext validateIntegrity(Insertable<BlockResult> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('start_week')) {
      context.handle(_startWeekMeta, startWeek.isAcceptableOrUnknown(data['start_week']!, _startWeekMeta));
    } else if (isInserting) {
      context.missing(_startWeekMeta);
    }
    if (data.containsKey('is_maintain_held')) {
      context.handle(
        _isMaintainHeldMeta,
        isMaintainHeld.isAcceptableOrUnknown(data['is_maintain_held']!, _isMaintainHeldMeta),
      );
    }
    if (data.containsKey('measured_at')) {
      context.handle(_measuredAtMeta, measuredAt.isAcceptableOrUnknown(data['measured_at']!, _measuredAtMeta));
    } else if (isInserting) {
      context.missing(_measuredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {startWeek};
  @override
  BlockResult map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BlockResult(
      startWeek: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}start_week'])!,
      isMaintainHeld: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}is_maintain_held']),
      measuredAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}measured_at'])!,
    );
  }

  @override
  $BlockResultsTable createAlias(String alias) {
    return $BlockResultsTable(attachedDatabase, alias);
  }
}

class BlockResult extends DataClass implements Insertable<BlockResult> {
  final String startWeek;
  final bool? isMaintainHeld;
  final int measuredAt;
  const BlockResult({required this.startWeek, this.isMaintainHeld, required this.measuredAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['start_week'] = Variable<String>(startWeek);
    if (!nullToAbsent || isMaintainHeld != null) {
      map['is_maintain_held'] = Variable<bool>(isMaintainHeld);
    }
    map['measured_at'] = Variable<int>(measuredAt);
    return map;
  }

  BlockResultsCompanion toCompanion(bool nullToAbsent) {
    return BlockResultsCompanion(
      startWeek: Value(startWeek),
      isMaintainHeld: isMaintainHeld == null && nullToAbsent ? const Value.absent() : Value(isMaintainHeld),
      measuredAt: Value(measuredAt),
    );
  }

  factory BlockResult.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BlockResult(
      startWeek: serializer.fromJson<String>(json['startWeek']),
      isMaintainHeld: serializer.fromJson<bool?>(json['isMaintainHeld']),
      measuredAt: serializer.fromJson<int>(json['measuredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'startWeek': serializer.toJson<String>(startWeek),
      'isMaintainHeld': serializer.toJson<bool?>(isMaintainHeld),
      'measuredAt': serializer.toJson<int>(measuredAt),
    };
  }

  BlockResult copyWith({String? startWeek, Value<bool?> isMaintainHeld = const Value.absent(), int? measuredAt}) =>
      BlockResult(
        startWeek: startWeek ?? this.startWeek,
        isMaintainHeld: isMaintainHeld.present ? isMaintainHeld.value : this.isMaintainHeld,
        measuredAt: measuredAt ?? this.measuredAt,
      );
  BlockResult copyWithCompanion(BlockResultsCompanion data) {
    return BlockResult(
      startWeek: data.startWeek.present ? data.startWeek.value : this.startWeek,
      isMaintainHeld: data.isMaintainHeld.present ? data.isMaintainHeld.value : this.isMaintainHeld,
      measuredAt: data.measuredAt.present ? data.measuredAt.value : this.measuredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BlockResult(')
          ..write('startWeek: $startWeek, ')
          ..write('isMaintainHeld: $isMaintainHeld, ')
          ..write('measuredAt: $measuredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(startWeek, isMaintainHeld, measuredAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BlockResult &&
          other.startWeek == this.startWeek &&
          other.isMaintainHeld == this.isMaintainHeld &&
          other.measuredAt == this.measuredAt);
}

class BlockResultsCompanion extends UpdateCompanion<BlockResult> {
  final Value<String> startWeek;
  final Value<bool?> isMaintainHeld;
  final Value<int> measuredAt;
  final Value<int> rowid;
  const BlockResultsCompanion({
    this.startWeek = const Value.absent(),
    this.isMaintainHeld = const Value.absent(),
    this.measuredAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BlockResultsCompanion.insert({
    required String startWeek,
    this.isMaintainHeld = const Value.absent(),
    required int measuredAt,
    this.rowid = const Value.absent(),
  }) : startWeek = Value(startWeek),
       measuredAt = Value(measuredAt);
  static Insertable<BlockResult> custom({
    Expression<String>? startWeek,
    Expression<bool>? isMaintainHeld,
    Expression<int>? measuredAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (startWeek != null) 'start_week': startWeek,
      if (isMaintainHeld != null) 'is_maintain_held': isMaintainHeld,
      if (measuredAt != null) 'measured_at': measuredAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BlockResultsCompanion copyWith({
    Value<String>? startWeek,
    Value<bool?>? isMaintainHeld,
    Value<int>? measuredAt,
    Value<int>? rowid,
  }) {
    return BlockResultsCompanion(
      startWeek: startWeek ?? this.startWeek,
      isMaintainHeld: isMaintainHeld ?? this.isMaintainHeld,
      measuredAt: measuredAt ?? this.measuredAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (startWeek.present) {
      map['start_week'] = Variable<String>(startWeek.value);
    }
    if (isMaintainHeld.present) {
      map['is_maintain_held'] = Variable<bool>(isMaintainHeld.value);
    }
    if (measuredAt.present) {
      map['measured_at'] = Variable<int>(measuredAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BlockResultsCompanion(')
          ..write('startWeek: $startWeek, ')
          ..write('isMaintainHeld: $isMaintainHeld, ')
          ..write('measuredAt: $measuredAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CircuitsTable circuits = $CircuitsTable(this);
  late final $MuscleSettingsTable muscleSettings = $MuscleSettingsTable(this);
  late final $WeekSettingsTable weekSettings = $WeekSettingsTable(this);
  late final $PlacesTable places = $PlacesTable(this);
  late final $ExerciseSettingsTable exerciseSettings = $ExerciseSettingsTable(this);
  late final $ProgramsTable programs = $ProgramsTable(this);
  late final $SessionTemplatesTable sessionTemplates = $SessionTemplatesTable(this);
  late final $ProgramWeekDaysTable programWeekDays = $ProgramWeekDaysTable(this);
  late final $TemplateItemsTable templateItems = $TemplateItemsTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $SessionEntriesTable sessionEntries = $SessionEntriesTable(this);
  late final $WorkoutSetsTable workoutSets = $WorkoutSetsTable(this);
  late final $ActiveWorkoutsTable activeWorkouts = $ActiveWorkoutsTable(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $PlannedWeeksTable plannedWeeks = $PlannedWeeksTable(this);
  late final $SeenExplanationsTable seenExplanations = $SeenExplanationsTable(this);
  late final $OriginalMuscleTargetsTable originalMuscleTargets = $OriginalMuscleTargetsTable(this);
  late final $BlocksTable blocks = $BlocksTable(this);
  late final $BlockReviewsTable blockReviews = $BlockReviewsTable(this);
  late final $BlockAdjustmentsTable blockAdjustments = $BlockAdjustmentsTable(this);
  late final $BadgeSettingsTable badgeSettings = $BadgeSettingsTable(this);
  late final $BadgeAnnouncementsTable badgeAnnouncements = $BadgeAnnouncementsTable(this);
  late final $BlockResultsTable blockResults = $BlockResultsTable(this);
  late final Index sessionsStartedAt = Index(
    'sessions_started_at',
    'CREATE INDEX IF NOT EXISTS sessions_started_at ON sessions (started_at)',
  );
  late final Index sessionEntriesSessionId = Index(
    'session_entries_session_id',
    'CREATE INDEX IF NOT EXISTS session_entries_session_id ON session_entries (session_id)',
  );
  late final Index sessionEntriesExerciseId = Index(
    'session_entries_exercise_id',
    'CREATE INDEX IF NOT EXISTS session_entries_exercise_id ON session_entries (exercise_id)',
  );
  late final Index setsEntryId = Index('sets_entry_id', 'CREATE INDEX IF NOT EXISTS sets_entry_id ON sets (entry_id)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    circuits,
    muscleSettings,
    weekSettings,
    places,
    exerciseSettings,
    programs,
    sessionTemplates,
    programWeekDays,
    templateItems,
    sessions,
    sessionEntries,
    workoutSets,
    activeWorkouts,
    profiles,
    plannedWeeks,
    seenExplanations,
    originalMuscleTargets,
    blocks,
    blockReviews,
    blockAdjustments,
    badgeSettings,
    badgeAnnouncements,
    blockResults,
    sessionsStartedAt,
    sessionEntriesSessionId,
    sessionEntriesExerciseId,
    setsEntryId,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('programs', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('session_templates', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('programs', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('program_week_days', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('session_templates', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('program_week_days', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('session_templates', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('template_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('session_templates', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('sessions', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('sessions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('session_entries', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('template_items', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('session_entries', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('session_entries', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('sets', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('sessions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('active_workouts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('session_entries', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('active_workouts', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('session_entries', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('active_workouts', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('template_items', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('block_adjustments', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$CircuitsTableCreateCompanionBuilder = CircuitsCompanion Function({
  required String id,
  required String name,
  required Muscle muscle,
  required Equipment equipment,
  required List<String> moves,
  Value<int?> rounds,
  Value<int?> workSeconds,
  Value<int?> restSeconds,
  Value<int?> reps,
  Value<double?> weightKg,
  Value<int> rowid,
});
typedef $$CircuitsTableUpdateCompanionBuilder = CircuitsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<Muscle> muscle,
  Value<Equipment> equipment,
  Value<List<String>> moves,
  Value<int?> rounds,
  Value<int?> workSeconds,
  Value<int?> restSeconds,
  Value<int?> reps,
  Value<double?> weightKg,
  Value<int> rowid,
});

final class $$CircuitsTableReferences extends BaseReferences<_$AppDatabase, $CircuitsTable, Circuit> {
  $$CircuitsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$MuscleSettingsTable, List<MuscleSetting>> _muscleSettingsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.muscleSettings, aliasName: 'circuits__id__muscle_settings__circuit_id');

  $$MuscleSettingsTableProcessedTableManager get muscleSettingsRefs {
    final manager = $$MuscleSettingsTableTableManager(
      $_db,
      $_db.muscleSettings,
    ).filter((f) => f.circuitId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_muscleSettingsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TemplateItemsTable, List<TemplateItem>> _templateItemsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.templateItems, aliasName: 'circuits__id__template_items__circuit_id');

  $$TemplateItemsTableProcessedTableManager get templateItemsRefs {
    final manager = $$TemplateItemsTableTableManager(
      $_db,
      $_db.templateItems,
    ).filter((f) => f.circuitId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_templateItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SessionEntriesTable, List<SessionEntry>> _sessionEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.sessionEntries, aliasName: 'circuits__id__session_entries__circuit_id');

  $$SessionEntriesTableProcessedTableManager get sessionEntriesRefs {
    final manager = $$SessionEntriesTableTableManager(
      $_db,
      $_db.sessionEntries,
    ).filter((f) => f.circuitId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CircuitsTableFilterComposer extends Composer<_$AppDatabase, $CircuitsTable> {
  $$CircuitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Muscle, Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Equipment, Equipment, String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get moves =>
      $composableBuilder(column: $table.moves, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get rounds =>
      $composableBuilder(column: $table.rounds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get workSeconds =>
      $composableBuilder(column: $table.workSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reps => $composableBuilder(column: $table.reps, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => ColumnFilters(column));

  Expression<bool> muscleSettingsRefs(Expression<bool> Function($$MuscleSettingsTableFilterComposer f) f) {
    final $$MuscleSettingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.muscleSettings,
      getReferencedColumn: (t) => t.circuitId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MuscleSettingsTableFilterComposer(
            $db: $db,
            $table: $db.muscleSettings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> templateItemsRefs(Expression<bool> Function($$TemplateItemsTableFilterComposer f) f) {
    final $$TemplateItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.circuitId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableFilterComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionEntriesRefs(Expression<bool> Function($$SessionEntriesTableFilterComposer f) f) {
    final $$SessionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.circuitId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CircuitsTableOrderingComposer extends Composer<_$AppDatabase, $CircuitsTable> {
  $$CircuitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get moves =>
      $composableBuilder(column: $table.moves, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rounds =>
      $composableBuilder(column: $table.rounds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get workSeconds =>
      $composableBuilder(column: $table.workSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => ColumnOrderings(column));
}

class $$CircuitsTableAnnotationComposer extends Composer<_$AppDatabase, $CircuitsTable> {
  $$CircuitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Equipment, String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get moves =>
      $composableBuilder(column: $table.moves, builder: (column) => column);

  GeneratedColumn<int> get rounds => $composableBuilder(column: $table.rounds, builder: (column) => column);

  GeneratedColumn<int> get workSeconds => $composableBuilder(column: $table.workSeconds, builder: (column) => column);

  GeneratedColumn<int> get restSeconds => $composableBuilder(column: $table.restSeconds, builder: (column) => column);

  GeneratedColumn<int> get reps => $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<double> get weightKg => $composableBuilder(column: $table.weightKg, builder: (column) => column);

  Expression<T> muscleSettingsRefs<T extends Object>(
    Expression<T> Function($$MuscleSettingsTableAnnotationComposer a) f,
  ) {
    final $$MuscleSettingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.muscleSettings,
      getReferencedColumn: (t) => t.circuitId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$MuscleSettingsTableAnnotationComposer(
            $db: $db,
            $table: $db.muscleSettings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> templateItemsRefs<T extends Object>(
    Expression<T> Function($$TemplateItemsTableAnnotationComposer a) f,
  ) {
    final $$TemplateItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.circuitId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionEntriesRefs<T extends Object>(
    Expression<T> Function($$SessionEntriesTableAnnotationComposer a) f,
  ) {
    final $$SessionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.circuitId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CircuitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CircuitsTable,
          Circuit,
          $$CircuitsTableFilterComposer,
          $$CircuitsTableOrderingComposer,
          $$CircuitsTableAnnotationComposer,
          $$CircuitsTableCreateCompanionBuilder,
          $$CircuitsTableUpdateCompanionBuilder,
          (Circuit, $$CircuitsTableReferences),
          Circuit,
          PrefetchHooks Function({bool muscleSettingsRefs, bool templateItemsRefs, bool sessionEntriesRefs})
        > {
  $$CircuitsTableTableManager(_$AppDatabase db, $CircuitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CircuitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CircuitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$CircuitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<Muscle> muscle = const Value.absent(),
                Value<Equipment> equipment = const Value.absent(),
                Value<List<String>> moves = const Value.absent(),
                Value<int?> rounds = const Value.absent(),
                Value<int?> workSeconds = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<int?> reps = const Value.absent(),
                Value<double?> weightKg = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CircuitsCompanion(
                id: id,
                name: name,
                muscle: muscle,
                equipment: equipment,
                moves: moves,
                rounds: rounds,
                workSeconds: workSeconds,
                restSeconds: restSeconds,
                reps: reps,
                weightKg: weightKg,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required Muscle muscle,
                required Equipment equipment,
                required List<String> moves,
                Value<int?> rounds = const Value.absent(),
                Value<int?> workSeconds = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<int?> reps = const Value.absent(),
                Value<double?> weightKg = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CircuitsCompanion.insert(
                id: id,
                name: name,
                muscle: muscle,
                equipment: equipment,
                moves: moves,
                rounds: rounds,
                workSeconds: workSeconds,
                restSeconds: restSeconds,
                reps: reps,
                weightKg: weightKg,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$CircuitsTable, Circuit>(table), $$CircuitsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({muscleSettingsRefs = false, templateItemsRefs = false, sessionEntriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (muscleSettingsRefs) db.muscleSettings,
                if (templateItemsRefs) db.templateItems,
                if (sessionEntriesRefs) db.sessionEntries,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (muscleSettingsRefs)
                    await $_getPrefetchedDataByColumns<Circuit, $CircuitsTable, MuscleSetting, $MuscleSettingsTable>(
                      currentTable: table,
                      referencedTable: $$CircuitsTableReferences._muscleSettingsRefsTable(db),
                      managerFromTypedResult: (p0) => $$CircuitsTableReferences(db, table, p0).muscleSettingsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'circuit_id',
                      typedResults: items,
                    ),
                  if (templateItemsRefs)
                    await $_getPrefetchedDataByColumns<Circuit, $CircuitsTable, TemplateItem, $TemplateItemsTable>(
                      currentTable: table,
                      referencedTable: $$CircuitsTableReferences._templateItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $$CircuitsTableReferences(db, table, p0).templateItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'circuit_id',
                      typedResults: items,
                    ),
                  if (sessionEntriesRefs)
                    await $_getPrefetchedDataByColumns<Circuit, $CircuitsTable, SessionEntry, $SessionEntriesTable>(
                      currentTable: table,
                      referencedTable: $$CircuitsTableReferences._sessionEntriesRefsTable(db),
                      managerFromTypedResult: (p0) => $$CircuitsTableReferences(db, table, p0).sessionEntriesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'circuit_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CircuitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CircuitsTable,
      Circuit,
      $$CircuitsTableFilterComposer,
      $$CircuitsTableOrderingComposer,
      $$CircuitsTableAnnotationComposer,
      $$CircuitsTableCreateCompanionBuilder,
      $$CircuitsTableUpdateCompanionBuilder,
      (Circuit, $$CircuitsTableReferences),
      Circuit,
      PrefetchHooks Function({bool muscleSettingsRefs, bool templateItemsRefs, bool sessionEntriesRefs})
    >;
typedef $$MuscleSettingsTableCreateCompanionBuilder = MuscleSettingsCompanion Function({
  required Muscle muscle,
  required MuscleStatus status,
  required int targetSets,
  required TrainingGoal goal,
  Value<String?> circuitId,
  Value<int> rowid,
});
typedef $$MuscleSettingsTableUpdateCompanionBuilder = MuscleSettingsCompanion Function({
  Value<Muscle> muscle,
  Value<MuscleStatus> status,
  Value<int> targetSets,
  Value<TrainingGoal> goal,
  Value<String?> circuitId,
  Value<int> rowid,
});

final class $$MuscleSettingsTableReferences extends BaseReferences<_$AppDatabase, $MuscleSettingsTable, MuscleSetting> {
  $$MuscleSettingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CircuitsTable _circuitIdTable(_$AppDatabase db) =>
      db.circuits.createAlias('muscle_settings__circuit_id__circuits__id');

  $$CircuitsTableProcessedTableManager? get circuitId {
    final $_column = $_itemColumn<String>('circuit_id');
    if ($_column == null) return null;
    final manager = $$CircuitsTableTableManager($_db, $_db.circuits).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_circuitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$MuscleSettingsTableFilterComposer extends Composer<_$AppDatabase, $MuscleSettingsTable> {
  $$MuscleSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<Muscle, Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<MuscleStatus, MuscleStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get targetSets =>
      $composableBuilder(column: $table.targetSets, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<TrainingGoal, TrainingGoal, String> get goal =>
      $composableBuilder(column: $table.goal, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$CircuitsTableFilterComposer get circuitId {
    final $$CircuitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableFilterComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MuscleSettingsTableOrderingComposer extends Composer<_$AppDatabase, $MuscleSettingsTable> {
  $$MuscleSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get targetSets =>
      $composableBuilder(column: $table.targetSets, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get goal =>
      $composableBuilder(column: $table.goal, builder: (column) => ColumnOrderings(column));

  $$CircuitsTableOrderingComposer get circuitId {
    final $$CircuitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableOrderingComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MuscleSettingsTableAnnotationComposer extends Composer<_$AppDatabase, $MuscleSettingsTable> {
  $$MuscleSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MuscleStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get targetSets => $composableBuilder(column: $table.targetSets, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TrainingGoal, String> get goal =>
      $composableBuilder(column: $table.goal, builder: (column) => column);

  $$CircuitsTableAnnotationComposer get circuitId {
    final $$CircuitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableAnnotationComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MuscleSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MuscleSettingsTable,
          MuscleSetting,
          $$MuscleSettingsTableFilterComposer,
          $$MuscleSettingsTableOrderingComposer,
          $$MuscleSettingsTableAnnotationComposer,
          $$MuscleSettingsTableCreateCompanionBuilder,
          $$MuscleSettingsTableUpdateCompanionBuilder,
          (MuscleSetting, $$MuscleSettingsTableReferences),
          MuscleSetting,
          PrefetchHooks Function({bool circuitId})
        > {
  $$MuscleSettingsTableTableManager(_$AppDatabase db, $MuscleSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MuscleSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MuscleSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$MuscleSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<Muscle> muscle = const Value.absent(),
                Value<MuscleStatus> status = const Value.absent(),
                Value<int> targetSets = const Value.absent(),
                Value<TrainingGoal> goal = const Value.absent(),
                Value<String?> circuitId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MuscleSettingsCompanion(
                muscle: muscle,
                status: status,
                targetSets: targetSets,
                goal: goal,
                circuitId: circuitId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required Muscle muscle,
                required MuscleStatus status,
                required int targetSets,
                required TrainingGoal goal,
                Value<String?> circuitId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MuscleSettingsCompanion.insert(
                muscle: muscle,
                status: status,
                targetSets: targetSets,
                goal: goal,
                circuitId: circuitId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MuscleSettingsTable, MuscleSetting>(table),
                  $$MuscleSettingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({circuitId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (circuitId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.circuitId,
                        referencedTable: $$MuscleSettingsTableReferences._circuitIdTable(db),
                        referencedColumn: $$MuscleSettingsTableReferences._circuitIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MuscleSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MuscleSettingsTable,
      MuscleSetting,
      $$MuscleSettingsTableFilterComposer,
      $$MuscleSettingsTableOrderingComposer,
      $$MuscleSettingsTableAnnotationComposer,
      $$MuscleSettingsTableCreateCompanionBuilder,
      $$MuscleSettingsTableUpdateCompanionBuilder,
      (MuscleSetting, $$MuscleSettingsTableReferences),
      MuscleSetting,
      PrefetchHooks Function({bool circuitId})
    >;
typedef $$WeekSettingsTableCreateCompanionBuilder = WeekSettingsCompanion Function({
  Value<int> id,
  required int sessionsPerWeek,
  required int minutesPerSession,
});
typedef $$WeekSettingsTableUpdateCompanionBuilder = WeekSettingsCompanion Function({
  Value<int> id,
  Value<int> sessionsPerWeek,
  Value<int> minutesPerSession,
});

class $$WeekSettingsTableFilterComposer extends Composer<_$AppDatabase, $WeekSettingsTable> {
  $$WeekSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sessionsPerWeek =>
      $composableBuilder(column: $table.sessionsPerWeek, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minutesPerSession =>
      $composableBuilder(column: $table.minutesPerSession, builder: (column) => ColumnFilters(column));
}

class $$WeekSettingsTableOrderingComposer extends Composer<_$AppDatabase, $WeekSettingsTable> {
  $$WeekSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sessionsPerWeek =>
      $composableBuilder(column: $table.sessionsPerWeek, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minutesPerSession =>
      $composableBuilder(column: $table.minutesPerSession, builder: (column) => ColumnOrderings(column));
}

class $$WeekSettingsTableAnnotationComposer extends Composer<_$AppDatabase, $WeekSettingsTable> {
  $$WeekSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sessionsPerWeek =>
      $composableBuilder(column: $table.sessionsPerWeek, builder: (column) => column);

  GeneratedColumn<int> get minutesPerSession =>
      $composableBuilder(column: $table.minutesPerSession, builder: (column) => column);
}

class $$WeekSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeekSettingsTable,
          WeekSetting,
          $$WeekSettingsTableFilterComposer,
          $$WeekSettingsTableOrderingComposer,
          $$WeekSettingsTableAnnotationComposer,
          $$WeekSettingsTableCreateCompanionBuilder,
          $$WeekSettingsTableUpdateCompanionBuilder,
          (WeekSetting, BaseReferences<_$AppDatabase, $WeekSettingsTable, WeekSetting>),
          WeekSetting,
          PrefetchHooks Function()
        > {
  $$WeekSettingsTableTableManager(_$AppDatabase db, $WeekSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WeekSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WeekSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WeekSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> sessionsPerWeek = const Value.absent(),
            Value<int> minutesPerSession = const Value.absent(),
          }) => WeekSettingsCompanion(id: id, sessionsPerWeek: sessionsPerWeek, minutesPerSession: minutesPerSession),
          createCompanionCallback:
              ({Value<int> id = const Value.absent(), required int sessionsPerWeek, required int minutesPerSession}) =>
                  WeekSettingsCompanion.insert(
                    id: id,
                    sessionsPerWeek: sessionsPerWeek,
                    minutesPerSession: minutesPerSession,
                  ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeekSettingsTable, WeekSetting>(table),
                  BaseReferences<_$AppDatabase, $WeekSettingsTable, WeekSetting>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WeekSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeekSettingsTable,
      WeekSetting,
      $$WeekSettingsTableFilterComposer,
      $$WeekSettingsTableOrderingComposer,
      $$WeekSettingsTableAnnotationComposer,
      $$WeekSettingsTableCreateCompanionBuilder,
      $$WeekSettingsTableUpdateCompanionBuilder,
      (WeekSetting, BaseReferences<_$AppDatabase, $WeekSettingsTable, WeekSetting>),
      WeekSetting,
      PrefetchHooks Function()
    >;
typedef $$PlacesTableCreateCompanionBuilder = PlacesCompanion Function({
  required String id,
  required PlaceKind kind,
  required List<Equipment> equipmentFamilies,
  Value<List<double>?> dumbbellsKg,
  Value<List<double>?> kettlebellsKg,
  Value<double?> barbellMaxKg,
  required List<String> extras,
  Value<int?> lastChosenAt,
  Value<int> rowid,
});
typedef $$PlacesTableUpdateCompanionBuilder = PlacesCompanion Function({
  Value<String> id,
  Value<PlaceKind> kind,
  Value<List<Equipment>> equipmentFamilies,
  Value<List<double>?> dumbbellsKg,
  Value<List<double>?> kettlebellsKg,
  Value<double?> barbellMaxKg,
  Value<List<String>> extras,
  Value<int?> lastChosenAt,
  Value<int> rowid,
});

final class $$PlacesTableReferences extends BaseReferences<_$AppDatabase, $PlacesTable, Place> {
  $$PlacesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SessionsTable, List<Session>> _sessionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.sessions, aliasName: 'places__id__sessions__place_id');

  $$SessionsTableProcessedTableManager get sessionsRefs {
    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.placeId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PlacesTableFilterComposer extends Composer<_$AppDatabase, $PlacesTable> {
  $$PlacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<PlaceKind, PlaceKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<List<Equipment>, List<Equipment>, String> get equipmentFamilies =>
      $composableBuilder(column: $table.equipmentFamilies, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<List<double>?, List<double>, String> get dumbbellsKg =>
      $composableBuilder(column: $table.dumbbellsKg, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<List<double>?, List<double>, String> get kettlebellsKg =>
      $composableBuilder(column: $table.kettlebellsKg, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get barbellMaxKg =>
      $composableBuilder(column: $table.barbellMaxKg, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<String>, List<String>, String> get extras =>
      $composableBuilder(column: $table.extras, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get lastChosenAt =>
      $composableBuilder(column: $table.lastChosenAt, builder: (column) => ColumnFilters(column));

  Expression<bool> sessionsRefs(Expression<bool> Function($$SessionsTableFilterComposer f) f) {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.placeId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlacesTableOrderingComposer extends Composer<_$AppDatabase, $PlacesTable> {
  $$PlacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get equipmentFamilies =>
      $composableBuilder(column: $table.equipmentFamilies, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dumbbellsKg =>
      $composableBuilder(column: $table.dumbbellsKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kettlebellsKg =>
      $composableBuilder(column: $table.kettlebellsKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get barbellMaxKg =>
      $composableBuilder(column: $table.barbellMaxKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get extras =>
      $composableBuilder(column: $table.extras, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastChosenAt =>
      $composableBuilder(column: $table.lastChosenAt, builder: (column) => ColumnOrderings(column));
}

class $$PlacesTableAnnotationComposer extends Composer<_$AppDatabase, $PlacesTable> {
  $$PlacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlaceKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<Equipment>, String> get equipmentFamilies =>
      $composableBuilder(column: $table.equipmentFamilies, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<double>?, String> get dumbbellsKg =>
      $composableBuilder(column: $table.dumbbellsKg, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<double>?, String> get kettlebellsKg =>
      $composableBuilder(column: $table.kettlebellsKg, builder: (column) => column);

  GeneratedColumn<double> get barbellMaxKg =>
      $composableBuilder(column: $table.barbellMaxKg, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get extras =>
      $composableBuilder(column: $table.extras, builder: (column) => column);

  GeneratedColumn<int> get lastChosenAt => $composableBuilder(column: $table.lastChosenAt, builder: (column) => column);

  Expression<T> sessionsRefs<T extends Object>(Expression<T> Function($$SessionsTableAnnotationComposer a) f) {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.placeId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlacesTable,
          Place,
          $$PlacesTableFilterComposer,
          $$PlacesTableOrderingComposer,
          $$PlacesTableAnnotationComposer,
          $$PlacesTableCreateCompanionBuilder,
          $$PlacesTableUpdateCompanionBuilder,
          (Place, $$PlacesTableReferences),
          Place,
          PrefetchHooks Function({bool sessionsRefs})
        > {
  $$PlacesTableTableManager(_$AppDatabase db, $PlacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PlacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PlacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<PlaceKind> kind = const Value.absent(),
                Value<List<Equipment>> equipmentFamilies = const Value.absent(),
                Value<List<double>?> dumbbellsKg = const Value.absent(),
                Value<List<double>?> kettlebellsKg = const Value.absent(),
                Value<double?> barbellMaxKg = const Value.absent(),
                Value<List<String>> extras = const Value.absent(),
                Value<int?> lastChosenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacesCompanion(
                id: id,
                kind: kind,
                equipmentFamilies: equipmentFamilies,
                dumbbellsKg: dumbbellsKg,
                kettlebellsKg: kettlebellsKg,
                barbellMaxKg: barbellMaxKg,
                extras: extras,
                lastChosenAt: lastChosenAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required PlaceKind kind,
                required List<Equipment> equipmentFamilies,
                Value<List<double>?> dumbbellsKg = const Value.absent(),
                Value<List<double>?> kettlebellsKg = const Value.absent(),
                Value<double?> barbellMaxKg = const Value.absent(),
                required List<String> extras,
                Value<int?> lastChosenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlacesCompanion.insert(
                id: id,
                kind: kind,
                equipmentFamilies: equipmentFamilies,
                dumbbellsKg: dumbbellsKg,
                kettlebellsKg: kettlebellsKg,
                barbellMaxKg: barbellMaxKg,
                extras: extras,
                lastChosenAt: lastChosenAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable<$PlacesTable, Place>(table), $$PlacesTableReferences(db, table, e))).toList(),
          prefetchHooksCallback: ({sessionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (sessionsRefs) db.sessions],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (sessionsRefs)
                    await $_getPrefetchedDataByColumns<Place, $PlacesTable, Session, $SessionsTable>(
                      currentTable: table,
                      referencedTable: $$PlacesTableReferences._sessionsRefsTable(db),
                      managerFromTypedResult: (p0) => $$PlacesTableReferences(db, table, p0).sessionsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'place_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PlacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlacesTable,
      Place,
      $$PlacesTableFilterComposer,
      $$PlacesTableOrderingComposer,
      $$PlacesTableAnnotationComposer,
      $$PlacesTableCreateCompanionBuilder,
      $$PlacesTableUpdateCompanionBuilder,
      (Place, $$PlacesTableReferences),
      Place,
      PrefetchHooks Function({bool sessionsRefs})
    >;
typedef $$ExerciseSettingsTableCreateCompanionBuilder = ExerciseSettingsCompanion Function({
  required String exerciseId,
  Value<Preference> preference,
  Value<bool> isAbsentAtGym,
  Value<double?> pulleyRatio,
  Value<int?> stackFromLbs,
  Value<int?> stackStepLbs,
  Value<Equipment?> equipment,
  Value<int?> focusedAt,
  Value<int> rowid,
});
typedef $$ExerciseSettingsTableUpdateCompanionBuilder = ExerciseSettingsCompanion Function({
  Value<String> exerciseId,
  Value<Preference> preference,
  Value<bool> isAbsentAtGym,
  Value<double?> pulleyRatio,
  Value<int?> stackFromLbs,
  Value<int?> stackStepLbs,
  Value<Equipment?> equipment,
  Value<int?> focusedAt,
  Value<int> rowid,
});

class $$ExerciseSettingsTableFilterComposer extends Composer<_$AppDatabase, $ExerciseSettingsTable> {
  $$ExerciseSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Preference, Preference, String> get preference =>
      $composableBuilder(column: $table.preference, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get isAbsentAtGym =>
      $composableBuilder(column: $table.isAbsentAtGym, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get pulleyRatio =>
      $composableBuilder(column: $table.pulleyRatio, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get stackFromLbs =>
      $composableBuilder(column: $table.stackFromLbs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get stackStepLbs =>
      $composableBuilder(column: $table.stackStepLbs, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Equipment?, Equipment, String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get focusedAt =>
      $composableBuilder(column: $table.focusedAt, builder: (column) => ColumnFilters(column));
}

class $$ExerciseSettingsTableOrderingComposer extends Composer<_$AppDatabase, $ExerciseSettingsTable> {
  $$ExerciseSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get preference =>
      $composableBuilder(column: $table.preference, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isAbsentAtGym =>
      $composableBuilder(column: $table.isAbsentAtGym, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get pulleyRatio =>
      $composableBuilder(column: $table.pulleyRatio, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stackFromLbs =>
      $composableBuilder(column: $table.stackFromLbs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stackStepLbs =>
      $composableBuilder(column: $table.stackStepLbs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get focusedAt =>
      $composableBuilder(column: $table.focusedAt, builder: (column) => ColumnOrderings(column));
}

class $$ExerciseSettingsTableAnnotationComposer extends Composer<_$AppDatabase, $ExerciseSettingsTable> {
  $$ExerciseSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get exerciseId => $composableBuilder(column: $table.exerciseId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Preference, String> get preference =>
      $composableBuilder(column: $table.preference, builder: (column) => column);

  GeneratedColumn<bool> get isAbsentAtGym =>
      $composableBuilder(column: $table.isAbsentAtGym, builder: (column) => column);

  GeneratedColumn<double> get pulleyRatio =>
      $composableBuilder(column: $table.pulleyRatio, builder: (column) => column);

  GeneratedColumn<int> get stackFromLbs => $composableBuilder(column: $table.stackFromLbs, builder: (column) => column);

  GeneratedColumn<int> get stackStepLbs => $composableBuilder(column: $table.stackStepLbs, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Equipment?, String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => column);

  GeneratedColumn<int> get focusedAt => $composableBuilder(column: $table.focusedAt, builder: (column) => column);
}

class $$ExerciseSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExerciseSettingsTable,
          ExerciseSetting,
          $$ExerciseSettingsTableFilterComposer,
          $$ExerciseSettingsTableOrderingComposer,
          $$ExerciseSettingsTableAnnotationComposer,
          $$ExerciseSettingsTableCreateCompanionBuilder,
          $$ExerciseSettingsTableUpdateCompanionBuilder,
          (ExerciseSetting, BaseReferences<_$AppDatabase, $ExerciseSettingsTable, ExerciseSetting>),
          ExerciseSetting,
          PrefetchHooks Function()
        > {
  $$ExerciseSettingsTableTableManager(_$AppDatabase db, $ExerciseSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ExerciseSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ExerciseSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ExerciseSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> exerciseId = const Value.absent(),
                Value<Preference> preference = const Value.absent(),
                Value<bool> isAbsentAtGym = const Value.absent(),
                Value<double?> pulleyRatio = const Value.absent(),
                Value<int?> stackFromLbs = const Value.absent(),
                Value<int?> stackStepLbs = const Value.absent(),
                Value<Equipment?> equipment = const Value.absent(),
                Value<int?> focusedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExerciseSettingsCompanion(
                exerciseId: exerciseId,
                preference: preference,
                isAbsentAtGym: isAbsentAtGym,
                pulleyRatio: pulleyRatio,
                stackFromLbs: stackFromLbs,
                stackStepLbs: stackStepLbs,
                equipment: equipment,
                focusedAt: focusedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String exerciseId,
                Value<Preference> preference = const Value.absent(),
                Value<bool> isAbsentAtGym = const Value.absent(),
                Value<double?> pulleyRatio = const Value.absent(),
                Value<int?> stackFromLbs = const Value.absent(),
                Value<int?> stackStepLbs = const Value.absent(),
                Value<Equipment?> equipment = const Value.absent(),
                Value<int?> focusedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExerciseSettingsCompanion.insert(
                exerciseId: exerciseId,
                preference: preference,
                isAbsentAtGym: isAbsentAtGym,
                pulleyRatio: pulleyRatio,
                stackFromLbs: stackFromLbs,
                stackStepLbs: stackStepLbs,
                equipment: equipment,
                focusedAt: focusedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExerciseSettingsTable, ExerciseSetting>(table),
                  BaseReferences<_$AppDatabase, $ExerciseSettingsTable, ExerciseSetting>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ExerciseSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExerciseSettingsTable,
      ExerciseSetting,
      $$ExerciseSettingsTableFilterComposer,
      $$ExerciseSettingsTableOrderingComposer,
      $$ExerciseSettingsTableAnnotationComposer,
      $$ExerciseSettingsTableCreateCompanionBuilder,
      $$ExerciseSettingsTableUpdateCompanionBuilder,
      (ExerciseSetting, BaseReferences<_$AppDatabase, $ExerciseSettingsTable, ExerciseSetting>),
      ExerciseSetting,
      PrefetchHooks Function()
    >;
typedef $$ProgramsTableCreateCompanionBuilder = ProgramsCompanion Function({
  required String id,
  required String name,
  required bool isActive,
  Value<int?> createdAt,
  Value<int> rowid,
});
typedef $$ProgramsTableUpdateCompanionBuilder = ProgramsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<bool> isActive,
  Value<int?> createdAt,
  Value<int> rowid,
});

final class $$ProgramsTableReferences extends BaseReferences<_$AppDatabase, $ProgramsTable, Program> {
  $$ProgramsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SessionTemplatesTable, List<SessionTemplate>> _sessionTemplatesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(db.sessionTemplates, aliasName: 'programs__id__session_templates__program_id');

  $$SessionTemplatesTableProcessedTableManager get sessionTemplatesRefs {
    final manager = $$SessionTemplatesTableTableManager(
      $_db,
      $_db.sessionTemplates,
    ).filter((f) => f.programId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionTemplatesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ProgramWeekDaysTable, List<ProgramWeekDay>> _programWeekDaysRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.programWeekDays, aliasName: 'programs__id__program_week_days__program_id');

  $$ProgramWeekDaysTableProcessedTableManager get programWeekDaysRefs {
    final manager = $$ProgramWeekDaysTableTableManager(
      $_db,
      $_db.programWeekDays,
    ).filter((f) => f.programId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_programWeekDaysRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ProgramsTableFilterComposer extends Composer<_$AppDatabase, $ProgramsTable> {
  $$ProgramsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> sessionTemplatesRefs(Expression<bool> Function($$SessionTemplatesTableFilterComposer f) f) {
    final $$SessionTemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.programId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableFilterComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> programWeekDaysRefs(Expression<bool> Function($$ProgramWeekDaysTableFilterComposer f) f) {
    final $$ProgramWeekDaysTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.programWeekDays,
      getReferencedColumn: (t) => t.programId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramWeekDaysTableFilterComposer(
            $db: $db,
            $table: $db.programWeekDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProgramsTableOrderingComposer extends Composer<_$AppDatabase, $ProgramsTable> {
  $$ProgramsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$ProgramsTableAnnotationComposer extends Composer<_$AppDatabase, $ProgramsTable> {
  $$ProgramsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isActive => $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> sessionTemplatesRefs<T extends Object>(
    Expression<T> Function($$SessionTemplatesTableAnnotationComposer a) f,
  ) {
    final $$SessionTemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.programId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> programWeekDaysRefs<T extends Object>(
    Expression<T> Function($$ProgramWeekDaysTableAnnotationComposer a) f,
  ) {
    final $$ProgramWeekDaysTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.programWeekDays,
      getReferencedColumn: (t) => t.programId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramWeekDaysTableAnnotationComposer(
            $db: $db,
            $table: $db.programWeekDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProgramsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProgramsTable,
          Program,
          $$ProgramsTableFilterComposer,
          $$ProgramsTableOrderingComposer,
          $$ProgramsTableAnnotationComposer,
          $$ProgramsTableCreateCompanionBuilder,
          $$ProgramsTableUpdateCompanionBuilder,
          (Program, $$ProgramsTableReferences),
          Program,
          PrefetchHooks Function({bool sessionTemplatesRefs, bool programWeekDaysRefs})
        > {
  $$ProgramsTableTableManager(_$AppDatabase db, $ProgramsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProgramsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProgramsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProgramsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<bool> isActive = const Value.absent(),
            Value<int?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ProgramsCompanion(id: id, name: name, isActive: isActive, createdAt: createdAt, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            required String name,
            required bool isActive,
            Value<int?> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ProgramsCompanion.insert(id: id, name: name, isActive: isActive, createdAt: createdAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$ProgramsTable, Program>(table), $$ProgramsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({sessionTemplatesRefs = false, programWeekDaysRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (sessionTemplatesRefs) db.sessionTemplates,
                if (programWeekDaysRefs) db.programWeekDays,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (sessionTemplatesRefs)
                    await $_getPrefetchedDataByColumns<
                      Program,
                      $ProgramsTable,
                      SessionTemplate,
                      $SessionTemplatesTable
                    >(
                      currentTable: table,
                      referencedTable: $$ProgramsTableReferences._sessionTemplatesRefsTable(db),
                      managerFromTypedResult: (p0) => $$ProgramsTableReferences(db, table, p0).sessionTemplatesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'program_id',
                      typedResults: items,
                    ),
                  if (programWeekDaysRefs)
                    await $_getPrefetchedDataByColumns<Program, $ProgramsTable, ProgramWeekDay, $ProgramWeekDaysTable>(
                      currentTable: table,
                      referencedTable: $$ProgramsTableReferences._programWeekDaysRefsTable(db),
                      managerFromTypedResult: (p0) => $$ProgramsTableReferences(db, table, p0).programWeekDaysRefs,
                      currentColumn: 'id',
                      referencedColumn: 'program_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ProgramsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProgramsTable,
      Program,
      $$ProgramsTableFilterComposer,
      $$ProgramsTableOrderingComposer,
      $$ProgramsTableAnnotationComposer,
      $$ProgramsTableCreateCompanionBuilder,
      $$ProgramsTableUpdateCompanionBuilder,
      (Program, $$ProgramsTableReferences),
      Program,
      PrefetchHooks Function({bool sessionTemplatesRefs, bool programWeekDaysRefs})
    >;
typedef $$SessionTemplatesTableCreateCompanionBuilder = SessionTemplatesCompanion Function({
  required String id,
  required String programId,
  required String name,
  required int position,
  Value<int> rowid,
});
typedef $$SessionTemplatesTableUpdateCompanionBuilder = SessionTemplatesCompanion Function({
  Value<String> id,
  Value<String> programId,
  Value<String> name,
  Value<int> position,
  Value<int> rowid,
});

final class $$SessionTemplatesTableReferences
    extends BaseReferences<_$AppDatabase, $SessionTemplatesTable, SessionTemplate> {
  $$SessionTemplatesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProgramsTable _programIdTable(_$AppDatabase db) =>
      db.programs.createAlias('session_templates__program_id__programs__id');

  $$ProgramsTableProcessedTableManager get programId {
    final $_column = $_itemColumn<String>('program_id')!;

    final manager = $$ProgramsTableTableManager($_db, $_db.programs).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_programIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$ProgramWeekDaysTable, List<ProgramWeekDay>> _programWeekDaysRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.programWeekDays,
        aliasName: 'session_templates__id__program_week_days__template_id',
      );

  $$ProgramWeekDaysTableProcessedTableManager get programWeekDaysRefs {
    final manager = $$ProgramWeekDaysTableTableManager(
      $_db,
      $_db.programWeekDays,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_programWeekDaysRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$TemplateItemsTable, List<TemplateItem>> _templateItemsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.templateItems, aliasName: 'session_templates__id__template_items__template_id');

  $$TemplateItemsTableProcessedTableManager get templateItemsRefs {
    final manager = $$TemplateItemsTableTableManager(
      $_db,
      $_db.templateItems,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_templateItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$SessionsTable, List<Session>> _sessionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.sessions, aliasName: 'session_templates__id__sessions__template_id');

  $$SessionsTableProcessedTableManager get sessionsRefs {
    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.templateId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SessionTemplatesTableFilterComposer extends Composer<_$AppDatabase, $SessionTemplatesTable> {
  $$SessionTemplatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  $$ProgramsTableFilterComposer get programId {
    final $$ProgramsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.programId,
      referencedTable: $db.programs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramsTableFilterComposer(
            $db: $db,
            $table: $db.programs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> programWeekDaysRefs(Expression<bool> Function($$ProgramWeekDaysTableFilterComposer f) f) {
    final $$ProgramWeekDaysTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.programWeekDays,
      getReferencedColumn: (t) => t.templateId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramWeekDaysTableFilterComposer(
            $db: $db,
            $table: $db.programWeekDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> templateItemsRefs(Expression<bool> Function($$TemplateItemsTableFilterComposer f) f) {
    final $$TemplateItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.templateId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableFilterComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionsRefs(Expression<bool> Function($$SessionsTableFilterComposer f) f) {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.templateId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionTemplatesTableOrderingComposer extends Composer<_$AppDatabase, $SessionTemplatesTable> {
  $$SessionTemplatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  $$ProgramsTableOrderingComposer get programId {
    final $$ProgramsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.programId,
      referencedTable: $db.programs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramsTableOrderingComposer(
            $db: $db,
            $table: $db.programs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionTemplatesTableAnnotationComposer extends Composer<_$AppDatabase, $SessionTemplatesTable> {
  $$SessionTemplatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get position => $composableBuilder(column: $table.position, builder: (column) => column);

  $$ProgramsTableAnnotationComposer get programId {
    final $$ProgramsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.programId,
      referencedTable: $db.programs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramsTableAnnotationComposer(
            $db: $db,
            $table: $db.programs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> programWeekDaysRefs<T extends Object>(
    Expression<T> Function($$ProgramWeekDaysTableAnnotationComposer a) f,
  ) {
    final $$ProgramWeekDaysTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.programWeekDays,
      getReferencedColumn: (t) => t.templateId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramWeekDaysTableAnnotationComposer(
            $db: $db,
            $table: $db.programWeekDays,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> templateItemsRefs<T extends Object>(
    Expression<T> Function($$TemplateItemsTableAnnotationComposer a) f,
  ) {
    final $$TemplateItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.templateId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionsRefs<T extends Object>(Expression<T> Function($$SessionsTableAnnotationComposer a) f) {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.templateId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionTemplatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionTemplatesTable,
          SessionTemplate,
          $$SessionTemplatesTableFilterComposer,
          $$SessionTemplatesTableOrderingComposer,
          $$SessionTemplatesTableAnnotationComposer,
          $$SessionTemplatesTableCreateCompanionBuilder,
          $$SessionTemplatesTableUpdateCompanionBuilder,
          (SessionTemplate, $$SessionTemplatesTableReferences),
          SessionTemplate,
          PrefetchHooks Function({bool programId, bool programWeekDaysRefs, bool templateItemsRefs, bool sessionsRefs})
        > {
  $$SessionTemplatesTableTableManager(_$AppDatabase db, $SessionTemplatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionTemplatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionTemplatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SessionTemplatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> programId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> position = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SessionTemplatesCompanion(id: id, programId: programId, name: name, position: position, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required String programId,
                required String name,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => SessionTemplatesCompanion.insert(
                id: id,
                programId: programId,
                name: name,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionTemplatesTable, SessionTemplate>(table),
                  $$SessionTemplatesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({programId = false, programWeekDaysRefs = false, templateItemsRefs = false, sessionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (programWeekDaysRefs) db.programWeekDays,
                    if (templateItemsRefs) db.templateItems,
                    if (sessionsRefs) db.sessions,
                  ],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (programId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.programId,
                            referencedTable: $$SessionTemplatesTableReferences._programIdTable(db),
                            referencedColumn: $$SessionTemplatesTableReferences._programIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (programWeekDaysRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionTemplate,
                          $SessionTemplatesTable,
                          ProgramWeekDay,
                          $ProgramWeekDaysTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTemplatesTableReferences._programWeekDaysRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionTemplatesTableReferences(db, table, p0).programWeekDaysRefs,
                          currentColumn: 'id',
                          referencedColumn: 'template_id',
                          typedResults: items,
                        ),
                      if (templateItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionTemplate,
                          $SessionTemplatesTable,
                          TemplateItem,
                          $TemplateItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTemplatesTableReferences._templateItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionTemplatesTableReferences(db, table, p0).templateItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'template_id',
                          typedResults: items,
                        ),
                      if (sessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionTemplate,
                          $SessionTemplatesTable,
                          Session,
                          $SessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTemplatesTableReferences._sessionsRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTemplatesTableReferences(db, table, p0).sessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'template_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionTemplatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionTemplatesTable,
      SessionTemplate,
      $$SessionTemplatesTableFilterComposer,
      $$SessionTemplatesTableOrderingComposer,
      $$SessionTemplatesTableAnnotationComposer,
      $$SessionTemplatesTableCreateCompanionBuilder,
      $$SessionTemplatesTableUpdateCompanionBuilder,
      (SessionTemplate, $$SessionTemplatesTableReferences),
      SessionTemplate,
      PrefetchHooks Function({bool programId, bool programWeekDaysRefs, bool templateItemsRefs, bool sessionsRefs})
    >;
typedef $$ProgramWeekDaysTableCreateCompanionBuilder = ProgramWeekDaysCompanion Function({
  required String programId,
  required int weekday,
  required String templateId,
  Value<int> rowid,
});
typedef $$ProgramWeekDaysTableUpdateCompanionBuilder = ProgramWeekDaysCompanion Function({
  Value<String> programId,
  Value<int> weekday,
  Value<String> templateId,
  Value<int> rowid,
});

final class $$ProgramWeekDaysTableReferences
    extends BaseReferences<_$AppDatabase, $ProgramWeekDaysTable, ProgramWeekDay> {
  $$ProgramWeekDaysTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProgramsTable _programIdTable(_$AppDatabase db) =>
      db.programs.createAlias('program_week_days__program_id__programs__id');

  $$ProgramsTableProcessedTableManager get programId {
    final $_column = $_itemColumn<String>('program_id')!;

    final manager = $$ProgramsTableTableManager($_db, $_db.programs).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_programIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SessionTemplatesTable _templateIdTable(_$AppDatabase db) =>
      db.sessionTemplates.createAlias('program_week_days__template_id__session_templates__id');

  $$SessionTemplatesTableProcessedTableManager get templateId {
    final $_column = $_itemColumn<String>('template_id')!;

    final manager = $$SessionTemplatesTableTableManager(
      $_db,
      $_db.sessionTemplates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ProgramWeekDaysTableFilterComposer extends Composer<_$AppDatabase, $ProgramWeekDaysTable> {
  $$ProgramWeekDaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get weekday =>
      $composableBuilder(column: $table.weekday, builder: (column) => ColumnFilters(column));

  $$ProgramsTableFilterComposer get programId {
    final $$ProgramsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.programId,
      referencedTable: $db.programs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramsTableFilterComposer(
            $db: $db,
            $table: $db.programs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTemplatesTableFilterComposer get templateId {
    final $$SessionTemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableFilterComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProgramWeekDaysTableOrderingComposer extends Composer<_$AppDatabase, $ProgramWeekDaysTable> {
  $$ProgramWeekDaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get weekday =>
      $composableBuilder(column: $table.weekday, builder: (column) => ColumnOrderings(column));

  $$ProgramsTableOrderingComposer get programId {
    final $$ProgramsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.programId,
      referencedTable: $db.programs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramsTableOrderingComposer(
            $db: $db,
            $table: $db.programs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTemplatesTableOrderingComposer get templateId {
    final $$SessionTemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProgramWeekDaysTableAnnotationComposer extends Composer<_$AppDatabase, $ProgramWeekDaysTable> {
  $$ProgramWeekDaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get weekday => $composableBuilder(column: $table.weekday, builder: (column) => column);

  $$ProgramsTableAnnotationComposer get programId {
    final $$ProgramsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.programId,
      referencedTable: $db.programs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ProgramsTableAnnotationComposer(
            $db: $db,
            $table: $db.programs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTemplatesTableAnnotationComposer get templateId {
    final $$SessionTemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProgramWeekDaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProgramWeekDaysTable,
          ProgramWeekDay,
          $$ProgramWeekDaysTableFilterComposer,
          $$ProgramWeekDaysTableOrderingComposer,
          $$ProgramWeekDaysTableAnnotationComposer,
          $$ProgramWeekDaysTableCreateCompanionBuilder,
          $$ProgramWeekDaysTableUpdateCompanionBuilder,
          (ProgramWeekDay, $$ProgramWeekDaysTableReferences),
          ProgramWeekDay,
          PrefetchHooks Function({bool programId, bool templateId})
        > {
  $$ProgramWeekDaysTableTableManager(_$AppDatabase db, $ProgramWeekDaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProgramWeekDaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProgramWeekDaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProgramWeekDaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> programId = const Value.absent(),
            Value<int> weekday = const Value.absent(),
            Value<String> templateId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ProgramWeekDaysCompanion(programId: programId, weekday: weekday, templateId: templateId, rowid: rowid),
          createCompanionCallback:
              ({
                required String programId,
                required int weekday,
                required String templateId,
                Value<int> rowid = const Value.absent(),
              }) => ProgramWeekDaysCompanion.insert(
                programId: programId,
                weekday: weekday,
                templateId: templateId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProgramWeekDaysTable, ProgramWeekDay>(table),
                  $$ProgramWeekDaysTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({programId = false, templateId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (programId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.programId,
                        referencedTable: $$ProgramWeekDaysTableReferences._programIdTable(db),
                        referencedColumn: $$ProgramWeekDaysTableReferences._programIdTable(db).id,
                      ) as T;
                    }
                    if (templateId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.templateId,
                        referencedTable: $$ProgramWeekDaysTableReferences._templateIdTable(db),
                        referencedColumn: $$ProgramWeekDaysTableReferences._templateIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ProgramWeekDaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProgramWeekDaysTable,
      ProgramWeekDay,
      $$ProgramWeekDaysTableFilterComposer,
      $$ProgramWeekDaysTableOrderingComposer,
      $$ProgramWeekDaysTableAnnotationComposer,
      $$ProgramWeekDaysTableCreateCompanionBuilder,
      $$ProgramWeekDaysTableUpdateCompanionBuilder,
      (ProgramWeekDay, $$ProgramWeekDaysTableReferences),
      ProgramWeekDay,
      PrefetchHooks Function({bool programId, bool templateId})
    >;
typedef $$TemplateItemsTableCreateCompanionBuilder = TemplateItemsCompanion Function({
  required String id,
  required String templateId,
  required int position,
  Value<String?> exerciseId,
  Value<String?> circuitId,
  required ExerciseFormat format,
  Value<int?> sets,
  Value<int?> repsMin,
  Value<int?> repsMax,
  Value<int?> restSeconds,
  Value<double?> referenceWeightKg,
  Value<double?> referenceRpe,
  Value<String?> groupKey,
  Value<int?> rounds,
  Value<int?> everySeconds,
  Value<int?> workSeconds,
  Value<int?> offSeconds,
  Value<int?> timeSeconds,
  Value<int?> referenceReps,
  Value<String?> referenceSessionId,
  Value<double?> previousReferenceWeightKg,
  Value<int?> previousReferenceReps,
  Value<double?> previousReferenceRpe,
  Value<int> rowid,
});
typedef $$TemplateItemsTableUpdateCompanionBuilder = TemplateItemsCompanion Function({
  Value<String> id,
  Value<String> templateId,
  Value<int> position,
  Value<String?> exerciseId,
  Value<String?> circuitId,
  Value<ExerciseFormat> format,
  Value<int?> sets,
  Value<int?> repsMin,
  Value<int?> repsMax,
  Value<int?> restSeconds,
  Value<double?> referenceWeightKg,
  Value<double?> referenceRpe,
  Value<String?> groupKey,
  Value<int?> rounds,
  Value<int?> everySeconds,
  Value<int?> workSeconds,
  Value<int?> offSeconds,
  Value<int?> timeSeconds,
  Value<int?> referenceReps,
  Value<String?> referenceSessionId,
  Value<double?> previousReferenceWeightKg,
  Value<int?> previousReferenceReps,
  Value<double?> previousReferenceRpe,
  Value<int> rowid,
});

final class $$TemplateItemsTableReferences extends BaseReferences<_$AppDatabase, $TemplateItemsTable, TemplateItem> {
  $$TemplateItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionTemplatesTable _templateIdTable(_$AppDatabase db) =>
      db.sessionTemplates.createAlias('template_items__template_id__session_templates__id');

  $$SessionTemplatesTableProcessedTableManager get templateId {
    final $_column = $_itemColumn<String>('template_id')!;

    final manager = $$SessionTemplatesTableTableManager(
      $_db,
      $_db.sessionTemplates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CircuitsTable _circuitIdTable(_$AppDatabase db) =>
      db.circuits.createAlias('template_items__circuit_id__circuits__id');

  $$CircuitsTableProcessedTableManager? get circuitId {
    final $_column = $_itemColumn<String>('circuit_id');
    if ($_column == null) return null;
    final manager = $$CircuitsTableTableManager($_db, $_db.circuits).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_circuitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$SessionEntriesTable, List<SessionEntry>> _sessionEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionEntries,
        aliasName: 'template_items__id__session_entries__template_item_id',
      );

  $$SessionEntriesTableProcessedTableManager get sessionEntriesRefs {
    final manager = $$SessionEntriesTableTableManager(
      $_db,
      $_db.sessionEntries,
    ).filter((f) => f.templateItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$BlockAdjustmentsTable, List<BlockAdjustmentRow>> _blockAdjustmentsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.blockAdjustments,
    aliasName: 'template_items__id__block_adjustments__template_item_id',
  );

  $$BlockAdjustmentsTableProcessedTableManager get blockAdjustmentsRefs {
    final manager = $$BlockAdjustmentsTableTableManager(
      $_db,
      $_db.blockAdjustments,
    ).filter((f) => f.templateItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_blockAdjustmentsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TemplateItemsTableFilterComposer extends Composer<_$AppDatabase, $TemplateItemsTable> {
  $$TemplateItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ExerciseFormat, ExerciseFormat, String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get sets => $composableBuilder(column: $table.sets, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get repsMin =>
      $composableBuilder(column: $table.repsMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get repsMax =>
      $composableBuilder(column: $table.repsMax, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get referenceWeightKg =>
      $composableBuilder(column: $table.referenceWeightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get referenceRpe =>
      $composableBuilder(column: $table.referenceRpe, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupKey =>
      $composableBuilder(column: $table.groupKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rounds =>
      $composableBuilder(column: $table.rounds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get everySeconds =>
      $composableBuilder(column: $table.everySeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get workSeconds =>
      $composableBuilder(column: $table.workSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get offSeconds =>
      $composableBuilder(column: $table.offSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timeSeconds =>
      $composableBuilder(column: $table.timeSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get referenceReps =>
      $composableBuilder(column: $table.referenceReps, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get referenceSessionId =>
      $composableBuilder(column: $table.referenceSessionId, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get previousReferenceWeightKg =>
      $composableBuilder(column: $table.previousReferenceWeightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get previousReferenceReps =>
      $composableBuilder(column: $table.previousReferenceReps, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get previousReferenceRpe =>
      $composableBuilder(column: $table.previousReferenceRpe, builder: (column) => ColumnFilters(column));

  $$SessionTemplatesTableFilterComposer get templateId {
    final $$SessionTemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableFilterComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CircuitsTableFilterComposer get circuitId {
    final $$CircuitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableFilterComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sessionEntriesRefs(Expression<bool> Function($$SessionEntriesTableFilterComposer f) f) {
    final $$SessionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.templateItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> blockAdjustmentsRefs(Expression<bool> Function($$BlockAdjustmentsTableFilterComposer f) f) {
    final $$BlockAdjustmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.blockAdjustments,
      getReferencedColumn: (t) => t.templateItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BlockAdjustmentsTableFilterComposer(
            $db: $db,
            $table: $db.blockAdjustments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TemplateItemsTableOrderingComposer extends Composer<_$AppDatabase, $TemplateItemsTable> {
  $$TemplateItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sets =>
      $composableBuilder(column: $table.sets, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get repsMin =>
      $composableBuilder(column: $table.repsMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get repsMax =>
      $composableBuilder(column: $table.repsMax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get referenceWeightKg =>
      $composableBuilder(column: $table.referenceWeightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get referenceRpe =>
      $composableBuilder(column: $table.referenceRpe, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get groupKey =>
      $composableBuilder(column: $table.groupKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rounds =>
      $composableBuilder(column: $table.rounds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get everySeconds =>
      $composableBuilder(column: $table.everySeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get workSeconds =>
      $composableBuilder(column: $table.workSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get offSeconds =>
      $composableBuilder(column: $table.offSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timeSeconds =>
      $composableBuilder(column: $table.timeSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get referenceReps =>
      $composableBuilder(column: $table.referenceReps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get referenceSessionId =>
      $composableBuilder(column: $table.referenceSessionId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get previousReferenceWeightKg =>
      $composableBuilder(column: $table.previousReferenceWeightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get previousReferenceReps =>
      $composableBuilder(column: $table.previousReferenceReps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get previousReferenceRpe =>
      $composableBuilder(column: $table.previousReferenceRpe, builder: (column) => ColumnOrderings(column));

  $$SessionTemplatesTableOrderingComposer get templateId {
    final $$SessionTemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CircuitsTableOrderingComposer get circuitId {
    final $$CircuitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableOrderingComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TemplateItemsTableAnnotationComposer extends Composer<_$AppDatabase, $TemplateItemsTable> {
  $$TemplateItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position => $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get exerciseId => $composableBuilder(column: $table.exerciseId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ExerciseFormat, String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<int> get sets => $composableBuilder(column: $table.sets, builder: (column) => column);

  GeneratedColumn<int> get repsMin => $composableBuilder(column: $table.repsMin, builder: (column) => column);

  GeneratedColumn<int> get repsMax => $composableBuilder(column: $table.repsMax, builder: (column) => column);

  GeneratedColumn<int> get restSeconds => $composableBuilder(column: $table.restSeconds, builder: (column) => column);

  GeneratedColumn<double> get referenceWeightKg =>
      $composableBuilder(column: $table.referenceWeightKg, builder: (column) => column);

  GeneratedColumn<double> get referenceRpe =>
      $composableBuilder(column: $table.referenceRpe, builder: (column) => column);

  GeneratedColumn<String> get groupKey => $composableBuilder(column: $table.groupKey, builder: (column) => column);

  GeneratedColumn<int> get rounds => $composableBuilder(column: $table.rounds, builder: (column) => column);

  GeneratedColumn<int> get everySeconds => $composableBuilder(column: $table.everySeconds, builder: (column) => column);

  GeneratedColumn<int> get workSeconds => $composableBuilder(column: $table.workSeconds, builder: (column) => column);

  GeneratedColumn<int> get offSeconds => $composableBuilder(column: $table.offSeconds, builder: (column) => column);

  GeneratedColumn<int> get timeSeconds => $composableBuilder(column: $table.timeSeconds, builder: (column) => column);

  GeneratedColumn<int> get referenceReps =>
      $composableBuilder(column: $table.referenceReps, builder: (column) => column);

  GeneratedColumn<String> get referenceSessionId =>
      $composableBuilder(column: $table.referenceSessionId, builder: (column) => column);

  GeneratedColumn<double> get previousReferenceWeightKg =>
      $composableBuilder(column: $table.previousReferenceWeightKg, builder: (column) => column);

  GeneratedColumn<int> get previousReferenceReps =>
      $composableBuilder(column: $table.previousReferenceReps, builder: (column) => column);

  GeneratedColumn<double> get previousReferenceRpe =>
      $composableBuilder(column: $table.previousReferenceRpe, builder: (column) => column);

  $$SessionTemplatesTableAnnotationComposer get templateId {
    final $$SessionTemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CircuitsTableAnnotationComposer get circuitId {
    final $$CircuitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableAnnotationComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sessionEntriesRefs<T extends Object>(
    Expression<T> Function($$SessionEntriesTableAnnotationComposer a) f,
  ) {
    final $$SessionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.templateItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> blockAdjustmentsRefs<T extends Object>(
    Expression<T> Function($$BlockAdjustmentsTableAnnotationComposer a) f,
  ) {
    final $$BlockAdjustmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.blockAdjustments,
      getReferencedColumn: (t) => t.templateItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$BlockAdjustmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.blockAdjustments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TemplateItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TemplateItemsTable,
          TemplateItem,
          $$TemplateItemsTableFilterComposer,
          $$TemplateItemsTableOrderingComposer,
          $$TemplateItemsTableAnnotationComposer,
          $$TemplateItemsTableCreateCompanionBuilder,
          $$TemplateItemsTableUpdateCompanionBuilder,
          (TemplateItem, $$TemplateItemsTableReferences),
          TemplateItem,
          PrefetchHooks Function({bool templateId, bool circuitId, bool sessionEntriesRefs, bool blockAdjustmentsRefs})
        > {
  $$TemplateItemsTableTableManager(_$AppDatabase db, $TemplateItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TemplateItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TemplateItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TemplateItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> exerciseId = const Value.absent(),
                Value<String?> circuitId = const Value.absent(),
                Value<ExerciseFormat> format = const Value.absent(),
                Value<int?> sets = const Value.absent(),
                Value<int?> repsMin = const Value.absent(),
                Value<int?> repsMax = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<double?> referenceWeightKg = const Value.absent(),
                Value<double?> referenceRpe = const Value.absent(),
                Value<String?> groupKey = const Value.absent(),
                Value<int?> rounds = const Value.absent(),
                Value<int?> everySeconds = const Value.absent(),
                Value<int?> workSeconds = const Value.absent(),
                Value<int?> offSeconds = const Value.absent(),
                Value<int?> timeSeconds = const Value.absent(),
                Value<int?> referenceReps = const Value.absent(),
                Value<String?> referenceSessionId = const Value.absent(),
                Value<double?> previousReferenceWeightKg = const Value.absent(),
                Value<int?> previousReferenceReps = const Value.absent(),
                Value<double?> previousReferenceRpe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplateItemsCompanion(
                id: id,
                templateId: templateId,
                position: position,
                exerciseId: exerciseId,
                circuitId: circuitId,
                format: format,
                sets: sets,
                repsMin: repsMin,
                repsMax: repsMax,
                restSeconds: restSeconds,
                referenceWeightKg: referenceWeightKg,
                referenceRpe: referenceRpe,
                groupKey: groupKey,
                rounds: rounds,
                everySeconds: everySeconds,
                workSeconds: workSeconds,
                offSeconds: offSeconds,
                timeSeconds: timeSeconds,
                referenceReps: referenceReps,
                referenceSessionId: referenceSessionId,
                previousReferenceWeightKg: previousReferenceWeightKg,
                previousReferenceReps: previousReferenceReps,
                previousReferenceRpe: previousReferenceRpe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String templateId,
                required int position,
                Value<String?> exerciseId = const Value.absent(),
                Value<String?> circuitId = const Value.absent(),
                required ExerciseFormat format,
                Value<int?> sets = const Value.absent(),
                Value<int?> repsMin = const Value.absent(),
                Value<int?> repsMax = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<double?> referenceWeightKg = const Value.absent(),
                Value<double?> referenceRpe = const Value.absent(),
                Value<String?> groupKey = const Value.absent(),
                Value<int?> rounds = const Value.absent(),
                Value<int?> everySeconds = const Value.absent(),
                Value<int?> workSeconds = const Value.absent(),
                Value<int?> offSeconds = const Value.absent(),
                Value<int?> timeSeconds = const Value.absent(),
                Value<int?> referenceReps = const Value.absent(),
                Value<String?> referenceSessionId = const Value.absent(),
                Value<double?> previousReferenceWeightKg = const Value.absent(),
                Value<int?> previousReferenceReps = const Value.absent(),
                Value<double?> previousReferenceRpe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TemplateItemsCompanion.insert(
                id: id,
                templateId: templateId,
                position: position,
                exerciseId: exerciseId,
                circuitId: circuitId,
                format: format,
                sets: sets,
                repsMin: repsMin,
                repsMax: repsMax,
                restSeconds: restSeconds,
                referenceWeightKg: referenceWeightKg,
                referenceRpe: referenceRpe,
                groupKey: groupKey,
                rounds: rounds,
                everySeconds: everySeconds,
                workSeconds: workSeconds,
                offSeconds: offSeconds,
                timeSeconds: timeSeconds,
                referenceReps: referenceReps,
                referenceSessionId: referenceSessionId,
                previousReferenceWeightKg: previousReferenceWeightKg,
                previousReferenceReps: previousReferenceReps,
                previousReferenceRpe: previousReferenceRpe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TemplateItemsTable, TemplateItem>(table),
                  $$TemplateItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({templateId = false, circuitId = false, sessionEntriesRefs = false, blockAdjustmentsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionEntriesRefs) db.sessionEntries,
                    if (blockAdjustmentsRefs) db.blockAdjustments,
                  ],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (templateId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.templateId,
                            referencedTable: $$TemplateItemsTableReferences._templateIdTable(db),
                            referencedColumn: $$TemplateItemsTableReferences._templateIdTable(db).id,
                          ) as T;
                        }
                        if (circuitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.circuitId,
                            referencedTable: $$TemplateItemsTableReferences._circuitIdTable(db),
                            referencedColumn: $$TemplateItemsTableReferences._circuitIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionEntriesRefs)
                        await $_getPrefetchedDataByColumns<
                          TemplateItem,
                          $TemplateItemsTable,
                          SessionEntry,
                          $SessionEntriesTable
                        >(
                          currentTable: table,
                          referencedTable: $$TemplateItemsTableReferences._sessionEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TemplateItemsTableReferences(db, table, p0).sessionEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'template_item_id',
                          typedResults: items,
                        ),
                      if (blockAdjustmentsRefs)
                        await $_getPrefetchedDataByColumns<
                          TemplateItem,
                          $TemplateItemsTable,
                          BlockAdjustmentRow,
                          $BlockAdjustmentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$TemplateItemsTableReferences._blockAdjustmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TemplateItemsTableReferences(db, table, p0).blockAdjustmentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'template_item_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TemplateItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TemplateItemsTable,
      TemplateItem,
      $$TemplateItemsTableFilterComposer,
      $$TemplateItemsTableOrderingComposer,
      $$TemplateItemsTableAnnotationComposer,
      $$TemplateItemsTableCreateCompanionBuilder,
      $$TemplateItemsTableUpdateCompanionBuilder,
      (TemplateItem, $$TemplateItemsTableReferences),
      TemplateItem,
      PrefetchHooks Function({bool templateId, bool circuitId, bool sessionEntriesRefs, bool blockAdjustmentsRefs})
    >;
typedef $$SessionsTableCreateCompanionBuilder = SessionsCompanion Function({
  required String id,
  Value<String?> templateId,
  required String name,
  required String placeId,
  required int startedAt,
  Value<int?> endedAt,
  Value<Feeling?> feeling,
  Value<String> note,
  Value<bool> isDeload,
  Value<String?> programId,
  Value<int> rowid,
});
typedef $$SessionsTableUpdateCompanionBuilder = SessionsCompanion Function({
  Value<String> id,
  Value<String?> templateId,
  Value<String> name,
  Value<String> placeId,
  Value<int> startedAt,
  Value<int?> endedAt,
  Value<Feeling?> feeling,
  Value<String> note,
  Value<bool> isDeload,
  Value<String?> programId,
  Value<int> rowid,
});

final class $$SessionsTableReferences extends BaseReferences<_$AppDatabase, $SessionsTable, Session> {
  $$SessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionTemplatesTable _templateIdTable(_$AppDatabase db) =>
      db.sessionTemplates.createAlias('sessions__template_id__session_templates__id');

  $$SessionTemplatesTableProcessedTableManager? get templateId {
    final $_column = $_itemColumn<String>('template_id');
    if ($_column == null) return null;
    final manager = $$SessionTemplatesTableTableManager(
      $_db,
      $_db.sessionTemplates,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $PlacesTable _placeIdTable(_$AppDatabase db) => db.places.createAlias('sessions__place_id__places__id');

  $$PlacesTableProcessedTableManager get placeId {
    final $_column = $_itemColumn<String>('place_id')!;

    final manager = $$PlacesTableTableManager($_db, $_db.places).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_placeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$SessionEntriesTable, List<SessionEntry>> _sessionEntriesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.sessionEntries, aliasName: 'sessions__id__session_entries__session_id');

  $$SessionEntriesTableProcessedTableManager get sessionEntriesRefs {
    final manager = $$SessionEntriesTableTableManager(
      $_db,
      $_db.sessionEntries,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ActiveWorkoutsTable, List<ActiveWorkoutRow>> _activeWorkoutsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.activeWorkouts, aliasName: 'sessions__id__active_workouts__session_id');

  $$ActiveWorkoutsTableProcessedTableManager get activeWorkoutsRefs {
    final manager = $$ActiveWorkoutsTableTableManager(
      $_db,
      $_db.activeWorkouts,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_activeWorkoutsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SessionsTableFilterComposer extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Feeling?, Feeling, String> get feeling =>
      $composableBuilder(column: $table.feeling, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get note => $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isDeload =>
      $composableBuilder(column: $table.isDeload, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get programId =>
      $composableBuilder(column: $table.programId, builder: (column) => ColumnFilters(column));

  $$SessionTemplatesTableFilterComposer get templateId {
    final $$SessionTemplatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableFilterComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlacesTableFilterComposer get placeId {
    final $$PlacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placeId,
      referencedTable: $db.places,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlacesTableFilterComposer(
            $db: $db,
            $table: $db.places,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sessionEntriesRefs(Expression<bool> Function($$SessionEntriesTableFilterComposer f) f) {
    final $$SessionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> activeWorkoutsRefs(Expression<bool> Function($$ActiveWorkoutsTableFilterComposer f) f) {
    final $$ActiveWorkoutsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeWorkouts,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActiveWorkoutsTableFilterComposer(
            $db: $db,
            $table: $db.activeWorkouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableOrderingComposer extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get feeling =>
      $composableBuilder(column: $table.feeling, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isDeload =>
      $composableBuilder(column: $table.isDeload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get programId =>
      $composableBuilder(column: $table.programId, builder: (column) => ColumnOrderings(column));

  $$SessionTemplatesTableOrderingComposer get templateId {
    final $$SessionTemplatesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlacesTableOrderingComposer get placeId {
    final $$PlacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placeId,
      referencedTable: $db.places,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlacesTableOrderingComposer(
            $db: $db,
            $table: $db.places,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionsTableAnnotationComposer extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get startedAt => $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get endedAt => $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Feeling?, String> get feeling =>
      $composableBuilder(column: $table.feeling, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get isDeload => $composableBuilder(column: $table.isDeload, builder: (column) => column);

  GeneratedColumn<String> get programId => $composableBuilder(column: $table.programId, builder: (column) => column);

  $$SessionTemplatesTableAnnotationComposer get templateId {
    final $$SessionTemplatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateId,
      referencedTable: $db.sessionTemplates,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionTemplatesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTemplates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlacesTableAnnotationComposer get placeId {
    final $$PlacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.placeId,
      referencedTable: $db.places,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlacesTableAnnotationComposer(
            $db: $db,
            $table: $db.places,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sessionEntriesRefs<T extends Object>(
    Expression<T> Function($$SessionEntriesTableAnnotationComposer a) f,
  ) {
    final $$SessionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> activeWorkoutsRefs<T extends Object>(
    Expression<T> Function($$ActiveWorkoutsTableAnnotationComposer a) f,
  ) {
    final $$ActiveWorkoutsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeWorkouts,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActiveWorkoutsTableAnnotationComposer(
            $db: $db,
            $table: $db.activeWorkouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          Session,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (Session, $$SessionsTableReferences),
          Session,
          PrefetchHooks Function({bool templateId, bool placeId, bool sessionEntriesRefs, bool activeWorkoutsRefs})
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> placeId = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<int?> endedAt = const Value.absent(),
                Value<Feeling?> feeling = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<bool> isDeload = const Value.absent(),
                Value<String?> programId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                templateId: templateId,
                name: name,
                placeId: placeId,
                startedAt: startedAt,
                endedAt: endedAt,
                feeling: feeling,
                note: note,
                isDeload: isDeload,
                programId: programId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> templateId = const Value.absent(),
                required String name,
                required String placeId,
                required int startedAt,
                Value<int?> endedAt = const Value.absent(),
                Value<Feeling?> feeling = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<bool> isDeload = const Value.absent(),
                Value<String?> programId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                templateId: templateId,
                name: name,
                placeId: placeId,
                startedAt: startedAt,
                endedAt: endedAt,
                feeling: feeling,
                note: note,
                isDeload: isDeload,
                programId: programId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable<$SessionsTable, Session>(table), $$SessionsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({templateId = false, placeId = false, sessionEntriesRefs = false, activeWorkoutsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionEntriesRefs) db.sessionEntries,
                    if (activeWorkoutsRefs) db.activeWorkouts,
                  ],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (templateId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.templateId,
                            referencedTable: $$SessionsTableReferences._templateIdTable(db),
                            referencedColumn: $$SessionsTableReferences._templateIdTable(db).id,
                          ) as T;
                        }
                        if (placeId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.placeId,
                            referencedTable: $$SessionsTableReferences._placeIdTable(db),
                            referencedColumn: $$SessionsTableReferences._placeIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionEntriesRefs)
                        await $_getPrefetchedDataByColumns<Session, $SessionsTable, SessionEntry, $SessionEntriesTable>(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences._sessionEntriesRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionsTableReferences(db, table, p0).sessionEntriesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (activeWorkoutsRefs)
                        await $_getPrefetchedDataByColumns<
                          Session,
                          $SessionsTable,
                          ActiveWorkoutRow,
                          $ActiveWorkoutsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences._activeWorkoutsRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionsTableReferences(db, table, p0).activeWorkoutsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      Session,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (Session, $$SessionsTableReferences),
      Session,
      PrefetchHooks Function({bool templateId, bool placeId, bool sessionEntriesRefs, bool activeWorkoutsRefs})
    >;
typedef $$SessionEntriesTableCreateCompanionBuilder = SessionEntriesCompanion Function({
  required String id,
  required String sessionId,
  required int position,
  Value<String?> exerciseId,
  Value<String?> circuitId,
  required ExerciseFormat format,
  Value<Equipment?> equipmentOverride,
  Value<String?> swappedFromExerciseId,
  Value<bool> isExtra,
  Value<bool> isTempo,
  Value<int?> workSeconds,
  Value<int?> plannedSets,
  Value<int?> repsMin,
  Value<int?> repsMax,
  Value<int?> restSeconds,
  Value<double?> plannedWeightKg,
  Value<String?> groupKey,
  Value<int?> rounds,
  Value<int?> everySeconds,
  Value<int?> offSeconds,
  Value<int?> timeSeconds,
  Value<String?> templateItemId,
  Value<SwapReason?> swapReason,
  Value<bool?> isKeptInTemplate,
  Value<int?> plannedReps,
  Value<bool?> isReplacedByHand,
  Value<Equipment?> equipment,
  Value<int> rowid,
});
typedef $$SessionEntriesTableUpdateCompanionBuilder = SessionEntriesCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<int> position,
  Value<String?> exerciseId,
  Value<String?> circuitId,
  Value<ExerciseFormat> format,
  Value<Equipment?> equipmentOverride,
  Value<String?> swappedFromExerciseId,
  Value<bool> isExtra,
  Value<bool> isTempo,
  Value<int?> workSeconds,
  Value<int?> plannedSets,
  Value<int?> repsMin,
  Value<int?> repsMax,
  Value<int?> restSeconds,
  Value<double?> plannedWeightKg,
  Value<String?> groupKey,
  Value<int?> rounds,
  Value<int?> everySeconds,
  Value<int?> offSeconds,
  Value<int?> timeSeconds,
  Value<String?> templateItemId,
  Value<SwapReason?> swapReason,
  Value<bool?> isKeptInTemplate,
  Value<int?> plannedReps,
  Value<bool?> isReplacedByHand,
  Value<Equipment?> equipment,
  Value<int> rowid,
});

final class $$SessionEntriesTableReferences extends BaseReferences<_$AppDatabase, $SessionEntriesTable, SessionEntry> {
  $$SessionEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('session_entries__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager($_db, $_db.sessions).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CircuitsTable _circuitIdTable(_$AppDatabase db) =>
      db.circuits.createAlias('session_entries__circuit_id__circuits__id');

  $$CircuitsTableProcessedTableManager? get circuitId {
    final $_column = $_itemColumn<String>('circuit_id');
    if ($_column == null) return null;
    final manager = $$CircuitsTableTableManager($_db, $_db.circuits).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_circuitIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $TemplateItemsTable _templateItemIdTable(_$AppDatabase db) =>
      db.templateItems.createAlias('session_entries__template_item_id__template_items__id');

  $$TemplateItemsTableProcessedTableManager? get templateItemId {
    final $_column = $_itemColumn<String>('template_item_id');
    if ($_column == null) return null;
    final manager = $$TemplateItemsTableTableManager($_db, $_db.templateItems).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$WorkoutSetsTable, List<WorkoutSet>> _workoutSetsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(db.workoutSets, aliasName: 'session_entries__id__sets__entry_id');

  $$WorkoutSetsTableProcessedTableManager get workoutSetsRefs {
    final manager = $$WorkoutSetsTableTableManager(
      $_db,
      $_db.workoutSets,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_workoutSetsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ActiveWorkoutsTable, List<ActiveWorkoutRow>> _activeWorkoutsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.activeWorkouts,
        aliasName: 'session_entries__id__active_workouts__current_entry_id',
      );

  $$ActiveWorkoutsTableProcessedTableManager get activeWorkoutsRefs {
    final manager = $$ActiveWorkoutsTableTableManager(
      $_db,
      $_db.activeWorkouts,
    ).filter((f) => f.currentEntryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_activeWorkoutsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ActiveWorkoutsTable, List<ActiveWorkoutRow>> _clockWorkoutsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.activeWorkouts,
        aliasName: 'session_entries__id__active_workouts__clock_entry_id',
      );

  $$ActiveWorkoutsTableProcessedTableManager get clockWorkouts {
    final manager = $$ActiveWorkoutsTableTableManager(
      $_db,
      $_db.activeWorkouts,
    ).filter((f) => f.clockEntryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_clockWorkoutsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SessionEntriesTableFilterComposer extends Composer<_$AppDatabase, $SessionEntriesTable> {
  $$SessionEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ExerciseFormat, ExerciseFormat, String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Equipment?, Equipment, String> get equipmentOverride =>
      $composableBuilder(column: $table.equipmentOverride, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get swappedFromExerciseId =>
      $composableBuilder(column: $table.swappedFromExerciseId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isExtra =>
      $composableBuilder(column: $table.isExtra, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isTempo =>
      $composableBuilder(column: $table.isTempo, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get workSeconds =>
      $composableBuilder(column: $table.workSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get plannedSets =>
      $composableBuilder(column: $table.plannedSets, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get repsMin =>
      $composableBuilder(column: $table.repsMin, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get repsMax =>
      $composableBuilder(column: $table.repsMax, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get plannedWeightKg =>
      $composableBuilder(column: $table.plannedWeightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupKey =>
      $composableBuilder(column: $table.groupKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rounds =>
      $composableBuilder(column: $table.rounds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get everySeconds =>
      $composableBuilder(column: $table.everySeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get offSeconds =>
      $composableBuilder(column: $table.offSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timeSeconds =>
      $composableBuilder(column: $table.timeSeconds, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SwapReason?, SwapReason, String> get swapReason =>
      $composableBuilder(column: $table.swapReason, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<bool> get isKeptInTemplate =>
      $composableBuilder(column: $table.isKeptInTemplate, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get plannedReps =>
      $composableBuilder(column: $table.plannedReps, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReplacedByHand =>
      $composableBuilder(column: $table.isReplacedByHand, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Equipment?, Equipment, String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => ColumnWithTypeConverterFilters(column));

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CircuitsTableFilterComposer get circuitId {
    final $$CircuitsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableFilterComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TemplateItemsTableFilterComposer get templateItemId {
    final $$TemplateItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateItemId,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableFilterComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> workoutSetsRefs(Expression<bool> Function($$WorkoutSetsTableFilterComposer f) f) {
    final $$WorkoutSetsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutSets,
      getReferencedColumn: (t) => t.entryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkoutSetsTableFilterComposer(
            $db: $db,
            $table: $db.workoutSets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> activeWorkoutsRefs(Expression<bool> Function($$ActiveWorkoutsTableFilterComposer f) f) {
    final $$ActiveWorkoutsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeWorkouts,
      getReferencedColumn: (t) => t.currentEntryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActiveWorkoutsTableFilterComposer(
            $db: $db,
            $table: $db.activeWorkouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> clockWorkouts(Expression<bool> Function($$ActiveWorkoutsTableFilterComposer f) f) {
    final $$ActiveWorkoutsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeWorkouts,
      getReferencedColumn: (t) => t.clockEntryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActiveWorkoutsTableFilterComposer(
            $db: $db,
            $table: $db.activeWorkouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionEntriesTableOrderingComposer extends Composer<_$AppDatabase, $SessionEntriesTable> {
  $$SessionEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get equipmentOverride =>
      $composableBuilder(column: $table.equipmentOverride, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get swappedFromExerciseId =>
      $composableBuilder(column: $table.swappedFromExerciseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isExtra =>
      $composableBuilder(column: $table.isExtra, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isTempo =>
      $composableBuilder(column: $table.isTempo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get workSeconds =>
      $composableBuilder(column: $table.workSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get plannedSets =>
      $composableBuilder(column: $table.plannedSets, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get repsMin =>
      $composableBuilder(column: $table.repsMin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get repsMax =>
      $composableBuilder(column: $table.repsMax, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get plannedWeightKg =>
      $composableBuilder(column: $table.plannedWeightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get groupKey =>
      $composableBuilder(column: $table.groupKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rounds =>
      $composableBuilder(column: $table.rounds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get everySeconds =>
      $composableBuilder(column: $table.everySeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get offSeconds =>
      $composableBuilder(column: $table.offSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timeSeconds =>
      $composableBuilder(column: $table.timeSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get swapReason =>
      $composableBuilder(column: $table.swapReason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isKeptInTemplate =>
      $composableBuilder(column: $table.isKeptInTemplate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get plannedReps =>
      $composableBuilder(column: $table.plannedReps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReplacedByHand =>
      $composableBuilder(column: $table.isReplacedByHand, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => ColumnOrderings(column));

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CircuitsTableOrderingComposer get circuitId {
    final $$CircuitsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableOrderingComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TemplateItemsTableOrderingComposer get templateItemId {
    final $$TemplateItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateItemId,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableOrderingComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionEntriesTableAnnotationComposer extends Composer<_$AppDatabase, $SessionEntriesTable> {
  $$SessionEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position => $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get exerciseId => $composableBuilder(column: $table.exerciseId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ExerciseFormat, String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Equipment?, String> get equipmentOverride =>
      $composableBuilder(column: $table.equipmentOverride, builder: (column) => column);

  GeneratedColumn<String> get swappedFromExerciseId =>
      $composableBuilder(column: $table.swappedFromExerciseId, builder: (column) => column);

  GeneratedColumn<bool> get isExtra => $composableBuilder(column: $table.isExtra, builder: (column) => column);

  GeneratedColumn<bool> get isTempo => $composableBuilder(column: $table.isTempo, builder: (column) => column);

  GeneratedColumn<int> get workSeconds => $composableBuilder(column: $table.workSeconds, builder: (column) => column);

  GeneratedColumn<int> get plannedSets => $composableBuilder(column: $table.plannedSets, builder: (column) => column);

  GeneratedColumn<int> get repsMin => $composableBuilder(column: $table.repsMin, builder: (column) => column);

  GeneratedColumn<int> get repsMax => $composableBuilder(column: $table.repsMax, builder: (column) => column);

  GeneratedColumn<int> get restSeconds => $composableBuilder(column: $table.restSeconds, builder: (column) => column);

  GeneratedColumn<double> get plannedWeightKg =>
      $composableBuilder(column: $table.plannedWeightKg, builder: (column) => column);

  GeneratedColumn<String> get groupKey => $composableBuilder(column: $table.groupKey, builder: (column) => column);

  GeneratedColumn<int> get rounds => $composableBuilder(column: $table.rounds, builder: (column) => column);

  GeneratedColumn<int> get everySeconds => $composableBuilder(column: $table.everySeconds, builder: (column) => column);

  GeneratedColumn<int> get offSeconds => $composableBuilder(column: $table.offSeconds, builder: (column) => column);

  GeneratedColumn<int> get timeSeconds => $composableBuilder(column: $table.timeSeconds, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SwapReason?, String> get swapReason =>
      $composableBuilder(column: $table.swapReason, builder: (column) => column);

  GeneratedColumn<bool> get isKeptInTemplate =>
      $composableBuilder(column: $table.isKeptInTemplate, builder: (column) => column);

  GeneratedColumn<int> get plannedReps => $composableBuilder(column: $table.plannedReps, builder: (column) => column);

  GeneratedColumn<bool> get isReplacedByHand =>
      $composableBuilder(column: $table.isReplacedByHand, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Equipment?, String> get equipment =>
      $composableBuilder(column: $table.equipment, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CircuitsTableAnnotationComposer get circuitId {
    final $$CircuitsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.circuitId,
      referencedTable: $db.circuits,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CircuitsTableAnnotationComposer(
            $db: $db,
            $table: $db.circuits,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$TemplateItemsTableAnnotationComposer get templateItemId {
    final $$TemplateItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateItemId,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> workoutSetsRefs<T extends Object>(Expression<T> Function($$WorkoutSetsTableAnnotationComposer a) f) {
    final $$WorkoutSetsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutSets,
      getReferencedColumn: (t) => t.entryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$WorkoutSetsTableAnnotationComposer(
            $db: $db,
            $table: $db.workoutSets,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> activeWorkoutsRefs<T extends Object>(
    Expression<T> Function($$ActiveWorkoutsTableAnnotationComposer a) f,
  ) {
    final $$ActiveWorkoutsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeWorkouts,
      getReferencedColumn: (t) => t.currentEntryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActiveWorkoutsTableAnnotationComposer(
            $db: $db,
            $table: $db.activeWorkouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> clockWorkouts<T extends Object>(Expression<T> Function($$ActiveWorkoutsTableAnnotationComposer a) f) {
    final $$ActiveWorkoutsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeWorkouts,
      getReferencedColumn: (t) => t.clockEntryId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ActiveWorkoutsTableAnnotationComposer(
            $db: $db,
            $table: $db.activeWorkouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionEntriesTable,
          SessionEntry,
          $$SessionEntriesTableFilterComposer,
          $$SessionEntriesTableOrderingComposer,
          $$SessionEntriesTableAnnotationComposer,
          $$SessionEntriesTableCreateCompanionBuilder,
          $$SessionEntriesTableUpdateCompanionBuilder,
          (SessionEntry, $$SessionEntriesTableReferences),
          SessionEntry,
          PrefetchHooks Function({
            bool sessionId,
            bool circuitId,
            bool templateItemId,
            bool workoutSetsRefs,
            bool activeWorkoutsRefs,
            bool clockWorkouts,
          })
        > {
  $$SessionEntriesTableTableManager(_$AppDatabase db, $SessionEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SessionEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> exerciseId = const Value.absent(),
                Value<String?> circuitId = const Value.absent(),
                Value<ExerciseFormat> format = const Value.absent(),
                Value<Equipment?> equipmentOverride = const Value.absent(),
                Value<String?> swappedFromExerciseId = const Value.absent(),
                Value<bool> isExtra = const Value.absent(),
                Value<bool> isTempo = const Value.absent(),
                Value<int?> workSeconds = const Value.absent(),
                Value<int?> plannedSets = const Value.absent(),
                Value<int?> repsMin = const Value.absent(),
                Value<int?> repsMax = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<double?> plannedWeightKg = const Value.absent(),
                Value<String?> groupKey = const Value.absent(),
                Value<int?> rounds = const Value.absent(),
                Value<int?> everySeconds = const Value.absent(),
                Value<int?> offSeconds = const Value.absent(),
                Value<int?> timeSeconds = const Value.absent(),
                Value<String?> templateItemId = const Value.absent(),
                Value<SwapReason?> swapReason = const Value.absent(),
                Value<bool?> isKeptInTemplate = const Value.absent(),
                Value<int?> plannedReps = const Value.absent(),
                Value<bool?> isReplacedByHand = const Value.absent(),
                Value<Equipment?> equipment = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionEntriesCompanion(
                id: id,
                sessionId: sessionId,
                position: position,
                exerciseId: exerciseId,
                circuitId: circuitId,
                format: format,
                equipmentOverride: equipmentOverride,
                swappedFromExerciseId: swappedFromExerciseId,
                isExtra: isExtra,
                isTempo: isTempo,
                workSeconds: workSeconds,
                plannedSets: plannedSets,
                repsMin: repsMin,
                repsMax: repsMax,
                restSeconds: restSeconds,
                plannedWeightKg: plannedWeightKg,
                groupKey: groupKey,
                rounds: rounds,
                everySeconds: everySeconds,
                offSeconds: offSeconds,
                timeSeconds: timeSeconds,
                templateItemId: templateItemId,
                swapReason: swapReason,
                isKeptInTemplate: isKeptInTemplate,
                plannedReps: plannedReps,
                isReplacedByHand: isReplacedByHand,
                equipment: equipment,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required int position,
                Value<String?> exerciseId = const Value.absent(),
                Value<String?> circuitId = const Value.absent(),
                required ExerciseFormat format,
                Value<Equipment?> equipmentOverride = const Value.absent(),
                Value<String?> swappedFromExerciseId = const Value.absent(),
                Value<bool> isExtra = const Value.absent(),
                Value<bool> isTempo = const Value.absent(),
                Value<int?> workSeconds = const Value.absent(),
                Value<int?> plannedSets = const Value.absent(),
                Value<int?> repsMin = const Value.absent(),
                Value<int?> repsMax = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<double?> plannedWeightKg = const Value.absent(),
                Value<String?> groupKey = const Value.absent(),
                Value<int?> rounds = const Value.absent(),
                Value<int?> everySeconds = const Value.absent(),
                Value<int?> offSeconds = const Value.absent(),
                Value<int?> timeSeconds = const Value.absent(),
                Value<String?> templateItemId = const Value.absent(),
                Value<SwapReason?> swapReason = const Value.absent(),
                Value<bool?> isKeptInTemplate = const Value.absent(),
                Value<int?> plannedReps = const Value.absent(),
                Value<bool?> isReplacedByHand = const Value.absent(),
                Value<Equipment?> equipment = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionEntriesCompanion.insert(
                id: id,
                sessionId: sessionId,
                position: position,
                exerciseId: exerciseId,
                circuitId: circuitId,
                format: format,
                equipmentOverride: equipmentOverride,
                swappedFromExerciseId: swappedFromExerciseId,
                isExtra: isExtra,
                isTempo: isTempo,
                workSeconds: workSeconds,
                plannedSets: plannedSets,
                repsMin: repsMin,
                repsMax: repsMax,
                restSeconds: restSeconds,
                plannedWeightKg: plannedWeightKg,
                groupKey: groupKey,
                rounds: rounds,
                everySeconds: everySeconds,
                offSeconds: offSeconds,
                timeSeconds: timeSeconds,
                templateItemId: templateItemId,
                swapReason: swapReason,
                isKeptInTemplate: isKeptInTemplate,
                plannedReps: plannedReps,
                isReplacedByHand: isReplacedByHand,
                equipment: equipment,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionEntriesTable, SessionEntry>(table),
                  $$SessionEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sessionId = false,
                circuitId = false,
                templateItemId = false,
                workoutSetsRefs = false,
                activeWorkoutsRefs = false,
                clockWorkouts = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (workoutSetsRefs) db.workoutSets,
                    if (activeWorkoutsRefs) db.activeWorkouts,
                    if (clockWorkouts) db.activeWorkouts,
                  ],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (sessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.sessionId,
                            referencedTable: $$SessionEntriesTableReferences._sessionIdTable(db),
                            referencedColumn: $$SessionEntriesTableReferences._sessionIdTable(db).id,
                          ) as T;
                        }
                        if (circuitId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.circuitId,
                            referencedTable: $$SessionEntriesTableReferences._circuitIdTable(db),
                            referencedColumn: $$SessionEntriesTableReferences._circuitIdTable(db).id,
                          ) as T;
                        }
                        if (templateItemId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.templateItemId,
                            referencedTable: $$SessionEntriesTableReferences._templateItemIdTable(db),
                            referencedColumn: $$SessionEntriesTableReferences._templateItemIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (workoutSetsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionEntry,
                          $SessionEntriesTable,
                          WorkoutSet,
                          $WorkoutSetsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionEntriesTableReferences._workoutSetsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionEntriesTableReferences(db, table, p0).workoutSetsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                      if (activeWorkoutsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionEntry,
                          $SessionEntriesTable,
                          ActiveWorkoutRow,
                          $ActiveWorkoutsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionEntriesTableReferences._activeWorkoutsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionEntriesTableReferences(db, table, p0).activeWorkoutsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'current_entry_id',
                          typedResults: items,
                        ),
                      if (clockWorkouts)
                        await $_getPrefetchedDataByColumns<
                          SessionEntry,
                          $SessionEntriesTable,
                          ActiveWorkoutRow,
                          $ActiveWorkoutsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionEntriesTableReferences._clockWorkoutsTable(db),
                          managerFromTypedResult: (p0) => $$SessionEntriesTableReferences(db, table, p0).clockWorkouts,
                          currentColumn: 'id',
                          referencedColumn: 'clock_entry_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionEntriesTable,
      SessionEntry,
      $$SessionEntriesTableFilterComposer,
      $$SessionEntriesTableOrderingComposer,
      $$SessionEntriesTableAnnotationComposer,
      $$SessionEntriesTableCreateCompanionBuilder,
      $$SessionEntriesTableUpdateCompanionBuilder,
      (SessionEntry, $$SessionEntriesTableReferences),
      SessionEntry,
      PrefetchHooks Function({
        bool sessionId,
        bool circuitId,
        bool templateItemId,
        bool workoutSetsRefs,
        bool activeWorkoutsRefs,
        bool clockWorkouts,
      })
    >;
typedef $$WorkoutSetsTableCreateCompanionBuilder = WorkoutSetsCompanion Function({
  required String id,
  required String entryId,
  required int position,
  required double weightKg,
  Value<double?> pulleyRatio,
  required int reps,
  Value<double?> rpe,
  Value<int> rowid,
});
typedef $$WorkoutSetsTableUpdateCompanionBuilder = WorkoutSetsCompanion Function({
  Value<String> id,
  Value<String> entryId,
  Value<int> position,
  Value<double> weightKg,
  Value<double?> pulleyRatio,
  Value<int> reps,
  Value<double?> rpe,
  Value<int> rowid,
});

final class $$WorkoutSetsTableReferences extends BaseReferences<_$AppDatabase, $WorkoutSetsTable, WorkoutSet> {
  $$WorkoutSetsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionEntriesTable _entryIdTable(_$AppDatabase db) =>
      db.sessionEntries.createAlias('sets__entry_id__session_entries__id');

  $$SessionEntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<String>('entry_id')!;

    final manager = $$SessionEntriesTableTableManager(
      $_db,
      $_db.sessionEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WorkoutSetsTableFilterComposer extends Composer<_$AppDatabase, $WorkoutSetsTable> {
  $$WorkoutSetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get pulleyRatio =>
      $composableBuilder(column: $table.pulleyRatio, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reps => $composableBuilder(column: $table.reps, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get rpe => $composableBuilder(column: $table.rpe, builder: (column) => ColumnFilters(column));

  $$SessionEntriesTableFilterComposer get entryId {
    final $$SessionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkoutSetsTableOrderingComposer extends Composer<_$AppDatabase, $WorkoutSetsTable> {
  $$WorkoutSetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get pulleyRatio =>
      $composableBuilder(column: $table.pulleyRatio, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get rpe =>
      $composableBuilder(column: $table.rpe, builder: (column) => ColumnOrderings(column));

  $$SessionEntriesTableOrderingComposer get entryId {
    final $$SessionEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkoutSetsTableAnnotationComposer extends Composer<_$AppDatabase, $WorkoutSetsTable> {
  $$WorkoutSetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position => $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<double> get weightKg => $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<double> get pulleyRatio =>
      $composableBuilder(column: $table.pulleyRatio, builder: (column) => column);

  GeneratedColumn<int> get reps => $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<double> get rpe => $composableBuilder(column: $table.rpe, builder: (column) => column);

  $$SessionEntriesTableAnnotationComposer get entryId {
    final $$SessionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WorkoutSetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkoutSetsTable,
          WorkoutSet,
          $$WorkoutSetsTableFilterComposer,
          $$WorkoutSetsTableOrderingComposer,
          $$WorkoutSetsTableAnnotationComposer,
          $$WorkoutSetsTableCreateCompanionBuilder,
          $$WorkoutSetsTableUpdateCompanionBuilder,
          (WorkoutSet, $$WorkoutSetsTableReferences),
          WorkoutSet,
          PrefetchHooks Function({bool entryId})
        > {
  $$WorkoutSetsTableTableManager(_$AppDatabase db, $WorkoutSetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WorkoutSetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WorkoutSetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$WorkoutSetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> entryId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<double> weightKg = const Value.absent(),
                Value<double?> pulleyRatio = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<double?> rpe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSetsCompanion(
                id: id,
                entryId: entryId,
                position: position,
                weightKg: weightKg,
                pulleyRatio: pulleyRatio,
                reps: reps,
                rpe: rpe,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String entryId,
                required int position,
                required double weightKg,
                Value<double?> pulleyRatio = const Value.absent(),
                required int reps,
                Value<double?> rpe = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSetsCompanion.insert(
                id: id,
                entryId: entryId,
                position: position,
                weightKg: weightKg,
                pulleyRatio: pulleyRatio,
                reps: reps,
                rpe: rpe,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (e.readTable<$WorkoutSetsTable, WorkoutSet>(table), $$WorkoutSetsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$WorkoutSetsTableReferences._entryIdTable(db),
                        referencedColumn: $$WorkoutSetsTableReferences._entryIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WorkoutSetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkoutSetsTable,
      WorkoutSet,
      $$WorkoutSetsTableFilterComposer,
      $$WorkoutSetsTableOrderingComposer,
      $$WorkoutSetsTableAnnotationComposer,
      $$WorkoutSetsTableCreateCompanionBuilder,
      $$WorkoutSetsTableUpdateCompanionBuilder,
      (WorkoutSet, $$WorkoutSetsTableReferences),
      WorkoutSet,
      PrefetchHooks Function({bool entryId})
    >;
typedef $$ActiveWorkoutsTableCreateCompanionBuilder = ActiveWorkoutsCompanion Function({
  Value<int> id,
  required String sessionId,
  Value<String?> currentEntryId,
  Value<int?> restEndsAt,
  Value<int?> restSeconds,
  Value<String?> clockEntryId,
  Value<int?> clockEndsAt,
  Value<double?> clockWeightKg,
  Value<int?> clockReps,
});
typedef $$ActiveWorkoutsTableUpdateCompanionBuilder = ActiveWorkoutsCompanion Function({
  Value<int> id,
  Value<String> sessionId,
  Value<String?> currentEntryId,
  Value<int?> restEndsAt,
  Value<int?> restSeconds,
  Value<String?> clockEntryId,
  Value<int?> clockEndsAt,
  Value<double?> clockWeightKg,
  Value<int?> clockReps,
});

final class $$ActiveWorkoutsTableReferences
    extends BaseReferences<_$AppDatabase, $ActiveWorkoutsTable, ActiveWorkoutRow> {
  $$ActiveWorkoutsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('active_workouts__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager($_db, $_db.sessions).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SessionEntriesTable _currentEntryIdTable(_$AppDatabase db) =>
      db.sessionEntries.createAlias('active_workouts__current_entry_id__session_entries__id');

  $$SessionEntriesTableProcessedTableManager? get currentEntryId {
    final $_column = $_itemColumn<String>('current_entry_id');
    if ($_column == null) return null;
    final manager = $$SessionEntriesTableTableManager(
      $_db,
      $_db.sessionEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currentEntryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $SessionEntriesTable _clockEntryIdTable(_$AppDatabase db) =>
      db.sessionEntries.createAlias('active_workouts__clock_entry_id__session_entries__id');

  $$SessionEntriesTableProcessedTableManager? get clockEntryId {
    final $_column = $_itemColumn<String>('clock_entry_id');
    if ($_column == null) return null;
    final manager = $$SessionEntriesTableTableManager(
      $_db,
      $_db.sessionEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_clockEntryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ActiveWorkoutsTableFilterComposer extends Composer<_$AppDatabase, $ActiveWorkoutsTable> {
  $$ActiveWorkoutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get restEndsAt =>
      $composableBuilder(column: $table.restEndsAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get clockEndsAt =>
      $composableBuilder(column: $table.clockEndsAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get clockWeightKg =>
      $composableBuilder(column: $table.clockWeightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get clockReps =>
      $composableBuilder(column: $table.clockReps, builder: (column) => ColumnFilters(column));

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionEntriesTableFilterComposer get currentEntryId {
    final $$SessionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currentEntryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionEntriesTableFilterComposer get clockEntryId {
    final $$SessionEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clockEntryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableFilterComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActiveWorkoutsTableOrderingComposer extends Composer<_$AppDatabase, $ActiveWorkoutsTable> {
  $$ActiveWorkoutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get restEndsAt =>
      $composableBuilder(column: $table.restEndsAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get restSeconds =>
      $composableBuilder(column: $table.restSeconds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get clockEndsAt =>
      $composableBuilder(column: $table.clockEndsAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get clockWeightKg =>
      $composableBuilder(column: $table.clockWeightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get clockReps =>
      $composableBuilder(column: $table.clockReps, builder: (column) => ColumnOrderings(column));

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionEntriesTableOrderingComposer get currentEntryId {
    final $$SessionEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currentEntryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionEntriesTableOrderingComposer get clockEntryId {
    final $$SessionEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clockEntryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActiveWorkoutsTableAnnotationComposer extends Composer<_$AppDatabase, $ActiveWorkoutsTable> {
  $$ActiveWorkoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get restEndsAt => $composableBuilder(column: $table.restEndsAt, builder: (column) => column);

  GeneratedColumn<int> get restSeconds => $composableBuilder(column: $table.restSeconds, builder: (column) => column);

  GeneratedColumn<int> get clockEndsAt => $composableBuilder(column: $table.clockEndsAt, builder: (column) => column);

  GeneratedColumn<double> get clockWeightKg =>
      $composableBuilder(column: $table.clockWeightKg, builder: (column) => column);

  GeneratedColumn<int> get clockReps => $composableBuilder(column: $table.clockReps, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionEntriesTableAnnotationComposer get currentEntryId {
    final $$SessionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currentEntryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionEntriesTableAnnotationComposer get clockEntryId {
    final $$SessionEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.clockEntryId,
      referencedTable: $db.sessionEntries,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SessionEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActiveWorkoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActiveWorkoutsTable,
          ActiveWorkoutRow,
          $$ActiveWorkoutsTableFilterComposer,
          $$ActiveWorkoutsTableOrderingComposer,
          $$ActiveWorkoutsTableAnnotationComposer,
          $$ActiveWorkoutsTableCreateCompanionBuilder,
          $$ActiveWorkoutsTableUpdateCompanionBuilder,
          (ActiveWorkoutRow, $$ActiveWorkoutsTableReferences),
          ActiveWorkoutRow,
          PrefetchHooks Function({bool sessionId, bool currentEntryId, bool clockEntryId})
        > {
  $$ActiveWorkoutsTableTableManager(_$AppDatabase db, $ActiveWorkoutsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ActiveWorkoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ActiveWorkoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ActiveWorkoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String?> currentEntryId = const Value.absent(),
                Value<int?> restEndsAt = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<String?> clockEntryId = const Value.absent(),
                Value<int?> clockEndsAt = const Value.absent(),
                Value<double?> clockWeightKg = const Value.absent(),
                Value<int?> clockReps = const Value.absent(),
              }) => ActiveWorkoutsCompanion(
                id: id,
                sessionId: sessionId,
                currentEntryId: currentEntryId,
                restEndsAt: restEndsAt,
                restSeconds: restSeconds,
                clockEntryId: clockEntryId,
                clockEndsAt: clockEndsAt,
                clockWeightKg: clockWeightKg,
                clockReps: clockReps,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sessionId,
                Value<String?> currentEntryId = const Value.absent(),
                Value<int?> restEndsAt = const Value.absent(),
                Value<int?> restSeconds = const Value.absent(),
                Value<String?> clockEntryId = const Value.absent(),
                Value<int?> clockEndsAt = const Value.absent(),
                Value<double?> clockWeightKg = const Value.absent(),
                Value<int?> clockReps = const Value.absent(),
              }) => ActiveWorkoutsCompanion.insert(
                id: id,
                sessionId: sessionId,
                currentEntryId: currentEntryId,
                restEndsAt: restEndsAt,
                restSeconds: restSeconds,
                clockEntryId: clockEntryId,
                clockEndsAt: clockEndsAt,
                clockWeightKg: clockWeightKg,
                clockReps: clockReps,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActiveWorkoutsTable, ActiveWorkoutRow>(table),
                  $$ActiveWorkoutsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false, currentEntryId = false, clockEntryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$ActiveWorkoutsTableReferences._sessionIdTable(db),
                        referencedColumn: $$ActiveWorkoutsTableReferences._sessionIdTable(db).id,
                      ) as T;
                    }
                    if (currentEntryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.currentEntryId,
                        referencedTable: $$ActiveWorkoutsTableReferences._currentEntryIdTable(db),
                        referencedColumn: $$ActiveWorkoutsTableReferences._currentEntryIdTable(db).id,
                      ) as T;
                    }
                    if (clockEntryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.clockEntryId,
                        referencedTable: $$ActiveWorkoutsTableReferences._clockEntryIdTable(db),
                        referencedColumn: $$ActiveWorkoutsTableReferences._clockEntryIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ActiveWorkoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActiveWorkoutsTable,
      ActiveWorkoutRow,
      $$ActiveWorkoutsTableFilterComposer,
      $$ActiveWorkoutsTableOrderingComposer,
      $$ActiveWorkoutsTableAnnotationComposer,
      $$ActiveWorkoutsTableCreateCompanionBuilder,
      $$ActiveWorkoutsTableUpdateCompanionBuilder,
      (ActiveWorkoutRow, $$ActiveWorkoutsTableReferences),
      ActiveWorkoutRow,
      PrefetchHooks Function({bool sessionId, bool currentEntryId, bool clockEntryId})
    >;
typedef $$ProfilesTableCreateCompanionBuilder = ProfilesCompanion Function({
  Value<int> id,
  required GlobalGoal globalGoal,
  required PhysiqueTarget physiqueTarget,
  required int updatedAt,
});
typedef $$ProfilesTableUpdateCompanionBuilder = ProfilesCompanion Function({
  Value<int> id,
  Value<GlobalGoal> globalGoal,
  Value<PhysiqueTarget> physiqueTarget,
  Value<int> updatedAt,
});

class $$ProfilesTableFilterComposer extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<GlobalGoal, GlobalGoal, String> get globalGoal =>
      $composableBuilder(column: $table.globalGoal, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<PhysiqueTarget, PhysiqueTarget, String> get physiqueTarget =>
      $composableBuilder(column: $table.physiqueTarget, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ProfilesTableOrderingComposer extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get globalGoal =>
      $composableBuilder(column: $table.globalGoal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get physiqueTarget =>
      $composableBuilder(column: $table.physiqueTarget, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ProfilesTableAnnotationComposer extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GlobalGoal, String> get globalGoal =>
      $composableBuilder(column: $table.globalGoal, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PhysiqueTarget, String> get physiqueTarget =>
      $composableBuilder(column: $table.physiqueTarget, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfilesTable,
          Profile,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (Profile, BaseReferences<_$AppDatabase, $ProfilesTable, Profile>),
          Profile,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$AppDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<GlobalGoal> globalGoal = const Value.absent(),
            Value<PhysiqueTarget> physiqueTarget = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
          }) => ProfilesCompanion(id: id, globalGoal: globalGoal, physiqueTarget: physiqueTarget, updatedAt: updatedAt),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required GlobalGoal globalGoal,
                required PhysiqueTarget physiqueTarget,
                required int updatedAt,
              }) => ProfilesCompanion.insert(
                id: id,
                globalGoal: globalGoal,
                physiqueTarget: physiqueTarget,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfilesTable, Profile>(table),
                  BaseReferences<_$AppDatabase, $ProfilesTable, Profile>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfilesTable,
      Profile,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (Profile, BaseReferences<_$AppDatabase, $ProfilesTable, Profile>),
      Profile,
      PrefetchHooks Function()
    >;
typedef $$PlannedWeeksTableCreateCompanionBuilder = PlannedWeeksCompanion Function({
  required String weekStart,
  required int plannedSessions,
  Value<double?> fluideGoal,
  Value<bool?> isComplete,
  Value<bool> isAssumed,
  Value<int?> goalDoneSets,
  Value<int?> goalTargetSets,
  Value<bool?> isPerfect,
  Value<bool?> weakSpotReached,
  Value<String?> physiqueInBand,
  Value<int> rowid,
});
typedef $$PlannedWeeksTableUpdateCompanionBuilder = PlannedWeeksCompanion Function({
  Value<String> weekStart,
  Value<int> plannedSessions,
  Value<double?> fluideGoal,
  Value<bool?> isComplete,
  Value<bool> isAssumed,
  Value<int?> goalDoneSets,
  Value<int?> goalTargetSets,
  Value<bool?> isPerfect,
  Value<bool?> weakSpotReached,
  Value<String?> physiqueInBand,
  Value<int> rowid,
});

class $$PlannedWeeksTableFilterComposer extends Composer<_$AppDatabase, $PlannedWeeksTable> {
  $$PlannedWeeksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get weekStart =>
      $composableBuilder(column: $table.weekStart, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get plannedSessions =>
      $composableBuilder(column: $table.plannedSessions, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get fluideGoal =>
      $composableBuilder(column: $table.fluideGoal, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isComplete =>
      $composableBuilder(column: $table.isComplete, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isAssumed =>
      $composableBuilder(column: $table.isAssumed, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get goalDoneSets =>
      $composableBuilder(column: $table.goalDoneSets, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get goalTargetSets =>
      $composableBuilder(column: $table.goalTargetSets, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isPerfect =>
      $composableBuilder(column: $table.isPerfect, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get weakSpotReached =>
      $composableBuilder(column: $table.weakSpotReached, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get physiqueInBand =>
      $composableBuilder(column: $table.physiqueInBand, builder: (column) => ColumnFilters(column));
}

class $$PlannedWeeksTableOrderingComposer extends Composer<_$AppDatabase, $PlannedWeeksTable> {
  $$PlannedWeeksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get weekStart =>
      $composableBuilder(column: $table.weekStart, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get plannedSessions =>
      $composableBuilder(column: $table.plannedSessions, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get fluideGoal =>
      $composableBuilder(column: $table.fluideGoal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isComplete =>
      $composableBuilder(column: $table.isComplete, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isAssumed =>
      $composableBuilder(column: $table.isAssumed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get goalDoneSets =>
      $composableBuilder(column: $table.goalDoneSets, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get goalTargetSets =>
      $composableBuilder(column: $table.goalTargetSets, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isPerfect =>
      $composableBuilder(column: $table.isPerfect, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get weakSpotReached =>
      $composableBuilder(column: $table.weakSpotReached, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get physiqueInBand =>
      $composableBuilder(column: $table.physiqueInBand, builder: (column) => ColumnOrderings(column));
}

class $$PlannedWeeksTableAnnotationComposer extends Composer<_$AppDatabase, $PlannedWeeksTable> {
  $$PlannedWeeksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get weekStart => $composableBuilder(column: $table.weekStart, builder: (column) => column);

  GeneratedColumn<int> get plannedSessions =>
      $composableBuilder(column: $table.plannedSessions, builder: (column) => column);

  GeneratedColumn<double> get fluideGoal => $composableBuilder(column: $table.fluideGoal, builder: (column) => column);

  GeneratedColumn<bool> get isComplete => $composableBuilder(column: $table.isComplete, builder: (column) => column);

  GeneratedColumn<bool> get isAssumed => $composableBuilder(column: $table.isAssumed, builder: (column) => column);

  GeneratedColumn<int> get goalDoneSets => $composableBuilder(column: $table.goalDoneSets, builder: (column) => column);

  GeneratedColumn<int> get goalTargetSets =>
      $composableBuilder(column: $table.goalTargetSets, builder: (column) => column);

  GeneratedColumn<bool> get isPerfect => $composableBuilder(column: $table.isPerfect, builder: (column) => column);

  GeneratedColumn<bool> get weakSpotReached =>
      $composableBuilder(column: $table.weakSpotReached, builder: (column) => column);

  GeneratedColumn<String> get physiqueInBand =>
      $composableBuilder(column: $table.physiqueInBand, builder: (column) => column);
}

class $$PlannedWeeksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlannedWeeksTable,
          PlannedWeek,
          $$PlannedWeeksTableFilterComposer,
          $$PlannedWeeksTableOrderingComposer,
          $$PlannedWeeksTableAnnotationComposer,
          $$PlannedWeeksTableCreateCompanionBuilder,
          $$PlannedWeeksTableUpdateCompanionBuilder,
          (PlannedWeek, BaseReferences<_$AppDatabase, $PlannedWeeksTable, PlannedWeek>),
          PlannedWeek,
          PrefetchHooks Function()
        > {
  $$PlannedWeeksTableTableManager(_$AppDatabase db, $PlannedWeeksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlannedWeeksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PlannedWeeksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PlannedWeeksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> weekStart = const Value.absent(),
                Value<int> plannedSessions = const Value.absent(),
                Value<double?> fluideGoal = const Value.absent(),
                Value<bool?> isComplete = const Value.absent(),
                Value<bool> isAssumed = const Value.absent(),
                Value<int?> goalDoneSets = const Value.absent(),
                Value<int?> goalTargetSets = const Value.absent(),
                Value<bool?> isPerfect = const Value.absent(),
                Value<bool?> weakSpotReached = const Value.absent(),
                Value<String?> physiqueInBand = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlannedWeeksCompanion(
                weekStart: weekStart,
                plannedSessions: plannedSessions,
                fluideGoal: fluideGoal,
                isComplete: isComplete,
                isAssumed: isAssumed,
                goalDoneSets: goalDoneSets,
                goalTargetSets: goalTargetSets,
                isPerfect: isPerfect,
                weakSpotReached: weakSpotReached,
                physiqueInBand: physiqueInBand,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String weekStart,
                required int plannedSessions,
                Value<double?> fluideGoal = const Value.absent(),
                Value<bool?> isComplete = const Value.absent(),
                Value<bool> isAssumed = const Value.absent(),
                Value<int?> goalDoneSets = const Value.absent(),
                Value<int?> goalTargetSets = const Value.absent(),
                Value<bool?> isPerfect = const Value.absent(),
                Value<bool?> weakSpotReached = const Value.absent(),
                Value<String?> physiqueInBand = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlannedWeeksCompanion.insert(
                weekStart: weekStart,
                plannedSessions: plannedSessions,
                fluideGoal: fluideGoal,
                isComplete: isComplete,
                isAssumed: isAssumed,
                goalDoneSets: goalDoneSets,
                goalTargetSets: goalTargetSets,
                isPerfect: isPerfect,
                weakSpotReached: weakSpotReached,
                physiqueInBand: physiqueInBand,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlannedWeeksTable, PlannedWeek>(table),
                  BaseReferences<_$AppDatabase, $PlannedWeeksTable, PlannedWeek>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlannedWeeksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlannedWeeksTable,
      PlannedWeek,
      $$PlannedWeeksTableFilterComposer,
      $$PlannedWeeksTableOrderingComposer,
      $$PlannedWeeksTableAnnotationComposer,
      $$PlannedWeeksTableCreateCompanionBuilder,
      $$PlannedWeeksTableUpdateCompanionBuilder,
      (PlannedWeek, BaseReferences<_$AppDatabase, $PlannedWeeksTable, PlannedWeek>),
      PlannedWeek,
      PrefetchHooks Function()
    >;
typedef $$SeenExplanationsTableCreateCompanionBuilder = SeenExplanationsCompanion Function({
  required String key,
  required int seenAt,
  Value<int> rowid,
});
typedef $$SeenExplanationsTableUpdateCompanionBuilder = SeenExplanationsCompanion Function({
  Value<String> key,
  Value<int> seenAt,
  Value<int> rowid,
});

class $$SeenExplanationsTableFilterComposer extends Composer<_$AppDatabase, $SeenExplanationsTable> {
  $$SeenExplanationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => ColumnFilters(column));
}

class $$SeenExplanationsTableOrderingComposer extends Composer<_$AppDatabase, $SeenExplanationsTable> {
  $$SeenExplanationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => ColumnOrderings(column));
}

class $$SeenExplanationsTableAnnotationComposer extends Composer<_$AppDatabase, $SeenExplanationsTable> {
  $$SeenExplanationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<int> get seenAt => $composableBuilder(column: $table.seenAt, builder: (column) => column);
}

class $$SeenExplanationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SeenExplanationsTable,
          SeenExplanation,
          $$SeenExplanationsTableFilterComposer,
          $$SeenExplanationsTableOrderingComposer,
          $$SeenExplanationsTableAnnotationComposer,
          $$SeenExplanationsTableCreateCompanionBuilder,
          $$SeenExplanationsTableUpdateCompanionBuilder,
          (SeenExplanation, BaseReferences<_$AppDatabase, $SeenExplanationsTable, SeenExplanation>),
          SeenExplanation,
          PrefetchHooks Function()
        > {
  $$SeenExplanationsTableTableManager(_$AppDatabase db, $SeenExplanationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SeenExplanationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SeenExplanationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SeenExplanationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<int> seenAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SeenExplanationsCompanion(key: key, seenAt: seenAt, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required int seenAt,
            Value<int> rowid = const Value.absent(),
          }) => SeenExplanationsCompanion.insert(key: key, seenAt: seenAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SeenExplanationsTable, SeenExplanation>(table),
                  BaseReferences<_$AppDatabase, $SeenExplanationsTable, SeenExplanation>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SeenExplanationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SeenExplanationsTable,
      SeenExplanation,
      $$SeenExplanationsTableFilterComposer,
      $$SeenExplanationsTableOrderingComposer,
      $$SeenExplanationsTableAnnotationComposer,
      $$SeenExplanationsTableCreateCompanionBuilder,
      $$SeenExplanationsTableUpdateCompanionBuilder,
      (SeenExplanation, BaseReferences<_$AppDatabase, $SeenExplanationsTable, SeenExplanation>),
      SeenExplanation,
      PrefetchHooks Function()
    >;
typedef $$OriginalMuscleTargetsTableCreateCompanionBuilder = OriginalMuscleTargetsCompanion Function({
  required Muscle muscle,
  required int targetSets,
  Value<int> rowid,
});
typedef $$OriginalMuscleTargetsTableUpdateCompanionBuilder = OriginalMuscleTargetsCompanion Function({
  Value<Muscle> muscle,
  Value<int> targetSets,
  Value<int> rowid,
});

class $$OriginalMuscleTargetsTableFilterComposer extends Composer<_$AppDatabase, $OriginalMuscleTargetsTable> {
  $$OriginalMuscleTargetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<Muscle, Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get targetSets =>
      $composableBuilder(column: $table.targetSets, builder: (column) => ColumnFilters(column));
}

class $$OriginalMuscleTargetsTableOrderingComposer extends Composer<_$AppDatabase, $OriginalMuscleTargetsTable> {
  $$OriginalMuscleTargetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get targetSets =>
      $composableBuilder(column: $table.targetSets, builder: (column) => ColumnOrderings(column));
}

class $$OriginalMuscleTargetsTableAnnotationComposer extends Composer<_$AppDatabase, $OriginalMuscleTargetsTable> {
  $$OriginalMuscleTargetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => column);

  GeneratedColumn<int> get targetSets => $composableBuilder(column: $table.targetSets, builder: (column) => column);
}

class $$OriginalMuscleTargetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OriginalMuscleTargetsTable,
          OriginalMuscleTarget,
          $$OriginalMuscleTargetsTableFilterComposer,
          $$OriginalMuscleTargetsTableOrderingComposer,
          $$OriginalMuscleTargetsTableAnnotationComposer,
          $$OriginalMuscleTargetsTableCreateCompanionBuilder,
          $$OriginalMuscleTargetsTableUpdateCompanionBuilder,
          (OriginalMuscleTarget, BaseReferences<_$AppDatabase, $OriginalMuscleTargetsTable, OriginalMuscleTarget>),
          OriginalMuscleTarget,
          PrefetchHooks Function()
        > {
  $$OriginalMuscleTargetsTableTableManager(_$AppDatabase db, $OriginalMuscleTargetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$OriginalMuscleTargetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$OriginalMuscleTargetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$OriginalMuscleTargetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<Muscle> muscle = const Value.absent(),
            Value<int> targetSets = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => OriginalMuscleTargetsCompanion(muscle: muscle, targetSets: targetSets, rowid: rowid),
          createCompanionCallback: ({
            required Muscle muscle,
            required int targetSets,
            Value<int> rowid = const Value.absent(),
          }) => OriginalMuscleTargetsCompanion.insert(muscle: muscle, targetSets: targetSets, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OriginalMuscleTargetsTable, OriginalMuscleTarget>(table),
                  BaseReferences<_$AppDatabase, $OriginalMuscleTargetsTable, OriginalMuscleTarget>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OriginalMuscleTargetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OriginalMuscleTargetsTable,
      OriginalMuscleTarget,
      $$OriginalMuscleTargetsTableFilterComposer,
      $$OriginalMuscleTargetsTableOrderingComposer,
      $$OriginalMuscleTargetsTableAnnotationComposer,
      $$OriginalMuscleTargetsTableCreateCompanionBuilder,
      $$OriginalMuscleTargetsTableUpdateCompanionBuilder,
      (OriginalMuscleTarget, BaseReferences<_$AppDatabase, $OriginalMuscleTargetsTable, OriginalMuscleTarget>),
      OriginalMuscleTarget,
      PrefetchHooks Function()
    >;
typedef $$BlocksTableCreateCompanionBuilder = BlocksCompanion Function({
  required String startWeek,
  Value<String?> deloadWeek,
  Value<int> rowid,
});
typedef $$BlocksTableUpdateCompanionBuilder = BlocksCompanion Function({
  Value<String> startWeek,
  Value<String?> deloadWeek,
  Value<int> rowid,
});

class $$BlocksTableFilterComposer extends Composer<_$AppDatabase, $BlocksTable> {
  $$BlocksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deloadWeek =>
      $composableBuilder(column: $table.deloadWeek, builder: (column) => ColumnFilters(column));
}

class $$BlocksTableOrderingComposer extends Composer<_$AppDatabase, $BlocksTable> {
  $$BlocksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deloadWeek =>
      $composableBuilder(column: $table.deloadWeek, builder: (column) => ColumnOrderings(column));
}

class $$BlocksTableAnnotationComposer extends Composer<_$AppDatabase, $BlocksTable> {
  $$BlocksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get startWeek => $composableBuilder(column: $table.startWeek, builder: (column) => column);

  GeneratedColumn<String> get deloadWeek => $composableBuilder(column: $table.deloadWeek, builder: (column) => column);
}

class $$BlocksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BlocksTable,
          Block,
          $$BlocksTableFilterComposer,
          $$BlocksTableOrderingComposer,
          $$BlocksTableAnnotationComposer,
          $$BlocksTableCreateCompanionBuilder,
          $$BlocksTableUpdateCompanionBuilder,
          (Block, BaseReferences<_$AppDatabase, $BlocksTable, Block>),
          Block,
          PrefetchHooks Function()
        > {
  $$BlocksTableTableManager(_$AppDatabase db, $BlocksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BlocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BlocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BlocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> startWeek = const Value.absent(),
            Value<String?> deloadWeek = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => BlocksCompanion(startWeek: startWeek, deloadWeek: deloadWeek, rowid: rowid),
          createCompanionCallback: ({
            required String startWeek,
            Value<String?> deloadWeek = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => BlocksCompanion.insert(startWeek: startWeek, deloadWeek: deloadWeek, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BlocksTable, Block>(table),
                  BaseReferences<_$AppDatabase, $BlocksTable, Block>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BlocksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BlocksTable,
      Block,
      $$BlocksTableFilterComposer,
      $$BlocksTableOrderingComposer,
      $$BlocksTableAnnotationComposer,
      $$BlocksTableCreateCompanionBuilder,
      $$BlocksTableUpdateCompanionBuilder,
      (Block, BaseReferences<_$AppDatabase, $BlocksTable, Block>),
      Block,
      PrefetchHooks Function()
    >;
typedef $$BlockReviewsTableCreateCompanionBuilder = BlockReviewsCompanion Function({
  required String startWeek,
  required int openedAt,
  Value<int> rowid,
});
typedef $$BlockReviewsTableUpdateCompanionBuilder = BlockReviewsCompanion Function({
  Value<String> startWeek,
  Value<int> openedAt,
  Value<int> rowid,
});

class $$BlockReviewsTableFilterComposer extends Composer<_$AppDatabase, $BlockReviewsTable> {
  $$BlockReviewsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => ColumnFilters(column));
}

class $$BlockReviewsTableOrderingComposer extends Composer<_$AppDatabase, $BlockReviewsTable> {
  $$BlockReviewsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => ColumnOrderings(column));
}

class $$BlockReviewsTableAnnotationComposer extends Composer<_$AppDatabase, $BlockReviewsTable> {
  $$BlockReviewsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get startWeek => $composableBuilder(column: $table.startWeek, builder: (column) => column);

  GeneratedColumn<int> get openedAt => $composableBuilder(column: $table.openedAt, builder: (column) => column);
}

class $$BlockReviewsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BlockReviewsTable,
          BlockReviewRow,
          $$BlockReviewsTableFilterComposer,
          $$BlockReviewsTableOrderingComposer,
          $$BlockReviewsTableAnnotationComposer,
          $$BlockReviewsTableCreateCompanionBuilder,
          $$BlockReviewsTableUpdateCompanionBuilder,
          (BlockReviewRow, BaseReferences<_$AppDatabase, $BlockReviewsTable, BlockReviewRow>),
          BlockReviewRow,
          PrefetchHooks Function()
        > {
  $$BlockReviewsTableTableManager(_$AppDatabase db, $BlockReviewsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BlockReviewsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BlockReviewsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BlockReviewsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> startWeek = const Value.absent(),
            Value<int> openedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => BlockReviewsCompanion(startWeek: startWeek, openedAt: openedAt, rowid: rowid),
          createCompanionCallback: ({
            required String startWeek,
            required int openedAt,
            Value<int> rowid = const Value.absent(),
          }) => BlockReviewsCompanion.insert(startWeek: startWeek, openedAt: openedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BlockReviewsTable, BlockReviewRow>(table),
                  BaseReferences<_$AppDatabase, $BlockReviewsTable, BlockReviewRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BlockReviewsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BlockReviewsTable,
      BlockReviewRow,
      $$BlockReviewsTableFilterComposer,
      $$BlockReviewsTableOrderingComposer,
      $$BlockReviewsTableAnnotationComposer,
      $$BlockReviewsTableCreateCompanionBuilder,
      $$BlockReviewsTableUpdateCompanionBuilder,
      (BlockReviewRow, BaseReferences<_$AppDatabase, $BlockReviewsTable, BlockReviewRow>),
      BlockReviewRow,
      PrefetchHooks Function()
    >;
typedef $$BlockAdjustmentsTableCreateCompanionBuilder = BlockAdjustmentsCompanion Function({
  required String startWeek,
  required String templateItemId,
  required String exerciseId,
  required Muscle muscle,
  required int setsFrom,
  required int setsTo,
  required bool isAccepted,
  required String appliesOn,
  Value<int?> appliedAt,
  Value<int?> droppedAt,
  Value<int> rowid,
});
typedef $$BlockAdjustmentsTableUpdateCompanionBuilder = BlockAdjustmentsCompanion Function({
  Value<String> startWeek,
  Value<String> templateItemId,
  Value<String> exerciseId,
  Value<Muscle> muscle,
  Value<int> setsFrom,
  Value<int> setsTo,
  Value<bool> isAccepted,
  Value<String> appliesOn,
  Value<int?> appliedAt,
  Value<int?> droppedAt,
  Value<int> rowid,
});

final class $$BlockAdjustmentsTableReferences
    extends BaseReferences<_$AppDatabase, $BlockAdjustmentsTable, BlockAdjustmentRow> {
  $$BlockAdjustmentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TemplateItemsTable _templateItemIdTable(_$AppDatabase db) =>
      db.templateItems.createAlias('block_adjustments__template_item_id__template_items__id');

  $$TemplateItemsTableProcessedTableManager get templateItemId {
    final $_column = $_itemColumn<String>('template_item_id')!;

    final manager = $$TemplateItemsTableTableManager($_db, $_db.templateItems).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_templateItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$BlockAdjustmentsTableFilterComposer extends Composer<_$AppDatabase, $BlockAdjustmentsTable> {
  $$BlockAdjustmentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Muscle, Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get setsFrom =>
      $composableBuilder(column: $table.setsFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get setsTo =>
      $composableBuilder(column: $table.setsTo, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isAccepted =>
      $composableBuilder(column: $table.isAccepted, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get appliesOn =>
      $composableBuilder(column: $table.appliesOn, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get droppedAt =>
      $composableBuilder(column: $table.droppedAt, builder: (column) => ColumnFilters(column));

  $$TemplateItemsTableFilterComposer get templateItemId {
    final $$TemplateItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateItemId,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableFilterComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BlockAdjustmentsTableOrderingComposer extends Composer<_$AppDatabase, $BlockAdjustmentsTable> {
  $$BlockAdjustmentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get exerciseId =>
      $composableBuilder(column: $table.exerciseId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get setsFrom =>
      $composableBuilder(column: $table.setsFrom, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get setsTo =>
      $composableBuilder(column: $table.setsTo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isAccepted =>
      $composableBuilder(column: $table.isAccepted, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get appliesOn =>
      $composableBuilder(column: $table.appliesOn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get droppedAt =>
      $composableBuilder(column: $table.droppedAt, builder: (column) => ColumnOrderings(column));

  $$TemplateItemsTableOrderingComposer get templateItemId {
    final $$TemplateItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateItemId,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableOrderingComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BlockAdjustmentsTableAnnotationComposer extends Composer<_$AppDatabase, $BlockAdjustmentsTable> {
  $$BlockAdjustmentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get startWeek => $composableBuilder(column: $table.startWeek, builder: (column) => column);

  GeneratedColumn<String> get exerciseId => $composableBuilder(column: $table.exerciseId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Muscle, String> get muscle =>
      $composableBuilder(column: $table.muscle, builder: (column) => column);

  GeneratedColumn<int> get setsFrom => $composableBuilder(column: $table.setsFrom, builder: (column) => column);

  GeneratedColumn<int> get setsTo => $composableBuilder(column: $table.setsTo, builder: (column) => column);

  GeneratedColumn<bool> get isAccepted => $composableBuilder(column: $table.isAccepted, builder: (column) => column);

  GeneratedColumn<String> get appliesOn => $composableBuilder(column: $table.appliesOn, builder: (column) => column);

  GeneratedColumn<int> get appliedAt => $composableBuilder(column: $table.appliedAt, builder: (column) => column);

  GeneratedColumn<int> get droppedAt => $composableBuilder(column: $table.droppedAt, builder: (column) => column);

  $$TemplateItemsTableAnnotationComposer get templateItemId {
    final $$TemplateItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.templateItemId,
      referencedTable: $db.templateItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TemplateItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.templateItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BlockAdjustmentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BlockAdjustmentsTable,
          BlockAdjustmentRow,
          $$BlockAdjustmentsTableFilterComposer,
          $$BlockAdjustmentsTableOrderingComposer,
          $$BlockAdjustmentsTableAnnotationComposer,
          $$BlockAdjustmentsTableCreateCompanionBuilder,
          $$BlockAdjustmentsTableUpdateCompanionBuilder,
          (BlockAdjustmentRow, $$BlockAdjustmentsTableReferences),
          BlockAdjustmentRow,
          PrefetchHooks Function({bool templateItemId})
        > {
  $$BlockAdjustmentsTableTableManager(_$AppDatabase db, $BlockAdjustmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BlockAdjustmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BlockAdjustmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BlockAdjustmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> startWeek = const Value.absent(),
                Value<String> templateItemId = const Value.absent(),
                Value<String> exerciseId = const Value.absent(),
                Value<Muscle> muscle = const Value.absent(),
                Value<int> setsFrom = const Value.absent(),
                Value<int> setsTo = const Value.absent(),
                Value<bool> isAccepted = const Value.absent(),
                Value<String> appliesOn = const Value.absent(),
                Value<int?> appliedAt = const Value.absent(),
                Value<int?> droppedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BlockAdjustmentsCompanion(
                startWeek: startWeek,
                templateItemId: templateItemId,
                exerciseId: exerciseId,
                muscle: muscle,
                setsFrom: setsFrom,
                setsTo: setsTo,
                isAccepted: isAccepted,
                appliesOn: appliesOn,
                appliedAt: appliedAt,
                droppedAt: droppedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String startWeek,
                required String templateItemId,
                required String exerciseId,
                required Muscle muscle,
                required int setsFrom,
                required int setsTo,
                required bool isAccepted,
                required String appliesOn,
                Value<int?> appliedAt = const Value.absent(),
                Value<int?> droppedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BlockAdjustmentsCompanion.insert(
                startWeek: startWeek,
                templateItemId: templateItemId,
                exerciseId: exerciseId,
                muscle: muscle,
                setsFrom: setsFrom,
                setsTo: setsTo,
                isAccepted: isAccepted,
                appliesOn: appliesOn,
                appliedAt: appliedAt,
                droppedAt: droppedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BlockAdjustmentsTable, BlockAdjustmentRow>(table),
                  $$BlockAdjustmentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({templateItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (templateItemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.templateItemId,
                        referencedTable: $$BlockAdjustmentsTableReferences._templateItemIdTable(db),
                        referencedColumn: $$BlockAdjustmentsTableReferences._templateItemIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BlockAdjustmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BlockAdjustmentsTable,
      BlockAdjustmentRow,
      $$BlockAdjustmentsTableFilterComposer,
      $$BlockAdjustmentsTableOrderingComposer,
      $$BlockAdjustmentsTableAnnotationComposer,
      $$BlockAdjustmentsTableCreateCompanionBuilder,
      $$BlockAdjustmentsTableUpdateCompanionBuilder,
      (BlockAdjustmentRow, $$BlockAdjustmentsTableReferences),
      BlockAdjustmentRow,
      PrefetchHooks Function({bool templateItemId})
    >;
typedef $$BadgeSettingsTableCreateCompanionBuilder = BadgeSettingsCompanion Function({
  Value<int> id,
  required String sinceWeek,
});
typedef $$BadgeSettingsTableUpdateCompanionBuilder = BadgeSettingsCompanion Function({
  Value<int> id,
  Value<String> sinceWeek,
});

class $$BadgeSettingsTableFilterComposer extends Composer<_$AppDatabase, $BadgeSettingsTable> {
  $$BadgeSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sinceWeek =>
      $composableBuilder(column: $table.sinceWeek, builder: (column) => ColumnFilters(column));
}

class $$BadgeSettingsTableOrderingComposer extends Composer<_$AppDatabase, $BadgeSettingsTable> {
  $$BadgeSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sinceWeek =>
      $composableBuilder(column: $table.sinceWeek, builder: (column) => ColumnOrderings(column));
}

class $$BadgeSettingsTableAnnotationComposer extends Composer<_$AppDatabase, $BadgeSettingsTable> {
  $$BadgeSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sinceWeek => $composableBuilder(column: $table.sinceWeek, builder: (column) => column);
}

class $$BadgeSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BadgeSettingsTable,
          BadgeSetting,
          $$BadgeSettingsTableFilterComposer,
          $$BadgeSettingsTableOrderingComposer,
          $$BadgeSettingsTableAnnotationComposer,
          $$BadgeSettingsTableCreateCompanionBuilder,
          $$BadgeSettingsTableUpdateCompanionBuilder,
          (BadgeSetting, BaseReferences<_$AppDatabase, $BadgeSettingsTable, BadgeSetting>),
          BadgeSetting,
          PrefetchHooks Function()
        > {
  $$BadgeSettingsTableTableManager(_$AppDatabase db, $BadgeSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BadgeSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BadgeSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BadgeSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> sinceWeek = const Value.absent(),
          }) => BadgeSettingsCompanion(id: id, sinceWeek: sinceWeek),
          createCompanionCallback: ({Value<int> id = const Value.absent(), required String sinceWeek}) =>
              BadgeSettingsCompanion.insert(id: id, sinceWeek: sinceWeek),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BadgeSettingsTable, BadgeSetting>(table),
                  BaseReferences<_$AppDatabase, $BadgeSettingsTable, BadgeSetting>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BadgeSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BadgeSettingsTable,
      BadgeSetting,
      $$BadgeSettingsTableFilterComposer,
      $$BadgeSettingsTableOrderingComposer,
      $$BadgeSettingsTableAnnotationComposer,
      $$BadgeSettingsTableCreateCompanionBuilder,
      $$BadgeSettingsTableUpdateCompanionBuilder,
      (BadgeSetting, BaseReferences<_$AppDatabase, $BadgeSettingsTable, BadgeSetting>),
      BadgeSetting,
      PrefetchHooks Function()
    >;
typedef $$BadgeAnnouncementsTableCreateCompanionBuilder = BadgeAnnouncementsCompanion Function({
  required String family,
  required int level,
  required int announcedAt,
  Value<int> rowid,
});
typedef $$BadgeAnnouncementsTableUpdateCompanionBuilder = BadgeAnnouncementsCompanion Function({
  Value<String> family,
  Value<int> level,
  Value<int> announcedAt,
  Value<int> rowid,
});

class $$BadgeAnnouncementsTableFilterComposer extends Composer<_$AppDatabase, $BadgeAnnouncementsTable> {
  $$BadgeAnnouncementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get family =>
      $composableBuilder(column: $table.family, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get level => $composableBuilder(column: $table.level, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get announcedAt =>
      $composableBuilder(column: $table.announcedAt, builder: (column) => ColumnFilters(column));
}

class $$BadgeAnnouncementsTableOrderingComposer extends Composer<_$AppDatabase, $BadgeAnnouncementsTable> {
  $$BadgeAnnouncementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get family =>
      $composableBuilder(column: $table.family, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get announcedAt =>
      $composableBuilder(column: $table.announcedAt, builder: (column) => ColumnOrderings(column));
}

class $$BadgeAnnouncementsTableAnnotationComposer extends Composer<_$AppDatabase, $BadgeAnnouncementsTable> {
  $$BadgeAnnouncementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get family => $composableBuilder(column: $table.family, builder: (column) => column);

  GeneratedColumn<int> get level => $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<int> get announcedAt => $composableBuilder(column: $table.announcedAt, builder: (column) => column);
}

class $$BadgeAnnouncementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BadgeAnnouncementsTable,
          BadgeAnnouncement,
          $$BadgeAnnouncementsTableFilterComposer,
          $$BadgeAnnouncementsTableOrderingComposer,
          $$BadgeAnnouncementsTableAnnotationComposer,
          $$BadgeAnnouncementsTableCreateCompanionBuilder,
          $$BadgeAnnouncementsTableUpdateCompanionBuilder,
          (BadgeAnnouncement, BaseReferences<_$AppDatabase, $BadgeAnnouncementsTable, BadgeAnnouncement>),
          BadgeAnnouncement,
          PrefetchHooks Function()
        > {
  $$BadgeAnnouncementsTableTableManager(_$AppDatabase db, $BadgeAnnouncementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BadgeAnnouncementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BadgeAnnouncementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BadgeAnnouncementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> family = const Value.absent(),
            Value<int> level = const Value.absent(),
            Value<int> announcedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => BadgeAnnouncementsCompanion(family: family, level: level, announcedAt: announcedAt, rowid: rowid),
          createCompanionCallback:
              ({
                required String family,
                required int level,
                required int announcedAt,
                Value<int> rowid = const Value.absent(),
              }) => BadgeAnnouncementsCompanion.insert(
                family: family,
                level: level,
                announcedAt: announcedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BadgeAnnouncementsTable, BadgeAnnouncement>(table),
                  BaseReferences<_$AppDatabase, $BadgeAnnouncementsTable, BadgeAnnouncement>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BadgeAnnouncementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BadgeAnnouncementsTable,
      BadgeAnnouncement,
      $$BadgeAnnouncementsTableFilterComposer,
      $$BadgeAnnouncementsTableOrderingComposer,
      $$BadgeAnnouncementsTableAnnotationComposer,
      $$BadgeAnnouncementsTableCreateCompanionBuilder,
      $$BadgeAnnouncementsTableUpdateCompanionBuilder,
      (BadgeAnnouncement, BaseReferences<_$AppDatabase, $BadgeAnnouncementsTable, BadgeAnnouncement>),
      BadgeAnnouncement,
      PrefetchHooks Function()
    >;
typedef $$BlockResultsTableCreateCompanionBuilder = BlockResultsCompanion Function({
  required String startWeek,
  Value<bool?> isMaintainHeld,
  required int measuredAt,
  Value<int> rowid,
});
typedef $$BlockResultsTableUpdateCompanionBuilder = BlockResultsCompanion Function({
  Value<String> startWeek,
  Value<bool?> isMaintainHeld,
  Value<int> measuredAt,
  Value<int> rowid,
});

class $$BlockResultsTableFilterComposer extends Composer<_$AppDatabase, $BlockResultsTable> {
  $$BlockResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isMaintainHeld =>
      $composableBuilder(column: $table.isMaintainHeld, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get measuredAt =>
      $composableBuilder(column: $table.measuredAt, builder: (column) => ColumnFilters(column));
}

class $$BlockResultsTableOrderingComposer extends Composer<_$AppDatabase, $BlockResultsTable> {
  $$BlockResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get startWeek =>
      $composableBuilder(column: $table.startWeek, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isMaintainHeld =>
      $composableBuilder(column: $table.isMaintainHeld, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get measuredAt =>
      $composableBuilder(column: $table.measuredAt, builder: (column) => ColumnOrderings(column));
}

class $$BlockResultsTableAnnotationComposer extends Composer<_$AppDatabase, $BlockResultsTable> {
  $$BlockResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get startWeek => $composableBuilder(column: $table.startWeek, builder: (column) => column);

  GeneratedColumn<bool> get isMaintainHeld =>
      $composableBuilder(column: $table.isMaintainHeld, builder: (column) => column);

  GeneratedColumn<int> get measuredAt => $composableBuilder(column: $table.measuredAt, builder: (column) => column);
}

class $$BlockResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BlockResultsTable,
          BlockResult,
          $$BlockResultsTableFilterComposer,
          $$BlockResultsTableOrderingComposer,
          $$BlockResultsTableAnnotationComposer,
          $$BlockResultsTableCreateCompanionBuilder,
          $$BlockResultsTableUpdateCompanionBuilder,
          (BlockResult, BaseReferences<_$AppDatabase, $BlockResultsTable, BlockResult>),
          BlockResult,
          PrefetchHooks Function()
        > {
  $$BlockResultsTableTableManager(_$AppDatabase db, $BlockResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BlockResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BlockResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BlockResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> startWeek = const Value.absent(),
                Value<bool?> isMaintainHeld = const Value.absent(),
                Value<int> measuredAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BlockResultsCompanion(
                startWeek: startWeek,
                isMaintainHeld: isMaintainHeld,
                measuredAt: measuredAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String startWeek,
                Value<bool?> isMaintainHeld = const Value.absent(),
                required int measuredAt,
                Value<int> rowid = const Value.absent(),
              }) => BlockResultsCompanion.insert(
                startWeek: startWeek,
                isMaintainHeld: isMaintainHeld,
                measuredAt: measuredAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BlockResultsTable, BlockResult>(table),
                  BaseReferences<_$AppDatabase, $BlockResultsTable, BlockResult>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BlockResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BlockResultsTable,
      BlockResult,
      $$BlockResultsTableFilterComposer,
      $$BlockResultsTableOrderingComposer,
      $$BlockResultsTableAnnotationComposer,
      $$BlockResultsTableCreateCompanionBuilder,
      $$BlockResultsTableUpdateCompanionBuilder,
      (BlockResult, BaseReferences<_$AppDatabase, $BlockResultsTable, BlockResult>),
      BlockResult,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CircuitsTableTableManager get circuits => $$CircuitsTableTableManager(_db, _db.circuits);
  $$MuscleSettingsTableTableManager get muscleSettings => $$MuscleSettingsTableTableManager(_db, _db.muscleSettings);
  $$WeekSettingsTableTableManager get weekSettings => $$WeekSettingsTableTableManager(_db, _db.weekSettings);
  $$PlacesTableTableManager get places => $$PlacesTableTableManager(_db, _db.places);
  $$ExerciseSettingsTableTableManager get exerciseSettings =>
      $$ExerciseSettingsTableTableManager(_db, _db.exerciseSettings);
  $$ProgramsTableTableManager get programs => $$ProgramsTableTableManager(_db, _db.programs);
  $$SessionTemplatesTableTableManager get sessionTemplates =>
      $$SessionTemplatesTableTableManager(_db, _db.sessionTemplates);
  $$ProgramWeekDaysTableTableManager get programWeekDays =>
      $$ProgramWeekDaysTableTableManager(_db, _db.programWeekDays);
  $$TemplateItemsTableTableManager get templateItems => $$TemplateItemsTableTableManager(_db, _db.templateItems);
  $$SessionsTableTableManager get sessions => $$SessionsTableTableManager(_db, _db.sessions);
  $$SessionEntriesTableTableManager get sessionEntries => $$SessionEntriesTableTableManager(_db, _db.sessionEntries);
  $$WorkoutSetsTableTableManager get workoutSets => $$WorkoutSetsTableTableManager(_db, _db.workoutSets);
  $$ActiveWorkoutsTableTableManager get activeWorkouts => $$ActiveWorkoutsTableTableManager(_db, _db.activeWorkouts);
  $$ProfilesTableTableManager get profiles => $$ProfilesTableTableManager(_db, _db.profiles);
  $$PlannedWeeksTableTableManager get plannedWeeks => $$PlannedWeeksTableTableManager(_db, _db.plannedWeeks);
  $$SeenExplanationsTableTableManager get seenExplanations =>
      $$SeenExplanationsTableTableManager(_db, _db.seenExplanations);
  $$OriginalMuscleTargetsTableTableManager get originalMuscleTargets =>
      $$OriginalMuscleTargetsTableTableManager(_db, _db.originalMuscleTargets);
  $$BlocksTableTableManager get blocks => $$BlocksTableTableManager(_db, _db.blocks);
  $$BlockReviewsTableTableManager get blockReviews => $$BlockReviewsTableTableManager(_db, _db.blockReviews);
  $$BlockAdjustmentsTableTableManager get blockAdjustments =>
      $$BlockAdjustmentsTableTableManager(_db, _db.blockAdjustments);
  $$BadgeSettingsTableTableManager get badgeSettings => $$BadgeSettingsTableTableManager(_db, _db.badgeSettings);
  $$BadgeAnnouncementsTableTableManager get badgeAnnouncements =>
      $$BadgeAnnouncementsTableTableManager(_db, _db.badgeAnnouncements);
  $$BlockResultsTableTableManager get blockResults => $$BlockResultsTableTableManager(_db, _db.blockResults);
}
