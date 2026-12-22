// AMRAP (E07-REQ-12 à 14, 20) : un circuit d'exercices enchaînés sans repos, autant de tours que possible avant la
// fin du temps. Règles de la PWA (`amrapMembers`, `startAmrap`, `endAmrap` dans js/store.js).
// Chaque exercice fait est une série ; un tour est fini quand tous les exercices du circuit l'ont fait. Le compteur de
// volume (AD-4) compte donc un tour comme une série pour le muscle de chaque exercice.

import 'dart:math' as math;

/// Temps donné par série prévue, en secondes.
const amrapSecondsPerSet = 80;

/// Durée d'un AMRAP, au moins et au plus, en secondes : 8 et 20 minutes.
const minAmrapSeconds = 8 * 60;
const maxAmrapSeconds = 20 * 60;

/// Durée d'un AMRAP de [plannedSets] séries prévues, tous exercices compris (E07-REQ-14).
int amrapSeconds(int plannedSets) => (plannedSets * amrapSecondsPerSet).clamp(minAmrapSeconds, maxAmrapSeconds);

/// Les exercices du circuit de l'élément [index], en index : ceux qui se suivent avec le même groupe. [keys] : le
/// groupe de chaque élément en AMRAP, null hors groupe ou dans un autre format. Sans groupe, l'exercice est seul.
List<int> amrapMembers(List<String?> keys, int index) {
  final key = keys[index];
  if (key == null) return [index];
  var first = index, last = index;
  while (first > 0 && keys[first - 1] == key) {
    first--;
  }
  while (last + 1 < keys.length && keys[last + 1] == key) {
    last++;
  }
  return [for (var i = first; i <= last; i++) i];
}

/// Tours finis d'un circuit : [done], les séries notées de chaque exercice, dans l'ordre. Un tour commencé et pas fini
/// ne compte pas (E07-REQ-13).
int amrapRounds(List<int> done) => done.isEmpty ? 0 : done.reduce(math.min);

/// L'exercice en cours, en index dans le circuit : le premier qui a le moins de séries.
int amrapCurrent(List<int> done) => done.isEmpty ? 0 : done.indexOf(amrapRounds(done));

/// Tours visés la prochaine fois : un de plus que les tours faits, à charge égale (E07-REQ-20).
int nextAmrapRounds(int roundsDone) => roundsDone + 1;
