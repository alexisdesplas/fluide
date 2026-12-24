// Rapports du physique visé (E03-REQ-10 à 12, INV-8) : la charge d'un groupe (bras, dos, pecs, jambes) est le meilleur
// 1RM estimé de ses mouvements de référence sur 8 semaines, ramené à la barre ; chaque groupe se compare aux pecs.
// Bras, dos et jambes trop forts attendent : une montée qui laisse leur rapport au-dessus de sa cible (+ 10 %), sans
// l'en rapprocher, est refusée et l'ancienne charge reste. Les pecs, eux, montent toujours : un groupe trop faible ne
// les retient pas (E03-REQ-11.4, décision d'Alexis, 2026-12-22).
// Jambes : squat d'abord. La presse à cuisses et le hack squat ne comptent que sans squat sur ces 8 semaines
// (E03-REQ-10.4, 10.5, décision d'Alexis, 2026-12-22).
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

/// Groupes comparés aux pecs.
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
/// [isSubstitute] : il ne compte que si aucun autre mouvement de son groupe n'est fait dans la fenêtre (presse à
/// cuisses et hack squat, à défaut de squat).
class ReferenceMovement {
  const ReferenceMovement(this.group, this.factor, {this.isSubstitute = false});

  final MuscleGroup group;
  final double factor;
  final bool isSubstitute;

  @override
  bool operator ==(Object other) =>
      other is ReferenceMovement &&
      other.group == group &&
      other.factor == factor &&
      other.isSubstitute == isSubstitute;

  @override
  int get hashCode => Object.hash(group, factor, isSubstitute);

  @override
  String toString() => 'ReferenceMovement(${group.name}, $factor${isSubstitute ? ', substitute' : ''})';
}

final _bench = RegExp(r'^developpe-couche');
final _row = RegExp(r'^rowing-');
final _rowExcluded = RegExp(r'inverse|suspension|renegat');
final _curl = RegExp(r'^curl-');
final _legs = RegExp(r'^squat-(avec-barre|a-la-smith|avant|hack)|^presse-a-cuisses');
final _legsExcluded = RegExp(r'a-une-jambe');
final _legsSubstitute = RegExp(r'^squat-hack|^presse-a-cuisses');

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
    final factor = switch (equipment) {
      Equipment.barbell || Equipment.smith => 1.0,
      Equipment.machine => 1.5 / 2.5,
      _ => null,
    };
    return factor == null
        ? null
        : ReferenceMovement(MuscleGroup.legs, factor, isSubstitute: _legsSubstitute.hasMatch(id));
  }
  return null;
}

/// Série d'un mouvement de référence, datée par sa séance.
class ReferenceSet {
  const ReferenceSet({required this.movement, required this.set, required this.doneAt});

  final ReferenceMovement movement;
  final DoneSet set;
  final DateTime doneAt;

  /// 1RM estimé de la série (charge réelle), ramené à la barre.
  double get load => estimatedOneRepMax(set.realWeightKg, set.reps) * movement.factor;
}

/// Les séries chargées des [ratioWindow] avant [at], [at] compris.
Iterable<ReferenceSet> _inWindow(Iterable<ReferenceSet> sets, DateTime at) {
  final from = at.subtract(ratioWindow);
  return sets.where((s) => !s.doneAt.isBefore(from) && !s.doneAt.isAfter(at) && s.load > 0);
}

/// Les groupes dont un vrai mouvement de référence (le squat pour les jambes) est fait dans la fenêtre : leurs
/// substituts sont ignorés (E03-REQ-10.4).
Set<MuscleGroup> _withoutSubstitutes(Iterable<ReferenceSet> window) => {
  for (final s in window)
    if (!s.movement.isSubstitute) s.movement.group,
};

/// Charge de chaque groupe à [at] : meilleur 1RM estimé (charge réelle) × facteur, sur les séries faites dans les
/// [ratioWindow] avant [at], [at] compris. Un groupe sans série (ou à charge nulle) n'a pas de charge. Un substitut ne
/// compte que si son groupe n'a rien d'autre dans la fenêtre (E03-REQ-10.4, 10.5).
Map<MuscleGroup, double> groupLoads(Iterable<ReferenceSet> sets, {required DateTime at}) {
  final window = _inWindow(sets, at).toList();
  final led = _withoutSubstitutes(window);
  final loads = <MuscleGroup, double>{};
  for (final s in window) {
    final group = s.movement.group;
    if (s.movement.isSubstitute && led.contains(group)) continue;
    if (s.load > (loads[group] ?? 0)) loads[group] = s.load;
  }
  return loads;
}

