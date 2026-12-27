// Ce que montre Progress (E06, stories 2, 4, 6, 8, 9 et 10) : la série de semaines et le calendrier, la semaine face à
// ses cibles, l'objectif de chaque semaine du bloc, les semaines de chaque muscle, la progression de chaque exercice,
// groupée par muscle, et le physique visé face à sa cible. Les calculs viennent du moteur (AD-3).

import 'package:fluide_engine/fluide_engine.dart';

import 'week_overview.dart';

class ProgressOverview {
  const ProgressOverview({
    required this.day,
    required this.week,
    required this.blockWeeks,
    required this.focusLifts,
    required this.liftGroups,
    this.muscles = const [],
    this.regularity = const Regularity(streak: 0, best: 0, weeks: []),
    this.blockNumber,
    this.importedHistory,
    this.physique,
    this.physiqueLoads = const {},
    this.physiqueRatios = const [],
    this.badges,
  });

  /// La date de la lecture.
  final DateTime day;
  final WeekOverview week;

  /// Les 4 semaines du bloc puis son deload (E06-REQ-13) ; vide avant tout bloc.
  final List<BlockWeek> blockWeeks;

  /// Les mouvements à faire progresser, dans l'ordre du choix, même jamais faits (E06-REQ-15) : le bilan de bloc les lit.
  final List<LiftOverview> focusLifts;

  /// Chaque exercice fait et chaque mouvement choisi, groupés par muscle, points faibles d'abord (E06-REQ-54, 55).
  final List<LiftGroup> liftGroups;

  /// Chaque muscle suivi et ses semaines (E06-REQ-12, 52, 53) : ceux qui ont une cible d'abord, points faibles en tête
  /// (`muscleOverviews`).
  final List<MuscleOverview> muscles;

  /// La série de semaines faites et le calendrier, sur tout l'historique (E06-REQ-32, 35).
  final Regularity regularity;

  /// Le numéro du bloc de la semaine (« Block 2 · Week 1/4 », E06-REQ-32.5) ; null hors bloc.
  final int? blockNumber;

  /// L'historique repris de la PWA, tant que son bandeau n'a pas été lu (E06-REQ-32.7, 32.11) ; null sinon.
  final ImportedHistory? importedHistory;

  /// Le physique visé du profil (E06-REQ-67) ; null sans profil.
  final PhysiqueTarget? physique;

  /// Les charges des groupes sur les 8 dernières semaines, celles que lit le refus de charge (`readPhysiqueAt`, INV-8).
  final Map<MuscleGroup, double> physiqueLoads;

  /// Dos, bras et jambes face aux pecs (`physiqueRatios`, E06-REQ-67) ; vide tant qu'ils ne sont pas lus.
  final List<GroupRatio> physiqueRatios;

  /// Les 9 badges et le début de leur décompte (E06-REQ-61 à 63) ; null tant qu'ils ne sont pas lus.
  final Badges? badges;

  /// Une séance au moins est faite : sans elle, Progress montre son état vide (E06-REQ-32.8).
  bool get hasWorkouts => regularity.workouts > 0;

  /// Chaque exercice de la liste, dans son ordre.
  Iterable<LiftOverview> get lifts => liftGroups.expand((g) => g.lifts);

  /// Un exercice au moins a une progression à montrer.
  bool get hasLifts => lifts.any((l) => l.progress != null);

  /// L'exercice [exerciseId] ; null s'il n'est ni fait ni choisi.
  LiftOverview? liftOf(String exerciseId) => lifts.where((l) => l.exerciseId == exerciseId).firstOrNull;

  /// Le muscle [muscle] et ses semaines ; null s'il n'est pas suivi.
  MuscleOverview? muscleOf(Muscle muscle) => muscles.where((m) => m.muscle == muscle).firstOrNull;

  /// Les exercices et les formats faits du muscle [muscle] (E06-REQ-52.2) ; null sans aucun.
  LiftGroup? liftGroupOf(Muscle muscle) => liftGroups.where((g) => g.muscle == muscle).firstOrNull;

  /// Exercices par tendance sur la période (15.1, 18.1) ; une tendance sans exercice n'y est pas.
  Map<LiftTrend, int> get trendCounts {
    final counts = <LiftTrend, int>{};
    for (final l in lifts) {
      if (l.trend case final trend?) counts.update(trend, (n) => n + 1, ifAbsent: () => 1);
    }
    // L'ordre des pastilles (15.1) : Up, Holding, Flat, Down.
    return {
      for (final t in const [LiftTrend.up, LiftTrend.holding, LiftTrend.flat, LiftTrend.down]) t: ?counts[t],
    };
  }

