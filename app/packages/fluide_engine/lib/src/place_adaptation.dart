// La séance au lieu du jour (E05-REQ-07 à 16) : chaque exercice qui ne s'y fait pas devient le même mouvement avec un
// autre matériel, sinon un autre exercice du muscle, sinon il sort de la séance. Une charge un peu légère garde
// l'exercice en tempo lent (E05-REQ-10). Porté de la PWA (`needsOf`, `needsMet`, `placeLoads`, `loadFit`,
// `NOT_AUTO`, `setWorkoutGear`, `fitEntryLoad` dans js/store.js), sans les formats en densité. Appliqué à la copie du
// jour, après la semaine (AD-3, INV-2). Les règles se lisent sur le nom français de la PWA, jamais sur le nom affiché.

import 'dart:math' as math;

import 'enums.dart';
import 'loads.dart';
import 'place.dart';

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

/// Ce qu'un exercice demande en plus de son matériel, lu dans son nom : le catalogue ne le dit pas.
enum PlaceNeed {
  /// Équipement propre à la salle.
  gym,
  bench,
  incline,
  pullup,
  dips,
  rings,

  /// De quoi s'asseoir ou s'appuyer : une chaise ou un banc.
  seat,
}

/// Équipement qu'on ne trouve qu'à la salle : pupitre, roue abdominale, lest…
final _needsGym = RegExp(
  r"pupitre|support de bras|poignées|roue abdominale|chaise romaine|ghd|médecine-ball|ballon|swiss ball|sac (bulgare"
  r"|de sable)|pneu|\blog\b|pierre d'atlas|harnais|cadre en bois|rouleau pour poignets|à la corde|sauts? sur boîte"
  r"|boîte en pistolet|stepbox|poulie|câble|redressement assis incliné|extension du dos"
  r"|extension de hanches inversée|extension inversée|hyperextension|ischio-jambiers-glutéaux|à 45 degrés"
  r"|fixée au rack|développé svend",
  caseSensitive: false,
);

/// Au poids du corps : il faut de quoi se lester.
final _needsWeight = RegExp(r"lest[ée]|(avec|et) poids|avec charge|charge additionnelle", caseSensitive: false);
final _needsRings = RegExp(
  r"anneaux|trx|sangles|(rowing|écarté|développé|extension des triceps|curl des ischio-jambiers)[^,]* en suspension"
  r"|v-ups",
  caseSensitive: false,
);
final _needsPullup = RegExp(
  r"tractions?\b|muscle-up|levier avant|\bdrapeau$|planche arrière|suspen|relevé de jambes à la barre"
  r"|rowing inversé$|prise garhammer",
  caseSensitive: false,
);
final _needsDips = RegExp(r"\bdips\b(?! (sur|triceps|entre))|barres parallèles", caseSensitive: false);
final _needsIncline = RegExp(r"incliné|décliné|araignée|seal row|support (pour la )?poitrine", caseSensitive: false);
final _needsBench = RegExp(
  r"banc|\bcouché(?!e)|larsen|(développé|écartés?) poliquin|développé tate|développé californien|de bas en haut"
  r"|hip thrust|pull-over(?! avec haltères et jambes)",
  caseSensitive: false,
);
final _needsSeatLoaded = RegExp(r"\bassis", caseSensitive: false);
final _needsSeatBody = RegExp(
  r"pompes? (inclinée|en déclinaison|diamant en déclinaison)|fente bulgare|squat sauté bulgare|pied surélevé"
  r"|sur chaise|des chaises|montée sur boîte|sous une table",
  caseSensitive: false,
);

/// Jamais choisis d'office : trop difficiles, ou trop faciles pour remplacer un exercice de force (`NOT_AUTO`).
final _notAutomatic = RegExp(
  r"(pompes?|traction) à un bras|pseudo-planche|équilibre|superman|sur les doigts|levier|drapeau|planche (groupée"
  r"|complète|écartée|arrière|grenouille)|muscle-up|l-sit|pistolet|claquement|pliométrique|archer"
  r"|posture sur la tête|marche au mur|sprint|sur les genoux|à genoux|contre le mur|touche d'épaule|planche inclinée",
  caseSensitive: false,
);
final _inclineLateralRaise = RegExp('élévation latérale inclinée', caseSensitive: false);
final _cable = RegExp('poulie|câble', caseSensitive: false);
final _onFloor = RegExp('au sol', caseSensitive: false);
final _benchWord = RegExp('banc', caseSensitive: false);
final _inclined = RegExp('incliné|décliné', caseSensitive: false);
final _leansOnSeat = RegExp('hip thrust|pull-over', caseSensitive: false);

