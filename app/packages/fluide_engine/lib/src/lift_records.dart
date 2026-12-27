// Records d'un exercice (E06, story 11 : E06-REQ-58 à 60). Ils se jugent à la lecture, sans colonne ni table (AD-15) :
// une séance corrigée ou supprimée change les records à la lecture suivante (E06-REQ-60.3).
//
// - À clé égale (AD-17) : même exercice, même matériel de séance, même rapport de poulie ; les charges se comparent en
//   kg réels, à 0,01 kg près (E06-REQ-58.7).
// - Une seule mesure (AD-14) : Best set se juge par `compareLiftSets`.
// - Seules les séries classiques comptent, ni tempo lent ni format de densité (E06-REQ-58.9). Une série de deload compte
//   (E06-REQ-58.8), une série à RPE 10 aussi : le garde-fou RPE 10 ne touche que les badges (W2, E06-REQ-59.2).
// - Une première fois n'est jamais un record (E06-REQ-58.5) : il faut battre strictement le meilleur des séances
//   commencées avant, PWA comprise (E06-REQ-58.6). Ex æquo : pas de record.

import 'enums.dart';
import 'lift_progress.dart';
import 'lift_score.dart';

/// Ce qu'un record mesure.
enum LiftRecordKind {
  /// La meilleure série selon `compareLiftSets` : à la charge, et au poids du corps lesté (E06-REQ-58.1).
  bestSet,

  /// La charge réelle la plus lourde ; au poids du corps, le lest le plus lourd (E06-REQ-58.2, 58.4).
  heaviest,

  /// Le plus de reps, au poids du corps sans lest seulement (E06-REQ-58.3).
  mostReps,
}

/// Un record battu : la série qui le bat, et le record d'avant elle.
class LiftRecord {
  const LiftRecord({required this.kind, required this.set, this.previous});

  final LiftRecordKind kind;

  /// La série qui bat le record, la meilleure de sa séance pour ce [kind].
  final LiftSet set;

  /// Le record battu : le meilleur des séances d'avant ; null seulement hors du moteur.
  final LiftSet? previous;

  @override
  String toString() => 'LiftRecord(${kind.name}, ${set.set.weightKg} × ${set.set.reps})';
}

/// Les records actuels d'un exercice à une clé (E06-REQ-60.1) : le dernier battu de chaque kind, qui est aussi le
/// meilleur de tout l'historique, daté de sa séance.
class LiftRecords {
  const LiftRecords({
    this.bestSet,
    this.heaviest,
    this.mostReps,
    required this.toBeat,
    required this.isFirstSession,
    required this.sessions,
  });

  final LiftRecord? bestSet, heaviest, mostReps;

  /// La série à battre sans aucun record (E06-REQ-60.2) : la meilleure série à la charge ; au poids du corps, le plus de
  /// reps sans lest, sinon la meilleure série lestée. À égalité, la première faite.
  final LiftSet toBeat;

  /// [toBeat] a été faite à la première séance de la clé.
  final bool isFirstSession;

  /// Séances de la clé.
  final int sessions;

  /// Les records battus, dans l'ordre des kinds.
  List<LiftRecord> get all => [?bestSet, ?heaviest, ?mostReps];

  bool get isEmpty => bestSet == null && heaviest == null && mostReps == null;

  /// Les reps qui feraient le premier record d'un exercice au poids du corps sans lest (18.6) : une de plus que
  /// [toBeat] ; null si [toBeat] est lestée ou à la charge.
  int? get nextReps => toBeat.equipment == Equipment.bodyweight && !_isWeighted(toBeat) ? toBeat.set.reps + 1 : null;

  /// Le kind que jugerait [toBeat] : Most reps sans lest au poids du corps, sinon Best set.
  LiftRecordKind get toBeatKind => toBeat.equipment == Equipment.bodyweight && !_isWeighted(toBeat)
      ? LiftRecordKind.mostReps
      : LiftRecordKind.bestSet;

  /// Records partiels (décision d'Alexis du 2026-12-24) : [toBeat] quand d'autres records sont battus mais pas celui de
  /// son kind, à montrer à côté d'eux comme série à battre ; null sans aucun record ou quand son kind en a un.
  LiftSet? get unbeaten {
    if (isEmpty) return null;
    final record = toBeatKind == LiftRecordKind.mostReps ? mostReps : bestSet;
    return record == null ? toBeat : null;
  }
}

