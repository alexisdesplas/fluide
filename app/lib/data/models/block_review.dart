// Bilan d'un bloc (E06, story 3) : ce que ses semaines finies ont donné, et les séries proposées pour le bloc suivant.
// Les calculs viennent du moteur (AD-3) ; l'objectif et les mouvements, de Progress.

import 'package:fluide_engine/fluide_engine.dart';

import 'progress_overview.dart';

class BlockReview {
  const BlockReview({
    required this.block,
    required this.weeks,
    required this.averageGoal,
    required this.startingGoal,
    required this.startingLiftsUp,
    required this.focusLifts,
    required this.weightAcceptance,
    required this.adjustments,
    required this.musclesWithoutRoom,
    required this.musclesWithMissedWorkouts,
  });

  /// La semaine de deload, dans son bloc.
  final BlockPosition block;

  /// Les semaines finies avant le deload, au moins une (un deload avancé avant E06-REQ-77 en laisse moins de quatre).
  final List<BlockReviewWeek> weeks;

  /// Moyenne des objectifs de [weeks], de 0 à 1 (E06-REQ-20) ; null sans cible.
  final double? averageGoal;

  /// Le même objectif avant Fluide, sur l'historique repris de la PWA et ses cibles d'origine (OKR-2, E06-REQ-24) ;
  /// null sans l'un ou l'autre.
  final double? startingGoal;

  /// Mouvements choisis montés pendant les quatre dernières semaines de la PWA (OKR-4, E06-REQ-24) ; null si aucun n'y a
  /// été fait. Pas affiché.
  final int? startingLiftsUp;

  /// Les mouvements à faire progresser, tels que Progress les montre (E06-REQ-21).
  final List<LiftOverview> focusLifts;

  /// Charges proposées faites telles quelles pendant [weeks] (E06-REQ-22).
  final WeightAcceptance weightAcceptance;

  /// Ce qui est proposé, muscle par muscle ; vide : rien à ajuster.
  final List<ProposedAdjustment> adjustments;

  /// Restés sous leur cible, toutes séances faites, mais aucun exercice ne peut recevoir de série en plus : limites
  /// atteintes, ou rien en séries pour ce muscle.
  final List<Muscle> musclesWithoutRoom;

  /// Restés sous leur cible alors que des séances manquaient : rien n'est proposé (E06-REQ-25).
  final List<Muscle> musclesWithMissedWorkouts;

  int get completeWeeks => weeks.where((w) => w.isComplete).length;

  /// Un mouvement au moins a deux semaines à comparer dans le bloc : il a une tendance (E06-REQ-45.6).
  bool get canCompareLifts => focusLifts.any((l) => l.progress?.blockTrend != null);

  /// Mouvements montés : leur tendance de la semaine 1 à la dernière semaine d'entraînement est Up (E06-REQ-21.2,
  /// `blockTrend`). Progress juge, lui, les 6 dernières semaines.
  int get focusLiftsUp => focusLifts.where((l) => l.wentUpInBlock).length;
}

/// Une semaine finie du bloc.
class BlockReviewWeek {
  const BlockReviewWeek({required this.week, required this.isComplete, required this.rpe10Sets});

  /// Numéro dans le bloc, à partir de 1.
  final int week;

  /// Toutes ses séances prévues sont faites (E06-REQ-19).
  final bool isComplete;

  /// Séries notées RPE 10 (E06-REQ-23).
  final int rpe10Sets;
}

/// Des séries en plus pour un muscle : une décision (E06-REQ-27).
class ProposedAdjustment {
  const ProposedAdjustment({required this.muscle, required this.weeks, required this.lines, this.isAccepted});

  final Muscle muscle;

  /// Les semaines où il est resté sous sa cible, toutes séances faites.
  final List<int> weeks;

  /// Un par exercice, au moins un.
  final List<AdjustmentLine> lines;

  /// Le choix enregistré pour cette même proposition ; null : à décider.
  final bool? isAccepted;

  int get addedSets => lines.fold(0, (sum, l) => sum + l.setsTo - l.setsFrom);

  /// La même proposition : les mêmes exercices, aux mêmes séries. Un choix ne vaut que pour elle.
  bool isSameAs(ProposedAdjustment other) =>
      muscle == other.muscle &&
      lines.length == other.lines.length &&
      lines.indexed.every((l) => l.$2.isSameAs(other.lines[l.$1]));
}

/// Un exercice de séance type et ses séries, avant et après.
class AdjustmentLine {
  const AdjustmentLine({
    required this.itemId,
    required this.exerciseId,
    required this.exerciseName,
    required this.templateName,
    required this.setsFrom,
    required this.setsTo,
    required this.minutesBefore,
    required this.minutesAfter,
  });

  final String itemId;
  final String exerciseId;
  final String exerciseName;
  final String templateName;
  final int setsFrom;
  final int setsTo;

  /// Durée estimée de la séance type, sans puis avec les séries de ce seul ajustement.
  final int minutesBefore;
  final int minutesAfter;

  bool isSameAs(AdjustmentLine other) =>
      itemId == other.itemId && exerciseId == other.exerciseId && setsFrom == other.setsFrom && setsTo == other.setsTo;
}

/// Des séries acceptées au bilan ne sont pas entrées dans les séances types, le lundi venu.
enum DroppedAdjustments {
  /// Aucune n'y est entrée.
  all,

  /// D'autres y sont entrées.
  some,
}
