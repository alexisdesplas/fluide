// Vue en lecture du programme en cours : ses séances types et la charge de référence de chaque exercice.

import 'package:fluide_engine/fluide_engine.dart';

class ProgramOverview {
  const ProgramOverview({required this.name, required this.templates, required this.otherProgramCount});

  final String name;
  final List<TemplateOverview> templates;

  /// Programmes enregistrés en plus de celui-ci.
  final int otherProgramCount;

  /// Ce qu'un nouveau programme, tout en séries, retirerait de celui-ci (E01-REQ-14.15), dans l'ordre de
  /// [RetiredFormat]. Un circuit chronométré compte pour le circuit et pour son format.
  List<RetiredFormat> get retiredFormats {
    final items = [for (final t in templates) ...t.items];
    bool has(ExerciseFormat format) => items.any((i) => i.format == format);
    return [
      if (templates.any((t) => t.hasSuperset)) RetiredFormat.superset,
      if (has(ExerciseFormat.emom)) RetiredFormat.emom,
      if (has(ExerciseFormat.tabata)) RetiredFormat.tabata,
      if (has(ExerciseFormat.amrap)) RetiredFormat.amrap,
      if (items.any((i) => i.isCircuit)) RetiredFormat.circuit,
    ];
  }
}

/// Ce que la regénération ne garde pas.
enum RetiredFormat { superset, emom, tabata, amrap, circuit }

class TemplateOverview {
  const TemplateOverview({required this.id, required this.name, required this.weekdays, required this.items});

  final String id;
  final String name;

  /// Jours de la semaine type (0 = lundi) où tombe cette séance.
  final List<int> weekdays;
  final List<TemplateItemOverview> items;

  /// Au moins deux exercices en séries liés, selon la règle du moteur (E07-REQ-15).
  bool get hasSuperset {
    final slots = [
      for (final i in items)
        SupersetSlot(groupKey: i.groupKey, isTimed: i.isCircuit || i.format != ExerciseFormat.series),
    ];
    return [for (final (index, _) in slots.indexed) index].any((index) => supersetMembers(slots, index) != null);
  }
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
