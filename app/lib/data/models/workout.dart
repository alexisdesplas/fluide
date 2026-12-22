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
    this.plannedReps,
    this.groupKey,
    this.pulleyRatio,
    this.stack,
    this.photoAssets = const [],
    this.muscle,
    this.templateItemId,
    this.swappedFromExerciseId,
    this.swapReason,
    this.isKeptInTemplate = false,
    this.isFavorite = false,
    this.isTempo = false,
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

  /// Reps de référence de la séance type au lancement (E03) ; null : pas encore calculées.
  final int? plannedReps;
  final String? groupKey;

  /// Rapport de la poulie réglé sur l'exercice ; null : 1.
  final double? pulleyRatio;

  /// Pile réglée sur la machine ; null : par 5 lbs.
  final StackSetting? stack;

  /// Photos du mouvement dans les assets ; vide sans photo.
  final List<String> photoAssets;

  /// Séries notées, dans l'ordre.
  final List<NotedSet> sets;

  /// Muscle de l'exercice dans le catalogue ; null pour un circuit ou un exercice inconnu.
  final Muscle? muscle;

  /// L'élément de séance type copié au lancement ; null pour une séance importée.
  final String? templateItemId;

  /// L'exercice de la séance type que celui-ci remplace ; null sans remplacement.
  final String? swappedFromExerciseId;
  final SwapReason? swapReason;

  /// Le remplaçant prendra la place de l'exercice dans sa séance type à la fin de la séance (INV-9).
  final bool isKeptInTemplate;

  /// L'exercice est en favori (préférence de l'utilisateur).
  final bool isFavorite;

  /// Tempo lent (charge trop légère pour le lieu, séances importées) : ses séries ne font pas progresser la charge.
  final bool isTempo;

  /// Exercice pris à la place d'un autre pendant la séance.
  bool get isReplacement => swappedFromExerciseId != null;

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

  /// Le superset de [entry] vu depuis lui (membres, tour, tours, suite) ; null hors superset (E07-REQ-15, 16).
  Superset? supersetOf(WorkoutEntry entry) {
    final index = entries.indexOf(entry);
    final slots = supersetSlotsOf(entries);
    final members = supersetMembers(slots, index);
    if (members == null) return null;
    final noted = [...slots]..[index] = slots[index].withDone(slots[index].done + 1);
    return Superset(
      members: [for (final i in members) SupersetMember(entry: entries[i], doneRounds: slots[i].done)],
      round: slots[index].done + 1,
      rounds: supersetRounds(slots, members),
      next: switch (stepAfterSet(noted, index)!) {
        SupersetChain(:final index) => ChainNext(entries[index]),
        SupersetRest(:final index, :final lastMember) => RoundNext(
          restSeconds: entries[lastMember].rest,
          round: slots[index].done + (index == entries.indexOf(entry) ? 2 : 1),
        ),
        SupersetDone(:final lastMember) => switch (entryAfter(entries, lastMember, complete: {entry.id})) {
          final after? => ExerciseNext(restSeconds: entries[lastMember].rest, entry: after),
          null => const NothingNext(),
        },
      },
    );
  }
}

/// Les exercices [entries] vus par la règle du superset du moteur : groupe, format, séries faites et prévues.
/// Un remplaçant pris en cours de superset compte aussi les séries de l'exercice qu'il remplace : il continue le même
/// tour que les autres membres.
List<SupersetSlot> supersetSlotsOf(List<WorkoutEntry> entries) {
  int carried(WorkoutEntry e) => e.groupKey == null || e.templateItemId == null
      ? 0
      : entries
            .where((o) => o.groupKey == null && o.templateItemId == e.templateItemId)
            .fold(0, (sum, o) => sum + o.sets.length);
  return [
    for (final e in entries)
      SupersetSlot(
        groupKey: e.groupKey,
        isTimed: e.isTimed,
        done: e.sets.length + carried(e),
        planned: e.targetSets + carried(e),
      ),
  ];
}

/// Un superset de la séance en cours, vu depuis l'un de ses membres (E07-REQ-16).
class Superset {
  const Superset({required this.members, required this.round, required this.rounds, required this.next});

  /// Les exercices liés, dans l'ordre (2 ou 3).
  final List<SupersetMember> members;

  /// Le tour de la série à faire : tours faits par le membre vu, plus un.
  final int round;

  /// Nombre de tours : les séries prévues du membre qui en a le plus.
  final int rounds;

  /// Ce qui suivra la série à faire.
  final SupersetNext next;

  bool get isLastRound => round >= rounds;
}

/// Un exercice du superset et les tours qu'il a faits.
class SupersetMember {
  const SupersetMember({required this.entry, required this.doneRounds});
  final WorkoutEntry entry;
  final int doneRounds;
}

