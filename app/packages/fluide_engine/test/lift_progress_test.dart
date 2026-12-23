// Progression d'un exercice (E06, stories 2 et 4) : ce qui compte, la tendance et « a progressé », la clé retenue,
// la courbe sur 6 semaines.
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
  Equipment equipment = Equipment.barbell,
  String exerciseId = 'row',
}) => LiftSet(
  performedAt: at,
  set: DoneSet(weightKg: kg, reps: reps, pulleyRatio: pulleyRatio),
  exerciseId: exerciseId,
  equipment: equipment,
  format: format,
  isTempo: isTempo,
  isDeload: isDeload,
);

LiftProgress? progressOf(List<LiftSet> sets, DateTime day) => liftProgress(sets, day: day, block: blockAt(blocks, day));

void main() {
  final week1 = DateTime(2026, 10, 6, 18), week3 = DateTime(2026, 10, 20, 18), deload = DateTime(2026, 11, 3, 18);

  group('E06-REQ-45, 21.2 the trend from week 1 of the block to its latest training week', () {
    LiftTrend? trend(LiftSet first, LiftSet later) => progressOf([first, later], later.performedAt)!.trend;
    bool up(LiftSet first, LiftSet later) => progressOf([first, later], later.performedAt)!.hasProgressed;

    test('E06-REQ-21.2 row 60 kg × 8 in week 1, 60 kg × 11 in week 4: up, the block review counts it', () {
      expect(trend(lift(week1, 60, 8), lift(DateTime(2026, 10, 27), 60, 11)), LiftTrend.up);
      expect(up(lift(week1, 60, 8), lift(week3, 60, 11)), isTrue);
    });

    test('E06-REQ-45.2 to 45.4 the four cases of the matrix', () {
      expect(trend(lift(week1, 80, 10), lift(week3, 80, 11)), LiftTrend.up);
      expect(trend(lift(week1, 100, 12), lift(week3, 102.5, 10)), LiftTrend.up);
      expect(trend(lift(week1, 60, 10), lift(week3, 50, 17)), LiftTrend.down);
      expect(trend(lift(week1, 100, 12), lift(week3, 102.5, 8)), LiftTrend.flat);
    });

    test('the score decides, not the load alone: lighter for many more reps is up; the same set is flat', () {
      expect(up(lift(week1, 60, 10), lift(week3, 62.5, 8)), isTrue);
      expect(trend(lift(week1, 60, 8), lift(week3, 60, 8)), LiftTrend.flat);
      expect(trend(lift(week1, 60, 8), lift(week3, 57.5, 12)), LiftTrend.up);
    });

    test('E06-REQ-45.6 a single week out of the deload: no trend', () {
      expect(progressOf([lift(week1, 60, 8), lift(DateTime(2026, 10, 8), 70, 8)], week3)!.trend, isNull);
      final withDeload = [lift(week1, 60, 8), lift(deload, 70, 8, isDeload: true)];
      expect(progressOf(withDeload, deload)!.trend, isNull);
    });

    test('E06-REQ-51.1 another pulley ratio is another key: the old sets are left out, not compared', () {
      final progress = progressOf([lift(week1, 30, 10), lift(week3, 50, 10, pulleyRatio: 0.5)], week3)!;
      expect((progress.trend, progress.hasProgressed, progress.excludedSets), (null, false, 1));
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

    test('a new pulley: the older ratio is another key, out of the curve', () {
      final sets = [lift(week1, 20, 10), lift(week3, 45, 10, pulleyRatio: 0.5)];
      final curve = liftCurve(progressOf(sets, week3)!, day: week3);
      expect([for (final p in curve.points) p.value], [45]);
    });

    test('the clocks go back on October 25: every week is still a Monday', () {
      final progress = liftProgress([lift(week1, 40, 8)], day: DateTime(2026, 11, 10))!;
      final curve = liftCurve(progress, day: DateTime(2026, 11, 10));
      expect(curve.mondays.every((d) => d.weekday == DateTime.monday && d.hour == 0), isTrue);
      expect(curve.points.single.week, 0);
    });
  });

  group('E06-REQ-44.4, 44.5 the best set of each week', () {
    test('E06-REQ-44.1 by the score: 80 × 10 beats 82.5 × 6 the same week', () {
      final progress = progressOf([lift(week1, 82.5, 6), lift(DateTime(2026, 10, 8), 80, 10)], week3)!;
      expect((progress.latest.best.weightKg, progress.latest.best.reps), (80, 10));
    });

    test('E06-REQ-44.2 the same load: 100 × 15 beats 100 × 12, even capped at 12 reps', () {
      final progress = progressOf([lift(week1, 100, 15), lift(week1, 100, 12)], week3)!;
      expect(progress.latest.best.reps, 15);
    });

    test('E06-REQ-44.3 bodyweight: 0 × 10 beats 5 kg × 6, on 75 kg plus the added load', () {
      final sets = [
        lift(week1, 5, 6, equipment: Equipment.bodyweight),
        lift(week1, 0, 10, equipment: Equipment.bodyweight),
      ];
      expect(progressOf(sets, week3)!.latest.best.weightKg, 0);
    });

    test('E06-REQ-44.5 deload brought forward on Thursday: the best set comes from the workouts before it', () {
      final sets = [lift(DateTime(2026, 10, 19, 18), 60, 8), lift(DateTime(2026, 10, 22, 18), 70, 10, isDeload: true)];
      final week = progressOf(sets, DateTime(2026, 10, 23))!.latest;
      expect((week.best.weightKg, week.isDeload), (60, false));
    });

    test('E06-REQ-44.4 slow tempo and Tabata sets are out of the best set', () {
      final sets = [
        lift(week1, 60, 8),
        lift(week1, 90, 10, isTempo: true),
        lift(week1, 90, 20, format: ExerciseFormat.tabata),
      ];
      expect(progressOf(sets, week3)!.latest.best.weightKg, 60);
    });
  });

  group('E06-REQ-51 the key kept, the sets left out', () {
    test('51.1, 51.4 the key of the latest set that counts; the others are counted, out of the weeks', () {
      final sets = [
        lift(week1, 40, 10, pulleyRatio: 0.5),
        lift(DateTime(2026, 10, 13), 40, 10, pulleyRatio: 0.5),
        lift(week3, 60, 10),
        lift(week3, 60, 9),
      ];
      final progress = progressOf(sets, week3)!;
      expect(progress.key, (exerciseId: 'row', equipment: Equipment.barbell, pulleyRatio: 1.0));
      expect(progress.excludedSets, 2);
      expect([for (final w in progress.weeks) w.monday], [DateTime(2026, 10, 19)]);
    });

    test('51.1 the ratio is rounded to the hundredth: 0.5002 and 0.5 are the same key', () {
      final progress = progressOf([
        lift(week1, 40, 10, pulleyRatio: 0.5002),
        lift(week3, 40, 11, pulleyRatio: 0.5),
      ], week3)!;
      expect((progress.excludedSets, progress.trend), (0, LiftTrend.up));
    });

    test('51.3 the equipment copied in each session: a dumbbell session is left out of the barbell history', () {
      final sets = [
        lift(week1, 60, 8),
        lift(DateTime(2026, 10, 13), 24, 10, equipment: Equipment.dumbbell),
        lift(week3, 62.5, 8),
      ];
      final progress = progressOf(sets, week3)!;
      expect((progress.key.equipment, progress.excludedSets, progress.weeks.length), (Equipment.barbell, 1, 2));
    });

    test('a set left out of the trend does not count, even in the deload', () {
      final sets = [lift(week1, 60, 8), lift(deload, 30, 8, isDeload: true, equipment: Equipment.dumbbell)];
      final progress = progressOf(sets, deload)!;
      expect((progress.key.equipment, progress.excludedSets), (Equipment.dumbbell, 1));
    });
  });

  test('E06-REQ-57.2 one history over every program and the PWA: the sets come in the order they were done', () {
    final pwa = lift(DateTime(2026, 9, 28), 55, 8);
    final first = lift(week1, 60, 8), second = lift(week3, 60, 10);
    final progress = progressOf([pwa, first, second], week3)!;
    expect([for (final w in progress.weeks) w.best.weightKg], [55, 60, 60]);
    expect(progress.trend, LiftTrend.up);
  });
}
