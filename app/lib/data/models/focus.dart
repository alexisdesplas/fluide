// Mouvements à faire progresser, tels que les écrans Réglages › À faire progresser les lisent (E03, story 3.3).

import 'package:fluide_engine/fluide_engine.dart';

/// Un mouvement à faire progresser : l'exercice, la séance type qui le porte et ce qu'elle prévoit la prochaine fois.
class FocusMovement {
  const FocusMovement({
    required this.exerciseId,
    required this.name,
    required this.muscle,
    required this.equipment,
    this.templateName,
    this.nextWeightKg,
    this.nextReps,
    this.pulleyRatio,
  });

  final String exerciseId;
  final String name;
  final Muscle muscle;

  /// Matériel réglé sur l'exercice, sinon celui du catalogue : la charge de référence est exprimée pour lui.
  final Equipment equipment;

  /// La première séance type du programme en cours qui porte l'exercice ; null s'il n'est dans aucune.
  final String? templateName;

  /// Charge et reps de la prochaine fois dans cette séance type, s'il y est en séries ; null sinon. Sans reps de
  /// référence, la séance propose le haut de la fourchette.
  final double? nextWeightKg;
  final int? nextReps;
  final double? pulleyRatio;
}

/// Les mouvements à faire progresser, du plus ancien choix au plus récent, et les exercices du programme en cours.
class FocusOverview {
  const FocusOverview({required this.movements, required this.programExerciseIds, required this.hasProgram});

  static const empty = FocusOverview(movements: [], programExerciseIds: {}, hasProgram: false);

  final List<FocusMovement> movements;

  /// Exercices portés par une séance type du programme en cours, quel que soit leur format.
  final Set<String> programExerciseIds;
  final bool hasProgram;

  bool isFocus(String exerciseId) => movements.any((m) => m.exerciseId == exerciseId);
}
