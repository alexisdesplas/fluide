// Progression d'un exercice (E06, story 2) : ce qui compte, « a progressé », la courbe sur 6 semaines.
// Bloc commencé le lundi 5 octobre 2026 ; deload la semaine du 2 novembre.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

final blocks = [TrainingBlock(startWeek: DateTime(2026, 10, 5))];

LiftSet lift(
  DateTime at,
  double kg,
  int reps, {
  double? pulleyRatio,
  ExerciseFormat format = ExerciseFormat.series,
  bool isTempo = false,
  bool isDeload = false,
}) => LiftSet(
  performedAt: at,
  set: DoneSet(weightKg: kg, reps: reps, pulleyRatio: pulleyRatio),
  format: format,
  isTempo: isTempo,
  isDeload: isDeload,
);

LiftProgress? progressOf(List<LiftSet> sets, DateTime day) => liftProgress(sets, day: day, block: blockAt(blocks, day));

void main() {
  final week1 = DateTime(2026, 10, 6, 18), week3 = DateTime(2026, 10, 20, 18), deload = DateTime(2026, 11, 3, 18);

  group('E06-REQ-16.1 has gone up since week 1 of the block', () {
    bool up(LiftSet first, LiftSet later) => progressOf([first, later], later.performedAt)!.hasProgressed;

    test('row 60 kg × 8 in week 1, 60 kg × 11 in week 3: up', () {
      expect(up(lift(week1, 60, 8), lift(week3, 60, 11)), isTrue);
    });

    test('a heavier load is up, even with fewer reps; the same set is not', () {
      expect(up(lift(week1, 60, 10), lift(week3, 62.5, 8)), isTrue);
      expect(up(lift(week1, 60, 8), lift(week3, 60, 8)), isFalse);
      expect(up(lift(week1, 60, 8), lift(week3, 57.5, 12)), isFalse);
    });

    test('the real load counts, not the value on the stack', () {
      expect(up(lift(week1, 30, 10), lift(week3, 50, 10, pulleyRatio: 0.5)), isFalse);
    });

    test('the latest week speaks, not the best one of the block', () {
      final sets = [lift(week1, 60, 8), lift(DateTime(2026, 10, 13), 65, 8), lift(week3, 60, 8)];
      expect(progressOf(sets, week3)!.hasProgressed, isFalse);
    });

    test('not done in week 1, or no block: nothing to compare', () {
      final sets = [lift(DateTime(2026, 9, 29), 50, 8), lift(DateTime(2026, 10, 13), 60, 8), lift(week3, 65, 8)];
      final progress = progressOf(sets, week3)!;
      expect((progress.blockFirst, progress.hasProgressed), (null, false));
      expect(progress.blockLatest!.best.weightKg, 65);
      final alone = liftProgress(sets, day: week3)!;
      expect((alone.blockFirst, alone.blockLatest, alone.hasProgressed), (null, null, false));
    });

    test('a deload week changes nothing: lighter, it hides no progress; heavier, it makes none', () {
      final lighter = [lift(week1, 60, 8), lift(week3, 60, 11), lift(deload, 40, 8, isDeload: true)];
      final progress = progressOf(lighter, deload)!;
      expect(progress.hasProgressed, isTrue);
      expect((progress.latest.best.weightKg, progress.latest.isDeload), (40, true));
      final heavier = [lift(week1, 60, 8), lift(deload, 70, 8, isDeload: true)];
      expect(progressOf(heavier, deload)!.hasProgressed, isFalse);
    });

    test('a deload brought forward mid-week: the workouts done before it still count', () {
      final sets = [
        lift(week1, 60, 8),
        lift(DateTime(2026, 10, 19), 60, 10),
        lift(DateTime(2026, 10, 22), 60, 12, isDeload: true),
      ];
      final progress = progressOf(sets, DateTime(2026, 10, 23))!;
      expect((progress.latest.isDeload, progress.latest.best.reps, progress.hasProgressed), (false, 10, true));
      expect(progress.blockLatest, same(progress.latest));
    });
  });

  group('E06-REQ-17.1 what does not count', () {
    test('slow tempo, Tabata, EMOM and AMRAP sets are out, even heavier', () {
      final sets = [
        lift(week1, 60, 8),
        lift(week3, 100, 8, isTempo: true),
        for (final f in [ExerciseFormat.tabata, ExerciseFormat.emom, ExerciseFormat.amrap])
          lift(week3, 100, 20, format: f),
      ];
      final progress = progressOf(sets, week3)!;
      expect([for (final w in progress.weeks) w.monday], [DateTime(2026, 10, 5)]);
      final curve = liftCurve(progress, day: week3, block: blockAt(blocks, week3));
      expect([for (final p in curve.points) p.value], [60]);
    });

    test('nothing that counts: no progress at all', () {
      expect(progressOf([lift(week1, 60, 8, isTempo: true)], week3), isNull);
      expect(progressOf(const [], week3), isNull);
    });
  });

  group('E06-REQ-31 six weeks', () {
    test('31.1 the six weeks up to this one, the block start marked, a missed week without a point', () {
      final day = DateTime(2026, 10, 30, 12);
      final sets = [
        for (final (d, kg) in [(7, 30.0), (22, 35.0), (29, 35.0)]) lift(DateTime(2026, 9, d), kg, 8),
        for (final (d, kg) in [(6, 37.5), (20, 40.0), (27, 40.0)]) lift(DateTime(2026, 10, d), kg, 8),
      ];
      final progress = progressOf(sets, day)!;
      final curve = liftCurve(progress, day: day, block: blockAt(blocks, day));
      expect((curve.mondays.first, curve.mondays.last), (DateTime(2026, 9, 21), DateTime(2026, 10, 26)));
      expect(curve.mondays, hasLength(liftCurveWeeks));
      expect([for (final p in curve.points) (p.week, p.value)], [(0, 35), (1, 35), (2, 37.5), (4, 40), (5, 40)]);
      expect((curve.blockStart, curve.isInReps), (2, false));
      expect(progress.weeks, hasLength(6), reason: 'la liste garde la semaine sortie de la courbe');
    });

    test('31.1 a block started before the curve is not marked on it', () {
      final long = [TrainingBlock(startWeek: DateTime(2026, 9, 14))];
      final day = DateTime(2026, 10, 30);
      final progress = liftProgress([lift(day, 40, 8)], day: day)!;
      // Le bloc du 14 septembre finit le 18 octobre ; le suivant commence le 19.
      expect(liftCurve(progress, day: day, block: blockAt(long, day)).blockStart, 4);
      expect(liftCurve(progress, day: day).blockStart, isNull);
      final early = DateTime(2026, 11, 10);
      final started = blockAt([TrainingBlock(startWeek: DateTime(2026, 9, 28))], DateTime(2026, 10, 1));
      expect(liftCurve(progress, day: early, block: started).blockStart, isNull);
    });

    test('31.2 bodyweight without added load: reps; one weighted week puts the load back', () {
      final sets = [lift(week1, 0, 6), lift(week3, 0, 8)];
      final reps = liftCurve(progressOf(sets, week3)!, day: week3);
      expect(reps.isInReps, isTrue);
      expect([for (final p in reps.points) p.value], [6, 8]);
      final loaded = liftCurve(progressOf([...sets, lift(DateTime(2026, 10, 13), 5, 6)], week3)!, day: week3);
      expect(loaded.isInReps, isFalse);
      expect([for (final p in loaded.points) p.value], [0, 5, 0]);
    });

    test('a new pulley: older loads are brought to the ratio of the last week', () {
      final sets = [lift(week1, 20, 10), lift(week3, 45, 10, pulleyRatio: 0.5)];
      final curve = liftCurve(progressOf(sets, week3)!, day: week3);
      expect([for (final p in curve.points) p.value], [40, 45]);
    });

    test('the clocks go back on October 25: every week is still a Monday', () {
      final progress = liftProgress([lift(week1, 40, 8)], day: DateTime(2026, 11, 10))!;
      final curve = liftCurve(progress, day: DateTime(2026, 11, 10));
      expect(curve.mondays.every((d) => d.weekday == DateTime.monday && d.hour == 0), isTrue);
      expect(curve.points.single.week, 0);
    });
  });
}
