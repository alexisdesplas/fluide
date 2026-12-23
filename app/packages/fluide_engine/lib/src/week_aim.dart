// Semaine qui ne peut plus être complète (E04, story 3) : le moteur joue les séances qui restent avec ses propres règles,
// la séance proposée (`proposeSession`) puis adaptée (`adaptToWeek`), et en tire l'objectif Fluide visé. Le visé est ce
// que donneront les séances que Fluide proposera : il ne promet rien que l'app ne proposera pas. Les limites de la
// séance adaptée tiennent donc par construction : 10 séries par muscle, temps par séance (E04-REQ-18).

import 'enums.dart';
import 'program_generator.dart';
import 'volume.dart';
import 'week_adaptation.dart';
import 'week_gap.dart';

/// Une séance type vue par la simulation : ses exercices, dans l'ordre du programme, et la dernière fois qu'elle a été
/// faite (null : jamais).
class AimTemplate {
  const AimTemplate({required this.id, required this.items, this.lastDoneAt});

  final String id;
  final List<AdaptableItem> items;
  final DateTime? lastDoneAt;
}

/// Une séance que Fluide proposera : la séance type choisie et son adaptation à la semaine.
class SimulatedSession {
  const SimulatedSession({
    required this.templateId,
    required this.adaptation,
    required this.sets,
    required this.minutes,
  });

  final String templateId;

  /// null : la séance part telle quelle.
  final WeekAdaptation? adaptation;

  /// Séries comptées par muscle (`volumeOf`).
  final Map<Muscle, int> sets;

  /// Durée estimée (`estimateMinutes`).
  final int minutes;
}

/// Ce que la semaine peut encore donner.
class WeekAim {
  const WeekAim({required this.now, required this.aimed, required this.sessions});

  /// Les muscles face à leur cible aujourd'hui.
  final List<MuscleGap> now;

  /// Les muscles face à leur cible après les séances qui restent, le plus en retard d'abord.
  final List<MuscleGap> aimed;

  /// Les séances qui restent, dans l'ordre.
  final List<SimulatedSession> sessions;

  /// Objectif Fluide d'aujourd'hui, de 0 à 1.
  double get done => fluideGoal(now) ?? 1;

  /// Objectif Fluide visé en fin de semaine, de 0 à 1.
  double get aim => fluideGoal(aimed) ?? 1;

  /// Pourcentages arrondis à l'entier inférieur par [goalPercentOf] (AD-16) : jamais « 100 % » sous la cible. Le fait
  /// est celui que Today et Progress lisent dans la semaine ; le visé garde son calcul (E04-REQ-17).
  int get donePercent => _percent(now);
  int get aimPercent => _percent(aimed);

  /// Toutes les cibles seront atteintes.
  bool get isComplete => !aimed.any((g) => g.isLate);
}

