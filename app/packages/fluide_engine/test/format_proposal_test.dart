// Format proposé au lancement (E07, story 4) : supersets quand le temps manque, sinon un format pas fait depuis deux
// semaines ; une seule proposition, qui garde les séries de chaque muscle.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

class _Item implements FormatItem, AdaptableItem {
  const _Item(
    this.id,
    this.muscle,
    this.sets, {
    this.format = ExerciseFormat.series,
    this.restSeconds = 90,
    this.groupKey,
    this.repsMin = 8,
    this.repsMax = 12,
    this.isFocus = false,
    this.isChanged = false,
    this.rounds,
    this.everySeconds,
    this.isDiscarded = false,
    this.isTempo = false,
  });

  /// En tempo lent au lieu du jour.
  final bool isTempo;

  @override
  final String id;
  @override
  String? get exerciseId => id;
  @override
  final Muscle? muscle;
  @override
  final int sets;
  @override
  final ExerciseFormat format;
  @override
  final int restSeconds;
  @override
  final String? groupKey;
  @override
  final int? repsMin;
  @override
  final int? repsMax;
  @override
  final bool isFocus;

  /// Séries changées par la semaine.
  final bool isChanged;
  @override
  final int? rounds;
  @override
  final int? everySeconds;
  @override
  int? get workSeconds => null;
  @override
  int? get offSeconds => null;
  @override
  int? get timeSeconds => null;
  @override
  bool get isCircuit => false;
  @override
  final bool isDiscarded;
  @override
  int get volumeSets => rounds ?? sets;

  @override
  bool get canPair => format == ExerciseFormat.series && groupKey == null && !isFocus && !isDiscarded;
  @override
  bool get canConvert => canPair && !isChanged;
  @override
  bool get fitsHomeFormat => canPair && !isTempo;

  _Item withSets(int sets) => _Item(id, muscle, sets, restSeconds: restSeconds, repsMin: repsMin, repsMax: repsMax);
}

