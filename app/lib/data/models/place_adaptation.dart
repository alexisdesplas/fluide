// La séance du jour adaptée au lieu (E05) : la copie à lancer et ce qui y change. La séance type ne bouge pas (INV-2).

import 'package:fluide_engine/fluide_engine.dart';

import 'program_overview.dart';

class PlaceAdaptation {
  const PlaceAdaptation({
    required this.place,
    required this.planned,
    required this.adapted,
    required this.changes,
    required this.changedIds,
  });

  /// Rien ne change : à la salle.
  PlaceAdaptation.unchanged(TemplateOverview template, {this.place = PlaceKind.gym})
    : planned = template,
      adapted = template,
      changes = const [],
      changedIds = const {};

  final PlaceKind place;

  /// La séance avant le lieu, entière même pendant un deload.
  final TemplateOverview planned;

  /// La copie à lancer au lieu, entière elle aussi : le lancement la divise (E06-REQ-09).
  final TemplateOverview adapted;

  /// Ce qui change, avec les séries que la séance fera, dans l'ordre où ça se lit : les muscles retirés d'abord, puis
  /// l'ordre de la séance (E05-REQ-18).
  final List<PlaceChange> changes;

  /// Les lignes de [planned] remplacées, retirées, à une autre charge ou en tempo lent.
  final Set<String?> changedIds;

  int get changedCount => changedIds.length;

  bool get isChanged => changes.isNotEmpty;

  /// Aucun exercice de la séance ne se fait au lieu (E05-REQ-13).
  bool get isNothingFeasible => planned.items.isNotEmpty && adapted.items.isEmpty;
}

/// Un changement dû au lieu, avec de quoi dire pourquoi (E05-REQ-18).
sealed class PlaceChange {
  const PlaceChange();
}

/// Il ne reste aucun exercice de [muscle] : ses séries sortent de la séance (E05-REQ-15).
class MuscleRemoved extends PlaceChange {
  const MuscleRemoved({required this.muscle, required this.sets, required this.missingSets});
  final Muscle muscle;

  /// Séries comptées qui sortent de la séance (AD-4).
  final int sets;

  /// Celles qui restent dans les séries manquantes de la semaine ; 0 si la cible est atteinte ou illisible.
  final int missingSets;
}

/// [item] sort de la séance ; un autre exercice y travaille encore son muscle.
class ExerciseRemoved extends PlaceChange {
  const ExerciseRemoved({required this.item, required this.sets, required this.missingSets});
  final TemplateItemOverview item;
  final int sets;
  final int missingSets;
}

/// [planned] ne se fait pas au lieu à cause de [obstacle] : [item] prend sa place.
class ExerciseSwapped extends PlaceChange {
  const ExerciseSwapped({
    required this.planned,
    required this.item,
    required this.obstacle,
    required this.isSameMovement,
    required this.hasLoads,
  });
  final TemplateItemOverview planned;
  final TemplateItemOverview item;
  final PlaceObstacle obstacle;

  /// Même mouvement avec un autre matériel ; sinon un autre exercice du muscle.
  final bool isSameMovement;

  /// Le lieu a de quoi charger un exercice ; sinon tout s'y fait au poids du corps ou à l'élastique.
  final bool hasLoads;
}

/// Même exercice, à la charge proche qu'on a au lieu (E05-REQ-09).
class LoadChanged extends PlaceChange {
  const LoadChanged({required this.item, required this.plannedKg});

  /// La ligne, à la charge du lieu.
  final TemplateItemOverview item;
  final double plannedKg;
}

/// Même exercice et mêmes séries en tempo lent, à la charge la plus lourde du lieu sous [plannedKg] (E05-REQ-10, 19).
class SlowTempo extends PlaceChange {
  const SlowTempo({required this.item, required this.plannedKg});

  /// La ligne en tempo lent, à la charge du lieu.
  final TemplateItemOverview item;
  final double plannedKg;
}
