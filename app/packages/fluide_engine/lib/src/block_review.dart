// Bilan d'un bloc (E06, story 3) : l'objectif moyen de ses semaines, et les séries à ajouter au bloc suivant pour un
// muscle resté sous sa cible alors que toutes les séances étaient faites. Rien n'est écrit ici : chaque ajout se décide
// un par un (INV-1). Les dates sont reçues (AD-3, AD-5) ; les séries viennent du compteur de volume (AD-4).

import 'dart:math' as math;

import 'block.dart';
import 'enums.dart';
import 'item_slot.dart';
import 'program_generator.dart';
import 'week_adaptation.dart';
import 'week_gap.dart';

/// Semaines complètes sous la cible à partir desquelles un muscle reçoit des séries (E06-REQ-25).
const minWeeksUnderTarget = 2;

/// Moyenne des objectifs atteints (E06-REQ-20), de 0 à 1 : toutes les semaines comptent, même incomplètes. Une semaine
/// sans cible n'a pas d'objectif et n'entre pas ; null si aucune n'en a.
double? averageGoal(Iterable<double?> goals) {
  final known = [for (final goal in goals) ?goal];
  return known.isEmpty ? null : known.reduce((a, b) => a + b) / known.length;
}

/// Le bloc fictif qui donne le point de départ d'OKR-4 (E06-REQ-24) : les [blockTrainingWeeks] semaines qui finissent à
/// celle de [lastWeek], la dernière de l'historique repris de la PWA.
BlockPosition startingPointBlock(DateTime lastWeek) {
  final start = DateTime(lastWeek.year, lastWeek.month, lastWeek.day - 7 * (blockTrainingWeeks - 1));
  return blockAt([TrainingBlock(startWeek: start)], lastWeek)!;
}

/// Une semaine finie du bloc, vue par le bilan.
class ReviewedWeek {
  const ReviewedWeek({required this.week, required this.isComplete, required this.gaps});

  /// Numéro dans le bloc, à partir de 1.
  final int week;

  /// Toutes ses séances prévues sont faites.
  final bool isComplete;

  /// Ses muscles face à leur cible ([muscleGaps]).
  final List<MuscleGap> gaps;
}

/// Une séance type du programme, vue par le bilan.
class ReviewedTemplate {
  const ReviewedTemplate({required this.id, required this.items, this.timesPerWeek = 1});

  final String id;

  /// Ses exercices, avec leurs séries entières, pas celles d'un deload.
  final List<AdaptableItem> items;

  /// Fois où elle tombe dans la semaine type, au moins 1 : une série ajoutée y compte autant de fois.
  final int timesPerWeek;
}

/// Un exercice qui recevrait des séries.
class AdjustedItem {
  const AdjustedItem({required this.templateId, required this.id, required this.setsFrom, required this.setsTo});

  final String templateId;

  /// L'élément de séance type.
  final String id;
  final int setsFrom;
  final int setsTo;

  @override
  String toString() => 'AdjustedItem($id $setsFrom → $setsTo)';
}

/// Les séries à ajouter pour un muscle : une seule décision (E06-REQ-27).
class MuscleAdjustment {
  const MuscleAdjustment({required this.muscle, required this.weeks, required this.items});

  final Muscle muscle;

  /// Les semaines complètes où il est resté sous sa cible.
  final List<int> weeks;

  /// Dans l'ordre des séances types, puis de leurs exercices ; au moins un.
  final List<AdjustedItem> items;
}

/// Ce que le bilan propose pour le bloc suivant.
class AdjustmentPlan {
  const AdjustmentPlan({
    required this.adjustments,
    required this.musclesWithoutRoom,
    required this.musclesWithMissedWorkouts,
  });

  /// Du muscle à qui il manque le plus de séries à celui à qui il en manque le moins.
  final List<MuscleAdjustment> adjustments;

  /// Retenus, mais aucune séance type ne peut recevoir une série de plus.
  final List<Muscle> musclesWithoutRoom;

  /// Sous leur cible au moins [minWeeksUnderTarget] semaines, mais des séances manquaient : rien n'est proposé.
  final List<Muscle> musclesWithMissedWorkouts;
}

