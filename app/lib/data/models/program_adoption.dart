// Tout ce que « Valider » enregistre d'un bloc à la fin de l'onboarding (E01-REQ-10.1, INV-1).

import 'package:fluide_engine/fluide_engine.dart';

class ProgramAdoption {
  ProgramAdoption({
    required this.sessionsPerWeek,
    required this.minutesPerSession,
    required this.muscles,
    required this.goal,
    required this.physique,
    required this.programName,
    required this.templateNames,
    required this.program,
    required this.now,
  }) {
    if (templateNames.length != program.sessions.length) {
      throw ArgumentError.value(templateNames, 'templateNames', 'un nom par séance type');
    }
  }

  /// Ta semaine.
  final int sessionsPerWeek;
  final int minutesPerSession;

  /// Réglages Fluide de chaque muscle suivi.
  final Map<Muscle, MuscleTarget> muscles;
  final GlobalGoal goal;
  final PhysiqueTarget physique;

  /// Noms affichés, donnés par l'UI (« Haut A », « Jambes B »…).
  final String programName;
  final List<String> templateNames;

  final GeneratedProgram program;

  /// Heure de la validation : date de création et semaine prévue en cours.
  final DateTime now;
}
