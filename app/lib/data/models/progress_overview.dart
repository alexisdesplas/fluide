// Ce que montre Progress (E06, stories 2, 4 et 6) : la série de semaines et le calendrier, la semaine face à ses cibles,
// l'objectif de chaque semaine du bloc, et la progression de chaque exercice. Les calculs viennent du moteur (AD-3).

import 'package:fluide_engine/fluide_engine.dart';

import 'week_overview.dart';

class ProgressOverview {
  const ProgressOverview({
    required this.day,
    required this.week,
    required this.blockWeeks,
    required this.focusLifts,
    required this.otherLifts,
    this.regularity = const Regularity(streak: 0, best: 0, weeks: []),
    this.blockNumber,
    this.importedHistory,
  });

  /// La date de la lecture.
  final DateTime day;
  final WeekOverview week;

  /// Les 4 semaines du bloc puis son deload (E06-REQ-13) ; vide avant tout bloc.
  final List<BlockWeek> blockWeeks;

  /// Les mouvements à faire progresser, dans l'ordre du choix, même jamais faits (E06-REQ-15).
  final List<LiftOverview> focusLifts;

  /// Les autres exercices faits, le plus récent d'abord.
  final List<LiftOverview> otherLifts;

  /// La série de semaines faites et le calendrier, sur tout l'historique (E06-REQ-32, 35).
  final Regularity regularity;

  /// Le numéro du bloc de la semaine (« Block 2 · Week 1/4 », E06-REQ-32.5) ; null hors bloc.
  final int? blockNumber;

  /// L'historique repris de la PWA, tant que son bandeau n'a pas été lu (E06-REQ-32.7, 32.11) ; null sinon.
  final ImportedHistory? importedHistory;

  /// Une séance au moins est faite : sans elle, Progress montre son état vide (E06-REQ-32.8).
  bool get hasWorkouts => regularity.workouts > 0;

  /// Un exercice au moins a une progression à montrer.
  bool get hasLifts => otherLifts.isNotEmpty || focusLifts.any((l) => l.progress != null);

  /// Mouvements à faire progresser qui ont monté depuis la semaine 1 du bloc (tendance Up, AD-14).
  int get focusLiftsGoingUp => focusLifts.where((l) => l.hasProgressed).length;

  /// L'exercice [exerciseId] ; null s'il n'est ni fait ni choisi.
  LiftOverview? liftOf(String exerciseId) =>
      [...focusLifts, ...otherLifts].where((l) => l.exerciseId == exerciseId).firstOrNull;
}

/// Où en est une semaine du bloc.
enum BlockWeekStage {
  done,
  current,
  upcoming,

  /// Jamais faite : le deload a été avancé avant elle.
  skipped,
}

/// Une semaine du bloc et son objectif atteint.
class BlockWeek {
  const BlockWeek({required this.week, required this.stage, this.isDeload = false, this.goal, this.percent});

  /// Numéro dans le bloc, à partir de 1.
  final int week;
  final bool isDeload;
  final BlockWeekStage stage;

  /// Objectif atteint, de 0 à 1 ; null pour une semaine à venir ou sautée par un deload avancé, ou sans cible.
  final double? goal;

  /// Le même objectif en pour cent, arrondi vers le bas (AD-16) : celui de Today pour la semaine en cours. null avec
  /// [goal].
  final int? percent;
}

/// Un exercice et sa progression.
class LiftOverview {
  const LiftOverview({
    required this.exerciseId,
    required this.name,
    required this.muscle,
    required this.equipment,
    this.progress,
    this.curve,
  });

  final String exerciseId;
  final String name;
  final Muscle muscle;

  /// Le matériel de ses séries comparées (sa clé, AD-17) ; jamais fait : celui de l'exercice aujourd'hui.
  final Equipment equipment;

  /// null : aucune série qui compte.
  final LiftProgress? progress;
  final LiftCurve? curve;

  /// Il a monté depuis la semaine 1 du bloc : sa tendance est Up (E06-REQ-45, AD-14).
  bool get hasProgressed => progress?.hasProgressed ?? false;
}

/// La régularité (E06-REQ-32 à 38) : la série de semaines faites d'affilée, la meilleure, et chaque semaine du
/// calendrier.
class Regularity {
  const Regularity({required this.streak, required this.best, required this.weeks});

