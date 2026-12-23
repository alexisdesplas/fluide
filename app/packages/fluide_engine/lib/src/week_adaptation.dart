// Séance adaptée à la semaine (E04, story 2) : au lancement, la séance type est comparée à la part du jour de chaque
// muscle (`setsPerSession`). Ce qui manque s'ajoute en séries, sans dépasser 10 séries par muscle ni le temps par
// séance. Rien n'est écrit ici : l'app propose le résultat, et seule la copie du jour change (INV-1, INV-2).

import 'dart:math' as math;

import 'enums.dart';
import 'format_proposal.dart';
import 'item_slot.dart';
import 'program_generator.dart';
import 'week_gap.dart';

/// Séries d'un muscle dans une séance au-delà desquelles l'adaptation n'ajoute plus rien (E04-REQ-11.1).
const maxAdaptedSetsPerMuscle = 10;

/// Séries ajoutées au plus à un exercice déjà prévu, avant de passer au suivant.
const maxSetsAddedPerExercise = 2;

/// Un exercice d'une séance type, vu par l'adaptation : ce que lit l'estimation de durée, plus son muscle et ce qui
/// l'empêche de changer. Réglages absents : déjà remplacés par ceux que la séance joue.
abstract interface class AdaptableItem implements EstimatedItem {
  String get id;

  /// Exercice du catalogue ; null pour un circuit.
  String? get exerciseId;

  /// Muscle travaillé ; null pour un exercice inconnu.
  Muscle? get muscle;
  bool get isCircuit;

  /// Mouvement à faire progresser : ses séries ne se retirent jamais.
  bool get isFocus;

  /// Écarté (en douleur, ou absent de la salle) : aucune série ne lui est ajoutée.
  bool get isDiscarded;

  /// Ce qu'il prévoit pour le compteur de volume (AD-4) : ses séries, les rounds de son format, les tours d'un AMRAP.
  int get volumeSets;
}

/// Un exercice dont les séries changent dans la séance adaptée.
class AdaptedItem {
  const AdaptedItem({
    required this.id,
    required this.plannedSets,
    required this.sets,
    required this.gap,
    this.isAdded = false,
  });

  /// L'élément de séance type : celui de la séance, ou d'une autre séance type pour un exercice ajouté.
  final String id;

  /// Séries de la séance type ; 0 pour un exercice ajouté.
  final int plannedSets;
  final int sets;

  /// Le muscle face à sa cible de la semaine.
  final MuscleGap gap;

  /// Pris dans une autre séance type.
  final bool isAdded;

  @override
  String toString() => 'AdaptedItem($id $plannedSets → $sets)';
}

/// La séance adaptée : ce qui change par rapport à la séance type.
class WeekAdaptation {
  const WeekAdaptation({required this.increased, required this.added, required this.reduced});

  /// Exercices de la séance avec des séries en plus, le muscle le plus en retard d'abord.
  final List<AdaptedItem> increased;

  /// Exercices ajoutés à la fin de la séance, dans cet ordre.
  final List<AdaptedItem> added;

  /// Exercices de la séance avec des séries en moins, le muscle le moins en retard d'abord.
  final List<AdaptedItem> reduced;

  /// Tout ce qui change, dans l'ordre où le montrer : muscle par muscle, ce qui s'ajoute, puis ce qui se retire.
  List<AdaptedItem> get changes => [
    for (final muscle in {for (final i in increased) i.gap.muscle, for (final i in added) i.gap.muscle}) ...[
      ...increased.where((i) => i.gap.muscle == muscle),
      ...added.where((i) => i.gap.muscle == muscle),
    ],
    ...reduced,
  ];
}

