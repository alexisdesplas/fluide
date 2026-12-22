// Rapports du physique visé (E03-REQ-10 à 12, INV-8) : la charge d'un groupe (bras, dos, pecs, jambes) est le meilleur
// 1RM estimé de ses mouvements de référence sur 8 semaines, ramené à la barre ; chaque groupe se compare aux pecs.
// Une montée pousse un rapport dans un sens : le groupe vers le haut, les pecs font baisser les trois autres. Si le
// rapport est sorti de sa cible (± 10 %) de ce côté, sans s'en rapprocher, la montée est refusée :
// l'ancienne charge reste. Un groupe déjà trop fort ne monte donc plus tant que les autres ne l'ont pas rattrapé.
//
// Cibles validées par Alexis le 2026-12-21 (fiche de l'epic), en multiple du développé couché (pecs = 1).
// Mouvements de référence : port de `PATTERNS` (js/athletic.js), sur l'id du catalogue ; le facteur d'un matériel vaut
// `ratio[barre] / ratio[matériel]` de la PWA.

import 'enums.dart';
import 'loads.dart';
import 'profile.dart';
import 'progression.dart';

/// Groupe dont la charge se compare aux pecs.
enum MuscleGroup { arms, back, chest, legs }

/// Groupes comparés aux pecs, dans l'ordre où un rapport cassé est nommé.
const comparedGroups = [MuscleGroup.arms, MuscleGroup.back, MuscleGroup.legs];

/// Écart toléré autour d'un rapport cible : ± 10 %.
const ratioTolerance = 0.10;

/// Fenêtre des séries qui font la charge d'un groupe : 8 semaines (`athleticProgress`, js/athletic.js).
const ratioWindow = Duration(days: 56);

const _epsilon = 1e-9;

/// Rapport cible de [group] aux pecs pour [physique] ; 1 pour les pecs.
double targetRatio(PhysiqueTarget physique, MuscleGroup group) {
  if (group == MuscleGroup.chest) return 1;
  final (back, arms, legs) = switch (physique) {
    PhysiqueTarget.sprinter => (0.85, 0.45, 1.4),
    PhysiqueTarget.gymnast => (1.0, 0.55, 0.9),
    PhysiqueTarget.swimmer => (1.0, 0.45, 1.0),
    PhysiqueTarget.climber => (1.1, 0.55, 0.8),
    PhysiqueTarget.boxer => (0.85, 0.45, 1.1),
    PhysiqueTarget.classicBodybuilder => (0.85, 0.5, 1.3),
    PhysiqueTarget.rugbyPlayer => (0.85, 0.5, 1.5),
    PhysiqueTarget.weightlifter => (0.9, 0.4, 1.6),
  };
  return switch (group) {
    MuscleGroup.arms => arms,
    MuscleGroup.back => back,
    MuscleGroup.legs => legs,
    MuscleGroup.chest => 1,
  };
}

/// Un exercice qui fait la charge de son groupe : [factor] ramène son 1RM estimé à l'équivalent barre.
class ReferenceMovement {
  const ReferenceMovement(this.group, this.factor);

  final MuscleGroup group;
  final double factor;

  @override
  bool operator ==(Object other) => other is ReferenceMovement && other.group == group && other.factor == factor;

  @override
  int get hashCode => Object.hash(group, factor);

  @override
  String toString() => 'ReferenceMovement(${group.name}, $factor)';
}

final _bench = RegExp(r'^developpe-couche');
final _row = RegExp(r'^rowing-');
final _rowExcluded = RegExp(r'inverse|suspension|renegat');
final _curl = RegExp(r'^curl-');
final _legs = RegExp(r'^squat-(avec-barre|a-la-smith|avant|hack)|^presse-a-cuisses');
final _legsExcluded = RegExp(r'a-une-jambe');

/// Le mouvement de référence de l'exercice [id] du catalogue, de muscle [muscle], fait sur [equipment] (le matériel
/// réglé, sinon celui du catalogue) ; null : pas une référence.
ReferenceMovement? referenceMovement(String id, Muscle? muscle, Equipment equipment) {
  ReferenceMovement? of(MuscleGroup group, double? factor) => factor == null ? null : ReferenceMovement(group, factor);
  if (muscle == Muscle.chest && _bench.hasMatch(id)) {
    final factor = switch (equipment) {
      Equipment.barbell || Equipment.smith || Equipment.machine => 1.0,
      Equipment.dumbbell => 1.25 / 0.42,
      _ => null,
    };
    return of(MuscleGroup.chest, factor == null ? null : (id.contains('incline') ? factor / 0.85 : factor));
  }
  if (muscle == Muscle.back && _row.hasMatch(id) && !_rowExcluded.hasMatch(id)) {
    return of(MuscleGroup.back, switch (equipment) {
      Equipment.barbell || Equipment.smith || Equipment.cable => 1.0,
      Equipment.machine => 1 / 1.1,
      Equipment.dumbbell => 2.0,
      _ => null,
    });
  }
  if (muscle == Muscle.biceps && _curl.hasMatch(id)) {
    return of(MuscleGroup.arms, switch (equipment) {
      Equipment.barbell || Equipment.cable || Equipment.machine => 1.0,
      Equipment.dumbbell => 0.6 / 0.26,
      _ => null,
    });
  }
  if (muscle == Muscle.quads && _legs.hasMatch(id) && !_legsExcluded.hasMatch(id)) {
    return of(MuscleGroup.legs, switch (equipment) {
      Equipment.barbell || Equipment.smith => 1.0,
      Equipment.machine => 1.5 / 2.5,
      _ => null,
    });
  }
  return null;
}

