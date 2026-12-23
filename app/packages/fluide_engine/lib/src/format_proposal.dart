// Format proposé au lancement (E07, story 4) : quand la séance dépasse le temps par séance de Ta semaine, des supersets ;
// sinon, un format qui n'a pas été fait depuis deux semaines. Au plus une proposition, qui garde les séries prévues de
// chaque muscle (E07-REQ-25.1). Rien n'est écrit ici : l'app la propose, et seule la copie du jour change (INV-2), sauf
// si l'utilisateur garde le format dans la séance type (INV-1).
//
// À la maison (E07, story 5), une règle passe avant : les exercices qui s'y prêtent vont en Tabata s'ils sont d'un
// muscle en endurance, en AMRAP sinon, et ceux des quadriceps deviennent des burpees. Rien ne s'y garde dans la séance
// type : la maison le propose à chaque fois.

import 'dart:math' as math;

import 'enums.dart';
import 'intervals.dart' show homeTabataKey;
import 'program_generator.dart';
import 'volume.dart' show burpeeExerciseId;

/// Jours sans un format au-delà desquels la variété le propose (E07-REQ-24.1).
const formatVarietyDays = 14;

/// Un format que Fluide peut proposer. L'ordre départage deux formats jamais faits, ou faits le même jour.
enum TrainingFormat { emom, tabata, amrap, superset }

/// Pourquoi le format est proposé.
enum FormatReason {
  /// La séance dépasse le temps par séance (E07-REQ-23.1).
  time,

  /// Le format n'a pas été fait depuis [formatVarietyDays] jours (E07-REQ-24.1).
  variety,

  /// La séance se fait à la maison : du rythme et peu de repos (E07-REQ-34.1).
  home,
}

/// Un exercice que les supersets du temps court peuvent lier.
abstract interface class PairableItem implements EstimatedItem {
  /// Muscle travaillé ; null pour un exercice inconnu.
  Muscle? get muscle;

  /// En séries, seul, ni circuit, ni mouvement à faire progresser, ni ajouté par la semaine.
  bool get canPair;
}

/// Un exercice de la séance, vu par la proposition de format.
abstract interface class FormatItem implements PairableItem {
  /// L'élément de séance type.
  String get id;
  int? get repsMin;
  int? get repsMax;

  /// Peut passer dans un autre format pour le jour : [canPair], et ses séries ne sont pas changées par la semaine.
  bool get canConvert;

  /// Peut entrer dans un format de la maison (E07-REQ-34.3, 34.4) : en séries, seul, du catalogue, ni mouvement à faire
  /// progresser, ni écarté, ni en tempo lent ; changé ou ajouté par la semaine ou le lieu, il entre aussi.
  bool get fitsHomeFormat;
}

/// Une séance avec des supersets en plus : l'ordre des exercices (index dans la séance d'origine) et la clé de groupe de
/// chaque exercice lié.
class SupersetPlan {
  const SupersetPlan(this.order, this.keys);
  SupersetPlan.none(int length) : order = [for (var i = 0; i < length; i++) i], keys = const {};

  final List<int> order;
  final Map<int, String> keys;

  /// [items] dans le nouvel ordre, les exercices liés avec leur clé.
  List<EstimatedItem> applyTo(List<EstimatedItem> items) => [
    for (final i in order)
      if (keys[i] case final key?) _Changed(items[i], groupKey: key) else items[i],
  ];
}

/// Supersets qui ramènent [items] à [minutes] (E07-REQ-23, 33.1) : une paire à la fois, dans l'ordre de la séance, tant
/// que la séance dépasse. Null si elle tient déjà, ou si aucune paire ne peut se former. Peut laisser la séance au-dessus
/// de [minutes] si les paires ne suffisent pas.
SupersetPlan? supersetsToFit(List<PairableItem> items, int minutes) {
  if (estimateMinutes(items) <= minutes) return null;
  SupersetPlan? plan;
  var current = SupersetPlan.none(items.length);
  while (estimateMinutes(current.applyTo(items)) > minutes) {
    // Une paire ne vaut que si elle fait gagner du temps : le repos du premier membre tombe, mais le tour prend celui du
    // second autant de fois que le plus long des deux a de séries.
    final now = estimateMinutes(current.applyTo(items));
    final next = _withOnePair(items, current, saves: (p) => estimateMinutes(p.applyTo(items)) < now);
    if (next == null) break;
    current = plan = next;
  }
  return plan;
}

/// La durée de [items] une fois liés en supersets pour tenir [minutes], comme les lierait [proposeFormat].
int minutesWithSupersets(List<PairableItem> items, int minutes) =>
    estimateMinutes(supersetsToFit(items, minutes)?.applyTo(items) ?? items);

