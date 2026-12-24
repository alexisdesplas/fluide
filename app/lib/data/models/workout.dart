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
    this.originTemplateName,
    this.originExerciseId,
    this.swappedFromExerciseId,
    this.swapReason,
    this.isKeptInTemplate = false,
    this.isFavorite = false,
    this.isTempo = false,
    this.isAtGym = true,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
    this.timeSeconds,
    this.moves = const [],
    this.wasDoneBefore = true,
    this.blockRounds,
    this.moveOrder = const [],
    this.tabataMembers = const [],
    this.setRounds = const [],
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

  /// Muscle de l'exercice dans le catalogue, ou celui du circuit ; null pour un exercice inconnu.
  final Muscle? muscle;

  /// L'élément de séance type copié au lancement ; null pour une séance importée.
  final String? templateItemId;

  /// La séance type de cet élément quand ce n'est pas celle de la séance : un exercice ajouté par l'adaptation à la
  /// semaine (E04-REQ-10.1). C'est elle qu'un remplaçant gardé change, et qu'il faut nommer (INV-1) ; null sinon.
  final String? originTemplateName;

  /// L'exercice de la séance type, qu'il soit remplacé ou non ; null pour un circuit.
  final String? originExerciseId;

  /// L'exercice que celui-ci remplace : celui de la séance type, ou un remplaçant préféré qui n'a pas de série et qui
  /// attend la fin de la séance (E08-REQ-03.2) ; null sans remplacement.
  final String? swappedFromExerciseId;
  final SwapReason? swapReason;

  /// Le remplaçant prendra la place de l'exercice dans sa séance type à la fin de la séance (INV-9).
  final bool isKeptInTemplate;

  /// L'exercice est en favori (préférence de l'utilisateur).
  final bool isFavorite;

  /// Tempo lent (charge trop légère pour le lieu, séances importées) : ses séries ne font pas progresser la charge.
  final bool isTempo;

  /// La séance se fait à la salle ; ailleurs, un favori ne change jamais la séance type (E05-REQ-17).
  final bool isAtGym;

  // Réglages d'un format copiés au lancement (E07), sinon ceux du circuit ; null : défaut du format.

  /// Rounds prévus d'un EMOM ou d'un Tabata ; tours visés d'un AMRAP (E07-REQ-20), null tant qu'il n'a pas été fait.
  final int? rounds;
  final int? everySeconds;
  final int? workSeconds;
  final int? offSeconds;

  /// Durée réglée d'un AMRAP, portée par un exercice du circuit ; null : calculée d'après les séries prévues.
  final int? timeSeconds;

  /// Mouvements d'un Tabata d'exercices variés, un par round, dans l'ordre ; vide sinon. Pour le Tabata de la maison,
  /// ses exercices, et [moveOrder] dit celui de chaque round.
  final List<String> moves;

  /// Tabata de la maison : rounds d'un bloc, suivi d'une minute de repos (E07-REQ-35.3) ; null sans blocs.
  final int? blockRounds;

  /// Tabata de la maison : pour chaque round, l'index de son mouvement dans [moves] (E07-REQ-35.2) ; vide sinon.
  final List<int> moveOrder;

  /// Tabata de la maison de plusieurs exercices : ses entrées, dans l'ordre de la séance (voir [TabataGroup]) ; vide
  /// sinon.
  final List<WorkoutEntry> tabataMembers;

  /// Le numéro de round de chaque série de [sets], dans le même ordre ; vide : les séries sont les rounds 1, 2, 3…
  /// Seul le Tabata de la maison de plusieurs exercices peut avoir un round retiré au milieu (voir [TabataGroup]).
  final List<int> setRounds;

  /// Le round (à partir de 1) de la série [index] de [sets].
  int roundOfSet(int index) => setRounds.isEmpty ? index + 1 : setRounds[index];

  /// La série notée du round [round] ; null s'il n'est pas noté (pas encore, ou retiré).
  NotedSet? setOfRound(int round) {
    for (var i = 0; i < sets.length; i++) {
      if (roundOfSet(i) == round) return sets[i];
    }
    return null;
  }

  /// Le dernier round noté d'un EMOM ou d'un Tabata ; 0 sans round noté. Les rounds suivants partent de lui.
  int get lastNotedRound => sets.isEmpty ? 0 : roundOfSet(sets.length - 1);

  /// L'exercice a au moins une série notée dans une autre séance, de n'importe quel format, reprises de la PWA
  /// comprises ; faux : jamais fait, ses photos s'ouvrent à sa première série (E02-REQ-66.2). Vrai sans exercice
  /// (circuit).
  final bool wasDoneBefore;

  /// EMOM ou Tabata, exercice ou circuit : mené au chrono d'intervalles (E07).
  bool get isInterval => format == ExerciseFormat.emom || format == ExerciseFormat.tabata;

  /// AMRAP : mené avec les exercices de son circuit (voir [amrapOf]).
  bool get isAmrap => format == ExerciseFormat.amrap;

  /// Le chrono de l'EMOM ou du Tabata, réglages absents remplacés par les défauts ; null pour un autre format.
  IntervalPlan? get intervalPlan => IntervalPlan.of(
    format,
    rounds: rounds,
    everySeconds: everySeconds,
    workSeconds: workSeconds,
    offSeconds: offSeconds,
    blockRounds: blockRounds,
  );

  /// Reps visées par round d'un EMOM ou d'un Tabata, ou par tour d'un AMRAP : celles de la séance type, sinon le défaut
  /// du format.
  int get roundReps => plannedReps ?? repsMin ?? repsMax ?? intervalPlan?.defaultReps ?? defaultReps;

  /// Mouvement du round [round] (à partir de 1) d'un Tabata d'exercices variés ; null sans mouvement.
  String? moveOf(int round) {
    if (moves.isEmpty || round < 1) return null;
    if (moveOrder.isEmpty) return moves[(round - 1) % moves.length];
    return round > moveOrder.length ? null : moves[moveOrder[round - 1]];
  }

  /// Le Tabata de la maison de plusieurs exercices, mené comme un seul chrono.
  bool get isTabataGroup => tabataMembers.isNotEmpty;

  /// L'exercice a été choisi par l'app : celui de la séance type ne se fait pas au lieu du jour (E05-REQ-11, 12).
  bool get isPlaceSwap => swapReason == SwapReason.place;

  /// Exercice pris par l'utilisateur à la place de celui de la séance type, à la salle : en faire un favori vaut accord
  /// pour la séance type (E02-REQ-19). Hors de la salle, le remplaçant tient au lieu : il n'y entre pas par un favori.
  bool get isReplacement => isAtGym && !isPlaceSwap && swappedFromExerciseId != null && exerciseId != originExerciseId;

  /// Le remplaçant préféré qui attend derrière celui-ci : il prendra la place de l'exercice dans la séance type à la fin
  /// de la séance, même s'il n'a plus d'entrée (E08-REQ-03.2). null sans préférence en attente.
  String? get pendingExerciseId =>
      isPlaceSwap || swappedFromExerciseId == originExerciseId ? null : swappedFromExerciseId;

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
    this.clockEntryId,
    this.clockEndsAt,
    this.clockWeightKg,
    this.clockReps,
    this.ledFormats = const {},
  });

  final String sessionId;
  final String name;
  final DateTime startedAt;
  final List<WorkoutEntry> entries;
  final String? currentEntryId;

  /// Heure de fin du repos en cours (AD-10) ; null sans repos.
  final DateTime? restEndsAt;
  final int? restSeconds;

  /// L'EMOM ou le Tabata dont le chrono tourne (le premier exercice du circuit pour un AMRAP), et l'heure de fin de ce
  /// chrono (AD-10) ; null sans chrono.
  final String? clockEntryId;
  final DateTime? clockEndsAt;

  /// Charge et reps réglées pour les prochains rounds de ce chrono.
  final double? clockWeightKg;
  final int? clockReps;

  /// Formats déjà menés, dans cette séance ou une autre : la phrase qui les explique ne s'affiche plus (E07-REQ-30.3).
  final Set<ExerciseFormat> ledFormats;

  /// L'entrée qui porte le chrono ; null sans chrono.
  WorkoutEntry? get clockEntry => clockEntryId == null ? null : entries.where((e) => e.id == clockEntryId).firstOrNull;

  int? get currentIndex {
    final i = entries.indexWhere((e) => e.id == currentEntryId);
    return i < 0 ? null : i;
  }

  WorkoutEntry? get currentEntry => switch (currentIndex) {
    final i? => entries[i],
    null => null,
  };

  /// Toutes les séries prévues sont notées, l'écran n'est pas sur un format chronométré et aucun chrono ne tourne.
  bool get allSetsDone =>
      entries.where((e) => !e.isTimed).every((e) => e.isComplete) &&
      !(currentEntry?.isTimed ?? false) &&
      !(currentEntryId == null && clockEntry != null);

  /// Quelque chose restera à enregistrer : un tour d'AMRAP commencé et pas fini ne compte pas.
  bool get hasSets => notStarted.length < entries.length;

  /// Exercices dont rien ne sera enregistré : aucune série, ou un AMRAP sans tour fini (E02-REQ-72.1). Compté par
  /// entrée : un remplaçant vide est un autre exercice, pas commencé.
  List<WorkoutEntry> get notStarted => [
    for (final e in entries)
      if ((amrapOf(e)?.roundsDone ?? e.sets.length) == 0) e,
  ];

  /// Le circuit AMRAP de [entry] ; null dans un autre format.
  Amrap? amrapOf(WorkoutEntry entry) => amrapIn(entries, entry);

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

