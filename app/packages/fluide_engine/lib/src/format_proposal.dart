// Format proposé au lancement (E07, story 4) : quand la séance dépasse le temps par séance de Ta semaine, des supersets ;
// sinon, un format qui n'a pas été fait depuis deux semaines. Au plus une proposition, qui garde les séries prévues de
// chaque muscle (E07-REQ-25.1). Rien n'est écrit ici : l'app la propose, et seule la copie du jour change (INV-2), sauf
// si l'utilisateur garde le format dans la séance type (INV-1).

import 'dart:math' as math;

import 'enums.dart';
import 'program_generator.dart';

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

/// Une clé de groupe qu'aucun exercice de la séance ne porte.
String _freshKey(List<EstimatedItem> items, Iterable<String> taken) {
  final used = {for (final i in items) ?i.groupKey, ...taken};
  var n = 0;
  String key;
  do {
    key = 'format-${++n}';
  } while (used.contains(key));
  return key;
}

/// Ce qu'un exercice devient dans le format proposé ; ce qui n'est pas dit ne change pas.
class FormattedItem {
  const FormattedItem({
    required this.id,
    required this.format,
    this.groupKey,
    this.rounds,
    this.everySeconds,
    this.workSeconds,
    this.offSeconds,
    this.reps,
  });

  final String id;
  final ExerciseFormat format;

  /// Superset ou circuit AMRAP ; null : seul.
  final String? groupKey;

  /// EMOM et Tabata : leurs rounds et leur chrono, et les reps visées par round.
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

  /// Les supersets ou le circuit AMRAP formés, chacun avec ses membres dans l'ordre ; vide pour un EMOM ou un Tabata.
  List<List<FormattedItem>> get groups => [
    for (final key in {for (final c in changed) ?c.groupKey}) [...changed.where((c) => c.groupKey == key)],
  ];
}

/// Le format à proposer au lancement de [session] (E07-REQ-22 à 25) ; null si aucune règle ne s'applique.
///
/// [session] : la séance telle qu'elle sera faite, déjà adaptée à la semaine et au lieu. [minutes] : temps par séance ;
/// null sans Ta semaine. [lastDone] : dernier jour où chaque format a été fait ; absent, jamais. [firstSession] : la
/// première séance finie ; null, aucune. [allowVariety] : faux pendant un deload, semaine de récupération.
///
/// Le temps passe d'abord (E07-REQ-22.2) : si la séance dépasse, des supersets, et rien d'autre. Sinon, le format le
/// plus ancien parmi ceux pas faits depuis [formatVarietyDays] jours, si l'historique remonte assez loin pour le dire.
FormatProposal? proposeFormat({
  required List<FormatItem> session,
  int? minutes,
  Map<TrainingFormat, DateTime> lastDone = const {},
  DateTime? firstSession,
  required DateTime today,
  bool allowVariety = true,
}) {
  final before = estimateMinutes(session);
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
      rounds = change.isTimed ? change.rounds : _item.rounds,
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
