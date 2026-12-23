// Une seule mesure de progression (AD-14) : le score, le classement des séries, la tendance et la clé (AD-17).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

DoneSet set(double kg, int reps, {double? pulleyRatio}) => DoneSet(weightKg: kg, reps: reps, pulleyRatio: pulleyRatio);

/// Positif si [a] vaut mieux que [b].
int compare(DoneSet a, DoneSet b, {bool isBodyweight = false}) => compareLiftSets(a, b, isBodyweight: isBodyweight);

LiftTrend trend(DoneSet first, DoneSet last, {bool isBodyweight = false}) =>
    liftTrend(first, last, isBodyweight: isBodyweight);

void main() {
  group('E06-REQ-44.1 the score: Epley on the real load, reps capped at 12', () {
    test('80 × 10 is 106.7; one rep is the load itself', () {
      expect(liftScore(set(80, 10), isBodyweight: false), closeTo(106.67, 0.01));
      expect(liftScore(set(100, 1), isBodyweight: false), 100);
      expect(liftScore(set(100, 0), isBodyweight: false), 100);
    });

    test('past 12 reps, the score no longer grows: 100 × 15 scores as 100 × 12', () {
      expect(liftScore(set(100, 15), isBodyweight: false), liftScore(set(100, 12), isBodyweight: false));
      expect(liftScore(set(100, 12), isBodyweight: false), 140);
    });

    test('the real load: a 0.5 pulley halves the value on the stack', () {
      expect(
        liftScore(set(50, 10, pulleyRatio: 0.5), isBodyweight: false),
        liftScore(set(25, 10), isBodyweight: false),
      );
    });

    test('E06-REQ-44.3 bodyweight: 75 kg of reference plus the added load', () {
      expect(liftScore(set(0, 10), isBodyweight: true), 100);
      expect(liftScore(set(5, 6), isBodyweight: true), 96);
    });

    test('E03 keeps its own 1RM, without a cap', () {
      expect(estimatedOneRepMax(100, 15), 150);
    });
  });

  group('E06-REQ-44.1, 44.2 ranking two sets', () {
    test('80 × 10 beats 82.5 × 6', () {
      expect(compare(set(80, 10), set(82.5, 6)), greaterThan(0));
      expect(compare(set(82.5, 6), set(80, 10)), lessThan(0));
    });

    test('the same load: more reps win, even past the cap (100 × 15 beats 100 × 12)', () {
      expect(compare(set(100, 15), set(100, 12)), greaterThan(0));
      expect(compare(set(100, 12), set(100, 15)), lessThan(0));
    });

    test('the same load to 0.01 kg: 40 kg on a 0.5002 pulley and 20 kg are the same load', () {
      expect(compare(set(20, 11), set(40, 10, pulleyRatio: 0.5002)), greaterThan(0));
    });

    test('the same set: equal', () {
      expect(compare(set(60, 8), set(60, 8)), 0);
    });

    test('E06-REQ-44.3 pull-ups 0 × 10 beat 5 kg × 6: 100 against 96', () {
      expect(compare(set(0, 10), set(5, 6), isBodyweight: true), greaterThan(0));
    });
  });

  group('E06-REQ-45.2 to 45.4 the trend, ±3 %', () {
    test('45.2 up: 80 × 10 → 80 × 11, the same load and one more rep', () {
      expect(trend(set(80, 10), set(80, 11)), LiftTrend.up);
    });

    test('45.2 up: 100 × 12 → 102.5 × 10, heavier within 3 %', () {
      expect(trend(set(100, 12), set(102.5, 10)), LiftTrend.up);
    });

    test('45.2 up: the score 3 % higher, even lighter', () {
      expect(trend(set(60, 5), set(55, 12)), LiftTrend.up);
    });

    test('45.3 down: squat 60 × 10 → 50 × 17, −12.5 % with the cap', () {
      expect(trend(set(60, 10), set(50, 17)), LiftTrend.down);
    });

    test('45.4 flat: 100 × 12 → 102.5 × 8, a heavier load is never down', () {
      expect(trend(set(100, 12), set(102.5, 8)), LiftTrend.flat);
    });

    test('45.4 flat: the same set, or one rep fewer at the same load within 3 %', () {
      expect(trend(set(60, 8), set(60, 8)), LiftTrend.flat);
      expect(trend(set(60, 12), set(60, 11)), LiftTrend.flat);
    });

    test('the edges: exactly +3 % is up, even lighter; exactly −3 % is down, just above it is flat', () {
      expect(trend(set(100, 1), set(77.25, 10)), LiftTrend.up);
      expect(trend(set(100, 1), set(97, 1)), LiftTrend.down);
      expect(trend(set(100, 1), set(97.01, 1)), LiftTrend.flat);
    });

    test('bodyweight: one more rep without added load is up; 10 reps fewer is down', () {
      expect(trend(set(0, 8), set(0, 9), isBodyweight: true), LiftTrend.up);
      expect(trend(set(0, 12), set(0, 2), isBodyweight: true), LiftTrend.down);
    });

    test('a zero score (0 kg off bodyweight): a load is up, more reps at 0 kg are up, the same is flat', () {
      expect(trend(set(0, 10), set(5, 10)), LiftTrend.up);
      expect(trend(set(0, 10), set(0, 12)), LiftTrend.up);
      expect(trend(set(0, 10), set(0, 10)), LiftTrend.flat);
    });
  });

  group('AD-17 the key', () {
    test('exercise, equipment and the pulley ratio to the hundredth, 1 without a pulley', () {
      expect(liftKey('row', Equipment.cable, null), (exerciseId: 'row', equipment: Equipment.cable, pulleyRatio: 1.0));
      expect(liftKey('row', Equipment.cable, 0.5004), liftKey('row', Equipment.cable, 0.5));
      expect(liftKey('row', Equipment.cable, 0.51) == liftKey('row', Equipment.cable, 0.5), isFalse);
      expect(liftKey('row', Equipment.machine, 0.5) == liftKey('row', Equipment.cable, 0.5), isFalse);
    });
  });

  group('E06-REQ-46 holding on a muscle to maintain', () {
    test('flat becomes Holding; a heavier load that is not up is Holding too; down stays Down', () {
      expect(liftTrend(set(60, 8), set(60, 8), isBodyweight: false, isMaintain: true), LiftTrend.holding);
      expect(liftTrend(set(100, 12), set(102.5, 8), isBodyweight: false, isMaintain: true), LiftTrend.holding);
      expect(liftTrend(set(60, 10), set(50, 17), isBodyweight: false, isMaintain: true), LiftTrend.down);
      expect(liftTrend(set(80, 10), set(80, 11), isBodyweight: false, isMaintain: true), LiftTrend.up);
    });
  });

  group('E06-REQ-47.1 to 47.4 the concrete change', () {
    test('47.1 the same load, one more rep: +1 rep', () {
      expect(liftDelta(set(80, 10), set(80, 11), equipment: Equipment.barbell), (weight: null, reps: 1));
    });

    test('47.2 the load changed: the difference of the loads, reps aside', () {
      expect(liftDelta(set(65, 12), set(80, 10), equipment: Equipment.barbell), (weight: 15.0, reps: null));
      expect(liftDelta(set(60, 10), set(50, 16), equipment: Equipment.barbell), (weight: -10.0, reps: null));
      expect(liftDelta(set(22.5, 10), set(25, 10), equipment: Equipment.dumbbell), (weight: 2.5, reps: null));
    });

    test('47.2 the load went against the trend: the change in reps', () {
      expect(liftDelta(set(60, 6), set(55, 12), equipment: Equipment.barbell, trend: LiftTrend.up), (
        weight: null,
        reps: 6,
      ));
      expect(liftDelta(set(5, 8), set(0, 15), equipment: Equipment.bodyweight, trend: LiftTrend.up), (
        weight: null,
        reps: 7,
      ));
      expect(liftDelta(set(65, 12), set(80, 10), equipment: Equipment.barbell, trend: LiftTrend.up), (
        weight: 15.0,
        reps: null,
      ));
      expect(liftDelta(set(60, 10), set(50, 16), equipment: Equipment.barbell, trend: LiftTrend.down), (
        weight: -10.0,
        reps: null,
      ));
    });

    test('47.3 a machine: +5 lbs, the difference of what the stack shows', () {
      expect(liftDelta(set(lbsToKg(135), 15), set(lbsToKg(140), 15), equipment: Equipment.machine), (
        weight: 5.0,
        reps: null,
      ));
      expect(liftDelta(set(lbsToKg(120), 15), set(lbsToKg(140), 12), equipment: Equipment.cable), (
        weight: 20.0,
        reps: null,
      ));
    });

    test('47.4 bodyweight: the reps; an added load is the load', () {
      expect(liftDelta(set(0, 10), set(0, 15), equipment: Equipment.bodyweight), (weight: null, reps: 5));
      expect(liftDelta(set(0, 10), set(5, 8), equipment: Equipment.bodyweight), (weight: 5.0, reps: null));
      expect(liftDelta(set(0, 15), set(0, 15), equipment: Equipment.bodyweight), (weight: null, reps: 0));
    });
  });
}