/// Ce que demande l'exercice [pwaName] fait avec [equipment] (port de `needsOf`). Machines, poulies et Smith se
/// suffisent.
Set<PlaceNeed> placeNeedsOf(Equipment equipment, String pwaName) {
  if (EquipmentFamily.machines.equipment.contains(equipment)) return const {};
  final isBody = equipment == Equipment.bodyweight, isBand = equipment == Equipment.band;
  final isBarbell = equipment == Equipment.barbell;
  final isLoaded = isBarbell || equipment == Equipment.dumbbell;
  bool has(RegExp words) => words.hasMatch(pwaName);
  final needs = <PlaceNeed>{};
  if ((has(_needsGym) && !(isBarbell && has(_cable))) || (isBody && has(_needsWeight))) needs.add(PlaceNeed.gym);
  if (has(_needsRings)) {
    needs.add(PlaceNeed.rings);
  } else if (!isBand && has(_needsPullup)) {
    needs.add(PlaceNeed.pullup);
  }
  if (!isBand && has(_needsDips)) needs.add(PlaceNeed.dips);
  if (isLoaded && has(_needsIncline) && !has(_inclineLateralRaise)) {
    needs.add(PlaceNeed.incline);
  } else if (isLoaded && has(_needsBench) && !has(_onFloor)) {
    needs.add(has(_leansOnSeat) ? PlaceNeed.seat : PlaceNeed.bench);
  } else if (isBody && has(_benchWord)) {
    needs.add(has(_inclined) ? PlaceNeed.incline : PlaceNeed.bench);
  }
  if ((isLoaded && has(_needsSeatLoaded)) || (isBody && has(_needsSeatBody))) needs.add(PlaceNeed.seat);
  return needs;
}

/// Le lieu a-t-il ce que demande [need] ? Un banc inclinable sert aussi à plat, un banc sert de siège (`needsMet`).
bool placeMeets(PlaceDescription place, PlaceNeed need) {
  bool has(PlaceExtra extra) => place.extras.contains(extra);
  final hasBench = has(PlaceExtra.bench) || has(PlaceExtra.incline);
  return switch (need) {
    PlaceNeed.gym => place.isGym,
    PlaceNeed.bench => hasBench,
    PlaceNeed.incline => has(PlaceExtra.incline),
    PlaceNeed.pullup => has(PlaceExtra.pullup),
    PlaceNeed.dips => has(PlaceExtra.dips),
    PlaceNeed.rings => has(PlaceExtra.rings),
    PlaceNeed.seat => has(PlaceExtra.chair) || hasBench,
  };
}

/// Les charges de [equipment] au lieu, croissantes ; null : toute la gamme (`placeLoads`).
List<double>? placeLoads(PlaceDescription place, Equipment equipment) => switch (equipment) {
  Equipment.dumbbell => place.dumbbellsKg,
  Equipment.kettlebell => place.kettlebellsKg,
  Equipment.barbell => switch (place.barbellMaxKg) {
    final max? => [
      for (final kg in weightScale(Equipment.barbell))
        if (kg <= max) kg,
    ],
    null => null,
  },
  _ => null,
};

/// Une charge du lieu convient de 85 % à 125 % de la charge visée (E05-REQ-09).
const minCloseLoadRatio = 0.85;
const maxCloseLoadRatio = 1.25;

/// La charge du lieu à prendre pour [targetKg] : la plus lourde qui ne la dépasse pas si elle en fait au moins 85 %,
/// sinon la plus légère au-dessus jusqu'à 125 % ; null si aucune ne convient (`loadFit`, sans le tempo lent). Sans
/// liste de charges au lieu, la charge visée.
double? closeLoad(PlaceDescription place, Equipment equipment, double targetKg) {
  final loads = placeLoads(place, equipment);
  if (loads == null) return targetKg;
  final lower = loads.where((kg) => kg <= targetKg + 0.01).lastOrNull;
  if (lower != null && lower / targetKg >= minCloseLoadRatio) return lower;
  final upper = loads.where((kg) => kg > targetKg + 0.01).firstOrNull;
  return upper != null && upper / targetKg <= maxCloseLoadRatio ? upper : null;
}

/// Sous 85 % de la charge visée, une charge du lieu d'au moins la moitié garde l'exercice en tempo lent (E05-REQ-10).
const minSlowTempoRatio = 0.5;

/// Reps du tempo lent : 15 à 20, 15 proposées (E05-REQ-19).
const slowTempoRepsMin = 15;
const slowTempoRepsMax = 20;

