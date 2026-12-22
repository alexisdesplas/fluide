// Propositions de la feuille Remplacer (E02-REQ-13, 14), portées de la PWA (`variants`, `alternatives`,
// `byUsefulness` dans js/store.js) : le même mouvement avec un autre matériel, puis les autres exercices du muscle.
// Fonctions pures : le dépôt leur passe les favoris, l'historique et les exercices exclus.

import 'package:fluide_engine/fluide_engine.dart';

import 'catalogue.dart';

/// Le matériel dans un nom d'exercice : « avec barre », « à la machine Smith », « à la poulie basse »…
/// (port d'`EQUIP_WORDS`, sur le nom en minuscules).
final _equipmentWords = RegExp(
  r'\s+(?:avec|à|au|aux|sur)\s+(?:la\s+|le\s+|une?\s+)?'
  r'(?:barre(?:\s+ez)?|haltères?|machine(?:\s+smith)?|smith(?:\s+machine)?|poulie(?:\s+(?:basse|haute))?|câbles?'
  r'|kettlebells?|élastiques?|poids\s+du\s+corps)(?=\s|$)',
);

/// Clé du mouvement : le nom français de la PWA sans son matériel, casse ignorée.
/// « Développé couché avec barre » et « Développé Couché à la Smith Machine » donnent « développé couché ».
String movementKey(String pwaName) =>
    pwaName.toLowerCase().replaceAll(_equipmentWords, '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Ce que la feuille propose, section par section.
typedef ReplacementLists = ({List<CatalogueExercise> sameMovement, List<CatalogueExercise> sameMuscle});

/// Les remplaçants de [exerciseId] dans [catalogue] :
/// - `sameMovement` : le même mouvement, un exercice par autre matériel (le plus utile pour chaque matériel) ;
/// - `sameMuscle` : les autres exercices du muscle.
///
/// Chaque liste est triée par utilité : favoris d'abord, le moins récemment fait en tête (jamais fait avant tout)
/// pour varier d'une séance à l'autre ; puis les exercices déjà faits ; puis le rang du catalogue.
/// Les exercices de [disliked] passent après tous les autres non favoris (comme `byUsefulness` de la PWA).
/// L'exercice en cours et les exercices de [excluded] (douleur) ne sont jamais proposés.
/// [history] : la dernière fois que chaque exercice a été fait.
ReplacementLists replacementsFor(
  Catalogue catalogue,
  String exerciseId, {
  Set<String> favorites = const {},
  Map<String, DateTime> history = const {},
  Set<String> excluded = const {},
  Set<String> disliked = const {},
}) {
  final current = catalogue.byId(exerciseId);
  if (current == null) return (sameMovement: const [], sameMuscle: const []);

  int compare(CatalogueExercise a, CatalogueExercise b) {
    final favA = favorites.contains(a.id), favB = favorites.contains(b.id);
    if (favA != favB) return favA ? -1 : 1;
    final dislikedA = disliked.contains(a.id), dislikedB = disliked.contains(b.id);
    if (dislikedA != dislikedB) return dislikedA ? 1 : -1;
    final lastA = history[a.id], lastB = history[b.id];
    if (favA) {
      // Favoris : ils tournent, le moins récemment fait d'abord.
      if (lastA != lastB) {
        if (lastA == null) return -1;
        if (lastB == null) return 1;
        final byDate = lastA.compareTo(lastB);
        if (byDate != 0) return byDate;
      }
    } else if ((lastA == null) != (lastB == null)) {
      return lastA != null ? -1 : 1;
    }
    final byRank = a.rank.compareTo(b.rank);
    return byRank != 0 ? byRank : a.name.compareTo(b.name);
  }

  final candidates = [
    for (final e in catalogue.exercises)
      if (e.muscle == current.muscle && e.id != current.id && !excluded.contains(e.id)) e,
  ]..sort(compare);

  final key = movementKey(current.pwaName);
  final byEquipment = <Equipment, CatalogueExercise>{};
  for (final e in candidates) {
    if (e.equipment != current.equipment && movementKey(e.pwaName) == key) {
      byEquipment.putIfAbsent(e.equipment, () => e);
    }
  }
  final sameMovement = byEquipment.values.toList()..sort(compare);
  final picked = {for (final e in sameMovement) e.id};
  return (
    sameMovement: List.unmodifiable(sameMovement),
    sameMuscle: List.unmodifiable([
      for (final e in candidates)
        if (!picked.contains(e.id)) e,
    ]),
  );
}