/// La séance [session] adaptée à la semaine (E04-REQ-08 à 12) ; null si aucune série ne s'ajoute.
///
/// [known] : les exercices des autres séances types, dans l'ordre du programme. [gaps] : ceux de [muscleGaps], dans leur
/// ordre. [remaining] : séances qui restent, celle-ci comprise. [minutes] : temps par séance ; null, sans limite.
///
/// Un muscle que la séance ne travaille pas attend la sienne, sauf à la dernière séance de la semaine.
///
/// [pairsToFit] : la séance passe en supersets avant de perdre des séries (E07-REQ-33.1) ; le temps se juge alors sur
/// la séance liée comme le proposera `proposeFormat`, et des séries ne se retirent que si cela ne suffit pas (33.2).
WeekAdaptation? adaptToWeek({
  required List<AdaptableItem> session,
  required List<AdaptableItem> known,
  required List<MuscleGap> gaps,
  required int remaining,
  int? minutes,
  bool pairsToFit = false,
}) {
  var slots = [for (final item in session) ItemSlot(item, item.sets)];
  final planned = countedByMuscle(slots);

  for (final gap in gaps) {
    final muscle = gap.muscle, plannedSets = planned[muscle] ?? 0;
    if (plannedSets == 0 && remaining != 1) continue;
    final need = math.min(setsPerSession(gap.missing, remaining), maxAdaptedSetsPerMuscle) - plannedSets;
    for (var i = 0; i < need; i++) {
      // Chaque série est un essai sur une copie : si elle ne tient pas, rien de l'essai n'est gardé.
      final attempt = [for (final s in slots) s.copy()];
      if (!_addSet(attempt, known, muscle)) break;
      if (!_fitTime(attempt, gap, gaps, planned, minutes, pairsToFit: pairsToFit)) break;
      slots = attempt;
    }
  }
  if (!slots.any((s) => s.sets > s.plannedSets)) return null;

  AdaptedItem adapted(ItemSlot s, MuscleGap gap) =>
      AdaptedItem(id: s.item.id, plannedSets: s.plannedSets, sets: s.sets, gap: gap, isAdded: s.isAdded);
  List<AdaptedItem> where(Iterable<MuscleGap> order, bool Function(ItemSlot) test) => [
    for (final gap in order)
      for (final s in slots)
        if (s.item.muscle == gap.muscle && test(s)) adapted(s, gap),
  ];
  return WeekAdaptation(
    increased: where(gaps, (s) => !s.isAdded && s.sets > s.plannedSets),
    added: [
      for (final s in slots)
        if (s.isAdded) adapted(s, gaps.firstWhere((g) => g.muscle == s.item.muscle)),
    ],
    reduced: where(gaps.reversed, (s) => s.sets < s.plannedSets),
  );
}

/// Ajoute une série au muscle (E04-REQ-08.2, 10.1) : aux exercices de la séance d'abord, puis à un exercice connu, placé
/// à la fin. Faux si aucun exercice ne peut la recevoir.
bool _addSet(List<ItemSlot> slots, List<AdaptableItem> known, Muscle muscle) {
  for (final s in slots) {
    if (s.item.muscle != muscle || !isInSets(s.item) || s.item.isDiscarded) continue;
    if (s.isAdded ? s.sets < maxSetsPerExercise : s.sets < s.plannedSets + maxSetsAddedPerExercise) {
      s.sets++;
      return true;
    }
  }
  final present = {for (final s in slots) ?s.item.exerciseId};
  for (final item in known) {
    if (item.muscle != muscle || !isInSets(item) || item.isDiscarded || present.contains(item.exerciseId)) continue;
    slots.add(ItemSlot(item, 0, isAdded: true)..sets = 1);
    return true;
  }
  return false;
}

/// Ramène la séance à [minutes] en retirant des séries aux muscles moins en retard que [served], le moins en retard
/// d'abord (E04-REQ-12). Faux si cela ne suffit pas.
bool _fitTime(
  List<ItemSlot> slots,
  MuscleGap served,
  List<MuscleGap> gaps,
  Map<Muscle, int> planned,
  int? minutes, {
  required bool pairsToFit,
}) {
  if (minutes == null) return true;
  while ((pairsToFit ? minutesWithSupersets(slots, minutes) : estimateMinutes(slots)) > minutes) {
    final counted = countedByMuscle(slots);
    ItemSlot? cut;
    for (final gap in gaps.reversed) {
      // Seulement les séries dont la semaine n'a plus besoin ; une séance type au-dessus du plafond reste telle quelle
      // (E04-REQ-11.2).
      if (!_isLessLate(gap, served) || (counted[gap.muscle] ?? 0) <= gap.missing) continue;
      if ((planned[gap.muscle] ?? 0) > maxAdaptedSetsPerMuscle) continue;
      cut = slots
          .where((s) => s.item.muscle == gap.muscle && isInSets(s.item) && !s.item.isFocus && s.sets > 1)
          .lastOrNull;
      if (cut != null) break;
    }
    if (cut == null) return false;
    cut.sets--;
  }
  return true;
}

/// [a] est strictement moins en retard que [b], en part de la cible ; fractions comparées en entiers.
bool _isLessLate(MuscleGap a, MuscleGap b) => a.missing * b.target < b.missing * a.target;