  /// Semaines faites d'affilée jusqu'à la dernière finie, plus la semaine en cours si elle est faite.
  final int streak;

  /// La plus longue série, la semaine en cours comprise si elle est faite.
  final int best;

  /// Chaque semaine, de la première avec une séance à la semaine en cours, dans l'ordre ; sans séance, la semaine en
  /// cours seule.
  final List<CalendarWeek> weeks;

  /// Séances faites, tout l'historique.
  int get workouts => weeks.fold(0, (n, w) => n + w.sessions.length);

  /// Le lundi de la première semaine du calendrier ; null sans semaine.
  DateTime? get since => weeks.firstOrNull?.monday;

  /// La semaine en cours ; null sans semaine.
  CalendarWeek? get current => weeks.where((w) => w.isCurrent).lastOrNull;
}

/// Comment se lit une semaine du calendrier, par une forme et pas seulement une couleur (E06-REQ-74.1).
enum CalendarMark {
  /// En cours : cercle pointillé et « x/y », même déjà faite (E06-REQ-37.1).
  current,

  /// Finie, faite et parfaite : une étoile.
  perfect,

  /// Finie et faite : une coche.
  done,

  /// Deload fini et fait : une coche jaune, et « Deload ».
  deloadDone,

  /// Finie sans être faite : un anneau gris et « x/y ».
  notDone,
}

/// Une semaine du calendrier (E06-REQ-32) : ses séances, par jour, et son statut.
class CalendarWeek {
  const CalendarWeek({
    required this.monday,
    required this.sessions,
    required this.plannedSessions,
    required this.isDone,
    required this.isPerfect,
    required this.isDeload,
    required this.isCurrent,
    required this.hasBlock,
    this.workouts = const [],
  });

  /// Le lundi 00:00, heure locale.
  final DateTime monday;

  /// L'heure de début de chaque séance faite.
  final List<DateTime> sessions;

  /// Séances prévues affichées : celles de la ligne de la semaine, sinon Ta semaine d'aujourd'hui. null sans l'une ni
  /// l'autre. Une semaine finie sans ligne n'est pas faite quoi qu'il affiche (AD-19) ; la semaine en cours est jugée
  /// sur les séances prévues de Today (E06-REQ-35.2).
  final int? plannedSessions;

  final bool isDone, isPerfect, isDeload, isCurrent;

  /// La semaine est dans un bloc ; sinon « No block » (E06-REQ-32.6).
  final bool hasBlock;

  /// Ses séances faites, à rouvrir (E06-REQ-40) : une s'ouvre, deux ou plus se choisissent (E06-REQ-40.3), dans
  /// l'ordre de leur début.
  final List<CalendarWorkout> workouts;

  /// Les séances faites le jour de [day], heure locale (AD-5).
  List<CalendarWorkout> workoutsOn(DateTime day) => [
    for (final w in workouts)
      if (isSameDay(w.startedAt, day)) w,
  ];

  /// Jours qui ont une séance, de 1 (lundi) à 7 (dimanche), heure locale (AD-5).
  Set<int> get trainedDays => {for (final s in sessions) s.toLocal().weekday};

  CalendarMark get mark => isCurrent
      ? CalendarMark.current
      : !isDone
      ? CalendarMark.notDone
      : isPerfect
      ? CalendarMark.perfect
      : isDeload
      ? CalendarMark.deloadDone
      : CalendarMark.done;
}

/// Une séance faite du calendrier, à rouvrir (E06-REQ-40) : « Full body C · Gym · 10:37 · 16 sets ».
class CalendarWorkout {
  const CalendarWorkout({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.place,
    required this.sets,
    this.rounds = 0,
    this.formats = const {},
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final PlaceKind place;

  /// Séries notées en séries.
  final int sets;

  /// Rounds notés dans les formats (Tabata, EMOM, AMRAP).
  final int rounds;

  /// Les formats faits, hors séries.
  final Set<ExerciseFormat> formats;
}

/// L'historique repris de la PWA (E06-REQ-32.7) : ses séances faites, dans les semaines supposées.
class ImportedHistory {
  const ImportedHistory({required this.workouts, required this.first, required this.last});
  final int workouts;
  final DateTime first, last;
}
