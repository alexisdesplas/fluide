// Une séance en construction : ses exercices et leurs séries du moment. Commun à l'adaptation à la semaine et aux
// ajustements d'un bloc ; interne au moteur.

import 'enums.dart';
import 'format_proposal.dart';
import 'volume.dart';
import 'week_adaptation.dart';

/// En séries classiques, seul : ni circuit, ni format chronométré.
bool isInSets(AdaptableItem item) => item.format == ExerciseFormat.series && !item.isCircuit && item.exerciseId != null;

/// Séries comptées par muscle, par le compteur de volume (AD-4).
Map<Muscle, int> countedByMuscle(List<ItemSlot> slots) => volumeOf([
  for (final s in slots)
    if (s.item.muscle case final muscle?)
      VolumeItem(
        muscle: muscle,
        format: s.format,
        // Les séries changent, jamais les rounds d'un format.
        sets: isInSets(s.item) ? s.sets : s.item.volumeSets,
        workSeconds: s.workSeconds,
      ),
]);

/// Un exercice de la séance en construction, avec ses séries du moment.
class ItemSlot implements PairableItem {
  ItemSlot(this.item, this.plannedSets, {this.isAdded = false}) : sets = plannedSets;

  ItemSlot copy() => ItemSlot(item, plannedSets, isAdded: isAdded)..sets = sets;

  final AdaptableItem item;

  /// Séries de la séance type ; 0 pour un exercice ajouté.
  final int plannedSets;
  @override
  int sets;

  /// Pris dans une autre séance type.
  final bool isAdded;

  @override
  Muscle? get muscle => item.muscle;

  /// Un exercice ajouté vient d'une autre séance type : il reste seul.
  @override
  bool get canPair => !isAdded && isInSets(item) && !item.isFocus && !item.isDiscarded && item.groupKey == null;

  @override
  ExerciseFormat get format => item.format;
  @override
  int get restSeconds => item.restSeconds;

  /// Un exercice ajouté est seul, hors du superset qu'il a dans l'autre séance type.
  @override
  String? get groupKey => isAdded ? null : item.groupKey;
  @override
  int? get rounds => item.rounds;
  @override
  int? get everySeconds => item.everySeconds;
  @override
  int? get workSeconds => item.workSeconds;
  @override
  int? get offSeconds => item.offSeconds;
  @override
  int? get timeSeconds => item.timeSeconds;
}