/// [plan] avec une paire de plus (E07-REQ-23.2) : chaque exercice libre, dans l'ordre, prend pour partenaire le suivant
/// libre d'un autre muscle, l'antagoniste d'abord, placé juste après lui ; deux par superset. Chacun garde son repos :
/// celui du second tombe après le tour. [from] : position du premier exercice à essayer. [fits] : condition de plus sur
/// la paire. [saves] : condition sur la séance obtenue ; une paire qui n'y répond pas s'essaie à l'envers (le partenaire
/// d'abord), puis avec le partenaire suivant. Null s'il n'y en a pas.
SupersetPlan? _withOnePair(
  List<PairableItem> items,
  SupersetPlan plan, {
  int from = 0,
  bool Function(PairableItem a, PairableItem b)? fits,
  bool Function(SupersetPlan next)? saves,
}) {
  final order = plan.order;
  bool free(int i) => items[i].canPair && items[i].muscle != null && !plan.keys.containsKey(i);
  for (var p = from; p < order.length; p++) {
    final a = order[p];
    if (!free(a)) continue;
    final partners = [
      for (var q = p + 1; q < order.length; q++)
        if (free(order[q]) &&
            items[order[q]].muscle != items[a].muscle &&
            (fits?.call(items[a], items[order[q]]) ?? true))
          q,
    ];
    // L'antagoniste d'abord, puis l'ordre de la séance.
    partners.sort((x, y) {
      bool isAntagonist(int q) => antagonists[items[a].muscle] == items[order[q]].muscle;
      return isAntagonist(x) == isAntagonist(y) ? x.compareTo(y) : (isAntagonist(x) ? -1 : 1);
    });
    final key = _freshKey(items, plan.keys.values);
    for (final q in partners) {
      for (final partnerFirst in [false, true]) {
        final next = [...order];
        final b = next.removeAt(q);
        next.insert(partnerFirst ? p : p + 1, b);
        final candidate = SupersetPlan(next, {...plan.keys, a: key, b: key});
        if (saves?.call(candidate) ?? true) return candidate;
      }
    }
  }
  return null;
}

/// Une clé de groupe qu'aucun exercice de la séance ne porte ; [keyOf] : la n-ième clé possible.
String _freshKey(List<EstimatedItem> items, Iterable<String> taken, {String Function(int n)? keyOf}) {
  final used = {for (final i in items) ?i.groupKey, ...taken};
  var n = 0;
  String key;
  do {
    n++;
    key = keyOf == null ? 'format-$n' : keyOf(n);
  } while (used.contains(key));
  return key;
}

/// Ce qu'un exercice devient dans le format proposé ; ce qui n'est pas dit ne change pas.
class FormattedItem {
  const FormattedItem({
    required this.id,
    required this.format,
    this.exerciseId,
    this.groupKey,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
    this.reps,
  });

  final String id;
  final ExerciseFormat format;

  /// L'exercice du catalogue qui prend sa place : le burpee d'un exercice de quadriceps à la maison (E07-REQ-36.4) ;
  /// null : le même exercice.
  final String? exerciseId;

  /// Superset, circuit AMRAP ou Tabata de la maison ; null : seul.
  final String? groupKey;

  /// EMOM et Tabata : leurs rounds et leur chrono, et les reps visées par round. AMRAP de la maison : ses tours visés.
  final int? rounds;
  final int? everySeconds;
  final int? workSeconds;
  final int? offSeconds;
  final int? reps;

  bool get isTimed => format == ExerciseFormat.emom || format == ExerciseFormat.tabata;

  @override
  String toString() => 'FormattedItem($id $format${groupKey == null ? '' : ' $groupKey'})';
}

/// La proposition : un format, sa raison, et la séance transformée.
class FormatProposal {
  const FormatProposal({
    required this.format,
    required this.reason,
    required this.order,
    required this.changed,
    required this.minutesBefore,
    required this.minutesAfter,
  });

  final TrainingFormat format;
  final FormatReason reason;

  /// Les ids des exercices, dans le nouvel ordre.
  final List<String> order;

  /// Les exercices transformés, dans le nouvel ordre.
  final List<FormattedItem> changed;

  /// Durée estimée avant et après (E07-REQ-26.1).
  final int minutesBefore;
  final int minutesAfter;

  /// Les supersets, le circuit AMRAP ou le Tabata de la maison formés, chacun avec ses membres dans l'ordre ; vide pour
  /// un EMOM ou un Tabata de la variété.
  List<List<FormattedItem>> get groups => [
    for (final key in {for (final c in changed) ?c.groupKey}) [...changed.where((c) => c.groupKey == key)],
  ];
}

