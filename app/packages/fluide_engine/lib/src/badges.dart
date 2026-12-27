// Badges (E06, story 12 : E06-REQ-61 à 63, 65, 66) : 9 familles, chacune en 6 niveaux. Ils se calculent à la lecture,
// à partir de `badgesSince` (AD-15, AD-18) : rien n'est gardé sinon les mesures de chaque semaine et de chaque bloc.
//
// - Un niveau suit la valeur la plus haute atteinte depuis la mise en service (E06-REQ-62.2) : chaque valeur est un
//   total qui ne baisse pas, ou la plus longue série (Streak, Physique). Une série cassée ne fait rien perdre (D11) ;
//   seule une correction peut faire baisser une valeur (J8).
// - Garde-fous (W2) : Perfect Weeks et Weak Spots lisent le volume gardé (chaque muscle à sa cible et à 10 séries par
//   séance, `guardedWeeklyVolume`) ; Records écarte un record battu seulement à RPE 10 (`recordSessionCount`). Les autres
//   familles ne comptent pas de séries : des séries en trop ne les font pas monter.
// - Les noms des familles et des niveaux vivent dans `en.dart`, pas ici.

import 'dart:math' as math;

import 'enums.dart';
import 'lift_progress.dart';
import 'lift_score.dart';
import 'physique.dart';
import 'regularity.dart';
import 'week.dart';
import 'week_gap.dart';

/// Les 9 familles, dans l'ordre de la collection (19.1).
enum BadgeFamily { streak, perfectWeeks, workouts, blocks, records, weakSpots, maintain, physique, variety }

/// Niveaux de chaque famille : 1 (Rookie) à 6 (Legend).
const badgeLevelCount = 6;

/// Les seuils des niveaux 1 à 6 (W5, validés par Alexis le 2026-12-23) ; Physique : [physiqueBadgeSteps].
const badgeThresholds = <BadgeFamily, List<int>>{
  BadgeFamily.streak: [2, 4, 8, 12, 26, 52],
  BadgeFamily.perfectWeeks: [1, 3, 6, 12, 24, 48],
  BadgeFamily.workouts: [5, 15, 40, 100, 200, 365],
  BadgeFamily.blocks: [1, 2, 4, 6, 9, 12],
  BadgeFamily.records: [5, 12, 25, 45, 70, 100],
  BadgeFamily.weakSpots: [2, 4, 8, 12, 20, 30],
  BadgeFamily.maintain: [1, 2, 3, 4, 6, 8],
  BadgeFamily.variety: [3, 4, 5, 6, 8, 10],
};

/// Un pas du badge Physique : [groups] rapports dans leur cible ensemble pendant [weeks] semaines finies d'affilée.
typedef PhysiqueStep = ({int groups, int weeks});

/// Les pas du badge Physique, niveaux 1 à 6 (W5).
const physiqueBadgeSteps = <PhysiqueStep>[
  (groups: 1, weeks: 2),
  (groups: 2, weeks: 2),
  (groups: 3, weeks: 2),
  (groups: 3, weeks: 4),
  (groups: 3, weeks: 12),
  (groups: 3, weeks: 26),
];

/// Une séance faite, telle que Workouts et Variety la comptent.
typedef BadgeSession = ({DateTime at, PlaceKind place, bool hasSets, Set<ExerciseFormat> formats});

/// Un bloc : le lundi de son deload, et sa mesure de maintien (`block_results.is_maintain_held`) ; null : rien de mesuré
/// sur un muscle à Maintenir, ou pas encore mesuré (E06-REQ-43.17).
typedef BadgeBlock = ({DateTime deloadWeek, bool? isMaintainHeld});

/// Ce que lisent les badges.
class BadgeInputs {
  const BadgeInputs({
    required this.since,
    this.weeks = const [],
    this.sessions = const [],
    this.blocks = const [],
    this.recordSessions = 0,
  });

  /// Le lundi de la mise en service (`badge_settings.since_week`, E06-REQ-66.1).
  final DateTime since;

  /// Tout le calendrier, dans l'ordre, sans trou (`weekRecords`) : seules les semaines à partir de [since] comptent.
  final List<WeekRecord> weeks;

