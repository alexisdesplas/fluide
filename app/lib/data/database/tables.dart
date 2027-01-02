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

/// Cibles de séries réglées dans la PWA, gardées telles quelles à l'import (E01-REQ-26) : une regénération change les
/// cibles en usage ([MuscleSettings]), jamais celles-ci. Vide pour qui n'a pas importé la PWA, ou l'a regénérée avant
/// le schéma 9.
class OriginalMuscleTargets extends Table {
  TextColumn get muscle => text().map(const EnumKeyConverter(Muscle.values))();
  IntColumn get targetSets => integer()();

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

  // Mesure de la semaine (E04-REQ-19, OKR-2), gardée telle quelle quand les cibles changent ensuite ; `null` : pas
  // encore mesurée.
  /// Objectif Fluide de la semaine, de 0 à 1, chaque muscle plafonné à sa cible.
  RealColumn get fluideGoal => real().nullable()();

  /// Toutes les séances prévues sont faites.
  BoolColumn get isComplete => boolean().nullable()();

  /// Séances prévues supposées, pas enregistrées à l'époque : une semaine reprise de la PWA, mesurée avec Ta semaine et
  /// les cibles du moment de la mesure (E04-REQ-19.2, 19.3).
  BoolColumn get isAssumed => boolean().withDefault(const Constant(false))();

  /// Séries de l'objectif Fluide, chaque muscle plafonné à sa cible, et séries cibles (E06-REQ-39.5) : le pourcentage
  /// exact de la semaine (AD-16). `null` : pas encore mesurée, ou mesurée avant le schéma 13, qui n'avait que
  /// [fluideGoal].
  IntColumn get goalDoneSets => integer().nullable()();
  IntColumn get goalTargetSets => integer().nullable()();

  /// Semaine parfaite (E06-REQ-34, W6) : le volume gardé, chaque muscle arrêté à 10 séries par séance puis à sa cible,
  /// atteint 90 % des cibles. Écrite avec la mesure, dans la transaction de fin de séance (E06-REQ-34.4). `null` : pas
  /// encore mesurée ; mesurée avant le schéma 14, elle vaut `fluide_goal ≥ 0,9` (le volume gardé d'alors n'est pas
  /// connu).
  BoolColumn get isPerfect => boolean().nullable()();

  /// Badges (E06-REQ-61, W1), écrits avec la mesure pour les semaines à partir de `badge_settings.since_week` ; `null`
  /// avant, ou pas encore mesurée. Point faible atteint : un muscle au statut point faible a 90 % de sa cible en volume
  /// gardé.
  BoolColumn get weakSpotReached => boolean().nullable()();

  /// Groupes du physique dans leur cible au dimanche de la semaine, clés séparées par des virgules ; `''` : aucun ;
  /// `null` : rien à calculer (pas de physique choisi, ou avant `since_week`).
  TextColumn get physiqueInBand => text().nullable()();

  @override
  Set<Column> get primaryKey => {weekStart};
}

/// Départ d'un bloc de 4 semaines faites suivies d'un deload (E06-REQ-01, 76). Une ligne s'ajoute à la mise en place du
/// programme et à chaque départ du bloc mérité, redémarrages compris (`settleBlocks`) ; une ligne sans deload suivie
/// d'une autre est un bloc interrompu. Les blocs d'après la dernière ligne se calculent (`blockAt`). Une semaine est
/// désignée par son lundi, comme dans [PlannedWeeks].
class Blocks extends Table {
  TextColumn get startWeek => text()();

  /// Semaine du deload, écrite dès qu'il commence (E06-REQ-76.3), reprise de la PWA, ou avancée avant E06-REQ-77 ;
  /// `null` : pas encore de deload, prévu 4 semaines après [startWeek].
  TextColumn get deloadWeek => text().nullable()();

  @override
  Set<Column> get primaryKey => {startWeek};
}

/// Bilan d'un bloc déjà ouvert (E06-REQ-18) : il ne s'ouvre seul qu'une fois. Le bloc est désigné par son lundi, comme
/// dans [Blocks], même s'il n'y est pas enregistré.
@DataClassName('BlockReviewRow')
class BlockReviews extends Table {
  TextColumn get startWeek => text()();
  IntColumn get openedAt => integer()();

