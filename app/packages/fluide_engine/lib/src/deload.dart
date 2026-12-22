// Semaine de deload (E06-REQ-05 à 08) : la moitié des séries, des formats et des cibles de la semaine, aux mêmes charges.
// La même fonction sert à la copie du lancement, au volume prévu et à l'affichage : ils ne divergent pas.

import 'amrap.dart';
import 'enums.dart';

/// La moitié de [value], arrondie au-dessus, au moins 1.
int _half(int value) => value < 2 ? 1 : (value + 1) ~/ 2;

/// La cible de séries d'un muscle pendant le deload (E06-REQ-08) ; une cible de 0 reste 0.
int deloadTarget(int sets) => sets <= 0 ? 0 : _half(sets);

/// Ce qu'un exercice prévoit et que le deload divise. Un réglage que la séance type n'a pas est déjà remplacé par celui
/// que la séance prendrait (circuit, défaut du format).
class PlannedExercise {
  const PlannedExercise({required this.format, this.sets, this.rounds, this.timeSeconds, this.groupKey});

  final ExerciseFormat format;

  /// Séries prévues ; un Tabata et un EMOM ne s'en servent pas.
  final int? sets;

  /// Rounds d'un Tabata ou d'un EMOM ; tours visés d'un AMRAP, null tant qu'il n'a pas été fait.
  final int? rounds;

  /// Durée réglée d'un AMRAP ; null : d'après les séries prévues de son circuit.
  final int? timeSeconds;

  /// Les exercices en AMRAP qui se suivent avec la même clé font un seul circuit.
  final String? groupKey;
}

/// [items], dans l'ordre de la séance, avec leur volume de deload (E06-REQ-05, 06). En séries, les séries ; en Tabata et
/// en EMOM, les rounds ; en AMRAP, la durée du circuit, écrite sur chacun de ses exercices, ses séries et ses tours
/// visés. Rien d'autre ne change.
List<PlannedExercise> deloadExercises(List<PlannedExercise> items) {
  final circuits = [for (final i in items) i.format == ExerciseFormat.amrap ? i.groupKey : null];
  int? half(int? value) => value == null ? null : _half(value);

  PlannedExercise amrap(int index) {
    final circuit = [for (final i in amrapMembers(circuits, index)) items[i]];
    // Durée calculée sur les séries d'avant la division : son plancher de 8 min fausserait la moitié.
    final seconds =
        circuit.map((e) => e.timeSeconds ?? 0).where((s) => s > 0).firstOrNull ??
        amrapSeconds(circuit.fold(0, (sum, e) => sum + (e.sets ?? 0)));
    final item = items[index];
    return PlannedExercise(
      format: item.format,
      sets: half(item.sets),
      rounds: half(item.rounds),
      timeSeconds: _half(seconds),
      groupKey: item.groupKey,
    );
  }

  return [
    for (final (index, item) in items.indexed)
      switch (item.format) {
        ExerciseFormat.amrap => amrap(index),
        ExerciseFormat.series => PlannedExercise(
          format: item.format,
          sets: half(item.sets),
          rounds: item.rounds,
          timeSeconds: item.timeSeconds,
          groupKey: item.groupKey,
        ),
        ExerciseFormat.tabata || ExerciseFormat.emom => PlannedExercise(
          format: item.format,
          sets: item.sets,
          rounds: half(item.rounds),
          timeSeconds: item.timeSeconds,
          groupKey: item.groupKey,
        ),
      },
  ];
}