/// Série d'un mouvement de référence, datée par sa séance.
class ReferenceSet {
  const ReferenceSet({required this.movement, required this.set, required this.doneAt});

  final ReferenceMovement movement;
  final DoneSet set;
  final DateTime doneAt;
}

/// Charge de chaque groupe à [at] : meilleur 1RM estimé (charge réelle) × facteur, sur les séries faites dans les
/// [ratioWindow] avant [at], [at] compris. Un groupe sans série (ou à charge nulle) n'a pas de charge.
Map<MuscleGroup, double> groupLoads(Iterable<ReferenceSet> sets, {required DateTime at}) {
  final from = at.subtract(ratioWindow);
  final loads = <MuscleGroup, double>{};
  for (final s in sets) {
    if (s.doneAt.isBefore(from) || s.doneAt.isAfter(at)) continue;
    final load = estimatedOneRepMax(s.set.realWeightKg, s.set.reps) * s.movement.factor;
    if (!(load > 0)) continue;
    final group = s.movement.group;
    if (load > (loads[group] ?? 0)) loads[group] = load;
  }
  return loads;
}

/// Rapport aux pecs de chaque groupe comparé qui a une charge ; vide sans charge des pecs.
Map<MuscleGroup, double> groupRatios(Map<MuscleGroup, double> loads) {
  final chest = loads[MuscleGroup.chest];
  if (chest == null || !(chest > 0)) return const {};
  return {
    for (final g in comparedGroups)
      if (loads[g] case final load?) g: load / chest,
  };
}

/// [ratio] tient-il dans la tolérance de [target], bornes comprises ?
bool isWithinTolerance(double ratio, double target) =>
    ratio >= target * (1 - ratioTolerance) - _epsilon && ratio <= target * (1 + ratioTolerance) + _epsilon;

/// Le premier rapport (bras, dos, jambes) que la montée du groupe [raised], des charges [before] aux charges [after],
/// laisse sorti de sa cible du côté où elle le pousse (trop haut pour le groupe monté, trop bas quand les pecs montent)
/// sans l'en rapprocher ; null si aucun. Un rapport sorti de l'autre côté se rattrape : la montée est permise
/// (E03-REQ-11.2). Un rapport sans valeur avant ne se juge pas.
MuscleGroup? brokenRatio(
  PhysiqueTarget physique, {
  required MuscleGroup raised,
  required Map<MuscleGroup, double> before,
  required Map<MuscleGroup, double> after,
}) {
  final ratiosBefore = groupRatios(before), ratiosAfter = groupRatios(after);
  final chestRaised = raised == MuscleGroup.chest;
  for (final g in comparedGroups) {
    if (!chestRaised && g != raised) continue;
    final ratio = ratiosAfter[g], previous = ratiosBefore[g];
    if (ratio == null || previous == null) continue;
    final target = targetRatio(physique, g);
    if (isWithinTolerance(ratio, target) || (chestRaised ? ratio > target : ratio < target)) continue;
    if ((ratio - target).abs() >= (previous - target).abs() - _epsilon) return g;
  }
  return null;
}

/// La prochaine charge [next] d'un élément de séance type, refusée si elle casse un rapport du physique visé
/// (E03-REQ-11, INV-8).
///
/// L'ancienne charge est celle de la séance type ([previousWeightKg], charge affichée) ; sans elle, la charge faite
/// ([NextLoad.fromWeightKg] ramenée à la pile). Seule une charge plus lourde que l'ancienne se contrôle, d'où qu'elle
/// vienne : montée de la double progression, ou charge plus lourde que prévu (E03-REQ-06). Le 1RM qu'elle demande vaut
/// `charge × poulie × facteur × (1 + (repsMin + 2) / 30)` ; la charge du groupe devient le plus haut de ce 1RM et de
/// [groupLoads]. Refus : l'ancienne charge et le haut de la fourchette, comme le RPE 10, avec le groupe nommé.
/// Sans [physique] ou sans [reference] : [next] tel quel.
NextLoad balancedNextLoad(
  NextLoad next, {
  required PhysiqueTarget? physique,
  required Map<MuscleGroup, double> groupLoads,
  required ReferenceMovement? reference,
  required double? previousWeightKg,
  required int repsMin,
  required int repsMax,
  required Equipment equipment,
  StackSetting? stack,
  double pulleyRatio = 1,
}) {
  if (physique == null || reference == null) return next;
  final previous = previousWeightKg != null && previousWeightKg > 0
      ? previousWeightKg
      : nearestWeight(equipment, next.fromWeightKg / pulleyRatio, stack: stack);
  if (next.weightKg <= previous + 0.01) return next;
  final demanded = next.weightKg * pulleyRatio * reference.factor * (1 + (repsMin + 2) / 30);
  final current = groupLoads[reference.group];
  final after = {...groupLoads, reference.group: current != null && current > demanded ? current : demanded};
  final group = brokenRatio(physique, raised: reference.group, before: groupLoads, after: after);
  if (group == null) return next;
  return NextLoad(
    weightKg: previous,
    reps: repsMax,
    hint: ProgressionHint.ratio,
    fromWeightKg: next.fromWeightKg,
    fromReps: next.fromReps,
    fromSets: next.fromSets,
    ratioGroup: group,
  );
}