/// Le remplaçant que la séance type prendra à la fin pour l'élément de [entry] : celui de la dernière entrée de
/// l'élément qui en garde un ou qui en a un en attente (INV-9, E08-REQ-03.2) ; null : l'élément garde son exercice.
String? preferredReplacementOf(Iterable<WorkoutEntry> entries, WorkoutEntry entry) {
  String? preferred;
  for (final e in entries.where((e) => isSameElement(e, entry))) {
    preferred = (e.isKeptInTemplate ? e.exerciseId : e.pendingExerciseId) ?? preferred;
  }
  return preferred;
}

/// [a] et [b] viennent du même élément de séance type : un exercice et ceux qui l'ont remplacé.
bool isSameElement(WorkoutEntry a, WorkoutEntry b) =>
    a.id == b.id || (a.templateItemId != null && a.templateItemId == b.templateItemId);

/// Le circuit AMRAP de [entry] parmi [entries] : les exercices en AMRAP qui se suivent dans son groupe, ou lui seul ;
/// null dans un autre format.
Amrap? amrapIn(List<WorkoutEntry> entries, WorkoutEntry entry) {
  final index = entries.indexOf(entry);
  if (!entry.isAmrap || index < 0) return null;
  final keys = [for (final e in entries) e.isAmrap ? e.groupKey : null];
  return Amrap([for (final i in amrapMembers(keys, index)) entries[i]]);
}

