// Réglages en base, relus pour préremplir une regénération du programme (E01-REQ-14.1) et pour écarter des exercices
// des propositions (E01-REQ-13.6, 14.13).

import 'package:fluide_engine/fluide_engine.dart';

class CurrentSettings {
  const CurrentSettings({
    required this.sessionsPerWeek,
    required this.minutesPerSession,
    required this.muscles,
    required this.goal,
    required this.physique,
    this.focusExerciseIds = const [],
    this.preferences = const {},
    this.absentExerciseIds = const {},
  });

  /// Ta semaine ; null si elle n'a jamais été enregistrée.
  final int? sessionsPerWeek;
  final int? minutesPerSession;

  /// Réglages Fluide de chaque muscle enregistré.
  final Map<Muscle, MuscleTarget> muscles;

  /// Profil ; null s'il n'a jamais été enregistré.
  final GlobalGoal? goal;
  final PhysiqueTarget? physique;

  /// Mouvements à faire progresser (E03-REQ-16), du plus ancien choix au plus récent : une regénération ajoute ceux
  /// que sa proposition ne contient pas (E03-REQ-19).
  final List<String> focusExerciseIds;

  /// Préférence de chaque exercice réglé (E01-REQ-14.14) ; un exercice absent d'ici est neutre.
  final Map<String, Preference> preferences;

  /// Exercices absents de la salle.
  final Set<String> absentExerciseIds;

  /// Exercices écartés de toute proposition : marqués « douleur » ou absents de la salle (E01-REQ-13.6, 14.13).
  Set<String> get discardedExerciseIds => {
    ...absentExerciseIds,
    for (final MapEntry(key: id, value: preference) in preferences.entries)
      if (preference == Preference.pain) id,
  };
}
