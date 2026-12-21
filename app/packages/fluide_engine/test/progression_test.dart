// Progression des charges : cas de la PWA (test/progression.test.js, test/weights.test.js), gardés tels quels (AD-3),
// puis la matrice de la story E03 (double progression, RPE).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

List<DoneSet> sets(List<(double, int)> done, {List<double?>? rpe, double? pulleyRatio}) => [
  for (final (i, (w, r)) in done.indexed) DoneSet(weightKg: w, reps: r, rpe: rpe?[i], pulleyRatio: pulleyRatio),
];

(double, int, ProgressionHint) summary(NextLoad n) => (n.weightKg, n.reps, n.hint);

void main() {
  test('estimated 1RM (Epley): one rep is worth its load', () {
    expect(estimatedOneRepMax(100, 1), 100);
    expect(estimatedOneRepMax(100, 0), 100);
    expect(estimatedOneRepMax(90, 10), 120);
  });

  group('PWA cases: bench press, 3 × 6-8 (test/progression.test.js)', () {
    NextLoad bench(List<(double, int)> done) =>
        nextLoad(sets(done), plannedSets: 3, repsMin: 6, repsMax: 8, equipment: Equipment.barbell);

    test('within the range: same load, one more rep', () {
      expect(summary(bench([(60, 7), (60, 7), (60, 6)])), (60, 7, ProgressionHint.reps));
    });

    test('every set at the top of the range: one step, back to the bottom', () {
      expect(summary(bench([(60, 8), (60, 8), (60, 8)])), (62.5, 6, ProgressionHint.step));
    });

    test('a set above the range: load fitted on the estimated 1RM (more than one step)', () {
      // 60 × 12 : 1RM estimé 84 kg, soit 66,3 kg pour 6 reps avec 2 en réserve → 65 kg sur la barre.
      expect(summary(bench([(60, 12), (60, 8), (60, 8)])), (65, 6, ProgressionHint.jump));
    });

    test('every set below the range: the load goes down', () {
      // 60 × 4 : 1RM estimé 68 kg, soit 53,7 kg pour 6 reps → 52,5 kg (plus bas que le pas précédent, 57,5).
      expect(summary(bench([(60, 4), (60, 4), (60, 3)])), (52.5, 6, ProgressionHint.down));
    });

    test('the heaviest set is the base: lighter sets do not count', () {
      final n = bench([(70, 7), (60, 8), (60, 8)]);
      expect(n.fromWeightKg, 70);
      expect(n.fromSets, 1);
      expect(n.hint, ProgressionHint.reps);
    });

    test('not every planned set done: the load does not go up', () {
      final n = bench([(60, 8), (60, 8)]);
      expect((n.weightKg, n.hint), (60, ProgressionHint.reps));
    });

    test('loads in lbs: the machine stack keeps its 5 lbs steps (45 → 50 lbs)', () {
      final n = nextLoad(
        sets([(20.4, 8), (20.4, 8), (20.4, 8)]),
        plannedSets: 3,
        repsMin: 6,
        repsMax: 8,
        equipment: Equipment.machine,
      );
      expect(n.weightKg, 22.7);
    });
  });

  group('story E03 matrix: barbell, 3 × 8-12', () {
    NextLoad barbell(List<(double, int)> done, {List<double?>? rpe}) =>
        nextLoad(sets(done, rpe: rpe), plannedSets: 3, repsMin: 8, repsMax: 12, equipment: Equipment.barbell);

    test('E03-REQ-02.1 reps first: 3 × 9 at 40 kg → 40 kg, 10 reps', () {
      expect(summary(barbell([(40, 9), (40, 9), (40, 9)])), (40, 10, ProgressionHint.reps));
    });

    test('E03-REQ-03.1, 04.2 top reached: 3 × 12 at 40 kg → 42,5 kg, 8 reps', () {
      expect(summary(barbell([(40, 12), (40, 12), (40, 12)])), (42.5, 8, ProgressionHint.step));
    });

    test('E03-REQ-03.1, 04.1 a set goes past the top: fitted on the 1RM, more than one step, 8 reps', () {
      final n = barbell([(40, 15), (40, 12), (40, 12)]);
      expect(summary(n), (45, 8, ProgressionHint.jump));
      expect(n.weightKg, greaterThan(42.5));
    });

    test('E03-REQ-04.1 PWA case: 60 kg × 20 → 75 kg, 8 reps (1RM 100 ÷ (1 + 10/30))', () {
      expect(summary(barbell([(60, 20)])), (75, 8, ProgressionHint.jump));
    });

    test('E03-REQ-05.1 too heavy: 3 × 6 at 50 kg → under 50 kg (the lower of one step down and the fit), 8 reps', () {
      final n = barbell([(50, 6), (50, 6), (50, 6)]);
      // Pas d'en dessous 47,5 ; recalage : 1RM 60 ÷ (1 + 10/30) = 45.
      expect(summary(n), (45, 8, ProgressionHint.down));
    });

    test('E03-REQ-06.1 heavier than planned: 40 planned, 45 × 10 done → from 45 kg: 45 kg, 11 reps', () {
      final n = barbell([(45, 10), (45, 10), (45, 10)]);
      expect(summary(n), (45, 11, ProgressionHint.reps));
      expect(n.fromWeightKg, 45);
    });

    test('E03-REQ-07.1 RPE 10: 3 × 12 at 40 kg, last at RPE 10 → 40 kg, 12 reps', () {
      expect(summary(barbell([(40, 12), (40, 12), (40, 12)], rpe: [8, 9, 10])), (40, 12, ProgressionHint.held));
    });

    test('E03-REQ-08.1 low RPE: 3 × 12 at 40 kg, all RPE 7 → 45 kg (one step more than 42,5)', () {
      expect(summary(barbell([(40, 12), (40, 12), (40, 12)], rpe: [7, 7, 7])), (45, 8, ProgressionHint.jump));
    });

    test('E03-REQ-09.1 without RPE: the double progression alone', () {
      final plain = barbell([(40, 12), (40, 12), (40, 12)]);
      final noRpe = barbell([(40, 12), (40, 12), (40, 12)], rpe: [null, null, null]);
      expect(summary(noRpe), summary(plain));
    });

    test('mixed RPE (7, 8, 7), or one missing: the double progression alone', () {
      expect(summary(barbell([(40, 12), (40, 12), (40, 12)], rpe: [7, 8, 7])), (42.5, 8, ProgressionHint.step));
      expect(summary(barbell([(40, 12), (40, 12), (40, 12)], rpe: [6, null, 7])), (42.5, 8, ProgressionHint.step));
    });

    test('RPE 10 on a lighter warm-up set does not hold the load: only working sets count', () {
      expect(summary(barbell([(30, 12), (40, 12), (40, 12), (40, 12)], rpe: [10, 8, 8, 8])), (
        42.5,
        8,
        ProgressionHint.step,
      ));
    });

    test('RPE 10 on a set past the top: the load is held, reps at the top', () {
      expect(summary(barbell([(60, 20)], rpe: [10])), (60, 12, ProgressionHint.held));
    });

    test('a descent stays a descent at RPE 10; in the range, RPE 10 keeps the load', () {
      expect(summary(barbell([(50, 6), (50, 6), (50, 6)], rpe: [10, 10, 10])), (45, 8, ProgressionHint.down));
      expect(summary(barbell([(40, 9), (40, 9), (40, 9)], rpe: [9, 10, 10])), (40, 10, ProgressionHint.reps));
    });

    test('RPE 7 or less on a descent does not add anything', () {
      expect(summary(barbell([(50, 6), (50, 6), (50, 6)], rpe: [7, 7, 7])), (45, 8, ProgressionHint.down));
    });
  });

  group('story E03 focus movements: overhead press, 3 × 8-12 (E03-REQ-18)', () {
    NextLoad press(List<(double, int)> done, {List<double?>? rpe, bool focus = true}) => nextLoad(
      sets(done, rpe: rpe),
      plannedSets: 3,
      repsMin: 8,
      repsMax: 12,
      equipment: Equipment.barbell,
      focus: focus,
    );

    test('E03-REQ-18.1 one set touches the top (40 × 12, 10, 9): the load goes up, as when every set reaches it', () {
      expect(summary(press([(40, 12), (40, 10), (40, 9)])), (42.5, 8, ProgressionHint.step));
      expect(summary(press([(40, 12), (40, 12), (40, 12)], focus: false)), (42.5, 8, ProgressionHint.step));
    });

    test('E03-REQ-18.1 the set at the top noted RPE 10: the load is held (E03-REQ-07)', () {
      expect(summary(press([(40, 12), (40, 10), (40, 9)], rpe: [10, null, null])), (40, 12, ProgressionHint.held));
    });

    test('E03-REQ-16.3 not chosen (or removed): same load, one more rep (story 1 rule)', () {
      expect(summary(press([(40, 12), (40, 10), (40, 9)], focus: false)), (40, 10, ProgressionHint.reps));
    });

    test('chosen, but no set at the top: reps first, like any exercise', () {
      expect(summary(press([(40, 11), (40, 10), (40, 9)])), (40, 10, ProgressionHint.reps));
    });

    test('chosen, one set touches the top with a single set done: the load goes up', () {
      expect(press([(40, 12)]).hint, ProgressionHint.step);
    });

    test('chosen, a lighter set at the top does not count: only working sets', () {
      expect(summary(press([(30, 12), (40, 10), (40, 9)])), (40, 10, ProgressionHint.reps));
    });
  });

  group('equipment', () {
    test('a pulley: real load = displayed × ratio; the stack value is proposed (80 → 95 lbs on an 80/15 stack)', () {
      const stack = StackSetting(fromLbs: 80, stepLbs: 15);
      final n = nextLoad(
        sets([(lbsToKg(80), 15), (lbsToKg(80), 15)], pulleyRatio: 0.5),
        plannedSets: 2,
        repsMin: 10,
        repsMax: 15,
        equipment: Equipment.cable,
        stack: stack,
        pulleyRatio: 0.5,
      );
      expect((kgToLbs(n.weightKg), n.reps, n.hint), (95, 10, ProgressionHint.step));
      expect(n.fromWeightKg, closeTo(lbsToKg(80) * 0.5, 0.001));
    });

    test('dumbbells: the next dumbbell (10 → 12 kg is one step), not 2,5 kg', () {
      final n = nextLoad(
        sets([(10, 12), (10, 12), (10, 12)]),
        plannedSets: 3,
        repsMin: 8,
        repsMax: 12,
        equipment: Equipment.dumbbell,
      );
      expect(summary(n), (12, 8, ProgressionHint.step));
    });

    test('bodyweight without extra load: only the reps move, up to the top of the range', () {
      NextLoad pullUps(List<(double, int)> done) =>
          nextLoad(sets(done), plannedSets: 4, repsMin: 6, repsMax: 10, equipment: Equipment.bodyweight);
      expect(summary(pullUps([(0, 8), (0, 8), (0, 7), (0, 7)])), (0, 8, ProgressionHint.reps));
      expect(summary(pullUps([(0, 10), (0, 10), (0, 10), (0, 10)])), (0, 10, ProgressionHint.reps));
    });

    test('no set: refused', () {
      expect(
        () => nextLoad(const [], plannedSets: 3, repsMin: 8, repsMax: 12, equipment: Equipment.barbell),
        throwsArgumentError,
      );
    });
  });
}