  /// Les séances faites, tout l'historique.
  final List<BadgeSession> sessions;

  /// Les blocs, tout l'historique.
  final List<BadgeBlock> blocks;

  /// Exercices × séances depuis [since] avec un record battu hors RPE 10 (`recordSessionCount`).
  final int recordSessions;
}

/// Où en est une famille (E06-REQ-62, 63.3).
class BadgeLevel {
  const BadgeLevel({required this.family, required this.level, required this.value, this.next, this.nextGroups});

  final BadgeFamily family;

  /// 0 (« Not yet ») à [badgeLevelCount].
  final int level;

  /// La valeur la plus haute atteinte depuis la mise en service ; Physique : les semaines d'affilée tenues avec les
  /// rapports du niveau suivant (avec ceux du niveau 6 une fois là).
  final int value;

  /// La valeur du niveau suivant ; Physique : ses semaines. null au niveau 6.
  final int? next;

  /// Physique : les rapports du niveau suivant ; null ailleurs et au niveau 6.
  final int? nextGroups;

  bool get isEarned => level > 0;

  /// Ce qui manque pour le niveau suivant ; 0 au niveau 6.
  int get toGo => next == null ? 0 : math.max(0, next! - value);

  @override
  String toString() => 'BadgeLevel(${family.name}, $level, $value/${next ?? '-'})';
}

/// Le niveau de [value] face à [thresholds] : le nombre de seuils atteints, pile au seuil (E06-REQ-62.1).
int badgeLevelOf(int value, List<int> thresholds) => thresholds.where((t) => value >= t).length;

/// Les 9 familles, dans l'ordre de [BadgeFamily] (E06-REQ-61.1, 63.1).
List<BadgeLevel> badgeLevels(BadgeInputs inputs) {
  final since = weekStart(inputs.since);
  final weeks = [
    for (final w in inputs.weeks)
      if (!w.monday.isBefore(since)) w,
  ];
  final finished = [
    for (final w in weeks)
      if (!w.isCurrent) w,
  ];
  final deloadsDone = {
    for (final w in finished)
      if (w.isDone) w.monday,
  };
  final finishedMondays = {for (final w in finished) w.monday};
  final blocks = [
    for (final b in inputs.blocks)
      if (!weekStart(b.deloadWeek).isBefore(since) && finishedMondays.contains(weekStart(b.deloadWeek))) b,
  ];
  // Un bloc compte quand son deload est fait (W5) ; Maintain ne lit que ceux-là.
  final doneBlocks = [
    for (final b in blocks)
      if (deloadsDone.contains(weekStart(b.deloadWeek))) b,
  ];
  final sessions = [
    for (final s in inputs.sessions)
      if (!s.at.isBefore(since)) s,
  ];
  final values = <BadgeFamily, int>{
    // La série du badge ne lit que les semaines d'après la mise en service ; celle affichée, tout l'historique (W3).
    BadgeFamily.streak: longestStreak(weeks),
    BadgeFamily.perfectWeeks: finished.where((w) => w.isPerfect).length,
    BadgeFamily.workouts: sessions.length,
    BadgeFamily.blocks: doneBlocks.length,
    BadgeFamily.records: inputs.recordSessions,
    BadgeFamily.weakSpots: finished.where((w) => w.weakSpotReached ?? false).length,
    BadgeFamily.maintain: doneBlocks.where((b) => b.isMaintainHeld ?? false).length,
    BadgeFamily.variety: {
      for (final s in sessions) ...[
        if (s.hasSets) (s.place, ExerciseFormat.series),
        for (final f in s.formats)
          if (f != ExerciseFormat.series) (s.place, f),
      ],
    }.length,
  };
  return [
    for (final family in BadgeFamily.values)
      if (family == BadgeFamily.physique) _physiqueLevel(finished) else _level(family, values[family]!),
  ];
}

BadgeLevel _level(BadgeFamily family, int value) {
  final thresholds = badgeThresholds[family]!;
  final level = badgeLevelOf(value, thresholds);
  return BadgeLevel(
    family: family,
    level: level,
    value: value,
    next: level < badgeLevelCount ? thresholds[level] : null,
  );
}