/// Le Tabata de la maison de [entry] parmi [entries] (E07-REQ-35) : les entrées en Tabata qui se suivent avec sa clé
/// réservée ([isHomeTabataKey]), ou avec une clé « format-n » dans une séance de la maison commencée en 1.9.0. Null
/// hors Tabata, ou pour un autre Tabata, groupé ou non (un programme, un import de la PWA) : il se mène seul, sans
/// blocs.
TabataGroup? tabataIn(List<WorkoutEntry> entries, WorkoutEntry entry) {
  final index = entries.indexWhere((e) => e.id == entry.id);
  if (index < 0) return null;
  final keys = [for (final e in entries) _isHomeTabata(e) ? e.groupKey : null];
  if (keys[index] == null) return null;
  return TabataGroup([for (final i in amrapMembers(keys, index)) entries[i]]);
}

/// Une entrée du Tabata de la maison : sa clé réservée, ou celle de la 1.9.0 (« format-n »). Seules les entrées d'une
/// séance gardent cette clé de la 1.9.0 : un import de la PWA a des clés uuid, le programme ne groupe aucun Tabata et
/// Garder n'écrit jamais le format de la maison dans la séance type.
bool _isHomeTabata(WorkoutEntry e) =>
    e.format == ExerciseFormat.tabata &&
    !e.isCircuit &&
    (isHomeTabataKey(e.groupKey) || (e.groupKey?.startsWith('format-') ?? false));

