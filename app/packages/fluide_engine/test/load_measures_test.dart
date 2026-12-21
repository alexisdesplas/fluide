// Mesures de la progression (E03-REQ-20 à 22) : charges acceptées, meilleure charge et RPE 10 par semaine.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

DatedSet at(DateTime when, double kg, int reps, {double? rpe, double? pulleyRatio}) => DatedSet(
  performedAt: when,
  set: DoneSet(weightKg: kg, reps: reps, rpe: rpe, pulleyRatio: pulleyRatio),
);

void main() {
  group('E03-REQ-20.1, OKR-5 accepted loads', () {
    test('proposed 40 kg; done 40 then 42,5: set 1 accepted, set 2 not', () {
      expect(isWeightAsProposed(40, 40), isTrue);
      expect(isWeightAsProposed(40, 42.5), isFalse);
    });

    test('without a proposed load: neither', () {
      expect(isWeightAsProposed(null, 40), isNull);
    });

    test('a proposed 0 kg (bodyweight) is no proposal: neither, whatever is done', () {
      expect(isWeightAsProposed(0, 0), isNull);
      expect(isWeightAsProposed(0, 5), isNull);
    });

    test('to the hundredth of a kg: a stack value read back in kg is accepted', () {
      expect(isWeightAsProposed(lbsToKg(80), lbsToKg(80) + 0.001), isTrue);
      expect(isWeightAsProposed(40, 40.01), isTrue);
      expect(isWeightAsProposed(40, 40.02), isFalse);
    });

    test('the rate counts only the sets with a proposed load', () {
      final a = weightAcceptance([
        (proposedKg: 40, doneKg: 40),
        (proposedKg: 40, doneKg: 42.5),
        (proposedKg: null, doneKg: 60),
        (proposedKg: 20, doneKg: 20),
        (proposedKg: 0, doneKg: 0),
      ]);
      expect((a.accepted, a.proposed), (2, 3));
      expect(a.rate, closeTo(2 / 3, 1e-9));
      expect(weightAcceptance(const []).rate, isNull);
    });
  });

  group('E03-REQ-21.1, OKR-4 best load of the week', () {
    test('one week, 40 × 12 then 42,5 × 8: 42,5 kg × 8', () {
      final best = bestSetByWeek([at(DateTime(2026, 12, 22, 18), 40, 12), at(DateTime(2026, 12, 24, 18), 42.5, 8)]);
      expect(best.keys, [DateTime(2026, 12, 21)]);
      final set = best[DateTime(2026, 12, 21)]!.set;
      expect((set.weightKg, set.reps), (42.5, 8));
    });

    test('same load: the most reps; real load with the pulley', () {
      final best = bestSetByWeek([
        at(DateTime(2026, 12, 22), 40, 8),
        at(DateTime(2026, 12, 22), 40, 10),
        at(DateTime(2026, 12, 23), 70, 6, pulleyRatio: 0.5),
      ]);
      expect(best[DateTime(2026, 12, 21)]!.set.reps, 10);
    });

    test('one best per week', () {
      final best = bestSetByWeek([
        at(DateTime(2026, 12, 27, 23, 58), 40, 10),
        at(DateTime(2026, 12, 28, 0, 1), 42.5, 8),
      ]);
      expect(best.map((week, s) => MapEntry(week, s.set.weightKg)), {
        DateTime(2026, 12, 21): 40,
        DateTime(2026, 12, 28): 42.5,
      });
    });
  });

  group('E03-REQ-22.1 no forcing: RPE 10 sets per week', () {
    test('Sunday 23:58 and Monday 00:01 local are two weeks; two on the same Thursday count 2', () {
      final counts = rpe10SetsByWeek([
        at(DateTime(2026, 12, 27, 23, 58), 40, 12, rpe: 10),
        at(DateTime(2026, 12, 28, 0, 1), 40, 12, rpe: 10),
        at(DateTime(2027, 1, 7, 18), 40, 12, rpe: 10),
        at(DateTime(2027, 1, 7, 18, 5), 40, 12, rpe: 10),
      ]);
      expect(counts, {DateTime(2026, 12, 21): 1, DateTime(2026, 12, 28): 1, DateTime(2027, 1, 4): 2});
    });

    test('a week without RPE 10 counts 0', () {
      expect(rpe10SetsByWeek([at(DateTime(2026, 12, 22), 40, 12, rpe: 9), at(DateTime(2026, 12, 22), 40, 12)]), {
        DateTime(2026, 12, 21): 0,
      });
    });
  });
}