/// Les records actuels des séries [sets], d'une même clé (AD-17) ; seules celles qui comptent sont lues. null sans
/// aucune. [isBodyweight] : la clé est au poids du corps.
LiftRecords? liftRecords(Iterable<LiftSet> sets, {required bool isBodyweight}) {
  final counted = [
    for (final s in sets)
      if (s.isCounted) s,
  ];
  if (counted.isEmpty) return null;
  final sessions = _sessions(counted);
  final latest = <LiftRecordKind, LiftRecord>{};
  for (final records in _pass(sessions, isBodyweight: isBodyweight)) {
    for (final r in records) {
      latest[r.kind] = r;
    }
  }
  final unweighted = [
    if (isBodyweight)
      for (final s in counted)
        if (!_isWeighted(s)) s,
  ];
  final toBeat = unweighted.isNotEmpty
      ? _best(unweighted, LiftRecordKind.mostReps, isBodyweight: true)
      : _best(counted, LiftRecordKind.bestSet, isBodyweight: isBodyweight);
  return LiftRecords(
    bestSet: latest[LiftRecordKind.bestSet],
    heaviest: latest[LiftRecordKind.heaviest],
    mostReps: latest[LiftRecordKind.mostReps],
    toBeat: toBeat,
    isFirstSession: sessions.first.any((s) => identical(s, toBeat)),
    sessions: sessions.length,
  );
}

/// Les records battus pendant la séance [sessionId] contre les séances commencées avant elle (E06-REQ-59.1), toutes
/// clés de [history] : une par kind et par clé, la meilleure série de la séance pour ce kind. Dans l'ordre des clés de
/// la séance, puis des kinds.
List<LiftRecord> sessionRecords(Iterable<LiftSet> history, {required String sessionId}) {
  final own = [
    for (final s in history)
      if (s.sessionId == sessionId && s.isCounted) s,
  ];
  if (own.isEmpty) return const [];
  final start = own.first.performedAt;
  final keys = {for (final s in own) s.key};
  final byKey = <LiftKey, List<LiftSet>>{for (final k in keys) k: []};
  for (final s in history) {
    // Les séances commencées avant elle seulement : une autre séance au même début n'y entre pas.
    if (!s.isCounted || (s.sessionId != sessionId && !s.performedAt.isBefore(start))) continue;
    byKey[s.key]?.add(s);
  }
  final found = <LiftRecord>[];
  for (final MapEntry(:key, value: sets) in byKey.entries) {
    final sessions = _sessions(sets);
    final records = _pass(sessions, isBodyweight: key.equipment == Equipment.bodyweight);
    for (final (i, session) in sessions.indexed) {
      if (session.first.sessionId == sessionId) found.addAll(records[i]);
    }
  }
  return found;
}

/// RPE à partir duquel une série est notée « à fond » : un record battu seulement sur de telles séries ne compte pas
/// pour le badge Records (W2, E06-REQ-65.3).
const maxRpe = 10.0;

bool _isMaxRpe(LiftSet s) => (s.set.rpe ?? 0) >= maxRpe - 1e-9;

/// Le badge Records (E06-REQ-61.2, 65.3) : exercices × séances commencées à [since] ou après, avec au moins un record
/// battu par une série qui n'est pas à RPE 10. Le record d'avant se juge contre tout l'historique, PWA et RPE 10 compris
/// (D21) : un record battu à RPE 10 reste le record à battre, il ne compte seulement pas. Une passe par clé, toutes les
/// clés de [sets] ; deux clés d'un même exercice dans une séance comptent une fois.
int recordSessionCount(Iterable<LiftSet> sets, {required DateTime since}) {
  final byKey = <LiftKey, List<LiftSet>>{};
  for (final s in sets) {
    if (s.isCounted) byKey.putIfAbsent(s.key, () => []).add(s);
  }
  final counted = <(String, Object)>{};
  for (final MapEntry(:key, value: keySets) in byKey.entries) {
    // Une clé sans série depuis [since] ne peut rien compter : son historique n'est pas relu.
    if (!keySets.any((s) => !s.performedAt.isBefore(since))) continue;
    final isBodyweight = key.equipment == Equipment.bodyweight;
    final current = List<LiftSet?>.filled(LiftRecordKind.values.length, null);
    for (final session in _sessions(keySets)) {
      final bests = _bestsOf(session, isBodyweight: isBodyweight);
      final calm = session.any(_isMaxRpe)
          ? _bestsOf([
              for (final s in session)
                if (!_isMaxRpe(s)) s,
            ], isBodyweight: isBodyweight)
          : bests;
      var beaten = false;
      for (final kind in LiftRecordKind.values) {
        final best = bests[kind.index];
        if (best == null) continue;
        final known = current[kind.index];
        if (known == null) {
          current[kind.index] = best;
          continue;
        }
        if (calm[kind.index] case final c? when _beats(kind, c, known, isBodyweight: isBodyweight)) beaten = true;
        if (_beats(kind, best, known, isBodyweight: isBodyweight)) current[kind.index] = best;
      }
      final first = session.first;
      if (beaten && !first.performedAt.isBefore(since)) {
        counted.add((first.exerciseId, first.sessionId ?? first.performedAt));
      }
    }
  }
  return counted.length;
}

const _weightTolerance = 0.01;

bool _isWeighted(LiftSet s) => s.set.weightKg > 0;