/// [entries] telles que l'écran les mène : chaque Tabata de la maison devient une seule entrée ([TabataGroup.asEntry]),
/// à la place de son premier exercice.
List<WorkoutEntry> withTabataGroups(List<WorkoutEntry> entries) => [
  for (final e in entries)
    if (tabataIn(entries, e) case final group?) ...[if (group.lead.id == e.id) group.asEntry] else e,
];

/// L'entrée de [entries] qui mène [entryId] à l'écran : le premier exercice de son Tabata de la maison, sinon lui-même.
String? shownEntryIdOf(List<WorkoutEntry> entries, String? entryId) {
  final entry = entries.where((e) => e.id == entryId).firstOrNull;
  return entry == null ? entryId : tabataIn(entries, entry)?.lead.id ?? entryId;
}

/// Le Tabata de la maison (E07-REQ-35) : ses exercices s'alternent d'un round à l'autre ([tabataOrder]), en blocs de 8
/// rounds séparés d'une minute. Un seul chrono, porté par le premier exercice. Chaque round se note sur l'exercice du
/// round, qui compte pour son muscle (E07-REQ-35.4).
class TabataGroup {
  TabataGroup(this.members)
    : order = tabataOrder(
        [
          for (final m in members)
            m.swapReason == SwapReason.place ? countedMuscle(m.exerciseId, m.muscle, m.format) : m.muscle,
        ],
        [for (final m in members) m.intervalPlan!.rounds],
      );

  /// Les exercices du Tabata, dans l'ordre de la séance ; au moins un.
  final List<WorkoutEntry> members;

  /// Pour chaque round, l'index de son exercice dans [members].
  final List<int> order;

  WorkoutEntry get lead => members.first;
  int get rounds => order.length;

  /// L'exercice du round [round], à partir de 1.
  WorkoutEntry memberOf(int round) => members[order[round - 1]];

  /// Les séries sont rangées par round : la position d'une série est l'index de son round, et un round retiré au
  /// milieu laisse un trou sans décaler les suivants. Vrai à la clé réservée, à plusieurs exercices. Faux pour un
  /// Tabata de la 1.9.0 (clé « format-n ») : les positions se suivent par exercice, lues et écrites comme avant. Seul,
  /// toujours faux : ses séries se suivent.
  bool get isByRound => members.length > 1 && isHomeTabataKey(lead.groupKey);

