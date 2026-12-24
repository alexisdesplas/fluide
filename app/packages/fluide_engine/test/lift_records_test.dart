// Records d'un exercice (E06, story 11 : E06-REQ-58 à 60) : Best set, Heaviest et Most reps à clé égale, contre les
// séances d'avant, sans tempo lent ni format de densité ; une première fois n'est jamais un record.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

/// Une série faite le [day] décembre 2026 à 18 h, dans la séance `s<day>`.
LiftSet lift(
  int day,
  double kg,
  int reps, {
  String exerciseId = 'bench',
  Equipment equipment = Equipment.barbell,
  ExerciseFormat format = ExerciseFormat.series,
  bool isTempo = false,
  bool isDeload = false,
  double? pulleyRatio,
  double? rpe,
  String? setId,
}) => LiftSet(
  performedAt: DateTime(2026, 12, day, 18),
  set: DoneSet(weightKg: kg, reps: reps, pulleyRatio: pulleyRatio, rpe: rpe),
  exerciseId: exerciseId,
  equipment: equipment,
  format: format,
  isTempo: isTempo,
  isDeload: isDeload,
  sessionId: 's$day',
  setId: setId,
);

LiftSet pullUp(int day, double kg, int reps) =>
    lift(day, kg, reps, exerciseId: 'pull-up', equipment: Equipment.bodyweight);

LiftRecords records(List<LiftSet> sets) =>
    liftRecords(sets, isBodyweight: sets.first.equipment == Equipment.bodyweight)!;

/// « 80 × 10 » : la charge et les reps d'une série.
String setOf(LiftSet? s) => s == null ? '—' : '${s.set.weightKg} × ${s.set.reps}';