/// Le format à proposer au lancement de [session] (E07-REQ-22 à 25, 34) ; null si aucune règle ne s'applique.
///
/// [session] : la séance telle qu'elle sera faite, déjà adaptée à la semaine et au lieu. [minutes] : temps par séance ;
/// null sans Ta semaine. [lastDone] : dernier jour où chaque format a été fait ; absent, jamais. [firstSession] : la
/// première séance finie ; null, aucune. [allowVariety] : faux pendant un deload, semaine de récupération. [isHome] :
/// la séance se fait à la maison ; [goals] : l'objectif de chaque muscle, absent : hypertrophie.
///
/// À la maison, la règle de la maison passe avant tout, même quand le temps manque (E07-REQ-34.1, 34.2). Puis le temps
/// (E07-REQ-22.2) : si la séance dépasse, des supersets, et rien d'autre. Sinon, le format le plus ancien parmi ceux
/// pas faits depuis [formatVarietyDays] jours, si l'historique remonte assez loin pour le dire.
FormatProposal? proposeFormat({
  required List<FormatItem> session,
  int? minutes,
  Map<TrainingFormat, DateTime> lastDone = const {},
  DateTime? firstSession,
  required DateTime today,
  bool allowVariety = true,
  bool isHome = false,
  Map<Muscle, TrainingGoal> goals = const {},
}) {
  final before = estimateMinutes(session);
  if (isHome) {
    if (_home(session, goals, before) case final home?) return home;
  }
  if (minutes != null && before > minutes) {
    final plan = supersetsToFit(session, minutes);
    return plan == null ? null : _paired(session, plan, TrainingFormat.superset, FormatReason.time, before);
  }
  if (!allowVariety || firstSession == null || _days(firstSession, today) < formatVarietyDays) return null;
  final due = [
    for (final f in TrainingFormat.values)
      if (!_contains(session, f) && (lastDone[f] == null || _days(lastDone[f]!, today) >= formatVarietyDays)) f,
  ];
  // Le plus ancien d'abord ; jamais fait avant tout.
  due.sort((a, b) {
    final da = lastDone[a], db = lastDone[b];
    if (da == null || db == null) return (da == null ? 0 : 1) - (db == null ? 0 : 1);
    return da.compareTo(db);
  });
  for (final format in due) {
    final proposal = _variety(session, format, before);
    if (proposal != null && (minutes == null || proposal.minutesAfter <= minutes)) return proposal;
  }
  return null;
}

/// La règle de la maison (E07-REQ-34, 35.1, 36.4) : les exercices qui s'y prêtent ([FormatItem.fitsHomeFormat], d'un
/// muscle suivi) vont en un Tabata s'ils sont d'un muscle en endurance (4 rounds par série, 20 s / 10 s), et en un
/// circuit AMRAP sinon (tours visés = séries prévues, durée de E07-REQ-14). Pour garder les séries de chaque muscle,
/// seuls les exercices au nombre de séries le plus fréquent entrent dans l'AMRAP, et il en faut deux ; les autres
/// restent en séries. Un exercice de quadriceps pris devient un burpee, mêmes séries. Chaque groupe prend la place de
/// son premier exercice ; le reste ne bouge pas. Null si rien ne s'y prête.
FormatProposal? _home(List<FormatItem> session, Map<Muscle, TrainingGoal> goals, int before) {
  final taken = [
    for (final (i, item) in session.indexed)
      if (item.fitsHomeFormat && (item.muscle?.isTracked ?? false)) i,
  ];
  bool isEndurance(int i) => goals[session[i].muscle] == TrainingGoal.endurance;
  final tabata = [...taken.where(isEndurance)];
  final others = [...taken.where((i) => !isEndurance(i))];
  // Le nombre de séries le plus fréquent ; à égalité, celui du premier exercice.
  final counts = <int, int>{};
  for (final i in others) {
    counts[session[i].sets] = (counts[session[i].sets] ?? 0) + 1;
  }
  final common = [for (final i in others) session[i].sets]
      .fold<int?>(null, (best, sets) => best == null || counts[sets]! > counts[best]! ? sets : best);
  var amrap = [...others.where((i) => session[i].sets == common)];
  if (amrap.length < 2) amrap = [];
  if (tabata.isEmpty && amrap.isEmpty) return null;

  // Le Tabata de la maison a une clé réservée (voir [isHomeTabataKey]) ; l'AMRAP, une clé « format-n ».
  final tabataKey = tabata.isEmpty ? null : _freshKey(session, const [], keyOf: homeTabataKey);
  final amrapKey = amrap.isEmpty ? null : _freshKey(session, [?tabataKey]);
  String? burpee(int i) => session[i].muscle == Muscle.quads ? burpeeExerciseId : null;
  final byIndex = {
    for (final i in tabata)
      i: FormattedItem(
        id: session[i].id,
        format: ExerciseFormat.tabata,
        exerciseId: burpee(i),
        groupKey: tabataKey,
        rounds: session[i].sets * tabataRoundsPerSet,
        workSeconds: generatedTabataWorkSeconds,
        offSeconds: generatedTabataOffSeconds,
        reps: generatedRoundReps,
      ),
    for (final i in amrap)
      i: FormattedItem(
        id: session[i].id,
        format: ExerciseFormat.amrap,
        exerciseId: burpee(i),
        groupKey: amrapKey,
        rounds: session[i].sets,
      ),
  };
  final order = <int>[];
  final placed = <String>{};
  for (var i = 0; i < session.length; i++) {
    final key = byIndex[i]?.groupKey;
    if (key == null) {
      order.add(i);
    } else if (placed.add(key)) {
      order.addAll([
        for (var j = i; j < session.length; j++)
          if (byIndex[j]?.groupKey == key) j,
      ]);
    }
  }
  return FormatProposal(
    format: tabata.isEmpty ? TrainingFormat.amrap : TrainingFormat.tabata,
    reason: FormatReason.home,
    order: [for (final i in order) session[i].id],
    changed: [for (final i in order) ?byIndex[i]],
    minutesBefore: before,
    minutesAfter: estimateMinutes([
      for (final i in order)
        if (byIndex[i] case final change?) _Changed.of(session[i], change) else session[i],
    ]),
  );
}

