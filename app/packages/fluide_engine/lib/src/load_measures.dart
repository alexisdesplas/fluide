// Mesures de la progression (E03-REQ-20 à 22), lues sur les séries déjà stockées : charges proposées acceptées
// (OKR-5), meilleure charge de la semaine (OKR-4), séries à RPE 10 de la semaine (garde-fou Pas de forçage).
// La semaine d'une série est celle de sa séance, heure locale (AD-5).

import 'progression.dart';
import 'week.dart';

/// Une série et l'instant où sa séance a commencé.
class DatedSet {
  const DatedSet({required this.performedAt, required this.set});

  final DateTime performedAt;
  final DoneSet set;
}

/// La charge notée [doneKg] est-elle la charge proposée [proposedKg], à 0,01 kg près ? null sans proposition :
/// séance importée, ou 0 kg (poids du corps, où le moteur ne propose pas de charge) ; la série n'entre pas dans le taux.
bool? isWeightAsProposed(double? proposedKg, double doneKg) =>
    proposedKg == null || proposedKg <= 0 ? null : (proposedKg - doneKg).abs() <= 0.01 + 1e-9;

/// Charges proposées et acceptées telles quelles (OKR-5).
class WeightAcceptance {
  const WeightAcceptance({required this.accepted, required this.proposed});

  /// Séries faites à la charge proposée.
  final int accepted;

  /// Séries qui avaient une charge proposée.
  final int proposed;

  /// Part acceptée, de 0 à 1 ; null sans aucune proposition.
  double? get rate => proposed == 0 ? null : accepted / proposed;
}

/// Compte les séries acceptées parmi des couples (charge proposée, charge notée).
WeightAcceptance weightAcceptance(Iterable<({double? proposedKg, double doneKg})> sets) {
  var accepted = 0, proposed = 0;
  for (final s in sets) {
    switch (isWeightAsProposed(s.proposedKg, s.doneKg)) {
      case true:
        accepted++;
        proposed++;
      case false:
        proposed++;
      case null:
    }
  }
  return WeightAcceptance(accepted: accepted, proposed: proposed);
}

/// Meilleure série de chaque semaine (lundi 00:00 local) : la charge réelle la plus lourde, puis le plus de reps.
Map<DateTime, T> bestSetByWeek<T extends DatedSet>(Iterable<T> sets) {
  final best = <DateTime, T>{};
  for (final s in sets) {
    final week = weekStart(s.performedAt);
    final known = best[week];
    if (known == null || isBetterSet(s.set, known.set)) best[week] = s;
  }
  return best;
}

/// [a] vaut-elle mieux que [b] : une charge réelle plus lourde, ou la même et plus de reps ?
bool isBetterSet(DoneSet a, DoneSet b) {
  final diff = a.realWeightKg - b.realWeightKg;
  if (diff.abs() >= 0.01) return diff > 0;
  return a.reps > b.reps;
}

/// Séries notées RPE 10 de chaque semaine (lundi 00:00 local) ; 0 pour une semaine faite sans RPE 10.
Map<DateTime, int> rpe10SetsByWeek(Iterable<DatedSet> sets) {
  final counts = <DateTime, int>{};
  for (final s in sets) {
    final week = weekStart(s.performedAt);
    counts[week] = (counts[week] ?? 0) + ((s.set.rpe ?? 0) >= 10 ? 1 : 0);
  }
  return counts;
}