void main() {
  group('E06-REQ-58 the records of a lift', () {
    test('58.1, 58.2 bench 80 × 10, then 85 × 5: best set stays 80 × 10, heaviest is 85 × 5', () {
      final r = records([lift(1, 80, 10), lift(8, 85, 5)]);
      expect(r.bestSet, isNull);
      expect(r.toBeat.set.weightKg, 80);
      expect(setOf(r.heaviest?.set), '85.0 × 5');
      expect(setOf(r.heaviest?.previous), '80.0 × 10');
      // Une troisième séance à 80 × 11 bat la meilleure série, pas la charge.
      final later = records([lift(1, 80, 10), lift(8, 85, 5), lift(15, 80, 11)]);
      expect(setOf(later.bestSet?.set), '80.0 × 11');
      expect(setOf(later.bestSet?.previous), '80.0 × 10');
      expect(setOf(later.heaviest?.set), '85.0 × 5');
    });

    test('58.3, 58.4 pull-ups 0 × 12 then 0 × 13; added load 5 then 7.5 kg: most reps 13, heaviest +7.5 kg', () {
      final r = records([pullUp(1, 0, 12), pullUp(1, 5, 6), pullUp(8, 0, 13), pullUp(8, 7.5, 5)]);
      expect(setOf(r.mostReps?.set), '0.0 × 13');
      expect(setOf(r.mostReps?.previous), '0.0 × 12');
      expect(setOf(r.heaviest?.set), '7.5 × 5');
      expect(setOf(r.heaviest?.previous), '5.0 × 6');
      // Une série lestée ne bat jamais Most reps, et une série sans lest ne bat ni Heaviest ni Best set.
      final unweighted = records([pullUp(1, 5, 6), pullUp(1, 0, 8), pullUp(8, 0, 20)]);
      expect(unweighted.heaviest, isNull);
      expect(unweighted.bestSet, isNull);
      expect(setOf(unweighted.mostReps?.set), '0.0 × 20');
    });

    test('58.5 a single workout of the lift: no record, its best set to beat, its first time', () {
      final r = records([lift(1, 60, 8), lift(1, 70, 6), lift(1, 65, 10)]);
      expect(r.isEmpty, isTrue);
      expect(r.all, isEmpty);
      expect(r.sessions, 1);
      expect(r.isFirstSession, isTrue);
      expect(setOf(r.toBeat), '65.0 × 10');
    });

    test('58.5 bodyweight without load: the most reps to beat', () {
      final r = records([pullUp(1, 0, 10), pullUp(1, 0, 12), pullUp(8, 0, 11)]);
      expect(r.isEmpty, isTrue);
      expect(r.sessions, 2);
      expect(setOf(r.toBeat), '0.0 × 12');
      expect(r.isFirstSession, isTrue);
    });

    test('58.6 the whole history: the best set in the PWA, the app workout below it: no record', () {
      final pwa = LiftSet(
        performedAt: DateTime(2026, 10, 27, 18),
        set: const DoneSet(weightKg: 90, reps: 8),
        exerciseId: 'bench',
        equipment: Equipment.barbell,
        sessionId: 'pwa',
      );
      final r = records([pwa, lift(1, 80, 10), lift(8, 85, 8)]);
      expect(r.isEmpty, isTrue);
      expect(r.isFirstSession, isTrue);
      expect(sessionRecords([pwa, lift(1, 80, 10), lift(8, 85, 8)], sessionId: 's8'), isEmpty);
    });

    test('58.7 a machine one pound heavier: a heaviest record, compared in real kg', () {
      LiftSet press(int day, int lbs) => lift(day, lbsToKg(lbs), 10, exerciseId: 'press', equipment: Equipment.machine);
      final r = records([press(1, 100), press(8, 101)]);
      expect(r.heaviest?.set.set.weightKg, lbsToKg(101));
      // Le même poids lu en lbs n'en est pas un.
      expect(records([press(1, 100), press(8, 100)]).isEmpty, isTrue);
    });

    test('58.7 the same load at 0.01 kg is no heaviest record; a pulley compares real kg', () {
      expect(records([lift(1, 80, 10), lift(8, 80.005, 10)]).heaviest, isNull);
      // 40 kg sur une poulie ½ fait 20 kg réels : plus léger que 30 kg réels sur la même poulie.
      LiftSet row(int day, double kg) =>
          lift(day, kg, 10, exerciseId: 'row', equipment: Equipment.cable, pulleyRatio: 0.5);
      expect(setOf(records([row(1, 40), row(8, 60)]).heaviest?.set), '60.0 × 10');
    });

    test('58.9 classic sets only: a Tabata beyond the most reps, a heavier slow-tempo set: no record', () {
      final r = records([
        pullUp(1, 0, 15),
        pullUp(8, 0, 15),
        lift(15, 0, 30, exerciseId: 'pull-up', equipment: Equipment.bodyweight, format: ExerciseFormat.tabata),
      ]);
      expect(r.isEmpty, isTrue);
      expect(records([lift(1, 80, 10), lift(8, 100, 10, isTempo: true)]).isEmpty, isTrue);
      expect(sessionRecords([lift(1, 80, 10), lift(8, 100, 10, isTempo: true)], sessionId: 's8'), isEmpty);
    });

    test('58.8 a deload workout beats a record: noted', () {
      final r = records([lift(1, 80, 10), lift(8, 82.5, 10, isDeload: true)]);
      expect(r.bestSet?.set.isDeload, isTrue);
      expect(r.heaviest?.set.set.weightKg, 82.5);
    });

    test('ties are not records; the latest record of each kind is the current one', () {
      expect(records([lift(1, 80, 10), lift(8, 80, 10)]).isEmpty, isTrue);
      final r = records([lift(1, 80, 10), lift(8, 82.5, 10), lift(15, 85, 10), lift(22, 85, 10)]);
      expect(r.bestSet?.set.sessionId, 's15');
      expect(r.bestSet?.previous?.sessionId, 's8');
      expect(r.heaviest?.set.sessionId, 's15');
    });

    test('the heaviest of a workout at the same load: the set with the most reps', () {
      final r = records([lift(1, 80, 10), lift(8, 85, 4), lift(8, 85, 6)]);
      expect(setOf(r.heaviest?.set), '85.0 × 6');
    });

    test('E06-REQ-60.2 no record after several workouts: the best so far, not always the first time', () {
      // Le lest d'abord, puis seulement sans lest : la meilleure à battre est sans lest, hors première séance.
      final r = records([pullUp(1, 5, 8), pullUp(8, 0, 12), pullUp(15, 0, 11)]);
      expect(r.isEmpty, isTrue);
      expect(setOf(r.toBeat), '0.0 × 12');
      expect(r.isFirstSession, isFalse);
      expect(r.sessions, 3);
      // Seulement lesté : la meilleure série lestée.
      expect(setOf(records([pullUp(1, 5, 8), pullUp(8, 2.5, 8)]).toBeat), '5.0 × 8');
    });
  });

  group('E06-REQ-59 the records of a workout', () {
    test('59.1, 59.2 two lifts beat a record, one at RPE 10: both are records, the best set of each kind', () {
      final history = [
        lift(1, 80, 10),
        lift(1, 60, 10, exerciseId: 'squat'),
        lift(8, 82.5, 8, setId: 'a'),
        lift(8, 82.5, 10, setId: 'b'),
        lift(8, 65, 10, exerciseId: 'squat', rpe: 10, setId: 'c'),
      ];
      final found = sessionRecords(history, sessionId: 's8');
      expect(
        [for (final r in found) '${r.set.exerciseId} ${r.kind.name} ${r.set.setId}'],
        ['bench bestSet b', 'bench heaviest b', 'squat bestSet c', 'squat heaviest c'],
      );
      expect(found.first.previous?.set.weightKg, 80);
    });

    test('only the workouts started before: a later better workout changes nothing; a first time is none', () {
      final history = [lift(1, 80, 10), lift(8, 85, 10), lift(15, 90, 10), lift(15, 50, 5, exerciseId: 'squat')];
      expect([for (final r in sessionRecords(history, sessionId: 's8')) r.previous?.sessionId], ['s1', 's1']);
      expect([for (final r in sessionRecords(history, sessionId: 's15')) r.previous?.sessionId], ['s8', 's8']);
      expect(sessionRecords(history, sessionId: 's1'), isEmpty);
      expect(sessionRecords(history, sessionId: 'nowhere'), isEmpty);
    });

    test('AD-17 only at the same key: other equipment or another pulley is a first time', () {
      final history = [
        lift(1, 80, 10),
        lift(8, 100, 10, equipment: Equipment.smith),
        lift(8, 100, 10, pulleyRatio: 0.5),
      ];
      expect(sessionRecords(history, sessionId: 's8'), isEmpty);
    });

    test('58.8 a deload workout beats a record', () {
      final found = sessionRecords([lift(1, 80, 10), lift(8, 90, 5, isDeload: true)], sessionId: 's8');
      expect([for (final r in found) r.kind], [LiftRecordKind.heaviest]);
    });

    test('E06-REQ-60.3 a record workout deleted: the record goes back to the previous one', () {
      final history = [lift(1, 80, 10), lift(8, 85, 10), lift(15, 82.5, 10)];
      expect(records(history).bestSet?.set.sessionId, 's8');
      final deleted = [history[0], history[2]];
      expect(records(deleted).bestSet?.set.sessionId, 's15');
      expect(records(deleted).bestSet?.previous?.sessionId, 's1');
    });
  });

  test('another session started at the same time is not one before', () {
    final twin = LiftSet(
      performedAt: DateTime(2026, 12, 8, 18),
      set: const DoneSet(weightKg: 70, reps: 10),
      exerciseId: 'bench',
      equipment: Equipment.barbell,
      format: ExerciseFormat.series,
      sessionId: 'twin',
    );
    // s8 n'a que la séance du 1er devant elle : 85 × 10 y bat 80 × 10, la séance jumelle n'y entre pas.
    final found = sessionRecords([lift(1, 80, 10), twin, lift(8, 85, 10)], sessionId: 's8');
    expect([for (final r in found) r.previous?.sessionId], ['s1', 's1']);
    expect(sessionRecords([lift(8, 85, 10), twin], sessionId: 'twin'), isEmpty);
  });

  group('unbeaten (partial records)', () {
    test('80 × 10 then 85 × 5: Heaviest beaten, the best set 80 × 10 still to beat', () {
      final r = records([lift(1, 80, 10), lift(8, 85, 5)]);
      expect(r.heaviest?.set.set.weightKg, 85);
      expect(r.bestSet, isNull);
      expect(r.toBeatKind, LiftRecordKind.bestSet);
      expect(setOf(r.unbeaten), '80.0 × 10');
    });
    test('none without any record, nor when the best set is a record', () {
      expect(records([lift(1, 80, 10)]).unbeaten, isNull);
      expect(records([lift(1, 80, 10), lift(8, 85, 10)]).unbeaten, isNull);
    });
    test('pull-ups: weighted records beaten, the most reps without load still to beat', () {
      final r = records([pullUp(1, 0, 8), pullUp(8, 10, 5), pullUp(15, 15, 5)]);
      expect(r.heaviest, isNotNull);
      expect(r.mostReps, isNull);
      expect(r.toBeatKind, LiftRecordKind.mostReps);
      expect(setOf(r.unbeaten), '0.0 × 8');
    });
  });

  group('nextReps', () {
    test('one more than the most reps of an unweighted bodyweight exercise', () {
      expect(records([pullUp(1, 0, 8), pullUp(8, 0, 6)]).nextReps, 9);
    });
    test('none for a weighted bodyweight set or a loaded exercise', () {
      expect(records([pullUp(1, 10, 5)]).nextReps, isNull);
      expect(records([lift(1, 80, 10)]).nextReps, isNull);
    });
  });

  test('the records read at the key liftProgress keeps leave the other equipment aside', () {
    final sets = [lift(1, 80, 10), lift(8, 85, 10), lift(15, 120, 10, equipment: Equipment.smith), lift(22, 90, 10)];
    final progress = liftProgress(sets, day: DateTime(2026, 12, 23))!;
    final records = liftRecords([
      for (final s in sets)
        if (s.key == progress.key) s,
    ], isBodyweight: false)!;
    expect(records.bestSet?.set.set.weightKg, 90);
    expect(records.bestSet?.previous?.set.weightKg, 85);
  });
}