/// L'ordre des rounds d'un Tabata de plusieurs mouvements (E07-REQ-35.2) : pour chaque round, l'index du mouvement
/// dans [rounds] (les rounds de chacun) et [muscles] (le muscle de chacun ; sans muscle, un mouvement compte comme son
/// propre muscle). À chaque round, le muscle qui a le plus de rounds restants parmi ceux autres que celui du round
/// précédent, sinon le même ; puis son mouvement qui a le plus de rounds restants, autre que le précédent si possible.
/// À égalité, le premier dans la séance. Deux mouvements de 12 rounds : A B A B…
List<int> tabataOrder(List<Muscle?> muscles, List<int> rounds) {
  final left = [for (final r in rounds) math.max(0, r)];
  Object keyOf(int i) => muscles[i] ?? i;
  int leftOf(Object key) => [
    for (var i = 0; i < left.length; i++)
      if (keyOf(i) == key) left[i],
  ].fold(0, (sum, r) => sum + r);
  final out = <int>[];
  int? previous;
  final total = left.fold(0, (sum, r) => sum + r);
  for (var n = 0; n < total; n++) {
    final keys = {
      for (var i = 0; i < left.length; i++)
        if (left[i] > 0) keyOf(i),
    };
    final others = [
      for (final k in keys)
        if (previous == null || k != keyOf(previous)) k,
    ];
    Object? muscle;
    for (final k in others.isEmpty ? keys : others) {
      if (muscle == null || leftOf(k) > leftOf(muscle)) muscle = k;
    }
    int? pick;
    for (final allowed in <bool Function(int)>[(i) => i != previous, (_) => true]) {
      for (var i = 0; i < left.length; i++) {
        if (left[i] > 0 && keyOf(i) == muscle && allowed(i) && (pick == null || left[i] > left[pick])) pick = i;
      }
      if (pick != null) break;
    }
    out.add(pick!);
    left[pick]--;
    previous = pick;
  }
  return out;
}