void main() {
  final today = DateTime(2026, 12, 22);
  DateTime daysAgo(int n) => today.subtract(Duration(days: n));
  final longHistory = daysAgo(60);
  // Tous les formats faits récemment, sauf ceux qu'un test remplace.
  Map<TrainingFormat, DateTime> recent([Map<TrainingFormat, DateTime?> except = const {}]) => {
    for (final f in TrainingFormat.values)
      if (!except.containsKey(f)) f: daysAgo(3) else f: ?except[f],
  };

  /// La séance une fois la proposition appliquée, comme le compteur de volume la voit (AD-4).
  Map<Muscle, int> volumeAfter(List<_Item> session, FormatProposal p) {
    final byId = {for (final c in p.changed) c.id: c};
    return volumeOf([
      for (final s in session)
        VolumeItem(
          muscle: s.muscle!,
          format: byId[s.id]?.format ?? s.format,
          sets: byId[s.id]?.rounds ?? s.rounds ?? s.sets,
          workSeconds: byId[s.id]?.workSeconds ?? s.workSeconds,
        ),
    ]);
  }

  Map<Muscle, int> volumeBefore(List<_Item> session) => volumeOf([
    for (final s in session)
      VolumeItem(muscle: s.muscle!, format: s.format, sets: s.rounds ?? s.sets, workSeconds: s.workSeconds),
  ]);

  // 300 s + 20 séries × (45 s + 120 s) : 60 min.
  const press = _Item('press', Muscle.chest, 4, restSeconds: 120);
  const row = _Item('row', Muscle.back, 4, restSeconds: 120);
  const shoulderPress = _Item('shoulder-press', Muscle.shoulders, 4, restSeconds: 120);
  const pulldown = _Item('pulldown', Muscle.back, 4, restSeconds: 120);
  const raise = _Item('raise', Muscle.shoulders, 4, restSeconds: 120, repsMin: 12, repsMax: 15);
  const long = [press, row, shoulderPress, pulldown, raise];

  group('E07-REQ-22.1, 23.1, 23.2, 26.1 short on time: supersets', () {
    test('45 min for a 60 min workout: supersets of different muscles, under 45 min', () {
      expect(estimateMinutes(long), 60);
      final p = proposeFormat(session: long, minutes: 45, today: today)!;
      expect(p.format, TrainingFormat.superset);
      expect(p.reason, FormatReason.time);
      expect(
        [for (final g in p.groups) g.map((c) => c.id).toList()],
        [
          ['press', 'row'],
          ['shoulder-press', 'pulldown'],
        ],
      );
      for (final g in p.groups) {
        expect({for (final c in g) long.firstWhere((s) => s.id == c.id).muscle}.length, 2);
      }
      expect([p.minutesBefore, p.minutesAfter], [60, lessThanOrEqualTo(45)]);
      expect(p.order, ['press', 'row', 'shoulder-press', 'pulldown', 'raise']);
    });

    test('23.2 the antagonist comes first, moved next to its partner', () {
      const session = [press, raise, row, shoulderPress, pulldown];
      final p = proposeFormat(session: session, minutes: 52, today: today)!;
      expect(p.groups.first.map((c) => c.id), ['press', 'row']);
      expect(p.order.take(3), ['press', 'row', 'raise']);
    });

    test('one pair at a time: it stops as soon as the workout fits', () {
      final p = proposeFormat(session: long, minutes: 55, today: today)!;
      expect(p.groups, hasLength(1));
      expect(p.minutesAfter, lessThanOrEqualTo(55));
    });

    test('nothing can be paired: no proposal', () {
      final session = [for (final s in long) _Item(s.id, s.muscle, s.sets, restSeconds: 120, isFocus: true)];
      expect(proposeFormat(session: session, minutes: 45, today: today), isNull);
    });

    test('a pair that would lengthen the workout: its partner goes first, or it stays apart', () {
      // Un superset prend le repos du second autant de fois que le plus long a de séries : 5 × 60 s puis 2 × 180 s
      // dure plus longtemps lié que seul.
      const session = [
        _Item('curl', Muscle.biceps, 5, restSeconds: 60),
        _Item('press', Muscle.chest, 2, restSeconds: 180),
        _Item('calf', Muscle.calves, 5, restSeconds: 60),
        _Item('row', Muscle.back, 2, restSeconds: 180),
      ];
      final p = proposeFormat(session: session, minutes: 20, today: today)!;
      expect(p.minutesAfter, lessThan(p.minutesBefore));
      final items = {for (final i in session) i.id: i};
      for (final g in p.groups) {
        final pair = [for (final c in g) items[c.id]!];
        expect(
          estimateMinutes(SupersetPlan(const [0, 1], const {0: 'g', 1: 'g'}).applyTo(pair)),
          lessThan(estimateMinutes(pair)),
          reason: g.map((c) => c.id).join(' + '),
        );
      }
    });

    test('an exercise set aside (pain, missing machine) is never paired', () {
      final session = [for (final s in long) s.id == 'row' ? _Item(s.id, s.muscle, s.sets, isDiscarded: true) : s];
      final p = proposeFormat(session: session, minutes: 45, today: today)!;
      expect([for (final c in p.changed) c.id], isNot(contains('row')));
    });

    test('already within the time: no supersets', () {
      expect(proposeFormat(session: long, minutes: 60, today: today), isNull);
    });
  });

  group('E07-REQ-22.2 one proposal per launch', () {
    test('short on time and no EMOM for 3 weeks: supersets only', () {
      final p = proposeFormat(
        session: long,
        minutes: 45,
        lastDone: recent({TrainingFormat.emom: daysAgo(21)}),
        firstSession: longHistory,
        today: today,
      )!;
      expect(p.format, TrainingFormat.superset);
      expect(p.reason, FormatReason.time);
    });
  });

  group('E07-REQ-33 supersets before sets leave (with the week adaptation)', () {
    const session = [
      _Item('press', Muscle.chest, 4),
      _Item('row', Muscle.back, 4),
      _Item('raise', Muscle.shoulders, 4),
      _Item('curl', Muscle.biceps, 4),
    ];
    const known = [_Item('pulldown', Muscle.back, 3)];
    final gaps = muscleGaps(
      targets: {Muscle.back: 8, Muscle.chest: 8, Muscle.biceps: 12, Muscle.shoulders: 12},
      done: {Muscle.back: 0, Muscle.chest: 4, Muscle.biceps: 9, Muscle.shoulders: 12},
    );

    /// La séance adaptée par [a], dans l'ordre, avec ses séries.
    List<_Item> adapted(WeekAdaptation a) {
      final sets = {for (final c in a.changes) c.id: c.sets};
      return [
        for (final s in session) s.withSets(sets[s.id] ?? s.sets),
        for (final c in a.added) known.firstWhere((k) => k.id == c.id).withSets(c.sets),
      ];
    }

    test('33.1 adapted at 50 min, 41 in supersets: supersets, no set removed', () {
      final a = adaptToWeek(session: session, known: known, gaps: gaps, remaining: 1, minutes: 45, pairsToFit: true)!;
      expect(a.reduced, isEmpty);
      final items = adapted(a);
      expect(estimateMinutes(items), greaterThan(45));
      final p = proposeFormat(session: items, minutes: 45, today: today)!;
      expect(p.format, TrainingFormat.superset);
      expect(p.minutesAfter, lessThanOrEqualTo(45));
      expect(volumeAfter(items, p), volumeBefore(items));
    });

    test('33.2 supersets are not enough: then sets leave, by the week rule, under the time', () {
      final without = adaptToWeek(session: session, known: known, gaps: gaps, remaining: 1, minutes: 36)!;
      final a = adaptToWeek(session: session, known: known, gaps: gaps, remaining: 1, minutes: 36, pairsToFit: true)!;
      expect(a.reduced, isNotEmpty);
      // Retrait d'E04-REQ-12.2 : seulement les muscles moins en retard, Épaules d'abord.
      expect(a.reduced.first.gap.muscle, Muscle.shoulders);
      int removed(WeekAdaptation w) => w.reduced.fold(0, (sum, c) => sum + c.plannedSets - c.sets);
      expect(removed(a), lessThan(removed(without)));
      final items = adapted(a);
      expect(minutesWithSupersets(items, 36), lessThanOrEqualTo(36));
      final p = proposeFormat(session: items, minutes: 36, today: today)!;
      expect([p.format, p.reason], [TrainingFormat.superset, FormatReason.time]);
      expect(p.minutesAfter, lessThanOrEqualTo(36));
    });
  });

  group('E07-REQ-24.1 variety', () {
    const upper = [
      _Item('press', Muscle.chest, 3),
      _Item('row', Muscle.back, 3),
      _Item('raise', Muscle.shoulders, 3, repsMin: 12, repsMax: 15),
    ];

    test('no EMOM for 15 days, workout within the time: an EMOM on the last exercise that suits it', () {
      final p = proposeFormat(
        session: upper,
        minutes: 60,
        lastDone: recent({TrainingFormat.emom: daysAgo(15)}),
        firstSession: longHistory,
        today: today,
      )!;
      expect([p.format, p.reason], [TrainingFormat.emom, FormatReason.variety]);
      final emom = p.changed.single;
      // 3 × 12–15 : 9 rounds d'une minute, 6 reps par round.
      expect(
        [emom.id, emom.format, emom.rounds, emom.everySeconds, emom.reps],
        ['raise', ExerciseFormat.emom, 9, 60, 6],
      );
      expect(p.order, ['press', 'row', 'raise']);
    });

    test('done 13 days ago: not due', () {
      expect(
        proposeFormat(
          session: upper,
          lastDone: recent({TrainingFormat.emom: daysAgo(13)}),
          firstSession: longHistory,
          today: today,
        ),
        isNull,
      );
    });

    test('a history under two weeks says nothing yet', () {
      expect(proposeFormat(session: upper, firstSession: daysAgo(10), today: today), isNull);
      expect(proposeFormat(session: upper, today: today), isNull);
    });

    test('during a deload: no variety', () {
      expect(proposeFormat(session: upper, firstSession: longHistory, today: today, allowVariety: false), isNull);
    });

    test('the oldest format first, never done before all', () {
      final p = proposeFormat(
        session: upper,
        lastDone: recent({TrainingFormat.emom: daysAgo(30), TrainingFormat.tabata: null}),
        firstSession: longHistory,
        today: today,
      )!;
      expect(p.format, TrainingFormat.tabata);
      // Petit muscle : 3 séries, 12 rounds de 20 s, 10 s de pause.
      final tabata = p.changed.single;
      expect([tabata.id, tabata.rounds, tabata.workSeconds, tabata.offSeconds], ['raise', 12, 20, 10]);
    });

    test('a Tabata only suits a small muscle: otherwise the next format', () {
      const legs = [
        _Item('squat', Muscle.quads, 3),
        _Item('curl', Muscle.hamstrings, 3),
        _Item('press', Muscle.quads, 3),
      ];
      final p = proposeFormat(
        session: legs,
        lastDone: recent({TrainingFormat.tabata: null, TrainingFormat.emom: daysAgo(20)}),
        firstSession: longHistory,
        today: today,
      )!;
      expect([p.format, p.changed.single.id], [TrainingFormat.emom, 'press']);
    });

    test('an AMRAP: two exercises of other muscles with the same sets, never the opening one', () {
      final p = proposeFormat(
        session: upper,
        lastDone: recent({TrainingFormat.amrap: daysAgo(40)}),
        firstSession: longHistory,
        today: today,
      )!;
      expect(p.format, TrainingFormat.amrap);
      expect(p.changed.map((c) => (c.id, c.format)), [('row', ExerciseFormat.amrap), ('raise', ExerciseFormat.amrap)]);
      expect(p.changed.map((c) => c.groupKey).toSet(), hasLength(1));
    });

    test('a superset: one pair, never the opening exercise', () {
      final p = proposeFormat(
        session: upper,
        lastDone: recent({TrainingFormat.superset: daysAgo(14)}),
        firstSession: longHistory,
        today: today,
      )!;
      expect([p.format, p.reason], [TrainingFormat.superset, FormatReason.variety]);
      expect(p.groups.single.map((c) => c.id), ['row', 'raise']);
    });

    test('a format the workout already has is not proposed', () {
      const withEmom = [
        _Item('press', Muscle.chest, 3),
        _Item('row', Muscle.back, 3),
        _Item('raise', Muscle.shoulders, 3, format: ExerciseFormat.emom, rounds: 9, everySeconds: 60),
      ];
      expect(
        proposeFormat(
          session: withEmom,
          lastDone: recent({TrainingFormat.emom: null}),
          firstSession: longHistory,
          today: today,
        ),
        isNull,
      );
    });

    test('a superset already in the workout: none proposed, and its exercises stay as they are', () {
      const paired = [
        _Item('press', Muscle.chest, 3),
        _Item('row', Muscle.back, 3, groupKey: 'a'),
        _Item('raise', Muscle.shoulders, 3, groupKey: 'a'),
      ];
      expect(
        proposeFormat(
          session: paired,
          lastDone: recent({TrainingFormat.superset: null}),
          firstSession: longHistory,
          today: today,
        ),
        isNull,
      );
    });

    test('never on an exercise the week changed, nor on a movement to progress', () {
      const session = [
        _Item('press', Muscle.chest, 3),
        _Item('row', Muscle.back, 5, isChanged: true),
        _Item('raise', Muscle.shoulders, 3, isFocus: true),
      ];
      expect(
        proposeFormat(
          session: session,
          lastDone: recent({TrainingFormat.emom: null}),
          firstSession: longHistory,
          today: today,
        ),
        isNull,
      );
    });

    test('a variety that would go beyond the time: the next format, or nothing', () {
      // 300 s + 9 × 135 s : 25 min ; l'EMOM de 9 min en fait 26.
      expect(estimateMinutes(upper), 25);
      final p = proposeFormat(
        session: upper,
        minutes: 25,
        lastDone: recent({TrainingFormat.emom: null, TrainingFormat.superset: daysAgo(20)}),
        firstSession: longHistory,
        today: today,
      )!;
      expect(p.format, TrainingFormat.superset);
    });
  });

  group('E07-REQ-25.1 the sets of each muscle stay', () {
    const upper = [
      _Item('press', Muscle.chest, 3),
      _Item('row', Muscle.back, 3),
      _Item('raise', Muscle.shoulders, 3, repsMin: 12, repsMax: 15),
    ];
    for (final format in TrainingFormat.values) {
      test('${format.name}: same sets per muscle', () {
        final p = proposeFormat(
          session: upper,
          lastDone: recent({format: null}),
          firstSession: longHistory,
          today: today,
        )!;
        expect(p.format, format);
        expect(volumeAfter(upper, p), volumeBefore(upper));
      });
    }

    test('supersets for the time: same sets per muscle', () {
      final p = proposeFormat(session: long, minutes: 45, today: today)!;
      expect(volumeAfter(long, p), volumeBefore(long));
    });
  });

  group('E07-REQ-34 at home', () {
    const endurance = {Muscle.chest: TrainingGoal.endurance, Muscle.back: TrainingGoal.endurance};
    const pushUps = _Item('push-ups', Muscle.chest, 3);
    const raise = _Item('raise', Muscle.shoulders, 3, repsMin: 15, repsMax: 20, isTempo: true);
    const row = _Item('row', Muscle.back, 3);

    test('E07-REQ-34.1, 34.3, 35.1 upper at home, chest and back in endurance: a Tabata of push-ups and rows, '
        '24 rounds of 20 s / 10 s; the raise in slow tempo stays in sets', () {
      final p = proposeFormat(session: const [pushUps, raise, row], today: today, isHome: true, goals: endurance)!;
      expect((p.format, p.reason), (TrainingFormat.tabata, FormatReason.home));
      expect(p.changed.map((c) => (c.id, c.format, c.rounds, c.workSeconds, c.offSeconds, c.reps)), [
        ('push-ups', ExerciseFormat.tabata, 12, 20, 10, 10),
        ('row', ExerciseFormat.tabata, 12, 20, 10, 10),
      ]);
      expect(p.groups, hasLength(1));
      expect(p.changed.first.groupKey, isNotNull);
      // Le groupe prend la place de son premier exercice : l'élévation suit le Tabata.
      expect(p.order, ['push-ups', 'row', 'raise']);
      expect(volumeAfter(const [pushUps, raise, row], p), volumeBefore(const [pushUps, raise, row]));
    });

    test('E07-REQ-34.2 short on time at home: the home formats, no supersets', () {
      final p = proposeFormat(session: long, minutes: 45, today: today, isHome: true, goals: endurance)!;
      expect(p.reason, FormatReason.home);
      expect(p.changed.every((c) => c.format != ExerciseFormat.series), isTrue);
    });

    test('E07-REQ-34.4 an exercise the week or the place changed goes in too; a movement to progress stays', () {
      const session = [
        _Item('bench-swapped', Muscle.chest, 3, isChanged: true),
        _Item('row', Muscle.back, 3, isFocus: true),
        _Item('fly', Muscle.chest, 2),
      ];
      final p = proposeFormat(session: session, today: today, isHome: true, goals: endurance)!;
      expect(p.changed.map((c) => c.id), ['bench-swapped', 'fly']);
    });

    test('E07-REQ-34.6, 34.7 by goal: an AMRAP of push-ups and raises aiming at their sets, a Tabata of lunges', () {
      const session = [
        _Item('push-ups', Muscle.chest, 3),
        _Item('raise', Muscle.shoulders, 3, repsMin: 12, repsMax: 15),
        _Item('lunge', Muscle.quads, 3),
      ];
      final p = proposeFormat(
        session: session,
        today: today,
        isHome: true,
        goals: const {Muscle.quads: TrainingGoal.endurance},
      )!;
      expect(p.changed.map((c) => (c.id, c.format, c.rounds)), [
        ('push-ups', ExerciseFormat.amrap, 3),
        ('raise', ExerciseFormat.amrap, 3),
        ('lunge', ExerciseFormat.tabata, 12),
      ]);
      expect(p.groups.map((g) => g.length), [2, 1]);
      expect(p.groups.first.first.groupKey, isNot(p.groups.last.first.groupKey));
      // Le Tabata de la maison a sa clé réservée ; l'AMRAP garde une clé « format-n ».
      expect(isHomeTabataKey(p.groups.last.first.groupKey), isTrue);
      expect(p.groups.first.first.groupKey, startsWith('format-'));
      expect(isHomeTabataKey(p.groups.first.first.groupKey), isFalse);
      expect(volumeAfter(session, p), volumeBefore(session));
    });

    test('E07-REQ-25.1 only the exercises with the most common sets join the AMRAP; an AMRAP needs two', () {
      const session = [
        _Item('push-ups', Muscle.chest, 3),
        _Item('raise', Muscle.shoulders, 3),
        _Item('curl', Muscle.biceps, 2),
      ];
      final p = proposeFormat(session: session, today: today, isHome: true)!;
      expect(p.changed.map((c) => c.id), ['push-ups', 'raise']);
      expect(p.format, TrainingFormat.amrap);
      expect(volumeAfter(session, p), volumeBefore(session));
      expect(proposeFormat(session: const [_Item('curl', Muscle.biceps, 2)], today: today, isHome: true), isNull);
    });

    test('E07-REQ-34.6 nothing fits the home formats: the rules of story 4', () {
      final p = proposeFormat(
        session: const [_Item('row', Muscle.back, 4, isFocus: true), _Item('curl', Muscle.biceps, 2)],
        today: today,
        isHome: true,
        lastDone: recent({TrainingFormat.emom: null}),
        firstSession: longHistory,
      )!;
      expect((p.reason, p.format, p.changed.single.id), (FormatReason.variety, TrainingFormat.emom, 'curl'));
    });

    test('E07-REQ-36.4 at home, quads in endurance: the lunges become burpees, same sets; the leg curl keeps its '
        'exercise', () {
      const session = [_Item('lunge', Muscle.quads, 3), _Item('leg-curl', Muscle.hamstrings, 3)];
      final p = proposeFormat(
        session: session,
        today: today,
        isHome: true,
        goals: const {Muscle.quads: TrainingGoal.endurance, Muscle.hamstrings: TrainingGoal.endurance},
      )!;
      expect(p.changed.map((c) => (c.id, c.exerciseId, c.rounds)), [
        ('lunge', burpeeExerciseId, 12),
        ('leg-curl', null, 12),
      ]);
    });

    test('E07-REQ-36.4 the ticket row: quads in endurance, hamstrings at their default goal: 12 burpee rounds instead '
        'of the lunges; the Romanian deadlift, alone for an AMRAP, keeps its 3 sets', () {
      const session = [_Item('lunge', Muscle.quads, 3), _Item('rdl', Muscle.hamstrings, 3)];
      final p = proposeFormat(
        session: session,
        today: today,
        isHome: true,
        goals: const {Muscle.quads: TrainingGoal.endurance, Muscle.hamstrings: TrainingGoal.hypertrophy},
      )!;
      expect(p.changed.map((c) => (c.id, c.exerciseId, c.format, c.rounds)), [
        ('lunge', burpeeExerciseId, ExerciseFormat.tabata, 12),
      ]);
      expect(p.format, TrainingFormat.tabata);
    });

    test('E07-REQ-36.5 a quads movement to progress, or in slow tempo, stays in sets: no burpee', () {
      const session = [
        _Item('squat', Muscle.quads, 3, isFocus: true),
        _Item('lunge', Muscle.quads, 3, isTempo: true),
        _Item('leg-curl', Muscle.hamstrings, 3),
      ];
      final p = proposeFormat(
        session: session,
        today: today,
        isHome: true,
        goals: const {Muscle.hamstrings: TrainingGoal.endurance},
      )!;
      expect(p.changed.map((c) => (c.id, c.exerciseId)), [('leg-curl', null)]);
    });

    test('E07-REQ-36.3 away from home: the rules of story 4, no home Tabata', () {
      final p = proposeFormat(session: const [pushUps, row], today: today, goals: endurance);
      expect(p, isNull);
      final time = proposeFormat(session: long, minutes: 45, today: today, goals: endurance)!;
      expect(time.reason, FormatReason.time);
    });
  });

  group('E07-REQ-35.2 tabataOrder', () {
    test('two movements of 12 rounds: A B A B…', () {
      final order = tabataOrder(const [Muscle.chest, Muscle.back], const [12, 12]);
      expect(order, [for (var i = 0; i < 24; i++) i % 2]);
    });

    test('never two rounds of the same muscle in a row when it can be helped', () {
      final muscles = const [Muscle.chest, Muscle.chest, Muscle.back];
      final order = tabataOrder(muscles, const [4, 4, 8]);
      expect(order, hasLength(16));
      for (var r = 1; r < order.length; r++) {
        expect(muscles[order[r]], isNot(muscles[order[r - 1]]), reason: 'round ${r + 1}');
      }
      expect([for (var i = 0; i < 3; i++) order.where((o) => o == i).length], [4, 4, 8]);
    });

    test('the muscle with the most rounds left first: chest, back and two quads movements, never two quads rounds in '
        'a row', () {
      final muscles = const [Muscle.chest, Muscle.back, Muscle.quads, Muscle.quads];
      final order = tabataOrder(muscles, const [4, 4, 4, 4]);
      expect(order, hasLength(16));
      for (var r = 1; r < order.length; r++) {
        expect(muscles[order[r]], isNot(muscles[order[r - 1]]), reason: 'round ${r + 1}');
      }
      expect([for (var i = 0; i < 4; i++) order.where((o) => o == i).length], [4, 4, 4, 4]);
    });

    test('one muscle only: the movements still alternate', () {
      expect(tabataOrder(const [Muscle.chest, Muscle.chest], const [2, 2]), [0, 1, 0, 1]);
      expect(tabataOrder(const [Muscle.quads], const [3]), [0, 0, 0]);
    });
  });
}
