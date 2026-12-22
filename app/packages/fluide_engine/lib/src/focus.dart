// Mouvements à faire progresser (E03-REQ-16, 17, 19), portés de la PWA (`addFocus`, `focusFirst`, js/store.js) :
// trois au plus, en tête de leur séance avec leur superset, et, absents du programme, ajoutés en tête de la séance
// type qui travaille le plus leur muscle. La charge qui monte plus tôt est dans `nextLoad` (E03-REQ-18).

import 'enums.dart';

/// Nombre de mouvements à faire progresser au plus (E03-REQ-16).
const focusMax = 3;

/// Prescription d'un mouvement ajouté quand sa séance type d'accueil n'a pas d'autre élément de son muscle en séries
/// (E03-REQ-19) : 3 × 8-12, 90 s de repos.
const focusDefaultSets = 3, focusDefaultRepsMin = 8, focusDefaultRepsMax = 12, focusDefaultRestSeconds = 90;

/// Les mouvements à faire progresser après le choix de [id], du plus ancien au plus récent : [id] devient le plus
/// récent (choisi à nouveau, il ne compte qu'une fois), et le plus ancien part au-delà de [focusMax].
List<String> withFocus(List<String> focus, String id) {
  final next = [
    for (final f in focus)
      if (f != id) f,
    id,
  ];
  return next.length > focusMax ? next.sublist(next.length - focusMax) : next;
}

/// [items] avec les blocs qui contiennent un mouvement à faire progresser en tête, l'ordre relatif gardé
/// (E03-REQ-17). Un bloc : les éléments qui se suivent avec la même clé de groupe non nulle (superset, triset) ;
/// un élément sans clé est seul.
List<T> focusFirst<T>(
  List<T> items, {
  required String? Function(T item) groupKeyOf,
  required bool Function(T item) isFocus,
}) {
  final blocks = <List<T>>[];
  for (final item in items) {
    final key = groupKeyOf(item);
    if (key != null && blocks.isNotEmpty && groupKeyOf(blocks.last.last) == key) {
      blocks.last.add(item);
    } else {
      blocks.add([item]);
    }
  }
  bool hot(List<T> block) => block.any(isFocus);
  return [
    for (final b in blocks)
      if (hot(b)) ...b,
    for (final b in blocks)
      if (!hot(b)) ...b,
  ];
}

/// La séance type qui travaille le plus [muscle] (E03-REQ-19.1), d'après les muscles de ses éléments
/// ([templates] : un élément par muscle, null pour un circuit ou un exercice inconnu) : son index. En cas d'égalité,
/// aucune comprise, la première ; null sans séance type.
int? templateForMuscle(List<List<Muscle?>> templates, Muscle muscle) {
  int? best;
  var bestCount = -1;
  for (final (i, muscles) in templates.indexed) {
    final count = muscles.where((m) => m == muscle).length;
    if (count > bestCount) {
      best = i;
      bestCount = count;
    }
  }
  return best;
}
