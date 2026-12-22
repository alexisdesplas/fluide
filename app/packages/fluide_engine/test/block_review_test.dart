// Bilan d'un bloc (E06, story 3) : l'objectif moyen, le point de départ, et les séries à ajouter au bloc suivant.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import 'support/test_item.dart';

void main() {
  /// Une semaine du bloc : (séries faites, cible) de chaque muscle.
  ReviewedWeek week(int number, Map<Muscle, (int, int)> muscles, {bool isComplete = true}) => ReviewedWeek(
    week: number,
    isComplete: isComplete,
    gaps: muscleGaps(
      targets: {for (final MapEntry(:key, :value) in muscles.entries) key: value.$2},
      done: {for (final MapEntry(:key, :value) in muscles.entries) key: value.$1},
    ),
  );

  /// Quatre semaines où les épaules (cible 12) ont manqué de [missing] séries.
  List<ReviewedWeek> shoulders(List<int> missing, {bool isComplete = true}) => [
    for (final (i, m) in missing.indexed) week(i + 1, {Muscle.shoulders: (12 - m, 12)}, isComplete: isComplete),
  ];

  ReviewedTemplate template(String id, List<TestItem> items, {int times = 1}) =>
      ReviewedTemplate(id: id, items: items, timesPerWeek: times);

  /// « muscle : id de>à ».
  List<String> linesOf(AdjustmentPlan a) => [
    for (final adjustment in a.adjustments)
      for (final i in adjustment.items) '${adjustment.muscle.key}: ${i.id} ${i.setsFrom}>${i.setsTo}',
  ];

  /// Les ajouts, les muscles sans place, ceux dont des séances manquaient.
  List<Object> resultOf(AdjustmentPlan a) => [linesOf(a), a.musclesWithoutRoom, a.musclesWithMissedWorkouts];

  const lateral = TestItem('lateral', Muscle.shoulders, 3);

  group('E06-REQ-20.1, 24.1 the average goal', () {
    test('every week counts, a week without a workout as 0', () {
      expect(averageGoal([0.9, 0.8, 1, 0.7]), closeTo(0.85, 1e-9));
      expect(averageGoal([1, 0]), 0.5);
    });

    test('without any target, there is none', () {
      expect(averageGoal([null, null]), isNull);
      expect(averageGoal([]), isNull);
      expect(averageGoal([null, 0.6]), 0.6);
    });

    test('the starting point of the lifts: the four weeks that end with the last one, across a clock change', () {
      final block = startingPointBlock(DateTime(2026, 11, 2));
      expect(
        (block.start, block.monday, block.week, block.isDeload),
        (DateTime(2026, 10, 12), DateTime(2026, 11, 2), 4, false),
      );
    });
  });

  group('E06-REQ-25.1 which muscles', () {
    AdjustmentPlan review(List<ReviewedWeek> weeks) => blockAdjustments(
      weeks: weeks,
      templates: [
        template('upper', const [lateral]),
      ],
      minutes: 60,
    );

    test('under target in weeks 2 and 3, every workout done: the smallest gap is added', () {
      final result = review(shoulders([0, 3, 2, 0]));
      expect(resultOf(result), [
        ['shoulders: lateral 3>5'],
        isEmpty,
        isEmpty,
      ]);
      expect(result.adjustments.single.weeks, [2, 3]);
    });

    test('the two weeks can be apart; one missing set adds one set', () {
      final result = review(shoulders([1, 0, 0, 4]));
      expect(linesOf(result), ['shoulders: lateral 3>4']);
      expect(result.adjustments.single.weeks, [1, 4]);
    });

    test('only one week under target: nothing, nothing to say', () {
      final result = review(shoulders([0, 3, 0, 0]));
      expect(resultOf(result), [isEmpty, isEmpty, isEmpty]);
    });

    test('the same gap with a workout missed every week: no adjustment, the muscle is named', () {
      final result = review(shoulders([0, 3, 2, 0], isComplete: false));
      expect(resultOf(result), [
        isEmpty,
        isEmpty,
        [Muscle.shoulders],
      ]);
    });

    test('one complete week and one with a missed workout: not enough', () {
      final result = review([
        week(1, {Muscle.shoulders: (9, 12)}),
        week(2, {Muscle.shoulders: (9, 12)}, isComplete: false),
      ]);
      expect(resultOf(result), [
        isEmpty,
        isEmpty,
        [Muscle.shoulders],
      ]);
    });

    test('an incomplete week never lowers the need nor enters the reason', () {
      final result = review([
        week(1, {Muscle.shoulders: (10, 12)}),
        week(2, {Muscle.shoulders: (11, 12)}, isComplete: false),
        week(3, {Muscle.shoulders: (9, 12)}),
      ]);
      expect(linesOf(result), ['shoulders: lateral 3>5']);
      expect(result.adjustments.single.weeks, [1, 3]);
    });
  });

  group('E06-REQ-26.1 limits', () {
    test('never more than two more sets on an exercise, even in two workout templates', () {
      final result = blockAdjustments(
        weeks: shoulders([6, 6]),
        templates: [
          template('a', const [TestItem('a-lateral', Muscle.shoulders, 3, exerciseId: 'lateral')]),
          template('b', const [TestItem('b-lateral', Muscle.shoulders, 3, exerciseId: 'lateral')]),
        ],
      );
      expect(linesOf(result), ['shoulders: a-lateral 3>4', 'shoulders: b-lateral 3>4']);
    });

    test('ten sets of the muscle at most in a workout, formats included; the rest goes elsewhere', () {
      final result = blockAdjustments(
        weeks: shoulders([4, 4]),
        templates: [
          // 3 séries et 18 rounds d'EMOM, qui en valent 6 : 9.
          template('full', const [
            lateral,
            TestItem('emom', Muscle.shoulders, 1, format: ExerciseFormat.emom, rounds: 18, everySeconds: 60),
          ]),
          template('upper', const [TestItem('press', Muscle.shoulders, 3)]),
        ],
      );
      expect(linesOf(result), ['shoulders: lateral 3>4', 'shoulders: press 3>5']);
    });

    test('a workout already at ten sets, or above, receives nothing: no room', () {
      for (final sets in [10, 12]) {
        final result = blockAdjustments(
          weeks: shoulders([3, 3]),
          templates: [
            template('upper', [TestItem('lateral', Muscle.shoulders, sets)]),
          ],
        );
        expect(resultOf(result), [
          isEmpty,
          [Muscle.shoulders],
          isEmpty,
        ]);
      }
    });

    // 3 séries de 45 s et 90 s de repos, plus 5 min : 12 min ; chaque série ajoute 2 min 15.
    test('the time per workout: added elsewhere, reduced, or none', () {
      AdjustmentPlan within(int minutes) => blockAdjustments(
        weeks: shoulders([3, 3]),
        templates: [
          template('long', const [lateral, TestItem('bench', Muscle.chest, 3)]),
          template('short', const [TestItem('press', Muscle.shoulders, 3)]),
        ],
        minutes: minutes,
      );
      expect(linesOf(within(60)), ['shoulders: lateral 3>4', 'shoulders: press 3>5']);
      expect(linesOf(within(18)), ['shoulders: press 3>5']);
      expect(linesOf(within(14)), ['shoulders: press 3>4']);
      expect(within(12).musclesWithoutRoom, [Muscle.shoulders]);
    });

    test('the workout with the most free time first', () {
      final result = blockAdjustments(
        weeks: shoulders([1, 1]),
        templates: [
          template('long', const [lateral, TestItem('bench', Muscle.chest, 4)]),
          template('short', const [TestItem('press', Muscle.shoulders, 3)]),
        ],
        minutes: 60,
      );
      expect(linesOf(result), ['shoulders: press 3>4']);
    });

    test('a workout done twice a week counts each added set twice', () {
      final result = blockAdjustments(
        weeks: shoulders([2, 2]),
        templates: [
          template('upper', const [lateral], times: 2),
        ],
      );
      expect(linesOf(result), ['shoulders: lateral 3>4']);
    });

    test('never a circuit, a format or a discarded exercise', () {
      final result = blockAdjustments(
        weeks: shoulders([2, 2]),
        templates: [
          template('upper', const [
            TestItem('circuit', Muscle.shoulders, 3, isCircuit: true),
            TestItem('tabata', Muscle.shoulders, 1, format: ExerciseFormat.tabata, rounds: 8, workSeconds: 20),
            TestItem('pain', Muscle.shoulders, 3, isDiscarded: true),
          ]),
        ],
      );
      expect(resultOf(result), [
        isEmpty,
        [Muscle.shoulders],
        isEmpty,
      ]);
    });

    test('the greatest need first, then the order of the matrix; all accepted together, the limits still hold', () {
      final weeks = [
        for (final number in [1, 2])
          week(number, {Muscle.chest: (10, 12), Muscle.shoulders: (6, 12), Muscle.calves: (10, 12)}),
      ];
      const items = [
        TestItem('bench', Muscle.chest, 4),
        TestItem('lateral', Muscle.shoulders, 4),
        TestItem('press', Muscle.shoulders, 4),
        TestItem('calf', Muscle.calves, 4),
      ];
      final minutes = estimateMinutes(items) + 8;
      final result = blockAdjustments(weeks: weeks, templates: [template('full', items)], minutes: minutes);
      // Les épaules s'arrêtent à 10 séries, les pecs prennent le temps qui reste.
      expect(linesOf(result), ['shoulders: lateral 4>6', 'chest: bench 4>5']);
      expect(result.musclesWithoutRoom, [Muscle.calves]);
      final after = {
        for (final a in result.adjustments)
          for (final i in a.items) i.id: i.setsTo,
      };
      final accepted = [for (final i in items) TestItem(i.id, i.muscle, after[i.id] ?? i.sets)];
      expect(estimateMinutes(accepted), lessThanOrEqualTo(minutes));
    });
  });

  group('E06-REQ-26.1 a template that may have changed since the review', () {
    const bench = TestItem('bench', Muscle.chest, 3);
    bool fits(List<TestItem> items, {int sets = 5, int? minutes}) =>
        fitsLimits(items: items, id: 'lateral', sets: sets, minutes: minutes);

    test('ten sets of the muscle at most, all exercises and formats counted, not the other muscles', () {
      expect(fits(const [lateral, bench, TestItem('press', Muscle.shoulders, 5)]), isTrue);
      expect(fits(const [lateral, bench, TestItem('press', Muscle.shoulders, 6)]), isFalse);
      const circuit = TestItem(
        'circuit',
        Muscle.shoulders,
        3,
        format: ExerciseFormat.emom,
        rounds: 30,
        everySeconds: 60,
        isCircuit: true,
      );
      expect(fits(const [lateral, circuit]), isFalse);
    });

    test('the time per workout, to the minute; none set: no limit', () {
      final minutes = estimateMinutes(const [TestItem('lateral', Muscle.shoulders, 5), bench]);
      expect(fits(const [lateral, bench], minutes: minutes), isTrue);
      expect(fits(const [lateral, bench], minutes: minutes - 1), isFalse);
      expect(fits(const [lateral, bench]), isTrue);
    });
  });
}