/// Les séries à ajouter aux séances types [templates] après les semaines [weeks] (E06-REQ-25, 26).
///
/// Un muscle est retenu s'il est sous sa cible dans au moins [minWeeksUnderTarget] semaines complètes, même séparées ;
/// il lui manque le plus petit retard de ces semaines. Une série à la fois va à la séance type qui le travaille déjà en
/// séries et qui garde le plus de temps libre, sans dépasser [maxSetsAddedPerExercise] séries de plus par exercice dans
/// tout le programme, [maxAdaptedSetsPerMuscle] séries du muscle par séance, ni [minutes] par séance (null : sans
/// limite). Les limites valent pour toutes les propositions acceptées ensemble.
AdjustmentPlan blockAdjustments({
  required List<ReviewedWeek> weeks,
  required List<ReviewedTemplate> templates,
  int? minutes,
}) {
  final candidates = <({Muscle muscle, List<int> weeks, int need})>[];
  final missedWorkouts = <Muscle>[];
  for (final muscle in Muscle.tracked) {
    final late = [
      for (final week in weeks)
        for (final gap in week.gaps)
          if (gap.muscle == muscle && gap.isLate) (week: week, missing: gap.missing),
    ];
    final complete = late.where((l) => l.week.isComplete).toList();
    if (complete.length >= minWeeksUnderTarget) {
      candidates.add((
        muscle: muscle,
        weeks: [for (final l in complete) l.week.week],
        need: complete.map((l) => l.missing).reduce(math.min),
      ));
    } else if (late.length >= minWeeksUnderTarget) {
      missedWorkouts.add(muscle);
    }
  }
  candidates.sort((a, b) {
    final byNeed = b.need.compareTo(a.need);
    return byNeed != 0 ? byNeed : a.muscle.index.compareTo(b.muscle.index);
  });

  final sessions = [
    for (final t in templates) (template: t, slots: [for (final item in t.items) ItemSlot(item, item.sets)]),
  ];
  final addedByExercise = <String, int>{};

  // Ajoute une série au muscle ; rend les séries gagnées dans la semaine, 0 si aucune séance type n'a de place.
  int addSet(Muscle muscle) {
    ({ItemSlot slot, int minutes, int times})? best;
    for (final (:template, :slots) in sessions) {
      if ((countedByMuscle(slots)[muscle] ?? 0) >= maxAdaptedSetsPerMuscle) continue;
      for (final slot in slots) {
        final item = slot.item;
        if (item.muscle != muscle || !isInSets(item) || item.isDiscarded) continue;
        if ((addedByExercise[item.exerciseId] ?? 0) >= maxSetsAddedPerExercise) continue;
        slot.sets++;
        final duration = estimateMinutes(slots);
        slot.sets--;
        if (minutes != null && duration > minutes) continue;
        // Même temps par séance pour toutes : la plus courte est celle qui garde le plus de temps libre.
        if (best == null || duration < best.minutes) {
          best = (slot: slot, minutes: duration, times: math.max(1, template.timesPerWeek));
        }
        break;
      }
    }
    if (best == null) return 0;
    best.slot.sets++;
    addedByExercise.update(best.slot.item.exerciseId!, (n) => n + 1, ifAbsent: () => 1);
    return best.times;
  }

  final adjustments = <MuscleAdjustment>[];
  final withoutRoom = <Muscle>[];
  for (final (:muscle, weeks: weeksUnder, :need) in candidates) {
    for (var left = need; left > 0;) {
      final gained = addSet(muscle);
      if (gained == 0) break;
      left -= gained;
    }
    final items = [
      for (final (:template, :slots) in sessions)
        for (final slot in slots)
          if (slot.item.muscle == muscle && slot.sets > slot.plannedSets)
            AdjustedItem(templateId: template.id, id: slot.item.id, setsFrom: slot.plannedSets, setsTo: slot.sets),
    ];
    if (items.isEmpty) {
      withoutRoom.add(muscle);
    } else {
      adjustments.add(MuscleAdjustment(muscle: muscle, weeks: weeksUnder, items: items));
    }
  }
  return AdjustmentPlan(
    adjustments: adjustments,
    musclesWithoutRoom: withoutRoom,
    musclesWithMissedWorkouts: missedWorkouts,
  );
}

/// La séance type [items] tient-elle encore les limites d'E06-REQ-26 si l'exercice [id] passe à [sets] séries :
/// [maxAdaptedSetsPerMuscle] séries de son muscle, et [minutes] (null : sans limite) ?
bool fitsLimits({required List<AdaptableItem> items, required String id, required int sets, int? minutes}) {
  final slots = [for (final item in items) ItemSlot(item, item.id == id ? sets : item.sets)];
  final muscle = items.firstWhere((item) => item.id == id).muscle;
  return (countedByMuscle(slots)[muscle] ?? 0) <= maxAdaptedSetsPerMuscle &&
      (minutes == null || estimateMinutes(slots) <= minutes);
}
