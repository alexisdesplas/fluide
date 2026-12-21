// Réglages en base, relus pour préremplir une regénération du programme (E01-REQ-14.1).

import 'package:fluide_engine/fluide_engine.dart';

class CurrentSettings {
  const CurrentSettings({
    required this.sessionsPerWeek,
    required this.minutesPerSession,
    required this.muscles,
    required this.goal,
    required this.physique,
  });

  /// Ta semaine ; null si elle n'a jamais été enregistrée.
  final int? sessionsPerWeek;
  final int? minutesPerSession;

  /// Réglages Fluide de chaque muscle enregistré.
  final Map<Muscle, MuscleTarget> muscles;

  /// Profil ; null s'il n'a jamais été enregistré.
  final GlobalGoal? goal;
  final PhysiqueTarget? physique;
}
