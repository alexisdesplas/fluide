// Séance en cours et séance terminée, telles que l'écran de séance les lit (E02).

import 'package:fluide_engine/fluide_engine.dart';

/// Séries prévues quand la séance type n'en dit rien.
const defaultPlannedSets = 3;

/// Repos prévu quand la séance type n'en dit rien, en secondes.
const defaultRestSeconds = 90;

/// Reps proposées quand la séance type n'a pas de fourchette.
const defaultReps = 10;

/// Série notée (AD-6) : charge affichée en kg, rapport de la poulie, reps, RPE facultatif.
class NotedSet {
  const NotedSet({
    required this.id,
    required this.position,
    required this.weightKg,
    required this.reps,
    this.pulleyRatio,
    this.rpe,
  });

  final String id;
  final int position;
  final double weightKg;
  final double? pulleyRatio;
  final int reps;
  final double? rpe;
}

/// Exercice (ou circuit) d'une séance, avec sa prescription copiée de la séance type et ses séries notées.
class WorkoutEntry {
  const WorkoutEntry({
    required this.id,
    required this.position,
    required this.name,
    required this.equipment,
    required this.format,
    required this.isCircuit,
    required this.sets,
    this.exerciseId,
    this.plannedSets,
    this.repsMin,
    this.repsMax,
    this.restSeconds,
    this.plannedWeightKg,
    this.groupKey,
    this.pulleyRatio,
    this.stack,
    this.photoAssets = const [],
  });

  final String id;
  final int position;
  final String? exerciseId;
  final String name;

  /// Matériel réglé sur l'exercice, sinon celui du catalogue : il fixe les pas de charge.
  final Equipment equipment;
  final ExerciseFormat format;
  final bool isCircuit;
  final int? plannedSets;
  final int? repsMin;
  final int? repsMax;
  final int? restSeconds;
  final double? plannedWeightKg;
  final String? groupKey;

  /// Rapport de la poulie réglé sur l'exercice ; null : 1.
  final double? pulleyRatio;

  /// Pile réglée sur la machine ; null : par 5 lbs.
  final StackSetting? stack;

  /// Photos du mouvement dans les assets ; vide sans photo.
  final List<String> photoAssets;

  /// Séries notées, dans l'ordre.
  final List<NotedSet> sets;

  /// Circuit ou format chronométré : copié dans la séance, mené avec les formats (E07).
  bool get isTimed => isCircuit || format != ExerciseFormat.series;
  int get targetSets => plannedSets ?? defaultPlannedSets;
  int get rest => restSeconds ?? defaultRestSeconds;
  bool get isComplete => !isTimed && sets.length >= targetSets;
  NotedSet? get lastSet => sets.isEmpty ? null : sets.last;
}

/// La séance en cours : ses exercices, l'exercice à faire et le repos en cours.
class CurrentWorkout {
  const CurrentWorkout({
    required this.sessionId,
    required this.name,
    required this.startedAt,
    required this.entries,
    this.currentEntryId,
    this.restEndsAt,
    this.restSeconds,
  });

  final String sessionId;
  final String name;
  final DateTime startedAt;
  final List<WorkoutEntry> entries;
  final String? currentEntryId;

  /// Heure de fin du repos en cours (AD-10) ; null sans repos.
  final DateTime? restEndsAt;
  final int? restSeconds;

  int? get currentIndex {
    final i = entries.indexWhere((e) => e.id == currentEntryId);
    return i < 0 ? null : i;
  }

  WorkoutEntry? get currentEntry => switch (currentIndex) {
    final i? => entries[i],
    null => null,
  };

  /// Toutes les séries prévues sont notées, et l'écran n'est pas sur un format chronométré.
  bool get allSetsDone =>
      entries.where((e) => !e.isTimed).every((e) => e.isComplete) && !(currentEntry?.isTimed ?? false);

  bool get hasSets => entries.any((e) => e.sets.isNotEmpty);
}

/// Ce que [noteSet] a changé après la série.
class NoteOutcome {
  const NoteOutcome({required this.setId, required this.nextEntryId, required this.restSeconds});

  final String setId;

  /// L'exercice à faire ensuite (le même tant que ses séries ne sont pas toutes notées) ; null s'il ne reste rien.
  final String? nextEntryId;

  /// Repos à lancer après cette série ; null après la dernière série de la séance.
  final int? restSeconds;
}

/// Une séance terminée, pour le bilan (E02-REQ-23).
class FinishedWorkout {
  const FinishedWorkout({required this.name, required this.startedAt, required this.endedAt, required this.entries});

  final String name;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Exercices qui ont au moins une série notée.
  final List<WorkoutEntry> entries;
}
