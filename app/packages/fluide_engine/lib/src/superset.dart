// Superset (E07-REQ-15, 17), règle de la PWA (`groupOf`, `logSet` dans js/store.js) : des exercices en séries qui
// se suivent avec le même groupe s'enchaînent sans repos ; le repos du dernier tombe après le tour.
// Les séries d'un superset restent des séries classiques : le compteur de volume les compte déjà (AD-4).

/// Exercices liés au plus dans un superset (triset).
const maxSupersetSize = 3;

/// Un exercice de la séance, vu par la règle du superset : son groupe, son format, ses séries faites et prévues.
class SupersetSlot {
  const SupersetSlot({this.groupKey, this.isTimed = false, this.done = 0, this.planned = 0});

  /// Groupe de la séance type ; null hors superset.
  final String? groupKey;

  /// Circuit ou format chronométré : jamais membre d'un superset.
  final bool isTimed;

  /// Séries notées.
  final int done;

  /// Séries prévues.
  final int planned;

  bool get isOpen => done < planned;

  SupersetSlot withDone(int done) => SupersetSlot(groupKey: groupKey, isTimed: isTimed, done: done, planned: planned);
}

/// Suites d'éléments contigus qui portent le même groupe ([keys] : null hors groupe), en index.
List<List<int>> _runs(List<String?> keys) {
  final runs = <List<int>>[];
  for (var i = 0; i < keys.length; i++) {
    final key = keys[i];
    if (key == null) continue;
    final run = [i];
    while (i + 1 < keys.length && keys[i + 1] == key) {
      run.add(++i);
    }
    runs.add(run);
  }
  return runs;
}

/// Éléments à détacher de leur groupe : au-delà des [maxSupersetSize] premiers d'une suite contiguë du même groupe
/// (E07-REQ-17). [keys] : le groupe de chaque élément, null hors groupe ou pour un format chronométré.
Set<int> detachedBeyondLimit(List<String?> keys) => {for (final run in _runs(keys)) ...run.skip(maxSupersetSize)};

/// Les membres du superset de l'élément [index], dans l'ordre ; null hors superset.
/// Membres : éléments contigus, en séries, du même groupe ; les trois premiers d'une suite forment le groupe, les
/// suivants sont seuls. Pas de groupe d'un seul.
List<int>? supersetMembers(List<SupersetSlot> slots, int index) {
  if (index < 0 || index >= slots.length) return null;
  for (final run in _runs([for (final s in slots) s.isTimed ? null : s.groupKey])) {
    final members = run.take(maxSupersetSize).toList();
    if (members.length > 1 && members.contains(index)) return members;
  }
  return null;
}

/// Nombre de tours d'un superset : les séries prévues de l'exercice qui en a le plus.
int supersetRounds(List<SupersetSlot> slots, List<int> members) =>
    members.fold(0, (most, i) => slots[i].planned > most ? slots[i].planned : most);

/// Ce qui suit une série notée dans un superset.
sealed class SupersetStep {
  const SupersetStep();
}

/// Enchaîner tout de suite, sans repos, sur le membre [index].
class SupersetChain extends SupersetStep {
  const SupersetChain(this.index);
  final int index;

  @override
  bool operator ==(Object other) => other is SupersetChain && other.index == index;

  @override
  int get hashCode => index.hashCode;

  @override
  String toString() => 'SupersetChain($index)';
}

/// Tour fini : repos du dernier membre [lastMember], puis tour suivant sur le membre [index].
class SupersetRest extends SupersetStep {
  const SupersetRest(this.index, {required this.lastMember});
  final int index;
  final int lastMember;

  @override
  bool operator ==(Object other) => other is SupersetRest && other.index == index && other.lastMember == lastMember;

  @override
  int get hashCode => Object.hash(index, lastMember);

  @override
  String toString() => 'SupersetRest($index, lastMember: $lastMember)';
}

/// Toutes les séries du superset sont faites : la séance reprend après [lastMember], avec son repos s'il reste
/// quelque chose à faire.
class SupersetDone extends SupersetStep {
  const SupersetDone({required this.lastMember});
  final int lastMember;

  @override
  bool operator ==(Object other) => other is SupersetDone && other.lastMember == lastMember;

  @override
  int get hashCode => lastMember.hashCode;

  @override
  String toString() => 'SupersetDone(lastMember: $lastMember)';
}

/// Le pas qui suit une série notée sur [index] ([slots] comptent déjà cette série) ; null hors superset.
/// Le premier membre après [index] qui a moins de séries que lui et n'a pas fini s'enchaîne sans repos ;
/// sinon, s'il reste des séries, repos du dernier membre puis le premier membre ouvert ; sinon le groupe est fini.
SupersetStep? stepAfterSet(List<SupersetSlot> slots, int index) {
  final members = supersetMembers(slots, index);
  if (members == null) return null;
  final n = slots[index].done;
  for (final j in members) {
    if (j > index && slots[j].isOpen && slots[j].done < n) return SupersetChain(j);
  }
  final last = members.last;
  for (final j in members) {
    if (slots[j].isOpen) return SupersetRest(j, lastMember: last);
  }
  return SupersetDone(lastMember: last);
}