  /// Exercices dont la période n'a qu'une semaine hors deload (E06-REQ-49.1).
  int get oneWeekLifts => lifts.where((l) => l.progress?.periodState == LiftPeriodState.oneWeek).length;

  /// Exercices faits seulement en deload dans la période.
  int get deloadOnlyLifts => lifts.where((l) => l.progress?.periodState == LiftPeriodState.deloadOnly).length;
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
    this.status,
    this.focusOrder,
    this.progress,
    this.bars = const [],
    this.programNames = const {},
  });

  final String exerciseId;
  final String name;
  final Muscle muscle;

  /// Le matériel de ses séries comparées (sa clé, AD-17) ; jamais fait : celui de l'exercice aujourd'hui.
  final Equipment equipment;

  /// Le statut de son muscle aujourd'hui ; null sans réglage.
  final MuscleStatus? status;

  /// Son rang parmi les mouvements choisis (E06-REQ-15.2) ; null s'il n'est pas choisi.
  final int? focusOrder;

  /// null : aucune série qui compte.
  final LiftProgress? progress;

  /// Une barre par semaine, de sa première à celle en cours (E06-REQ-14.2) ; vide sans progression.
  final List<LiftBar> bars;

  /// Le nom des programmes en vigueur, par id : un programme supprimé n'y est plus (E06-REQ-48.4).
  final Map<String, String> programNames;

  bool get isFocus => focusOrder != null;

  /// Sa tendance sur les 6 dernières semaines (E06-REQ-45) ; null sans deux semaines à comparer.
  LiftTrend? get trend => progress?.trend;

  /// Il a monté depuis la semaine 1 du bloc : ce que compte le bilan de bloc (E06-REQ-21.2).
  bool get wentUpInBlock => progress?.wentUpInBlock ?? false;
}

/// Les exercices d'un muscle (E06-REQ-55.1) : son statut, puis ses exercices dans leur ordre.
class LiftGroup {
  const LiftGroup({required this.muscle, required this.status, required this.lifts, this.formats = const []});
  final Muscle muscle;

  /// null : le muscle n'a pas de réglage.
  final MuscleStatus? status;
  final List<LiftOverview> lifts;

  /// Les formats faits pour ce muscle (Tabata, EMOM, AMRAP), une ligne chacun sous ses exercices (18.1) : ils comptent
  /// en séries, sans tendance (E06-REQ-44).
  final List<ExerciseFormat> formats;
}

/// [items] triés par [compare], dans leur ordre à égalité : un tri stable.
List<T> _ordered<T>(List<T> items, int Function(T a, T b) compare) {
  final indexed = items.indexed.toList()
    ..sort((a, b) {
      final byCompare = compare(a.$2, b.$2);
      return byCompare != 0 ? byCompare : a.$1.compareTo(b.$1);
    });
  return [for (final (_, item) in indexed) item];
}

/// L'ordre des statuts : points faibles, puis à faire progresser, puis à maintenir, puis sans réglage (E06-REQ-54.1).
const _statusOrder = [MuscleStatus.weakPoint, MuscleStatus.progress, MuscleStatus.maintain, null];

/// L'ordre des exercices dans leur muscle : choisis, puis avec une tendance, une semaine, du deload seul, hors période.
const _periodOrder = [
  LiftPeriodState.trend,
  LiftPeriodState.oneWeek,
  LiftPeriodState.deloadOnly,
  LiftPeriodState.outside,
];

/// [lifts] groupés par muscle (E06-REQ-54, 55) : les muscles par statut, puis dans l'ordre de `Muscle` ; dans un
/// muscle, les mouvements choisis dans l'ordre du choix (E06-REQ-15.2), puis les autres par état de leur période, et à
/// égalité le plus récent d'abord : [lifts] vient le dernier fait d'abord, et le même jour dans l'ordre de la séance.
List<LiftGroup> liftGroups(
  Iterable<LiftOverview> lifts, {
  Map<Muscle, Set<ExerciseFormat>> formats = const {},
  Map<Muscle, MuscleStatus> statuses = const {},
}) {
  final byMuscle = <Muscle, List<LiftOverview>>{};
  for (final l in lifts) {
    byMuscle.putIfAbsent(l.muscle, () => []).add(l);
  }
  for (final muscle in formats.keys) {
    byMuscle.putIfAbsent(muscle, () => []);
  }
  int rankOf(LiftOverview l) =>
      l.isFocus ? -1 : _periodOrder.indexOf(l.progress?.periodState ?? LiftPeriodState.outside);
  final groups = [
    for (final MapEntry(key: muscle, value: members) in byMuscle.entries)
      LiftGroup(
        muscle: muscle,
        status: members.firstOrNull?.status ?? statuses[muscle],
        lifts: _ordered(members, (x, y) {
          if (x.isFocus && y.isFocus) return x.focusOrder!.compareTo(y.focusOrder!);
          return rankOf(x).compareTo(rankOf(y));
        }),
        formats: [
          for (final f in ExerciseFormat.values)
            if (formats[muscle]?.contains(f) ?? false) f,
        ],
      ),
  ];
  return groups..sort((a, b) {
    final byStatus = _statusOrder.indexOf(a.status).compareTo(_statusOrder.indexOf(b.status));
    return byStatus != 0 ? byStatus : a.muscle.index.compareTo(b.muscle.index);
  });
}