/// Les [remaining] séances qui restent, jouées comme Fluide les proposera, et l'objectif Fluide qu'elles donnent
/// (E04-REQ-17, 18). Pour chacune : la séance type qui comble le plus de retard, ou [firstTemplateId] pour la première
/// (celle que propose Aujourd'hui), adaptée à la semaine ; ses séries s'ajoutent aux faites et elle devient la plus
/// récente. [templates] : dans l'ordre du programme ; une séance type vide est ignorée. [gaps] : ceux de [muscleGaps].
/// [minutes] : temps par séance ; null, sans limite.
WeekAim aimWeek({
  required List<AimTemplate> templates,
  required List<MuscleGap> gaps,
  required int remaining,
  int? minutes,
  String? firstTemplateId,
}) {
  final usable = [
    for (final t in templates)
      if (t.items.isNotEmpty) t,
  ];
  final targets = {for (final g in gaps) g.muscle: g.target};
  final done = {for (final g in gaps) g.muscle: g.done};
  final lastDone = {for (final t in usable) t.id: t.lastDoneAt};
  // Une séance simulée est plus récente que toutes les séances réelles.
  var latest = DateTime.fromMillisecondsSinceEpoch(0);
  for (final at in lastDone.values) {
    if (at != null && at.isAfter(latest)) latest = at;
  }

  var current = gaps;
  final sessions = <SimulatedSession>[];
  for (var k = 0; k < remaining && usable.isNotEmpty; k++) {
    final first = k == 0 ? usable.where((t) => t.id == firstTemplateId).firstOrNull : null;
    final id =
        first?.id ??
        proposeSession([
          for (final t in usable) TemplateVolume(id: t.id, sets: _countedSets(t.items), lastDoneAt: lastDone[t.id]),
        ], current)!.templateId;
    final chosen = usable.firstWhere((t) => t.id == id);
    final known = [
      for (final t in usable)
        if (t.id != id) ...t.items,
    ];
    final adaptation = adaptToWeek(
      session: chosen.items,
      known: known,
      gaps: current,
      remaining: remaining - k,
      minutes: minutes,
    );
    final played = _played(chosen.items, known, adaptation);
    final sets = _countedSets(played);
    sessions.add(
      SimulatedSession(templateId: id, adaptation: adaptation, sets: sets, minutes: estimateMinutes(played)),
    );
    for (final MapEntry(:key, :value) in sets.entries) {
      done[key] = (done[key] ?? 0) + value;
    }
    latest = latest.add(const Duration(days: 1));
    lastDone[id] = latest;
    current = muscleGaps(targets: targets, done: done);
  }
  return WeekAim(now: gaps, aimed: current, sessions: sessions);
}

/// La séance telle qu'elle sera faite : les séries de l'adaptation pour un exercice changé, puis les exercices ajoutés.
List<_Played> _played(List<AdaptableItem> session, List<AdaptableItem> known, WeekAdaptation? adaptation) {
  final changed = {for (final c in adaptation?.changes ?? const <AdaptedItem>[]) c.id: c.sets};
  return [
    for (final i in session) _Played(i, changed[i.id]),
    for (final a in adaptation?.added ?? const <AdaptedItem>[])
      _Played(known.firstWhere((k) => k.id == a.id), a.sets, isAdded: true),
  ];
}

/// Séries comptées par muscle, par le compteur de volume (AD-4) : les séries changées, sinon ce qui est prévu.
Map<Muscle, int> _countedSets(List<AdaptableItem> items) => volumeOf([
  for (final i in items)
    if (i.muscle case final muscle?)
      VolumeItem(muscle: muscle, format: i.format, sets: i.volumeSets, workSeconds: i.workSeconds),
]);

/// Sans cible, tout est fait.
int _percent(List<MuscleGap> gaps) {
  final sets = fluideGoalSets(gaps);
  return goalPercentOf(sets.done, sets.target) ?? 100;
}

/// Un exercice de la séance simulée, avec ses séries ; un exercice ajouté est seul, hors de son superset.
class _Played implements AdaptableItem {
  _Played(this._item, this._sets, {this.isAdded = false});
  final AdaptableItem _item;

  /// Séries de l'adaptation ; null : celles de la séance type.
  final int? _sets;
  final bool isAdded;

  @override
  int get sets => _sets ?? _item.sets;
  @override
  int get volumeSets => _sets ?? _item.volumeSets;
  @override
  String? get groupKey => isAdded ? null : _item.groupKey;

  @override
  String get id => _item.id;
  @override
  String? get exerciseId => _item.exerciseId;
  @override
  Muscle? get muscle => _item.muscle;
  @override
  bool get isCircuit => _item.isCircuit;
  @override
  bool get isFocus => _item.isFocus;
  @override
  bool get isDiscarded => _item.isDiscarded;
  @override
  ExerciseFormat get format => _item.format;
  @override
  int get restSeconds => _item.restSeconds;
  @override
  int? get rounds => _item.rounds;
  @override
  int? get everySeconds => _item.everySeconds;
  @override
  int? get workSeconds => _item.workSeconds;
  @override
  int? get offSeconds => _item.offSeconds;
  @override
  int? get timeSeconds => _item.timeSeconds;
}