/// Jours entiers de [from] à [to], au calendrier.
int _days(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// La séance fait déjà ce format : il sera fait sans le proposer.
bool _contains(List<FormatItem> session, TrainingFormat format) => switch (format) {
  TrainingFormat.emom => session.any((i) => i.format == ExerciseFormat.emom),
  TrainingFormat.tabata => session.any((i) => i.format == ExerciseFormat.tabata),
  TrainingFormat.amrap => session.any((i) => i.format == ExerciseFormat.amrap),
  TrainingFormat.superset => session.any(
    (i) =>
        i.format == ExerciseFormat.series &&
        i.groupKey != null &&
        session.where((o) => o.groupKey == i.groupKey && o.format == ExerciseFormat.series).length > 1,
  ),
};

/// La variété (E07-REQ-24.1) : [format] sur un exercice qui s'y prête, jamais l'ouverture de la séance. EMOM : le dernier
/// exercice convertible ; Tabata : le dernier d'un petit muscle ; AMRAP : deux exercices d'autres muscles aux séries
/// égales ; superset : une paire. Null si rien ne s'y prête.
FormatProposal? _variety(List<FormatItem> session, TrainingFormat format, int before) {
  switch (format) {
    case TrainingFormat.emom || TrainingFormat.tabata:
      final isTabata = format == TrainingFormat.tabata;
      final index = [
        for (final (i, item) in session.indexed)
          if (i > 0 && item.canConvert && (!isTabata || smallMuscles.contains(item.muscle))) i,
      ].lastOrNull;
      if (index == null) return null;
      final item = session[index];
      final converted = isTabata
          ? FormattedItem(
              id: item.id,
              format: ExerciseFormat.tabata,
              rounds: item.sets * tabataRoundsPerSet,
              workSeconds: generatedTabataWorkSeconds,
              offSeconds: generatedTabataOffSeconds,
              reps: generatedRoundReps,
            )
          // Reps par round : la moitié du bas de la fourchette, comme 3 × 12–15 devient 6 reps par minute.
          : FormattedItem(
              id: item.id,
              format: ExerciseFormat.emom,
              rounds: item.sets * emomRoundsPerSet,
              everySeconds: generatedEmomEverySeconds,
              reps: math.max(1, (item.repsMin ?? item.repsMax ?? generatedRoundReps) ~/ 2),
            );
      final after = [for (final (i, s) in session.indexed) i == index ? _Changed.of(s, converted) : s];
      return FormatProposal(
        format: format,
        reason: FormatReason.variety,
        order: [for (final s in session) s.id],
        changed: [converted],
        minutesBefore: before,
        minutesAfter: estimateMinutes(after),
      );
    case TrainingFormat.superset:
      final plan = _withOnePair(session, SupersetPlan.none(session.length), from: 1);
      return plan == null ? null : _paired(session, plan, format, FormatReason.variety, before);
    case TrainingFormat.amrap:
      final plan = _withOnePair(
        session,
        SupersetPlan.none(session.length),
        from: 1,
        fits: (a, b) => (a as FormatItem).canConvert && (b as FormatItem).canConvert && a.sets == b.sets,
      );
      return plan == null ? null : _paired(session, plan, format, FormatReason.variety, before, amrap: true);
  }
}

/// La proposition d'un [plan] de paires : supersets, ou circuit AMRAP si [amrap] (ses tours valent les séries prévues).
FormatProposal _paired(
  List<FormatItem> session,
  SupersetPlan plan,
  TrainingFormat format,
  FormatReason reason,
  int before, {
  bool amrap = false,
}) {
  final changed = [
    for (final i in plan.order)
      if (plan.keys[i] case final key?)
        FormattedItem(id: session[i].id, format: amrap ? ExerciseFormat.amrap : ExerciseFormat.series, groupKey: key),
  ];
  final byId = {for (final c in changed) c.id: c};
  return FormatProposal(
    format: format,
    reason: reason,
    order: [for (final i in plan.order) session[i].id],
    changed: changed,
    minutesBefore: before,
    minutesAfter: estimateMinutes([
      for (final i in plan.order)
        if (byId[session[i].id] case final c?) _Changed.of(session[i], c) else session[i],
    ]),
  );
}

/// Un exercice vu avec son format ou son groupe du jour.
class _Changed implements EstimatedItem {
  _Changed(this._item, {required this.groupKey})
    : format = _item.format,
      rounds = _item.rounds,
      everySeconds = _item.everySeconds,
      workSeconds = _item.workSeconds,
      offSeconds = _item.offSeconds;

  _Changed.of(this._item, FormattedItem change)
    : format = change.format,
      groupKey = change.groupKey,
      rounds = change.isTimed ? change.rounds : change.rounds ?? _item.rounds,
      everySeconds = change.isTimed ? change.everySeconds : _item.everySeconds,
      workSeconds = change.isTimed ? change.workSeconds : _item.workSeconds,
      offSeconds = change.isTimed ? change.offSeconds : _item.offSeconds;

  final EstimatedItem _item;
  @override
  final ExerciseFormat format;
  @override
  final String? groupKey;
  @override
  final int? rounds;
  @override
  final int? everySeconds;
  @override
  final int? workSeconds;
  @override
  final int? offSeconds;

  @override
  int get sets => _item.sets;
  @override
  int get restSeconds => _item.restSeconds;
  @override
  int? get timeSeconds => _item.timeSeconds;
}