/// [movement] s'il compte à [at] pour les rapports ; null pour un substitut ignoré (presse à cuisses ou hack squat
/// quand un squat est dans la fenêtre) : sa montée suit alors la double progression seule (E03-REQ-10.4).
ReferenceMovement? countedReference(ReferenceMovement? movement, Iterable<ReferenceSet> sets, {required DateTime at}) {
  if (movement == null || !movement.isSubstitute) return movement;
  return _withoutSubstitutes(_inWindow(sets, at)).contains(movement.group) ? null : movement;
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

/// La montée du groupe [raised], des charges [before] aux charges [after], laisse-t-elle son rapport aux pecs au-dessus
/// de sa cible sans l'en rapprocher ? Un rapport trop bas se rattrape : la montée est permise (E03-REQ-11.2). Jamais
/// pour les pecs, ni pour un rapport sans valeur avant.
bool breaksRatio(
  PhysiqueTarget physique, {
  required MuscleGroup raised,
  required Map<MuscleGroup, double> before,
  required Map<MuscleGroup, double> after,
}) {
  final previous = groupRatios(before)[raised], ratio = groupRatios(after)[raised];
  if (previous == null || ratio == null) return false;
  final target = targetRatio(physique, raised);
  if (ratio < target || isWithinTolerance(ratio, target)) return false;
  return ratio - target >= (previous - target).abs() - _epsilon;
}

/// La prochaine charge [next] d'un élément de séance type, refusée si elle casse un rapport du physique visé
/// (E03-REQ-11, INV-8).
///
/// L'ancienne charge est celle de la séance type ([previousWeightKg], charge affichée) ; sans elle, la charge faite
/// ([NextLoad.fromWeightKg] ramenée à la pile). Seule une charge plus lourde que l'ancienne se contrôle, d'où qu'elle
/// vienne : montée de la double progression, ou charge plus lourde que prévu (E03-REQ-06). Le 1RM qu'elle demande vaut
/// `charge × poulie × facteur × (1 + (repsMin + 2) / 30)` ; la charge du groupe devient le plus haut de ce 1RM et de
/// [groupLoads]. Refus : l'ancienne charge et le haut de la fourchette, comme le RPE 10, avec le groupe nommé.
/// Sans [physique], sans [reference] (voir [countedReference]), ou pour les pecs : [next] tel quel.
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
  if (!breaksRatio(physique, raised: reference.group, before: groupLoads, after: after)) return next;
  return NextLoad(
    weightKg: previous,
    reps: repsMax,
    hint: ProgressionHint.ratio,
    fromWeightKg: next.fromWeightKg,
    fromReps: next.fromReps,
    fromSets: next.fromSets,
    ratioGroup: reference.group,
  );
}

// ——— Le physique visé à l'écran (E06-REQ-67, INV-8) : chaque rapport lu avec les fonctions du refus de charge.

/// Ce qu'un groupe montre face à sa cible (E06-REQ-67).
enum PhysiqueState {
  /// Un rapport, sa cible et sa bande.
  ratio,

  /// Aucun développé couché dans la fenêtre : aucun rapport (E06-REQ-67.4).
  noChest,

  /// Aucun mouvement de référence du groupe dans la fenêtre (E06-REQ-67.5).
  noGroup,

  /// Pas de physique visé dans le profil (E06-REQ-67.6).
  noPhysique,
}

/// Où tombe un rapport face à sa cible, tolérance comprise (`isWithinTolerance`).
enum RatioBand { below, within, above }

/// L'ordre des groupes à l'écran (maquette 15.1) : dos, bras, jambes.
const physiqueGroups = [MuscleGroup.back, MuscleGroup.arms, MuscleGroup.legs];

/// Un groupe comparé aux pecs, tel que Progress le montre.
class GroupRatio {
  const GroupRatio({required this.group, required this.state, this.ratio, this.target, this.band});

  final MuscleGroup group;
  final PhysiqueState state;

  /// Son rapport aux pecs ; seulement en [PhysiqueState.ratio].
  final double? ratio;

  /// Sa cible (`targetRatio`) ; null sans physique visé.
  final double? target;

  /// Sa bande ; seulement en [PhysiqueState.ratio].
  final RatioBand? band;

  @override
  bool operator ==(Object other) =>
      other is GroupRatio &&
      other.group == group &&
      other.state == state &&
      other.ratio == ratio &&
      other.target == target &&
      other.band == band;

  @override
  int get hashCode => Object.hash(group, state, ratio, target, band);

  @override
  String toString() => 'GroupRatio(${group.name}, ${state.name}, $ratio, $target, ${band?.name})';
}

/// Dos, bras et jambes face aux pecs pour [physique], d'après les charges [loads] (`groupLoads`) : avec `groupRatios`,
/// `targetRatio` et `isWithinTolerance`, comme le refus de charge (INV-8). Sans physique : [PhysiqueState.noPhysique] ;
/// sans charge des pecs : [PhysiqueState.noChest] ; sans charge du groupe : [PhysiqueState.noGroup].
List<GroupRatio> physiqueRatios(PhysiqueTarget? physique, Map<MuscleGroup, double> loads) {
  final ratios = groupRatios(loads);
  final hasChest = (loads[MuscleGroup.chest] ?? 0) > 0;
  return [
    for (final group in physiqueGroups)
      if (physique == null)
        GroupRatio(group: group, state: PhysiqueState.noPhysique)
      else if (!hasChest)
        GroupRatio(group: group, state: PhysiqueState.noChest, target: targetRatio(physique, group))
      else if (ratios[group] case final ratio?)
        GroupRatio(
          group: group,
          state: PhysiqueState.ratio,
          ratio: ratio,
          target: targetRatio(physique, group),
          band: isWithinTolerance(ratio, targetRatio(physique, group))
              ? RatioBand.within
              : ratio < targetRatio(physique, group)
              ? RatioBand.below
              : RatioBand.above,
        )
      else
        GroupRatio(group: group, state: PhysiqueState.noGroup, target: targetRatio(physique, group)),
  ];
}
