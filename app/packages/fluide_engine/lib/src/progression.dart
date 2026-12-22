// Progression des charges (E03-REQ-01 à 09, 18) : double progression portée de la PWA (`progressFrom`, js/store.js),
// sans repère athlétique, complétée par le RPE.
//
// - Séries de travail : les séries à la charge réelle (charge × poulie) la plus lourde. Une charge plus lourde que
//   prévu devient donc la base (E03-REQ-06).
// - Reps d'abord : tant que les séries de travail restent sous le haut de la fourchette, même charge, une rep de plus
//   que la plus basse (E03-REQ-02).
// - La charge monte quand toutes les séries prévues atteignent le haut de la fourchette, ou dès qu'une série le dépasse
//   (E03-REQ-03). Mouvement à faire progresser : dès qu'une série touche le haut de la fourchette (E03-REQ-18).
//   De combien : la charge qui fait le bas de la fourchette avec 2 reps en réserve, d'après le meilleur
//   1RM estimé (Epley), au moins un pas de matériel (E03-REQ-04).
// - Toutes les séries de travail sous le bas de la fourchette : la charge baisse, au plus bas du pas d'en dessous et
//   du même recalage (E03-REQ-05).
// - RPE : une série de travail à RPE 10 bloque la montée (E03-REQ-07) ; une montée où toutes les séries de travail
//   sont à RPE 7 ou moins prend un pas de plus (E03-REQ-08) ; sinon la double progression seule (E03-REQ-09).

import 'enums.dart';
import 'loads.dart';
import 'physique.dart';

/// 1RM estimé (Epley) : une série de 1 rep (ou moins) vaut sa charge.
double estimatedOneRepMax(double kg, int reps) => reps <= 1 ? kg : kg * (1 + reps / 30);

/// Série faite (AD-6) : charge affichée en kg, rapport de la poulie au moment de la série, reps, RPE facultatif.
class DoneSet {
  const DoneSet({required this.weightKg, required this.reps, this.pulleyRatio, this.rpe});

  final double weightKg;
  final int reps;

  /// null : 1.
  final double? pulleyRatio;
  final double? rpe;

  /// Charge réelle : la charge affichée × le rapport de la poulie. Calculée, jamais stockée.
  double get realWeightKg => weightKg * (pulleyRatio ?? 1);
}

/// Pourquoi la charge ou les reps de la prochaine fois sont celles-là.
enum ProgressionHint {
  /// Même charge, une rep de plus.
  reps,

  /// La charge monte d'un pas de matériel.
  step,

  /// La charge monte de plus d'un pas : recalée sur le 1RM estimé, ou RPE bas.
  jump,

  /// Trop lourd : la charge baisse.
  down,

  /// La montée était due, mais une série de travail était à RPE 10 : même charge, haut de la fourchette.
  held,

  /// La montée était due, mais elle sortait un rapport du physique visé (E03-REQ-11, INV-8) : même charge, haut de
  /// la fourchette, comme [held]. [NextLoad.ratioGroup] nomme le rapport.
  ratio,
}

/// Charge et reps de la prochaine fois.
class NextLoad {
  const NextLoad({
    required this.weightKg,
    required this.reps,
    required this.hint,
    required this.fromWeightKg,
    required this.fromReps,
    required this.fromSets,
    this.ratioGroup,
  });

  /// Charge à afficher (valeur de la pile pour une poulie), en kg.
  final double weightKg;
  final int reps;
  final ProgressionHint hint;

  /// Base du calcul : charge réelle des séries de travail, leurs reps les plus hautes et leur nombre.
  final double fromWeightKg;
  final int fromReps;
  final int fromSets;

  /// Le groupe dont le rapport aux pecs a gardé la charge ([ProgressionHint.ratio]) ; null sinon (E03-REQ-12).
  final MuscleGroup? ratioGroup;

  @override
  String toString() => 'NextLoad($weightKg × $reps, ${hint.name}${ratioGroup == null ? '' : ' ${ratioGroup!.name}'})';
}

/// Charge et reps de la prochaine fois d'après les séries [sets] d'un exercice fait en séries, pour une prescription
/// de [plannedSets] séries de [repsMin] à [repsMax] reps sur [equipment] ([stack] : pile réglée ; [pulleyRatio] :
/// rapport de la poulie à régler la prochaine fois ; [focus] : mouvement à faire progresser, dont la charge monte dès
/// qu'une série de travail touche le haut de la fourchette). [sets] ne doit pas être vide.
NextLoad nextLoad(
  List<DoneSet> sets, {
  required int plannedSets,
  required int repsMin,
  required int repsMax,
  required Equipment equipment,
  StackSetting? stack,
  double pulleyRatio = 1,
  bool focus = false,
}) {
  if (sets.isEmpty) throw ArgumentError.value(sets, 'sets', 'au moins une série');
  final top = sets.map((s) => s.realWeightKg).reduce((a, b) => a > b ? a : b);
  final work = [
    for (final s in sets)
      if ((s.realWeightKg - top).abs() < 0.01) s,
  ];
  final low = work.map((s) => s.reps).reduce((a, b) => a < b ? a : b);
  final high = work.map((s) => s.reps).reduce((a, b) => a > b ? a : b);
  NextLoad result(double weightKg, int reps, ProgressionHint hint) =>
      NextLoad(weightKg: weightKg, reps: reps, hint: hint, fromWeightKg: top, fromReps: high, fromSets: work.length);

  final pile = nearestWeight(equipment, top / pulleyRatio, stack: stack);
  final oneMore = low + 1 < repsMax ? low + 1 : repsMax;
  // Poids du corps sans lest : seules les reps avancent.
  if (!(top > 0)) return result(pile, oneMore, ProgressionHint.reps);

  final scale = weightScale(equipment, stack: stack);
  // Valeur de pile dont la charge réelle tient sous [kg] ; la plus légère sinon.
  double below(double kg) => scale.lastWhere((x) => x * pulleyRatio <= kg + 0.01, orElse: () => scale.first);
  final best = work.map((s) => estimatedOneRepMax(s.realWeightKg, s.reps)).reduce((a, b) => a > b ? a : b);
  final fit = best / (1 + (repsMin + 2) / 30);

  final up = high > repsMax || (work.length >= plannedSets && low >= repsMax) || (focus && high >= repsMax);
  if (up) {
    if (work.any((s) => (s.rpe ?? 0) >= 10)) return result(pile, repsMax, ProgressionHint.held);
    final step = nextWeight(equipment, pile, stack: stack);
    var weight = step > below(fit) ? step : below(fit);
    if (work.every((s) => s.rpe != null && s.rpe! <= 7)) weight = nextWeight(equipment, weight, stack: stack);
    return result(weight, repsMin, weight > step + 0.001 ? ProgressionHint.jump : ProgressionHint.step);
  }
  if (high < repsMin) {
    final previous = previousWeight(equipment, pile, stack: stack);
    final fitted = below(fit);
    return result(previous < fitted ? previous : fitted, repsMin, ProgressionHint.down);
  }
  return result(pile, oneMore, ProgressionHint.reps);
}