  /// Les rounds notés, dans l'ordre des rounds, avec leur numéro. Par round, la série à la position p est le round
  /// p + 1. Sinon, la n-ième série d'un exercice est son n-ième round, jusqu'au premier round qui manque.
  late final List<(int round, NotedSet set)> noted = () {
    if (isByRound) {
      return [
        for (final m in members)
          for (final s in m.sets) (s.position + 1, s),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
    }
    final used = List.filled(members.length, 0);
    final out = <(int, NotedSet)>[];
    for (final i in order) {
      final sets = members[i].sets;
      if (used[i] >= sets.length) break;
      out.add((out.length + 1, sets[used[i]++]));
    }
    return out;
  }();

  /// Les séries des rounds notés, dans l'ordre des rounds.
  List<NotedSet> get sets => [for (final n in noted) n.$2];

  /// Le dernier round noté ; 0 sans round noté.
  int get lastNotedRound => noted.isEmpty ? 0 : noted.last.$1;

  /// L'entrée que l'écran mène : l'id du premier exercice, tous les rounds, un mouvement par round, les rounds notés
  /// dans l'ordre, des blocs de 8. Seul, l'exercice garde tout le reste. À plusieurs, les reps se règlent pour tous et
  /// chaque round se fait à la charge prévue de son exercice : l'entrée se lit au poids du corps.
  WorkoutEntry get asEntry {
    final l = lead, alone = members.length == 1;
    return WorkoutEntry(
      id: l.id,
      position: l.position,
      exerciseId: alone ? l.exerciseId : null,
      // Deux quadriceps devenus burpees : un seul nom.
      name: alone ? l.name : {for (final m in members) m.name}.join(' + '),
      equipment: alone ? l.equipment : Equipment.bodyweight,
      format: ExerciseFormat.tabata,
      isCircuit: false,
      sets: alone ? l.sets : sets,
      setRounds: alone ? const [] : [for (final n in noted) n.$1],
      plannedSets: l.plannedSets,
      repsMin: l.repsMin,
      repsMax: l.repsMax,
      restSeconds: members.last.restSeconds,
      plannedWeightKg: alone ? l.plannedWeightKg : null,
      plannedReps: l.plannedReps,
      groupKey: l.groupKey,
      pulleyRatio: alone ? l.pulleyRatio : null,
      stack: alone ? l.stack : null,
      photoAssets: alone ? l.photoAssets : const [],
      muscle: alone ? l.muscle : null,
      templateItemId: l.templateItemId,
      originTemplateName: alone ? l.originTemplateName : null,
      originExerciseId: alone ? l.originExerciseId : null,
      swappedFromExerciseId: alone ? l.swappedFromExerciseId : null,
      swapReason: alone ? l.swapReason : null,
      isKeptInTemplate: alone && l.isKeptInTemplate,
      isFavorite: alone && l.isFavorite,
      isAtGym: l.isAtGym,
      rounds: rounds,
      workSeconds: l.workSeconds,
      offSeconds: l.offSeconds,
      moves: alone ? const [] : [for (final m in members) m.name],
      moveOrder: alone ? const [] : order,
      wasDoneBefore: members.every((m) => m.wasDoneBefore),
      blockRounds: homeTabataBlockRounds,
      tabataMembers: alone ? const [] : members,
    );
  }
}

/// Un circuit AMRAP de la séance (E07-REQ-12 à 14). Chaque exercice fait est une série écrite tout de suite ; les tours
/// et l'exercice en cours s'en déduisent, une reprise retombe au bon endroit (INV-3).
class Amrap {
  const Amrap(this.members);

  /// Les exercices du circuit, dans l'ordre ; au moins un.
  final List<WorkoutEntry> members;

  /// Le premier exercice : il porte le chrono du circuit.
  WorkoutEntry get lead => members.first;

  /// Durée du circuit : celle de la séance type, sinon 80 s par série prévue (E07-REQ-14).
  int get seconds =>
      members.map((e) => e.timeSeconds ?? 0).where((s) => s > 0).firstOrNull ??
      amrapSeconds(members.fold(0, (sum, e) => sum + e.targetSets));

  List<int> get _done => [for (final e in members) e.sets.length];

  /// Tours finis.
  int get roundsDone => amrapRounds(_done);

  /// Tours visés ; null la première fois.
  int? get targetRounds => members.map((e) => e.rounds ?? 0).where((n) => n > 0).firstOrNull;

  WorkoutEntry get current => members[amrapCurrent(_done)];

  /// L'exercice qui suit celui en cours ; le premier après le dernier.
  WorkoutEntry get next => members[(amrapCurrent(_done) + 1) % members.length];