  @override
  Set<Column> get primaryKey => {startWeek};
}

/// Ce que l'utilisateur a décidé au bilan d'un bloc, exercice par exercice (E06-REQ-27). La séance type ne change que le
/// lundi [appliesOn] (E06-REQ-28), si elle est restée la même : l'exercice et les séries d'alors sont gardés ici.
@DataClassName('BlockAdjustmentRow')
class BlockAdjustments extends Table {
  TextColumn get startWeek => text()();
  TextColumn get templateItemId => text().references(TemplateItems, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId => text()();
  TextColumn get muscle => text().map(const EnumKeyConverter(Muscle.values))();
  IntColumn get setsFrom => integer()();
  IntColumn get setsTo => integer()();
  BoolColumn get isAccepted => boolean()();

  /// Le lundi du bloc suivant.
  TextColumn get appliesOn => text()();

  /// Instant où [setsTo] est entré dans la séance type ; `null` : pas encore, ou refusé.
  IntColumn get appliedAt => integer().nullable()();

  /// Instant où, le lundi venu, l'accord ne valait plus : [setsTo] n'entre pas dans la séance type. La ligne s'efface une
  /// fois l'utilisateur prévenu.
  IntColumn get droppedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {startWeek, templateItemId};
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

  /// La dernière fois que le lieu a été choisi sur Today, en millisecondes : le plus récent est présélectionné
  /// (E05-REQ-06). `null` : jamais choisi.
  IntColumn get lastChosenAt => integer().nullable()();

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

  /// Instant où l'exercice a été choisi comme mouvement à faire progresser (E03-REQ-16), en ms UTC ; `null` : pas
  /// choisi. L'ordre du choix est celui de cet instant ; retiré, il repasse à `null` et la ligne reste.
  IntColumn get focusedAt => integer().nullable()();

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

  /// RPE de la dernière série qui a fixé la charge de référence (E02-REQ-22). `null` : pas noté.
  RealColumn get referenceRpe => real().nullable()();

  /// Superset, triset ou circuit AMRAP : les éléments qui se suivent avec la même clé s'enchaînent.
  TextColumn get groupKey => text().nullable()();

  /// Rounds prévus d'un EMOM ou d'un Tabata ; tours visés d'un AMRAP, écrits en fin de séance (E07-REQ-20).
  IntColumn get rounds => integer().nullable()();
  IntColumn get everySeconds => integer().nullable()();
  IntColumn get workSeconds => integer().nullable()();
  IntColumn get offSeconds => integer().nullable()();
  IntColumn get timeSeconds => integer().nullable()();

  /// Reps à viser la prochaine fois, écrites avec la charge de référence en fin de séance (E03). `null` : pas encore
  /// calculées ; la séance propose alors le haut de la fourchette.
  IntColumn get referenceReps => integer().nullable()();

  /// La séance dont la fin a écrit la charge de référence (AD-8, W7, E06-REQ-43.3) : corrigée ou supprimée, elle répare
  /// cette charge. Sans clé étrangère, comme `sessions.program_id` : la suppression d'une séance passée répare d'abord,
  /// puis efface. `null` : la charge vient d'ailleurs (départ, choix à la main, deload, séance d'avant le schéma 15).
  TextColumn get referenceSessionId => text().nullable()();

  /// La charge, les reps et le RPE de référence de l'élément avant que la séance de [referenceSessionId] les écrive (W7,
  /// E06-REQ-43.5) : cette séance supprimée, ils reviennent ; corrigée, la charge recalculée part d'eux. `null` avec
  /// [referenceSessionId].
  RealColumn get previousReferenceWeightKg => real().nullable()();
  IntColumn get previousReferenceReps => integer().nullable()();
  RealColumn get previousReferenceRpe => real().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK ((exercise_id IS NULL) <> (circuit_id IS NULL))'];
}

/// Séance faite. Sa date (`started_at`) est aussi celle de ses séries.
@TableIndex.sql('CREATE INDEX IF NOT EXISTS sessions_started_at ON sessions (started_at)')
class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get templateId => text().nullable().references(SessionTemplates, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text()();
  TextColumn get placeId => text().references(Places, #id)();
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer().nullable()();
  TextColumn get feeling => text().nullable().map(const EnumKeyConverter(Feeling.values))();
  TextColumn get note => text().withDefault(const Constant(''))();

  /// Lancée pendant un deload (E06-REQ-05) : sa copie est divisée, et sa fin ne fait rien progresser (E06-REQ-07).
  BoolColumn get isDeload => boolean().withDefault(const Constant(false))();

  /// Le programme de sa séance type, copié au lancement (AD-7, E06-REQ-57.1) : il reste quand la séance type est
  /// supprimée. Sans clé étrangère, pour qu'un programme supprimé ne l'efface pas. `null` : séance sans séance type.
  TextColumn get programId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex.sql('CREATE INDEX IF NOT EXISTS session_entries_session_id ON session_entries (session_id)')
@TableIndex.sql('CREATE INDEX IF NOT EXISTS session_entries_exercise_id ON session_entries (exercise_id)')
class SessionEntries extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get exerciseId => text().nullable()();
  TextColumn get circuitId => text().nullable().references(Circuits, #id)();
  TextColumn get format => text().map(const EnumKeyConverter(ExerciseFormat.values))();
  TextColumn get equipmentOverride => text().nullable().map(const EnumKeyConverter(Equipment.values))();
  // L'exercice que l'entrée remplace : celui de la séance type (lu par `templateItemId`), ou un remplaçant préféré sans
  // série, qui attend alors la fin de la séance pour prendre sa place (E08-REQ-03.2). `null` sans remplacement.
  TextColumn get swappedFromExerciseId => text().nullable()();
  BoolColumn get isExtra => boolean().withDefault(const Constant(false))();
  BoolColumn get isTempo => boolean().withDefault(const Constant(false))();
  IntColumn get workSeconds => integer().nullable()();

  // Prescription copiée de la séance type au lancement (AD-7) : la séance type peut changer ensuite
  // sans toucher à la séance. `null` pour les séances importées de la PWA.
  IntColumn get plannedSets => integer().nullable()();
  IntColumn get repsMin => integer().nullable()();
  IntColumn get repsMax => integer().nullable()();
  IntColumn get restSeconds => integer().nullable()();

  /// Charge de référence de la séance type au lancement, en kg affichés ; pour un AMRAP, celle réglée au départ du
  /// chrono.
  RealColumn get plannedWeightKg => real().nullable()();
  TextColumn get groupKey => text().nullable()();

  // Réglages des formats chronométrés et des circuits, copiés eux aussi : E07 les mène depuis la copie.
  IntColumn get rounds => integer().nullable()();
  IntColumn get everySeconds => integer().nullable()();
  IntColumn get offSeconds => integer().nullable()();
  IntColumn get timeSeconds => integer().nullable()();

  // Remplacer un exercice (E02, story 2.2). L'élément de séance type copié au lancement : la fin de séance
  // y écrit le remplaçant gardé (INV-9). `null` pour les séances importées, ou si l'élément a été supprimé.
  TextColumn get templateItemId => text().nullable().references(TemplateItems, #id, onDelete: KeyAction.setNull)();

  /// Raison du remplacement : « machine prise », « je préfère celui-ci », ou le lieu du jour, posé au lancement (E05) ;
  /// `null` sans remplacement.
  TextColumn get swapReason => text().nullable().map(const EnumKeyConverter(SwapReason.values))();

  /// Le remplaçant prend la place de l'exercice dans sa séance type à la fin de la séance (INV-9).
  /// Nullable pour que la reprise PWA, qui construit ses entrées sans cette colonne, n'ait pas à changer :
  /// `null` se lit faux, et une insertion sans valeur prend le défaut.
  BoolColumn get isKeptInTemplate => boolean().nullable().withDefault(const Constant(false))();

  /// Reps de référence de la séance type au lancement (E03) : la première série les propose ; pour un AMRAP, celles
  /// réglées au départ du chrono.
  IntColumn get plannedReps => integer().nullable()();

  /// L'exercice a été remplacé à la main pendant la séance (E05-REQ-23) : avec le lieu de la séance, on sait si
  /// l'adaptation suffit. Nullable comme [isKeptInTemplate], pour la reprise PWA ; `null` : on ne sait pas.
  BoolColumn get isReplacedByHand => boolean().nullable().withDefault(const Constant(false))();

  /// Le matériel en vigueur de l'exercice au lancement (E06-REQ-51.2, AD-17) : changer celui de l'exercice ensuite ne
  /// réinterprète pas les séances passées. `null` : celui du catalogue ; pour une séance d'avant le schéma 13 sans
  /// valeur, [equipmentOverride] dit le matériel de la PWA.
  TextColumn get equipment => text().nullable().map(const EnumKeyConverter(Equipment.values))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK ((exercise_id IS NULL) <> (circuit_id IS NULL))'];
}

/// Série (AD-6) : charge affichée en kg et rapport de la poulie ; la charge réelle se calcule, jamais stockée.
@DataClassName('WorkoutSet')
@TableIndex.sql('CREATE INDEX IF NOT EXISTS sets_entry_id ON sets (entry_id)')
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

/// Séance en cours (INV-3) : une seule ligne, qui marque la séance pas encore terminée, l'exercice à faire,
/// le repos en cours et le chrono d'un format, ancrés sur leur heure de fin (AD-10). Les séances importées n'en ont pas.
@DataClassName('ActiveWorkoutRow')
class ActiveWorkouts extends Table {
  IntColumn get id => integer()();
  TextColumn get sessionId => text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get currentEntryId => text().nullable().references(SessionEntries, #id, onDelete: KeyAction.setNull)();
  IntColumn get restEndsAt => integer().nullable()();

  /// Durée du repos lancé, en secondes : la barre de progression s'y rapporte.
  IntColumn get restSeconds => integer().nullable()();

  /// Chrono d'un EMOM, d'un Tabata ou d'un AMRAP (E07, AD-10) : l'entrée qui le porte (la première du circuit), pour
  /// que changer d'exercice ne l'arrête pas, et son heure de fin. `null` sans chrono ; effacés avec la séance.
  @ReferenceName('clockWorkouts')
  TextColumn get clockEntryId => text().nullable().references(SessionEntries, #id, onDelete: KeyAction.setNull)();
  IntColumn get clockEndsAt => integer().nullable()();

  /// Charge affichée (kg) et reps réglées pour les prochains rounds : gardées si l'app se ferme pendant le chrono (INV-3).
  RealColumn get clockWeightKg => real().nullable()();
  IntColumn get clockReps => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// Explications déjà montrées, à ne plus montrer (E04-REQ-20.1).
class SeenExplanations extends Table {
  TextColumn get key => text()();
  IntColumn get seenAt => integer()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Début du décompte des badges (E06-REQ-66, AD-18) : le lundi de la première ouverture du schéma 16. Écrit une fois par
/// `ensureBadgesStarted` ; gardé par un réimport complet, comme [SeenExplanations].
class BadgeSettings extends Table {
  IntColumn get id => integer()();
  TextColumn get sinceWeek => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}

/// Niveaux de badge déjà annoncés (E06-REQ-64, story 6.13) : un niveau ne s'annonce qu'une fois. Gardés par un réimport
/// complet.
class BadgeAnnouncements extends Table {
  TextColumn get family => text()();
  IntColumn get level => integer()();
  IntColumn get announcedAt => integer()();

  @override
  Set<Column> get primaryKey => {family, level};
}

/// Mesure d'un bloc fini (E06-REQ-43, W1), écrite à la fin de son deload et réécrite quand une de ses séances change.
/// Maintien tenu : aucun exercice d'un muscle à Maintenir ne baisse ; `null` : aucun exercice mesuré, le bloc ne compte
/// pas.
class BlockResults extends Table {
  TextColumn get startWeek => text()();
  BoolColumn get isMaintainHeld => boolean().nullable()();
  IntColumn get measuredAt => integer()();

  @override
  Set<Column> get primaryKey => {startWeek};
}