/// Physique (E06-REQ-61.2) : le plus haut pas atteint sur les semaines finies [weeks], qui se suivent. Une semaine sans
/// mesure coupe la série.
BadgeLevel _physiqueLevel(List<WeekRecord> weeks) {
  // Pour chaque nombre de rapports k, la plus longue série de semaines où k mêmes groupes sont dans leur cible ensemble.
  final best = List.filled(physiqueGroups.length + 1, 0);
  final runs = {for (final g in physiqueGroups) g: 0};
  DateTime? previous;
  for (final w in weeks) {
    final follows = previous != null && DateTime(previous.year, previous.month, previous.day + 7) == w.monday;
    for (final g in physiqueGroups) {
      final inBand = w.physiqueInBand?.contains(g) ?? false;
      runs[g] = inBand ? (follows ? runs[g]! : 0) + 1 : 0;
    }
    final sorted = runs.values.toList()..sort((a, b) => b.compareTo(a));
    for (var k = 1; k <= sorted.length; k++) {
      best[k] = math.max(best[k], sorted[k - 1]);
    }
    previous = w.monday;
  }
  final level = physiqueBadgeSteps.where((step) => best[step.groups] >= step.weeks).length;
  final next = level < badgeLevelCount ? physiqueBadgeSteps[level] : null;
  return BadgeLevel(
    family: BadgeFamily.physique,
    level: level,
    value: best[(next ?? physiqueBadgeSteps.last).groups],
    next: next?.weeks,
    nextGroups: next?.groups,
  );
}

/// Point faible atteint (W6, E06-REQ-43.7) : un muscle au statut weakPoint fait au moins 90 % de sa cible, en volume
/// gardé ([guardedGaps] : `muscleGaps` sur `guardedWeeklyVolume`), en entiers (done × 10 ≥ target × 9).
bool weakSpotReached(Iterable<MuscleGap> guardedGaps, Map<Muscle, MuscleStatus> statuses) =>
    guardedGaps.any((g) => statuses[g.muscle] == MuscleStatus.weakPoint && g.target > 0 && g.done * 10 >= g.target * 9);

/// Les groupes du physique visé dans leur cible (E06-REQ-43.15) : la mesure écrite pour le badge Physique. null sans
/// physique visé, ou sans aucun rapport à calculer.
Set<MuscleGroup>? physiqueInBand(List<GroupRatio> ratios) {
  if (!ratios.any((r) => r.state == PhysiqueState.ratio)) return null;
  return {
    for (final r in ratios)
      if (r.band == RatioBand.within) r.group,
  };
}

/// Le maintien d'un bloc (E06-REQ-43.16, 43.17) : aucun exercice mesuré d'un muscle à Maintenir n'est en Down entre sa
/// première et sa dernière semaine d'entraînement du bloc, deload exclu. Un exercice est mesuré s'il a au moins deux
/// semaines à sa clé retenue (`liftProgress`, AD-17). null si aucun ne l'est : le bloc ne compte pas.
/// [setsByExercise] : les séries des exercices d'un muscle à Maintenir, tout l'historique ; [start] et [deloadWeek] : des
/// jours de la première semaine du bloc et de son deload.
bool? isMaintainHeld(
  Map<String, List<LiftSet>> setsByExercise, {
  required DateTime start,
  required DateTime deloadWeek,
}) {
  final from = weekStart(start), to = weekStart(deloadWeek);
  var measured = 0;
  for (final sets in setsByExercise.values) {
    final inBlock = [
      for (final s in sets)
        if (!s.isDeload && !weekStart(s.performedAt).isBefore(from) && weekStart(s.performedAt).isBefore(to)) s,
    ];
    if (inBlock.isEmpty) continue;
    final progress = liftProgress(inBlock, day: DateTime(to.year, to.month, to.day - 1));
    final weeks = [
      for (final w in progress?.weeks ?? const <LiftWeek>[])
        if (!w.isDeload) w,
    ];
    if (weeks.length < 2) continue;
    measured++;
    if (liftTrend(weeks.first.best, weeks.last.best, isBodyweight: progress!.isBodyweight) == LiftTrend.down) {
      return false;
    }
  }
  return measured == 0 ? null : true;
}
