// Une seule mesure de progression (AD-14, E06-REQ-44) : la même fonction classe les séries pour la meilleure série de
// la semaine, la tendance, les records, les badges et le bilan de bloc. Le score n'est jamais affiché (E06-REQ-44.7) :
// l'écran montre la série, « 80 kg × 10 ». Les règles de charge d'E03 et le physique visé gardent `estimatedOneRepMax`
// sans plafond.
//
// Les séries ne se comparent qu'à clé égale (AD-17) : même exercice, même matériel de séance, même rapport de poulie.

import 'dart:math' as math;

import 'enums.dart';
import 'progression.dart';
import 'units.dart';

/// Reps au-delà desquelles Epley dérive : plus haut, seules les reps départagent, à charge égale.
const liftScoreRepsCap = 12;

/// Poids du corps de référence, pour classer les séries au poids du corps lestées ; jamais affiché.
const referenceBodyweightKg = 75.0;

/// En deçà de ±3 % de score, la charge et les reps décident de la tendance.
const liftTrendTolerance = 0.03;

/// Écart de score sous lequel deux séries se valent, et écart de charge réelle sous lequel deux charges sont égales.
const _scoreTolerance = 0.01, _weightTolerance = 0.01;

/// Score d'une série (E06-REQ-44.1, 44.3) : le 1RM estimé d'Epley sur la charge réelle (AD-6), reps plafonnées à
/// [liftScoreRepsCap] ; une série de 1 rep vaut sa charge. Au poids du corps, [referenceBodyweightKg] plus le lest.
double liftScore(DoneSet set, {required bool isBodyweight}) => estimatedOneRepMax(
  isBodyweight ? referenceBodyweightKg + set.realWeightKg : set.realWeightKg,
  math.min(set.reps, liftScoreRepsCap),
);

/// Deux charges réelles égales à 0,01 kg près.
bool _sameWeight(DoneSet a, DoneSet b) => (a.realWeightKg - b.realWeightKg).abs() <= _weightTolerance + 1e-9;

/// Classe [a] face à [b] (E06-REQ-44.1, 44.2) : positif si [a] vaut mieux. Le score d'abord, à 0,01 près ; à charge
/// réelle égale, à 0,01 kg près, le plus de reps. Une série de 15 reps bat donc une série de 12 à la même charge.
int compareLiftSets(DoneSet a, DoneSet b, {required bool isBodyweight}) {
  final diff = liftScore(a, isBodyweight: isBodyweight) - liftScore(b, isBodyweight: isBodyweight);
  if (diff.abs() > _scoreTolerance) return diff > 0 ? 1 : -1;
  return _sameWeight(a, b) ? a.reps.compareTo(b.reps) : 0;
}

/// Ce qu'a fait un exercice entre deux semaines (E06-REQ-45, 46).
enum LiftTrend {
  up,
  flat,

  /// Stable, sur un muscle à maintenir : c'est ce qui est demandé (E06-REQ-46.1).
  holding,
  down,
}

/// La tendance de [first] à [last], les meilleures séries de la première et de la dernière semaine hors deload
/// (E06-REQ-45.2 à 45.4). Up : score à +3 % ou plus, ou dans ±3 % avec une charge réelle plus lourde, ou la même charge
/// et plus de reps. Down : score à −3 % ou moins, sans charge plus lourde. Flat sinon : une charge qui monte n'est
/// jamais une baisse, le pas de la double progression (100 × 12 puis 102,5 × 8) se lit Flat. Sur un muscle à maintenir
/// ([isMaintain], son statut d'aujourd'hui), Flat se dit Holding (E06-REQ-46.1) ; Down reste Down (E06-REQ-46.2).
LiftTrend liftTrend(DoneSet first, DoneSet last, {required bool isBodyweight, bool isMaintain = false}) {
  final from = liftScore(first, isBodyweight: isBodyweight), to = liftScore(last, isBodyweight: isBodyweight);
  final flat = isMaintain ? LiftTrend.holding : LiftTrend.flat;
  // Une série à 0 kg hors poids du corps a un score nul : seule une charge, ou des reps à charge égale, la dépassent.
  final ratio = from <= 0 ? (to > 0 ? double.infinity : 0.0) : to / from - 1;
  final isHeavier = !_sameWeight(first, last) && last.realWeightKg > first.realWeightKg;
  if (ratio >= liftTrendTolerance - 1e-9) return LiftTrend.up;
  if (ratio.abs() < liftTrendTolerance - 1e-9) {
    if (isHeavier || (_sameWeight(first, last) && last.reps > first.reps)) return LiftTrend.up;
    return flat;
  }
  return isHeavier ? flat : LiftTrend.down;
}

/// L'écart concret de [first] à [last] (E06-REQ-47.2) : la charge si elle a changé dans le sens de [trend], en unités
/// d'affichage (lbs pour les machines et les poulies, en différence de `kgToLbs` ; kg sinon, le lest au poids du corps) ;
/// sinon les reps. Une charge plus légère sous Up (60 × 6 → 55 × 12) se lit donc « +6 reps », jamais « Up −5 kg ». Une
/// charge réelle changée qui s'affiche pareil en lbs se lit aux reps. Jamais de score ni de 1RM (E06-REQ-44.7).
({double? weight, int? reps}) liftDelta(DoneSet first, DoneSet last, {required Equipment equipment, LiftTrend? trend}) {
  if (!_sameWeight(first, last)) {
    final weight = equipment.readsInLbs
        ? (kgToLbs(last.weightKg) - kgToLbs(first.weightKg)).toDouble()
        : ((last.weightKg - first.weightKg) * 100).round() / 100;
    final isAgainstTrend = (trend == LiftTrend.up && weight < 0) || (trend == LiftTrend.down && weight > 0);
    if (weight != 0 && !isAgainstTrend) return (weight: weight, reps: null);
  }
  return (weight: null, reps: last.reps - first.reps);
}

/// Clé d'une tendance et d'un record (AD-17) : l'exercice, le matériel copié dans la séance, et le rapport de poulie de
/// la série arrondi au centième (1 sans poulie).
typedef LiftKey = ({String exerciseId, Equipment equipment, double pulleyRatio});

/// La clé d'une série de [exerciseId] faite avec [equipment] et le rapport [pulleyRatio] (null : 1).
LiftKey liftKey(String exerciseId, Equipment equipment, double? pulleyRatio) =>
    (exerciseId: exerciseId, equipment: equipment, pulleyRatio: ((pulleyRatio ?? 1) * 100).round() / 100);