/// Un muscle (E06-REQ-12, 52, 53) : son statut et sa cible réglés, la semaine en cours face à sa cible, et chaque
/// semaine de son historique en séries brutes, sans cible pour les semaines passées (D19, W1).
class MuscleOverview {
  const MuscleOverview({required this.muscle, this.status, this.targetSets, this.gap, this.weeks = const []});
  final Muscle muscle;

  /// Son statut aujourd'hui ; null sans réglage.
  final MuscleStatus? status;

  /// Sa cible réglée, par semaine, hors deload ; null sans réglage.
  final int? targetSets;

  /// La semaine en cours face à sa cible, divisée en deload : la même que Today (AD-16) ; null sans cible.
  final MuscleGap? gap;

  /// Chaque semaine, de la première avec une série à celle en cours ; vide s'il n'a jamais été travaillé.
  final List<MuscleWeek> weeks;

  /// Séries comptées de la semaine en cours.
  int get setsThisWeek => gap?.done ?? weeks.where((w) => w.isCurrent).firstOrNull?.sets ?? 0;

  /// Les semaines finies, la plus ancienne d'abord (17.1).
  List<MuscleWeek> get pastWeeks => [
    for (final w in weeks)
      if (!w.isCurrent) w,
  ];
}

/// Chaque muscle suivi (15.1, E06-REQ-12, 54) : ceux qui ont une cible cette semaine ([gaps]) d'abord, par statut
/// (points faibles, à faire progresser, à maintenir, sans réglage), puis par part faite (séries faites / cible), la plus
/// basse d'abord (E06-REQ-54.4, Alexis, « Part faite », 2026-12-24), et à égalité dans l'ordre de `Muscle`, sans
/// départager par les séries manquantes ; ensuite ceux sans cible, par statut puis dans l'ordre de `Muscle`. [weeks] :
/// `muscleWeeks`.
List<MuscleOverview> muscleOverviews({
  required List<MuscleGap> gaps,
  required Map<Muscle, List<MuscleWeek>> weeks,
  Map<Muscle, MuscleStatus> statuses = const {},
  Map<Muscle, int> targets = const {},
}) {
  final gapOf = {for (final g in gaps) g.muscle: g};
  final muscles = [
    for (final m in Muscle.tracked)
      MuscleOverview(
        muscle: m,
        status: statuses[m],
        targetSets: targets[m],
        gap: gapOf[m],
        weeks: weeks[m] ?? const [],
      ),
  ];
  return _ordered(muscles, (a, b) {
    final byTarget = (a.gap == null ? 1 : 0).compareTo(b.gap == null ? 1 : 0);
    if (byTarget != 0) return byTarget;
    final byStatus = _statusOrder.indexOf(a.status).compareTo(_statusOrder.indexOf(b.status));
    if (byStatus != 0) return byStatus;
    final (x, y) = (a.gap, b.gap);
    // Fractions comparées en entiers : 1/6 et 2/12 sont vraiment à égalité.
    final byShare = x == null || y == null ? 0 : (x.done * y.target).compareTo(y.done * x.target);
    return byShare != 0 ? byShare : a.muscle.index.compareTo(b.muscle.index);
  });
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

/// Les badges de Progress (E06-REQ-61 à 63) : chaque famille dans l'ordre de `BadgeFamily`, comptée depuis [since].
class Badges {
  const Badges({required this.since, required this.levels});

  /// Le lundi du début du décompte (E06-REQ-66.1).
  final DateTime since;
  final List<BadgeLevel> levels;

  BadgeLevel of(BadgeFamily family) => levels.firstWhere((l) => l.family == family);
}