/// La charge du lieu pour un tempo lent à [targetKg] : la plus lourde qui ne la dépasse pas, si elle en fait au moins
/// la moitié (`loadFit` « light ») ; null sinon, et sans liste de charges au lieu.
double? slowTempoLoad(PlaceDescription place, Equipment equipment, double targetKg) {
  final loads = placeLoads(place, equipment);
  if (loads == null || targetKg <= 0) return null;
  final lower = loads.where((kg) => kg <= targetKg + 0.01).lastOrNull;
  return lower != null && lower > 0 && lower / targetKg >= minSlowTempoRatio ? lower : null;
}

/// Un exercice du catalogue vu par la règle du lieu.
class PlaceExercise {
  const PlaceExercise({
    required this.id,
    required this.pwaName,
    required this.muscle,
    required this.equipment,
    this.stack,
    this.lastLoadKg,
  });

  final String id;
  final String pwaName;
  final Muscle muscle;

  /// Matériel réglé sur l'exercice, sinon celui du catalogue.
  final Equipment equipment;
  final StackSetting? stack;

  /// La charge la plus lourde de sa dernière séance finie où il en avait une ; 0 s'il n'a été noté qu'à 0 kg, null
  /// s'il n'a jamais été fait.
  final double? lastLoadKg;

  String get _movement => movementKey(pwaName);

  /// Sa dernière charge, calée sur son matériel ; null sans charge.
  double? get _last {
    final last = lastLoadKg;
    if (last == null || last <= 0) return null;
    final kg = nearestWeight(equipment, last, stack: stack);
    return kg > 0 ? kg : null;
  }

  double? get _usual {
    final kg = typicalLoad(equipment, muscle, pwaName, stack: stack);
    return kg > 0 ? kg : null;
  }
}

/// Une ligne de la séance du jour.
class PlaceLine {
  const PlaceLine({
    required this.id,
    this.exercise,
    this.muscle,
    this.isCircuit = false,
    this.format = ExerciseFormat.series,
    this.referenceKg,
    required this.restSeconds,
    this.groupKey,
    this.timeSeconds,
  });

  final String id;

  /// null pour un circuit ou un exercice hors catalogue : la ligne ne change jamais.
  final PlaceExercise? exercise;

  /// Muscle travaillé ; celui du circuit pour un circuit.
  final Muscle? muscle;
  final bool isCircuit;
  final ExerciseFormat format;

  /// Charge de référence de la séance type.
  final double? referenceKg;
  final int restSeconds;
  final String? groupKey;

  /// Durée d'un AMRAP, portée par un exercice de son circuit.
  final int? timeSeconds;

  /// La charge visée : la référence, sinon sa dernière charge, sinon la charge courante de son matériel.
  double? get _target {
    final reference = referenceKg;
    return reference != null && reference > 0 ? reference : exercise?._last ?? exercise?._usual;
  }
}

/// Ce qui empêche un exercice de se faire au lieu (E05-REQ-18).
sealed class PlaceObstacle {
  const PlaceObstacle();
}

/// Son matériel n'y est pas.
class MissingEquipment extends PlaceObstacle {
  const MissingEquipment(this.equipment);
  final Equipment equipment;

  @override
  bool operator ==(Object other) => other is MissingEquipment && other.equipment == equipment;

  @override
  int get hashCode => equipment.hashCode;

  @override
  String toString() => 'MissingEquipment(${equipment.name})';
}

/// Il manque du matériel autour.
class MissingNeed extends PlaceObstacle {
  const MissingNeed(this.need);
  final PlaceNeed need;

  @override
  bool operator ==(Object other) => other is MissingNeed && other.need == need;

  @override
  int get hashCode => need.hashCode;

  @override
  String toString() => 'MissingNeed(${need.name})';
}

/// Aucune charge du lieu n'est proche de [targetKg].
class NoCloseLoad extends PlaceObstacle {
  const NoCloseLoad(this.targetKg);
  final double targetKg;

  @override
  bool operator ==(Object other) => other is NoCloseLoad && other.targetKg == targetKg;

  @override
  int get hashCode => targetKg.hashCode;

  @override
  String toString() => 'NoCloseLoad($targetKg)';
}

