// Tables de la base locale (AD-1). Noms anglais en snake_case ; ids en UUID v4 créés sur le téléphone ;
// instants en millisecondes UTC (colonnes `_at`). Les exercices sont cités par leur id de catalogue (AD-9) :
// le catalogue est un fichier de l'app, pas une table.

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import 'converters.dart';

/// Réglages Fluide d'un muscle : statut, cible de séries par semaine, objectif, circuit qui le travaille.
class MuscleSettings extends Table {
  TextColumn get muscle => text().map(const EnumKeyConverter(Muscle.values))();
  TextColumn get status => text().map(const EnumKeyConverter(MuscleStatus.values))();
  IntColumn get targetSets => integer()();
  TextColumn get goal => text().map(const EnumKeyConverter(TrainingGoal.values))();
  TextColumn get circuitId => text().nullable().references(Circuits, #id)();

  @override
  Set<Column> get primaryKey => {muscle};
}

/// Ta semaine : une seule ligne (id 1).
class WeekSettings extends Table {
  IntColumn get id => integer()();
  IntColumn get sessionsPerWeek => integer()();
  IntColumn get minutesPerSession => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// Profil : objectif global et physique visé (E01-REQ-02, 03). Une seule ligne (id 1).
class Profiles extends Table {
  IntColumn get id => integer()();
  TextColumn get globalGoal => text().map(const EnumKeyConverter(GlobalGoal.values))();
  TextColumn get physiqueTarget => text().map(const EnumKeyConverter(PhysiqueTarget.values))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// Séances prévues par Ta semaine, semaine par semaine (E01-REQ-24.1, OKR-1).
/// Une semaine est désignée par son lundi, jour local `AAAA-MM-JJ` (AD-5).
class PlannedWeeks extends Table {
  TextColumn get weekStart => text()();
  IntColumn get plannedSessions => integer()();

  @override
  Set<Column> get primaryKey => {weekStart};
}

/// Lieu d'entraînement : matériel par famille et charges disponibles (`null` : sans limite).
class Places extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text().map(const EnumKeyConverter(PlaceKind.values)).unique()();
  TextColumn get equipmentFamilies => text().map(const EquipmentListConverter())();
  TextColumn get dumbbellsKg => text().nullable().map(const DoubleListConverter())();
  TextColumn get kettlebellsKg => text().nullable().map(const DoubleListConverter())();
  RealColumn get barbellMaxKg => real().nullable()();
  TextColumn get extras => text().map(const StringListConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Ce que l'utilisateur règle sur un exercice du catalogue. Une ligne seulement s'il s'écarte des défauts.
class ExerciseSettings extends Table {
  TextColumn get exerciseId => text()();
  TextColumn get preference =>
      text().map(const EnumKeyConverter(Preference.values)).withDefault(Constant(Preference.neutral.key))();
  BoolColumn get isAbsentAtGym => boolean().withDefault(const Constant(false))();

  /// Poulie démultipliée : la charge réelle vaut la charge affichée × ce rapport. `null` : 1.
  RealColumn get pulleyRatio => real().nullable()();
  IntColumn get stackFromLbs => integer().nullable()();
  IntColumn get stackStepLbs => integer().nullable()();

  /// Matériel choisi par l'utilisateur à la place de celui du catalogue (`null` : celui du catalogue).
  /// Les charges de référence de l'exercice sont exprimées pour ce matériel.
  TextColumn get equipment => text().nullable().map(const EnumKeyConverter(Equipment.values))();

  @override
  Set<Column> get primaryKey => {exerciseId};
}

/// Circuit : Tabata d'exercices variés (mouvements en texte) ou melting pot, qui compte pour un muscle.
class Circuits extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get muscle => text().map(const EnumKeyConverter(Muscle.values))();
  TextColumn get equipment => text().map(const EnumKeyConverter(Equipment.values))();
  TextColumn get moves => text().map(const StringListConverter())();
  IntColumn get rounds => integer().nullable()();
  IntColumn get workSeconds => integer().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  IntColumn get reps => integer().nullable()();
  RealColumn get weightKg => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Programs extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isActive => boolean()();
  IntColumn get createdAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Semaine type d'un programme : un jour (0 = lundi) reçoit une séance type.
class ProgramWeekDays extends Table {
  TextColumn get programId => text().references(Programs, #id, onDelete: KeyAction.cascade)();
  IntColumn get weekday => integer()();
  TextColumn get templateId => text().references(SessionTemplates, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {programId, weekday};

  @override
  List<String> get customConstraints => ['CHECK (weekday BETWEEN 0 AND 6)'];
}

class SessionTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get programId => text().references(Programs, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Exercice (ou circuit) d'une séance type, avec son format et sa charge de référence en kg, telle qu'affichée.
class TemplateItems extends Table {
  TextColumn get id => text()();
  TextColumn get templateId => text().references(SessionTemplates, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get exerciseId => text().nullable()();
  TextColumn get circuitId => text().nullable().references(Circuits, #id)();
  TextColumn get format => text().map(const EnumKeyConverter(ExerciseFormat.values))();
  IntColumn get sets => integer().nullable()();
  IntColumn get repsMin => integer().nullable()();
  IntColumn get repsMax => integer().nullable()();
  IntColumn get restSeconds => integer().nullable()();
  RealColumn get referenceWeightKg => real().nullable()();

  /// Superset, triset ou circuit AMRAP : les éléments qui se suivent avec la même clé s'enchaînent.
  TextColumn get groupKey => text().nullable()();
  IntColumn get rounds => integer().nullable()();
  IntColumn get everySeconds => integer().nullable()();
  IntColumn get workSeconds => integer().nullable()();
  IntColumn get offSeconds => integer().nullable()();
  IntColumn get timeSeconds => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK ((exercise_id IS NULL) <> (circuit_id IS NULL))'];
}

/// Séance faite. Sa date (`started_at`) est aussi celle de ses séries.
class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get templateId => text().nullable().references(SessionTemplates, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text()();
  TextColumn get placeId => text().references(Places, #id)();
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer().nullable()();
  TextColumn get feeling => text().nullable().map(const EnumKeyConverter(Feeling.values))();
  TextColumn get note => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

class SessionEntries extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get exerciseId => text().nullable()();
  TextColumn get circuitId => text().nullable().references(Circuits, #id)();
  TextColumn get format => text().map(const EnumKeyConverter(ExerciseFormat.values))();
  TextColumn get equipmentOverride => text().nullable().map(const EnumKeyConverter(Equipment.values))();
  TextColumn get swappedFromExerciseId => text().nullable()();
  BoolColumn get isExtra => boolean().withDefault(const Constant(false))();
  BoolColumn get isTempo => boolean().withDefault(const Constant(false))();
  IntColumn get workSeconds => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK ((exercise_id IS NULL) <> (circuit_id IS NULL))'];
}

/// Série (AD-6) : charge affichée en kg et rapport de la poulie ; la charge réelle se calcule, jamais stockée.
@DataClassName('WorkoutSet')
class WorkoutSets extends Table {
  @override
  String get tableName => 'sets';

  TextColumn get id => text()();
  TextColumn get entryId => text().references(SessionEntries, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  RealColumn get weightKg => real()();
  RealColumn get pulleyRatio => real().nullable()();
  IntColumn get reps => integer()();
  RealColumn get rpe => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