/// Les kinds qu'une série peut battre : à la charge, Best set et Heaviest ; au poids du corps, Most reps sans lest, et
/// Best set et Heaviest lestée (contrat de Winston).
List<LiftRecordKind> _kindsOf(LiftSet s, {required bool isBodyweight}) => isBodyweight && !_isWeighted(s)
    ? const [LiftRecordKind.mostReps]
    : const [LiftRecordKind.bestSet, LiftRecordKind.heaviest];

/// Classe [a] face à [b] pour [kind], dans une séance : positif si [a] vaut mieux. Heaviest : la charge réelle, puis, à
/// charge égale, les reps.
int _compare(LiftRecordKind kind, LiftSet a, LiftSet b, {required bool isBodyweight}) => switch (kind) {
  LiftRecordKind.bestSet => compareLiftSets(a.set, b.set, isBodyweight: isBodyweight),
  LiftRecordKind.heaviest =>
    (a.set.realWeightKg - b.set.realWeightKg).abs() > _weightTolerance + 1e-9
        ? a.set.realWeightKg.compareTo(b.set.realWeightKg)
        : a.set.reps.compareTo(b.set.reps),
  LiftRecordKind.mostReps => a.set.reps.compareTo(b.set.reps),
};

/// [best] bat strictement le record [record] pour [kind]. Heaviest : seule une charge réelle plus lourde de plus de
/// 0,01 kg bat le record ; plus de reps à la même charge n'en est pas un.
bool _beats(LiftRecordKind kind, LiftSet best, LiftSet record, {required bool isBodyweight}) => switch (kind) {
  LiftRecordKind.heaviest => best.set.realWeightKg - record.set.realWeightKg > _weightTolerance + 1e-9,
  _ => _compare(kind, best, record, isBodyweight: isBodyweight) > 0,
};

/// La meilleure de [sets] pour [kind] ; à égalité, la première.
LiftSet _best(List<LiftSet> sets, LiftRecordKind kind, {required bool isBodyweight}) {
  var best = sets.first;
  for (final s in sets.skip(1)) {
    if (_compare(kind, s, best, isBodyweight: isBodyweight) > 0) best = s;
  }
  return best;
}

/// Les séries [sets] groupées par séance (son id, sinon son début), dans l'ordre de début ; à même début, l'ordre des
/// séries. Lues dans la base, elles sont déjà dans cet ordre : un seul passage, sans tri (O6.2).
List<List<LiftSet>> _sessions(List<LiftSet> sets) {
  var ordered = sets;
  for (var i = 1; i < sets.length; i++) {
    if (sets[i].performedAt.isBefore(sets[i - 1].performedAt)) {
      // Un tri stable : à même début, l'ordre des séries.
      final rank = {for (final (i, s) in sets.indexed) s: i};
      ordered = [...sets]
        ..sort((a, b) {
          final byStart = a.performedAt.compareTo(b.performedAt);
          return byStart != 0 ? byStart : rank[a]!.compareTo(rank[b]!);
        });
      break;
    }
  }
  final groups = <Object, List<LiftSet>>{};
  for (final s in ordered) {
    groups.putIfAbsent(s.sessionId ?? s.performedAt, () => []).add(s);
  }
  return groups.values.toList();
}

/// Une passe sur les séances [sessions] d'une clé, dans l'ordre : les records battus par chacune. Le meilleur courant de
/// chaque kind ne change que quand il est battu ; la première séance d'un kind le pose sans record.
List<List<LiftRecord>> _pass(List<List<LiftSet>> sessions, {required bool isBodyweight}) {
  final current = List<LiftSet?>.filled(LiftRecordKind.values.length, null);
  final found = <List<LiftRecord>>[];
  for (final session in sessions) {
    final bests = _bestsOf(session, isBodyweight: isBodyweight);
    found.add([
      for (final kind in LiftRecordKind.values)
        if (bests[kind.index] case final best?) ?_record(current, kind, best, isBodyweight: isBodyweight),
    ]);
  }
  return found;
}

/// La meilleure série de [session] pour chaque kind qu'elle peut battre, par rang de kind ; à égalité, la première.
List<LiftSet?> _bestsOf(List<LiftSet> session, {required bool isBodyweight}) {
  final bests = List<LiftSet?>.filled(LiftRecordKind.values.length, null);
  for (final s in session) {
    for (final kind in _kindsOf(s, isBodyweight: isBodyweight)) {
      final known = bests[kind.index];
      if (known == null || _compare(kind, s, known, isBodyweight: isBodyweight) > 0) bests[kind.index] = s;
    }
  }
  return bests;
}

/// Le record que [best] bat face au meilleur courant de [kind], qu'il remplace alors ; null sans record.
LiftRecord? _record(List<LiftSet?> current, LiftRecordKind kind, LiftSet best, {required bool isBodyweight}) {
  final known = current[kind.index];
  if (known == null) {
    current[kind.index] = best;
    return null;
  }
  if (!_beats(kind, best, known, isBodyweight: isBodyweight)) return null;
  current[kind.index] = best;
  return LiftRecord(kind: kind, set: best, previous: known);
}