/// Ce qui suit la série à faire d'un superset (E07-REQ-16.2).
sealed class SupersetNext {
  const SupersetNext();
}

/// L'exercice suivant du tour, sans repos.
class ChainNext extends SupersetNext {
  const ChainNext(this.entry);
  final WorkoutEntry entry;
}

/// Le repos, puis le tour [round].
class RoundNext extends SupersetNext {
  const RoundNext({required this.restSeconds, required this.round});
  final int restSeconds;
  final int round;
}

/// Superset fini : le repos, puis un autre exercice de la séance.
class ExerciseNext extends SupersetNext {
  const ExerciseNext({required this.restSeconds, required this.entry});
  final int restSeconds;
  final WorkoutEntry entry;
}

/// Plus rien à faire après cette série.
class NothingNext extends SupersetNext {
  const NothingNext();
}

/// L'exercice qui suit [index] : le suivant qui reste à faire (un format chronométré s'affiche avec Suivant), sinon un
/// exercice resté incomplet plus haut ; null quand tout est fait. Les ids de [complete] comptent comme finis (la suite
/// annoncée avant que la série soit notée).
WorkoutEntry? entryAfter(List<WorkoutEntry> entries, int index, {Set<String> complete = const {}}) {
  bool open(WorkoutEntry e) => !e.isTimed && !e.isComplete && !complete.contains(e.id);
  for (final e in entries.skip(index + 1)) {
    if (e.isTimed || open(e)) return e;
  }
  for (final e in entries.take(index)) {
    if (open(e)) return e;
  }
  return null;
}

/// Ce que [noteSet] a changé après la série.
class NoteOutcome {
  const NoteOutcome({required this.setId, required this.nextEntryId, required this.restSeconds, this.restEndsAt});

  final String setId;

  /// L'exercice à faire ensuite (le même tant que ses séries ne sont pas toutes notées) ; null s'il ne reste rien.
  final String? nextEntryId;

  /// Repos à lancer après cette série ; null sans repos : dernière série de la séance, ou enchaînement d'un superset.
  final int? restSeconds;

  /// Fin du repos quand le dépôt l'a déjà écrite avec la série (superset, INV-3) ; null sinon.
  final DateTime? restEndsAt;
}

/// Une séance terminée, pour le bilan (E02-REQ-23).
class FinishedWorkout {
  const FinishedWorkout({
    required this.name,
    required this.startedAt,
    required this.endedAt,
    required this.entries,
    this.nextLoads = const {},
  });

  final String name;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Exercices qui ont au moins une série notée.
  final List<WorkoutEntry> entries;

  /// Charge et reps de la prochaine fois de chaque exercice fait en séries, par id d'entrée (E03-REQ-15).
  final Map<String, NextLoad> nextLoads;
}

/// La dernière fois qu'un exercice a été fait, dans une séance terminée.
class LastPerformance {
  const LastPerformance({required this.date, required this.sets, required this.weightKg});

  final DateTime date;

  /// Séries notées ce jour-là.
  final int sets;

  /// Charge de la dernière série, en kg affichés.
  final double weightKg;
}

/// Un exercice proposé par la feuille Remplacer.
class Replacement {
  const Replacement({
    required this.exerciseId,
    required this.name,
    required this.equipment,
    required this.isFavorite,
    this.photoAssets = const [],
    this.last,
  });

  final String exerciseId;
  final String name;
  final Equipment equipment;
  final bool isFavorite;

  /// Photos du mouvement dans les assets ; la feuille montre la première en vignette.
  final List<String> photoAssets;

  /// null : jamais fait.
  final LastPerformance? last;
}

/// Ce que la feuille Remplacer propose pour un exercice de la séance (E02-REQ-13, 14).
class ReplacementChoices {
  const ReplacementChoices({
    required this.entryId,
    required this.exerciseName,
    required this.originExerciseId,
    required this.originName,
    required this.templateName,
    required this.sameMovement,
    required this.sameMuscle,
    this.muscle,
  });

  final String entryId;

  /// L'exercice à remplacer.
  final String exerciseName;

  /// L'exercice de la séance type : celui qu'un « je préfère celui-ci » remplace.
  final String originExerciseId;
  final String originName;

  /// Nom de la séance type.
  final String templateName;
  final Muscle? muscle;

  /// Même mouvement, autre matériel : un exercice par matériel.
  final List<Replacement> sameMovement;

  /// Autres exercices du muscle, favoris d'abord.
  final List<Replacement> sameMuscle;

  bool get isEmpty => sameMovement.isEmpty && sameMuscle.isEmpty;
}
