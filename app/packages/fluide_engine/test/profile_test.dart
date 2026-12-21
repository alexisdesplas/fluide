// Profil et Réglages Fluide : objectif global, physique visé, statuts, cibles, reps et repos (E01-REQ-02 à 07).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  test('E01-REQ-02.1 two global goals, stored by English key', () {
    expect(GlobalGoal.values.map((g) => g.key), ['weight_loss', 'muscle_gain']);
    expect(GlobalGoal.fromKey('muscle_gain'), GlobalGoal.muscleGain);
    expect(GlobalGoal.fromKey('prise de volume'), isNull);
  });

  test('E01-REQ-03.1 the eight physique targets, no other', () {
    expect(PhysiqueTarget.values.map((p) => p.key), [
      'sprinter',
      'gymnast',
      'swimmer',
      'climber',
      'boxer',
      'classic_bodybuilder',
      'rugby_player',
      'weightlifter',
    ]);
    for (final p in PhysiqueTarget.values) {
      expect(PhysiqueTarget.fromKey(p.key), p);
    }
  });

  group('E01-REQ-04 strong and weak points', () {
    test('strong calves → maintain, weak shoulders → weak point, the others → progress', () {
      final statuses = statusesFromPoints(strong: {Muscle.calves}, weak: {Muscle.shoulders});
      expect(statuses.keys, Muscle.tracked);
      expect(statuses[Muscle.calves], MuscleStatus.maintain);
      expect(statuses[Muscle.shoulders], MuscleStatus.weakPoint);
      for (final m in Muscle.tracked.where((m) => m != Muscle.calves && m != Muscle.shoulders)) {
        expect(statuses[m], MuscleStatus.progress, reason: m.key);
      }
    });

    test('no point: every muscle in progress', () {
      expect(statusesFromPoints().values.toSet(), {MuscleStatus.progress});
    });

    test('E01-REQ-04.2 a muscle both strong and weak is refused', () {
      expect(() => statusesFromPoints(strong: {Muscle.calves}, weak: {Muscle.calves}), throwsArgumentError);
    });

    test('a muscle outside the Fluide matrix is refused', () {
      expect(() => statusesFromPoints(strong: {Muscle.forearms}), throwsArgumentError);
    });
  });

  group('E01-REQ-06.1, 07 targets', () {
    test('ranges: maintain 4-8, progress 10-16, weak point 16-22', () {
      expect(statusRange(MuscleStatus.maintain), (min: 4, max: 8));
      expect(statusRange(MuscleStatus.progress), (min: 10, max: 16));
      expect(statusRange(MuscleStatus.weakPoint), (min: 16, max: 22));
    });

    test('E01-REQ-07.1 weight loss: 6, 13, 19', () {
      expect([for (final s in MuscleStatus.values) targetSets(GlobalGoal.weightLoss, s)], [6, 13, 19]);
    });

    test('E01-REQ-07.2 muscle gain: 8, 16, 22', () {
      expect([for (final s in MuscleStatus.values) targetSets(GlobalGoal.muscleGain, s)], [8, 16, 22]);
    });

    test('every target stays in its range', () {
      for (final g in GlobalGoal.values) {
        for (final s in MuscleStatus.values) {
          final t = targetSets(g, s), r = statusRange(s);
          expect(t, inInclusiveRange(r.min, r.max), reason: '$g $s');
        }
      }
    });
  });

  group('E01-REQ-05.3 reps and rest by goal (cases from the PWA)', () {
    test('hypertrophy: heavy 6-10 / 2:30, big muscle 8-12 / 2:00, small muscle 10-15 / 1:15', () {
      expect(
        prescription(Muscle.chest, TrainingGoal.hypertrophy, heavy: true),
        const Prescription(repsMin: 6, repsMax: 10, restSeconds: 150),
      );
      expect(
        prescription(Muscle.quads, TrainingGoal.hypertrophy, heavy: false),
        const Prescription(repsMin: 8, repsMax: 12, restSeconds: 120),
      );
      expect(
        prescription(Muscle.biceps, TrainingGoal.hypertrophy, heavy: false),
        const Prescription(repsMin: 10, repsMax: 15, restSeconds: 75),
      );
    });

    test('strength: 4-6 / 3:00 heavy, 5-8 / 2:30 otherwise', () {
      expect(
        prescription(Muscle.back, TrainingGoal.strength, heavy: true),
        const Prescription(repsMin: 4, repsMax: 6, restSeconds: 180),
      );
      expect(
        prescription(Muscle.back, TrainingGoal.strength, heavy: false),
        const Prescription(repsMin: 5, repsMax: 8, restSeconds: 150),
      );
    });

    test('endurance: 15-20 reps, 45 s', () {
      for (final heavy in [true, false]) {
        expect(
          prescription(Muscle.quads, TrainingGoal.endurance, heavy: heavy),
          const Prescription(repsMin: 15, repsMax: 20, restSeconds: 45),
        );
      }
    });
  });
}
