// Séance adaptée à la semaine (E04, story 2) : ce qui s'ajoute, le plafond, le temps, et ce qui se retire.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import 'support/catalogue.dart';
import 'support/test_item.dart';

void main() {
  /// (séries faites, cible) de chaque muscle.
  List<MuscleGap> gapsOf(Map<Muscle, (int, int)> week) => muscleGaps(
    targets: {for (final MapEntry(:key, :value) in week.entries) key: value.$2},
    done: {for (final MapEntry(:key, :value) in week.entries) key: value.$1},
  );

  /// Ce qui change, dans l'ordre affiché : « id prévues>séries ».
  List<String>? changes(WeekAdaptation? a) =>
      a == null ? null : [for (final c in a.changes) '${c.id} ${c.plannedSets}>${c.sets}'];

  /// La durée de [session] une fois [a] appliquée.
  int minutesOf(WeekAdaptation? a, List<TestItem> session, [List<TestItem> known = const []]) {
    final sets = {for (final c in a?.changes ?? const <AdaptedItem>[]) c.id: c};
    TestItem at(TestItem i, int count) =>
        TestItem(i.id, i.muscle, count, restSeconds: i.restSeconds, groupKey: i.groupKey);
    return estimateMinutes([
      for (final i in session) at(i, sets[i.id]?.sets ?? i.sets),
      for (final c in a?.added ?? const <AdaptedItem>[]) at(known.firstWhere((k) => k.id == c.id), c.sets),
    ]);
  }

  const press = TestItem('press', Muscle.chest, 3);
  const row = TestItem('row', Muscle.back, 3);
  const raise = TestItem('raise', Muscle.shoulders, 3);
  const upper = [press, row, raise];
  const pulldown = TestItem('pulldown', Muscle.back, 3);
  const cableRow = TestItem('cable-row', Muscle.back, 4);
  const pullover = TestItem('pullover', Muscle.back, 3);
  const squat = TestItem('squat', Muscle.quads, 4);

  group('E04-REQ-08.1, 08.2, 10.1 the share of the day goes beyond the template', () {
    test('Back 4 sets short: 2 more rows, then 2 sets of a pull from another template', () {
      // 14 séries manquent sur 2 séances : 7 par séance, 3 prévues.
      final a = adaptToWeek(
        session: upper,
        known: const [squat, pulldown],
        gaps: gapsOf({Muscle.back: (0, 14), Muscle.chest: (3, 3), Muscle.shoulders: (3, 3)}),
        remaining: 2,
      )!;
      expect(changes(a), ['row 3>5', 'pulldown 0>2']);
      expect([a.increased.single.isAdded, a.added.single.isAdded], [false, true]);
      expect(a.changes.map((c) => c.gap.missing), [14, 14]);
      expect(a.reduced, isEmpty);
    });

    test('nothing above the template: no adaptation', () {
      expect(
        adaptToWeek(
          session: upper,
          known: const [pulldown],
          gaps: gapsOf({Muscle.back: (0, 6), Muscle.chest: (0, 3)}),
          remaining: 2,
        ),
        isNull,
      );
    });

    test('no workout left in the week: no adaptation', () {
      expect(
        adaptToWeek(session: upper, known: const [pulldown], gaps: gapsOf({Muscle.back: (0, 14)}), remaining: 0),
        isNull,
      );
    });

    test('each planned exercise takes 2 more sets, in order, before a new one; a new one takes 4 at most', () {
      final a = adaptToWeek(
        session: const [TestItem('row', Muscle.back, 1), TestItem('pull-up', Muscle.back, 1)],
        known: const [pulldown, cableRow],
        gaps: gapsOf({Muscle.back: (0, 20)}),
        remaining: 2,
      );
      expect(changes(a), ['row 1>3', 'pull-up 1>3', 'pulldown 0>4']);
    });

    test('an added exercise is in sets, not already there, not discarded, not a circuit', () {
      final a = adaptToWeek(
        session: const [TestItem('row', Muscle.back, 3)],
        known: const [
          TestItem('row-again', Muscle.back, 3, exerciseId: 'row'),
          TestItem('painful', Muscle.back, 3, isDiscarded: true),
          TestItem('emom', Muscle.back, 3, format: ExerciseFormat.emom, rounds: 9, everySeconds: 60),
          TestItem('circuit', Muscle.back, 3, isCircuit: true),
          squat,
          pullover,
        ],
        gaps: gapsOf({Muscle.back: (0, 7)}),
        remaining: 1,
      );
      expect(changes(a), ['row 3>5', 'pullover 0>2']);
    });

    test('a painful planned exercise and a timed one take no more sets', () {
      final a = adaptToWeek(
        session: const [
          TestItem('painful', Muscle.back, 2, isDiscarded: true),
          TestItem('tabata', Muscle.back, 2, format: ExerciseFormat.tabata, rounds: 8, workSeconds: 20, offSeconds: 10),
          TestItem('row', Muscle.back, 2),
        ],
        known: const [],
        // Le Tabata compte 2 séries (AD-4) : 6 prévues, 8 à faire.
        gaps: gapsOf({Muscle.back: (0, 8)}),
        remaining: 1,
      );
      expect(changes(a), ['row 2>4']);
    });
  });

  group('a muscle the workout does not train', () {
    final gaps = gapsOf({Muscle.quads: (0, 8), Muscle.back: (6, 6)});

    test('waits for its own workout', () {
      expect(adaptToWeek(session: upper, known: const [squat], gaps: gaps, remaining: 2), isNull);
    });

    test('E04-REQ-09.1 is added at the last workout of the week', () {
      expect(changes(adaptToWeek(session: upper, known: const [squat], gaps: gaps, remaining: 1)), ['squat 0>4']);
    });
  });

  test('E04-REQ-09.1 last workout, room for part of it only: Back 50 % before Chest 80 %', () {
    const session = [press, row];
    // 300 s + 6 × 135 s : 18,5 min. 24 min laissent la place de 2 séries.
    final a = adaptToWeek(
      session: session,
      known: const [],
      gaps: gapsOf({Muscle.chest: (20, 25), Muscle.back: (6, 12)}),
      remaining: 1,
      minutes: 24,
    );
    expect(changes(a), ['row 3>5'], reason: 'deux séries de Dos remplissent le temps, aucune de Pecs');
    expect(minutesOf(a, session), lessThanOrEqualTo(24));
  });

  test('E04-REQ-09.1 the most late muscle first, then the others while time allows', () {
    final a = adaptToWeek(
      session: const [press, row],
      known: const [],
      gaps: gapsOf({Muscle.chest: (20, 25), Muscle.back: (6, 12)}),
      remaining: 1,
    );
    expect(changes(a), ['row 3>5', 'press 3>5']);
  });

  group('E04-REQ-11 ten sets per muscle', () {
    test('11.1 14 sets of Back missing, 1 workout left: 10 at most', () {
      final a = adaptToWeek(
        session: upper,
        known: const [pulldown, cableRow],
        gaps: gapsOf({Muscle.back: (0, 14)}),
        remaining: 1,
      );
      expect(changes(a), ['row 3>5', 'pulldown 0>4', 'cable-row 0>1']);
    });

    test('11.2 16 sets of Shoulders planned, late: 16 kept, none added nor removed', () {
      const session = [
        TestItem('raise', Muscle.shoulders, 8),
        TestItem('overhead', Muscle.shoulders, 8),
        TestItem('row', Muscle.back, 3),
      ];
      final late = gapsOf({Muscle.shoulders: (0, 20), Muscle.back: (3, 3)});
      expect(adaptToWeek(session: session, known: const [raise], gaps: late, remaining: 1), isNull);
      // Moins en retard que le Dos, et trop de temps : ses séries ne se retirent pas non plus.
      expect(
        adaptToWeek(
          session: session,
          known: const [pulldown],
          gaps: gapsOf({Muscle.shoulders: (19, 20), Muscle.back: (0, 10)}),
          remaining: 1,
          minutes: estimateMinutes(session),
        ),
        isNull,
      );
    });
  });

  group('E04-REQ-12 the time per workout holds', () {
    const session = [
      TestItem('press', Muscle.chest, 4),
      TestItem('row', Muscle.back, 4),
      TestItem('raise', Muscle.shoulders, 4),
      TestItem('curl', Muscle.biceps, 4),
    ];
    // 300 s + 16 × 135 s : 41 min. Dos à 8 séries avec un tirage : 50 min ; 45 min en tiennent 17.
    final gaps = gapsOf({
      Muscle.back: (0, 8),
      Muscle.chest: (4, 8),
      Muscle.biceps: (9, 12),
      Muscle.shoulders: (12, 12),
    });

    test('12.1, 12.2 45 min: 45 at most, sets removed from the least late muscle', () {
      final free = adaptToWeek(session: session, known: const [pulldown], gaps: gaps, remaining: 1);
      expect(minutesOf(free, session, const [pulldown]), greaterThan(45));
      final a = adaptToWeek(session: session, known: const [pulldown], gaps: gaps, remaining: 1, minutes: 45)!;
      expect(minutesOf(a, session, const [pulldown]), lessThanOrEqualTo(45));
      expect(changes(a), ['row 4>6', 'pulldown 0>2', 'raise 4>1']);
      expect(a.reduced.single.gap.muscle, Muscle.shoulders);
    });

    test('12.2 nothing can leave: no adaptation', () {
      expect(
        adaptToWeek(
          session: const [press, row],
          known: const [],
          gaps: gapsOf({Muscle.back: (0, 6), Muscle.chest: (3, 6)}),
          remaining: 1,
          minutes: estimateMinutes(const [press, row]),
        ),
        isNull,
        reason: 'les 3 séries de Pecs manquent aussi à la semaine',
      );
    });

    test('only the sets the week no longer needs leave, and one always stays', () {
      final a = adaptToWeek(
        session: const [
          TestItem('row', Muscle.back, 2),
          TestItem('raise', Muscle.shoulders, 2),
          TestItem('press', Muscle.chest, 4),
        ],
        known: const [],
        gaps: gapsOf({Muscle.back: (0, 4), Muscle.chest: (7, 10), Muscle.shoulders: (8, 8)}),
        remaining: 1,
        minutes: estimateMinutes(const [TestItem('all', Muscle.back, 8)]),
      )!;
      // Épaules 2 → 1, puis Pecs 4 → 3 : il lui en manque 3.
      expect(changes(a), ['row 2>4', 'raise 2>1', 'press 4>3']);
    });

    test('the last exercise of the muscle gives its sets first', () {
      final a = adaptToWeek(
        session: const [row, TestItem('raise', Muscle.shoulders, 3), TestItem('fly', Muscle.shoulders, 3)],
        known: const [],
        gaps: gapsOf({Muscle.back: (0, 5), Muscle.shoulders: (10, 10)}),
        remaining: 1,
        minutes: estimateMinutes(const [TestItem('all', Muscle.back, 9)]),
      );
      expect(changes(a), ['row 3>5', 'fly 3>1']);
    });

    for (final (label, item, targets) in [
      ('a focus lift', const TestItem('x', Muscle.shoulders, 4, isFocus: true), {Muscle.shoulders: (8, 8)}),
      (
        'a timed format',
        const TestItem('x', Muscle.shoulders, 4, format: ExerciseFormat.emom, rounds: 12, everySeconds: 60),
        {Muscle.shoulders: (8, 8)},
      ),
      ('a circuit', const TestItem('x', Muscle.shoulders, 4, isCircuit: true), {Muscle.shoulders: (8, 8)}),
      ('a muscle without a target', const TestItem('x', Muscle.shoulders, 4), <Muscle, (int, int)>{}),
      ('a muscle just as late', const TestItem('x', Muscle.shoulders, 4), {Muscle.shoulders: (0, 1)}),
    ]) {
      test('$label never loses a set', () {
        final session = [row, item];
        expect(
          adaptToWeek(
            session: session,
            known: const [],
            gaps: gapsOf({Muscle.back: (0, 5), ...targets}),
            remaining: 1,
            minutes: estimateMinutes(session),
          ),
          isNull,
        );
      });
    }

    test('an attempt that does not fit is undone as a whole; the next muscle is still served', () {
      // Le tirage demande 5 min de repos : même les Épaules réduites, il ne tient pas. Les Pecs, eux, tiennent.
      const session = [press, TestItem('raise', Muscle.shoulders, 2)];
      final a = adaptToWeek(
        session: session,
        known: const [TestItem('deadlift', Muscle.back, 3, restSeconds: 600)],
        gaps: gapsOf({Muscle.back: (0, 6), Muscle.chest: (2, 6), Muscle.shoulders: (6, 6)}),
        remaining: 1,
        minutes: estimateMinutes(session),
      );
      expect(changes(a), ['press 3>4', 'raise 2>1']);
    });

    test('a workout already too long is brought back within the time, or stays as planned', () {
      const session = [row, TestItem('raise', Muscle.shoulders, 6)];
      final a = adaptToWeek(
        session: session,
        known: const [],
        gaps: gapsOf({Muscle.back: (0, 4), Muscle.shoulders: (6, 6)}),
        remaining: 1,
        minutes: 20,
      );
      expect(minutesOf(null, session), 25);
      expect(minutesOf(a, session), lessThanOrEqualTo(20));
      expect(
        adaptToWeek(session: session, known: const [], gaps: gapsOf({Muscle.back: (0, 4)}), remaining: 1, minutes: 20),
        isNull,
      );
    });
  });

  group('a generated program, on Monday, nothing done: no adaptation', () {
    for (var sessions = minSessionsPerWeek; sessions <= maxSessionsPerWeek; sessions++) {
      test('$sessions workouts a week', () {
        final program = generateProgram(
          ProgramInput(
            sessionsPerWeek: sessions,
            minutesPerSession: 60,
            muscles: musclesFor(GlobalGoal.muscleGain),
            exercises: loadCatalogueOptions(),
          ),
        );
        final templates = [
          for (final (i, s) in program.sessions.indexed)
            [
              for (final (j, it) in s.items.indexed)
                TestItem(
                  '$i-$j',
                  it.muscle,
                  it.sets,
                  exerciseId: it.exerciseId,
                  format: it.format,
                  restSeconds: it.restSeconds,
                  groupKey: it.groupKey,
                  rounds: it.rounds,
                  everySeconds: it.everySeconds,
                  workSeconds: it.workSeconds,
                  offSeconds: it.offSeconds,
                ),
            ],
        ];
        final gaps = muscleGaps(targets: program.targets, done: const {});
        final proposed = proposeSession([
          for (final (i, s) in program.sessions.indexed)
            TemplateVolume(id: '$i', sets: volumeOf([for (final it in s.items) it.volumeItem])),
        ], gaps)!;
        final index = int.parse(proposed.templateId);
        final a = adaptToWeek(
          session: templates[index],
          known: [
            for (final (i, t) in templates.indexed)
              if (i != index) ...t,
          ],
          gaps: gaps,
          remaining: sessions,
          minutes: 60,
        );
        expect(changes(a), isNull);
      });
    }
  });
}