/// Ce qui empêche [exercise] de se faire au lieu à [targetKg], dans l'ordre : son matériel, le matériel autour, la
/// charge (E05-REQ-08) ; null s'il se fait. Une charge visée nulle ne compte pas.
PlaceObstacle? placeObstacle(PlaceDescription place, PlaceExercise exercise, double? targetKg) {
  if (place.isGym) return null;
  if (!place.families.any((f) => f.equipment.contains(exercise.equipment))) return MissingEquipment(exercise.equipment);
  for (final need in placeNeedsOf(exercise.equipment, exercise.pwaName)) {
    if (!placeMeets(place, need)) return MissingNeed(need);
  }
  if (targetKg != null && targetKg > 0 && closeLoad(place, exercise.equipment, targetKg) == null) {
    return NoCloseLoad(targetKg);
  }
  return null;
}

/// Ce que devient une ligne au lieu.
enum PlaceOutcome {
  /// Rien ne change.
  kept,

  /// Même exercice, à la charge proche qu'on a au lieu.
  load,

  /// Même exercice et mêmes séries, à la charge la plus lourde du lieu sous la visée, en tempo lent (E05-REQ-10).
  slowTempo,

  /// Même mouvement avec un autre matériel (E05-REQ-11).
  sameMovement,

  /// Un autre exercice du muscle (E05-REQ-12).
  sameMuscle,

  /// Retirée de la séance du jour (E05-REQ-13).
  removed,
}

/// La décision du moteur pour une ligne.
class PlaceDecision {
  const PlaceDecision({
    required this.line,
    required this.outcome,
    this.exercise,
    this.weightKg,
    this.targetKg,
    this.obstacle,
    required this.restSeconds,
    this.timeSeconds,
  });

  final PlaceLine line;
  final PlaceOutcome outcome;

  /// L'exercice à faire : celui prévu ou son remplaçant ; null pour un circuit ou une ligne retirée.
  final PlaceExercise? exercise;

  /// La charge à prendre ; la référence de la séance type quand rien ne change, null sans charge.
  final double? weightKg;

  /// La charge que l'exercice prévu visait.
  final double? targetKg;

  /// Ce qui empêchait l'exercice prévu ; null s'il se fait.
  final PlaceObstacle? obstacle;

  /// Repos et durée d'AMRAP après les retraits du groupe.
  final int restSeconds;
  final int? timeSeconds;

  bool get isRemoved => outcome == PlaceOutcome.removed;
  bool get isReplaced => outcome == PlaceOutcome.sameMovement || outcome == PlaceOutcome.sameMuscle;
  bool get isSlowTempo => outcome == PlaceOutcome.slowTempo;

  PlaceDecision _with({int? restSeconds, int? timeSeconds}) => PlaceDecision(
    line: line,
    outcome: outcome,
    exercise: exercise,
    weightKg: weightKg,
    targetKg: targetKg,
    obstacle: obstacle,
    restSeconds: restSeconds ?? this.restSeconds,
    timeSeconds: timeSeconds ?? this.timeSeconds,
  );
}

/// Adapte les [lines] d'une séance au lieu, dans leur ordre : une décision par ligne.
/// [candidatesOf] : les exercices d'un muscle, du plus utile au moins utile, sans ceux marqués douleur. Un remplaçant
/// n'est jamais un exercice d'une autre ligne, prévu ou déjà pris (E05-REQ-12.2). Avant eux, une charge du lieu de 50 à
/// 85 % de la visée garde l'exercice prévu en tempo lent, s'il est en séries hors circuit (E05-REQ-10.1). Séries et
/// format ne changent pas, les reps seulement en tempo lent ; une ligne retirée ne laisse ni repos ni durée plus
/// longs à son groupe (E05-REQ-16).
List<PlaceDecision> adaptToPlace(
  PlaceDescription place,
  List<PlaceLine> lines, {
  required Iterable<PlaceExercise> Function(Muscle muscle) candidatesOf,
}) {
  final used = {for (final l in lines) ?l.exercise?.id};
  final decisions = <PlaceDecision>[];
  for (final line in lines) {
    final decision = _decide(place, line, used, candidatesOf);
    if (decision.exercise case final exercise?) used.add(exercise.id);
    decisions.add(decision);
  }
  return List.unmodifiable(_regroup(decisions));
}

