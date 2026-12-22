// Vue en lecture du programme en cours : ses séances types et la charge de référence de chaque exercice.

import 'package:fluide_engine/fluide_engine.dart';

class ProgramOverview {
  const ProgramOverview({required this.name, required this.templates, required this.otherProgramCount});

  final String name;
  final List<TemplateOverview> templates;

  /// Programmes enregistrés en plus de celui-ci.
  final int otherProgramCount;
}

class TemplateOverview {
  const TemplateOverview({required this.id, required this.name, required this.weekdays, required this.items});

  final String id;
  final String name;

  /// Jours de la semaine type (0 = lundi) où tombe cette séance.
  final List<int> weekdays;
  final List<TemplateItemOverview> items;
}

class TemplateItemOverview {
  const TemplateItemOverview({
    this.id,
    this.exerciseId,
    required this.name,
    required this.equipment,
    required this.format,
    required this.isCircuit,
    this.sets,
    this.repsMin,
    this.repsMax,
    this.referenceReps,
    this.referenceWeightKg,
    this.pulleyRatio,
    this.groupKey,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
    this.timeSeconds,
  });

  /// Ligne de la séance type en base ; null dans l'aperçu d'un programme proposé.
  final String? id;

  /// Exercice du catalogue (AD-9) ; null pour un circuit et dans l'aperçu d'un programme proposé.
  final String? exerciseId;

  /// Nom affiché : fiche du catalogue, ou nom du circuit.
  final String name;
  final Equipment equipment;
  final ExerciseFormat format;
  final bool isCircuit;
  final int? sets;
  final int? repsMin;
  final int? repsMax;

  /// Reps visées la prochaine fois ; pour un EMOM ou un Tabata, elles montent d'une par round (E07-REQ-19).
  final int? referenceReps;

  /// Charge affichée en kg (valeur de la pile pour une poulie).
  final double? referenceWeightKg;
  final double? pulleyRatio;
  final String? groupKey;
  final int? rounds;
  final int? everySeconds;
  final int? workSeconds;
  final int? offSeconds;
  final int? timeSeconds;
}