  /// Faire l'exercice en cours finit le tour.
  bool get isLastOfRound => current.id == members.last.id;
}

/// Les exercices [entries] vus par la règle du superset du moteur : groupe, format, séries faites et prévues.
List<SupersetSlot> supersetSlotsOf(List<WorkoutEntry> entries) => withReplacedRounds([
  for (final e in entries)
    SupersetSlot(
      groupKey: e.groupKey,
      itemId: e.templateItemId,
      isTimed: e.isTimed,
      done: e.sets.length,
      planned: e.targetSets,
    ),
]);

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

/// L'exercice qui suit [index] : le suivant qui reste à faire (un format chronométré s'affiche avec Suivant, sauf un
/// EMOM, un Tabata ou un AMRAP déjà fait), sinon un exercice resté incomplet plus haut ; null quand tout est fait. Les
/// ids de [complete] comptent comme finis (la suite annoncée avant que la série soit notée).
WorkoutEntry? entryAfter(List<WorkoutEntry> entries, int index, {Set<String> complete = const {}}) {
  bool open(WorkoutEntry e) => !e.isTimed && !e.isComplete && !complete.contains(e.id);
  for (final e in entries.skip(index + 1)) {
    if ((e.isTimed && !((e.isInterval || e.isAmrap) && e.sets.isNotEmpty)) || open(e)) return e;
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
    this.notStarted = const [],
    this.nextLoads = const {},
    this.nextRoundReps = const {},
    this.nextAmraps = const {},
    this.records = const [],
  });

  final String name;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Exercices qui ont au moins une série notée.
  final List<WorkoutEntry> entries;

  /// Exercices de la séance sans aucune série enregistrée, dans l'ordre de la séance : le bilan les liste en gris
  /// (E02-REQ-73.1). Ils restent dans la séance enregistrée (INV-3) et ne comptent dans aucun chiffre du bilan.
  final List<WorkoutEntry> notStarted;

  /// Charge et reps de la prochaine fois de chaque exercice fait en séries, par id d'entrée (E03-REQ-15).
  final Map<String, NextLoad> nextLoads;

  /// Reps visées par round la prochaine fois de chaque EMOM ou Tabata fait, par id d'entrée (E07-REQ-18, 19) :
  /// une de plus quand tous les rounds ont atteint la cible ; la charge ne change pas.
  final Map<String, int> nextRoundReps;

  /// La prochaine fois de chaque exercice fait en AMRAP, par id d'entrée (E07-REQ-20).
  final Map<String, NextAmrap> nextAmraps;

  /// Les records battus par la séance (E06-REQ-59.1), dans l'ordre de ses exercices, puis Best set, Heaviest et Most
  /// reps ; vide si aucun, ou si leur lecture a échoué (la séance reste enregistrée).
  final List<LiftRecord> records;

  /// Le même bilan, avec ses [records].
  FinishedWorkout withRecords(List<LiftRecord> records) => FinishedWorkout(
    name: name,
    startedAt: startedAt,
    endedAt: endedAt,
    entries: entries,
    notStarted: notStarted,
    nextLoads: nextLoads,
    nextRoundReps: nextRoundReps,
    nextAmraps: nextAmraps,
    records: records,
  );
}

/// La prochaine fois d'un exercice fait en AMRAP (E07-REQ-20) : un tour de plus que les tours faits, à la charge de la
/// séance type, qui ne change pas même si les tours ont été faits plus lourd ; null sans charge.
typedef NextAmrap = ({int rounds, double? weightKg});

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
    this.preferredExerciseId,
  });

  final String entryId;

  /// L'exercice à remplacer.
  final String exerciseName;

  /// L'exercice de la séance type : celui qu'un « je préfère celui-ci » remplace.
  final String originExerciseId;
  final String originName;

  /// Le remplaçant déjà gardé pour cet élément (« je préfère », favori), même s'il n'est plus à l'écran : le reprendre
  /// n'est pas « pour cette séance seulement » (E08-REQ-03.2). null sans préférence.
  final String? preferredExerciseId;

  /// Nom de la séance type.
  final String templateName;
  final Muscle? muscle;

  /// Même mouvement, autre matériel : un exercice par matériel.
  final List<Replacement> sameMovement;

  /// Autres exercices du muscle, favoris d'abord.
  final List<Replacement> sameMuscle;

  bool get isEmpty => sameMovement.isEmpty && sameMuscle.isEmpty;
}