PlaceDecision _decide(
  PlaceDescription place,
  PlaceLine line,
  Set<String> used,
  Iterable<PlaceExercise> Function(Muscle muscle) candidatesOf,
) {
  final planned = line.exercise, target = line._target;
  PlaceDecision decide(PlaceOutcome outcome, {PlaceExercise? exercise, double? weightKg, PlaceObstacle? obstacle}) =>
      PlaceDecision(
        line: line,
        outcome: outcome,
        exercise: exercise,
        weightKg: weightKg,
        targetKg: target,
        obstacle: obstacle,
        restSeconds: line.restSeconds,
        timeSeconds: line.timeSeconds,
      );

  if (planned == null || line.isCircuit) return decide(PlaceOutcome.kept, weightKg: line.referenceKg);
  final obstacle = placeObstacle(place, planned, target);
  if (obstacle == null) {
    final close = target == null || place.isGym ? target : closeLoad(place, planned.equipment, target);
    if (close == null || target == null || (close - target).abs() < 0.01) {
      return decide(PlaceOutcome.kept, exercise: planned, weightKg: line.referenceKg);
    }
    return decide(PlaceOutcome.load, exercise: planned, weightKg: close);
  }
  // Un peu léger : le même exercice en tempo lent, avant de chercher un autre matériel. Jamais pour un format.
  if (obstacle is NoCloseLoad && line.format == ExerciseFormat.series) {
    if (slowTempoLoad(place, planned.equipment, obstacle.targetKg) case final kg?) {
      return decide(PlaceOutcome.slowTempo, exercise: planned, weightKg: kg);
    }
  }

  final key = planned._movement;
  bool isSameMovement(PlaceExercise e) => e.equipment != planned.equipment && e._movement == key;
  final candidates = [
    for (final e in candidatesOf(planned.muscle))
      if (!used.contains(e.id) && !_notAutomatic.hasMatch(e.pwaName)) e,
  ];
  for (final e in candidates.where(isSameMovement).followedBy(candidates.where((e) => !isSameMovement(e)))) {
    final isSame = isSameMovement(e);
    // Déjà fait, mais à 0 kg : sa charge courante, comme en le choisissant à la main, jamais celle de
    // l'exercice remplacé (E08-REQ-02).
    final isNeverDone = e.lastLoadKg == null;
    final wanted = e._last ?? (isSame && isNeverDone ? _converted(planned, e, target) : null) ?? e._usual;
    if (placeObstacle(place, e, wanted) != null) continue;
    return decide(
      isSame ? PlaceOutcome.sameMovement : PlaceOutcome.sameMuscle,
      exercise: e,
      weightKg: wanted == null ? null : closeLoad(place, e.equipment, wanted),
      obstacle: obstacle,
    );
  }
  return decide(PlaceOutcome.removed, obstacle: obstacle);
}

/// La charge de [from] passée au matériel de [to] ; null quand elle ne dit rien ([isLoadConvertedTo]).
double? _converted(PlaceExercise from, PlaceExercise to, double? kg) {
  if (kg == null || kg <= 0) return null;
  if (!isLoadConvertedTo(to.equipment, from: from.equipment)) return null;
  final converted = convertWeight(from.equipment, to.equipment, kg, stack: to.stack);
  return converted > 0 ? converted : null;
}

/// Répare les supersets et les circuits AMRAP qui perdent un exercice : le nouveau dernier prend le plus court de son
/// repos et de celui du tour ; la durée d'un AMRAP passe à un exercice qui reste.
List<PlaceDecision> _regroup(List<PlaceDecision> decisions) {
  final result = [...decisions];
  var start = 0;
  while (start < result.length) {
    var end = start + 1;
    final first = result[start].line;
    while (first.groupKey != null &&
        end < result.length &&
        result[end].line.groupKey == first.groupKey &&
        result[end].line.format == first.format) {
      end++;
    }
    final left = [
      for (var i = start; i < end; i++)
        if (!result[i].isRemoved) i,
    ];
    if (left.isNotEmpty && left.length < end - start) {
      final last = left.last;
      if (last != end - 1) {
        result[last] = result[last]._with(
          restSeconds: math.min(result[last].restSeconds, result[end - 1].line.restSeconds),
        );
      }
      if (first.format == ExerciseFormat.amrap) {
        int? timeOf(Iterable<int> members) =>
            members.map((i) => result[i].line.timeSeconds ?? 0).where((s) => s > 0).firstOrNull;
        final time = timeOf([for (var i = start; i < end; i++) i]);
        // Le circuit joue la première durée trouvée : elle reste la même, portée au besoin par son premier exercice.
        if (time != null && timeOf(left) != time) {
          result[left.first] = result[left.first]._with(timeSeconds: time);
        }
      }
    }
    start = end;
  }
  return result;
}

/// Les muscles dont il ne reste rien dans la séance (E05-REQ-15), dans l'ordre où ils en sortent.
Set<Muscle> musclesGone(List<PlaceDecision> decisions) {
  final left = {
    for (final d in decisions)
      if (!d.isRemoved) ?d.line.muscle,
  };
  return {
    for (final d in decisions)
      if (d.isRemoved) ?d.line.muscle,
  }..removeAll(left);
}
