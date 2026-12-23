// Progression d'un exercice (E06, stories 2, 4 et 8) : ce qui compte, la tendance du bloc pour son bilan, la clé
// retenue ; la tendance sur 6 semaines, les barres et les frontières de programme.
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
    LiftTrend? trend(LiftSet first, LiftSet later) => progressOf([first, later], later.performedAt)!.blockTrend;
    bool up(LiftSet first, LiftSet later) => progressOf([first, later], later.performedAt)!.wentUpInBlock;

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
      expect(progressOf([lift(week1, 60, 8), lift(DateTime(2026, 10, 8), 70, 8)], week3)!.blockTrend, isNull);
      final withDeload = [lift(week1, 60, 8), lift(deload, 70, 8, isDeload: true)];
      expect(progressOf(withDeload, deload)!.blockTrend, isNull);
    });

    test('E06-REQ-51.1 another pulley ratio is another key: the old sets are left out, not compared', () {
      final progress = progressOf([lift(week1, 30, 10), lift(week3, 50, 10, pulleyRatio: 0.5)], week3)!;
      expect((progress.blockTrend, progress.wentUpInBlock, progress.excludedSets), (null, false, 1));
    });

    test('the latest week speaks, not the best one of the block', () {
      final sets = [lift(week1, 60, 8), lift(DateTime(2026, 10, 13), 65, 8), lift(week3, 60, 8)];
      expect(progressOf(sets, week3)!.wentUpInBlock, isFalse);
    });

    test('not done in week 1, or no block: nothing to compare', () {
      final sets = [lift(DateTime(2026, 9, 29), 50, 8), lift(DateTime(2026, 10, 13), 60, 8), lift(week3, 65, 8)];
      final progress = progressOf(sets, week3)!;
      expect((progress.blockFirst, progress.wentUpInBlock), (null, false));
      expect(progress.blockLatest!.best.weightKg, 65);
      final alone = liftProgress(sets, day: week3)!;
      expect((alone.blockFirst, alone.blockLatest, alone.wentUpInBlock), (null, null, false));
    });

    test('a deload week changes nothing: lighter, it hides no progress; heavier, it makes none', () {
      final lighter = [lift(week1, 60, 8), lift(week3, 60, 11), lift(deload, 40, 8, isDeload: true)];
      final progress = progressOf(lighter, deload)!;
      expect(progress.wentUpInBlock, isTrue);
      expect((progress.latest.best.weightKg, progress.latest.isDeload), (40, true));
      final heavier = [lift(week1, 60, 8), lift(deload, 70, 8, isDeload: true)];
      expect(progressOf(heavier, deload)!.wentUpInBlock, isFalse);
    });

    test('a deload brought forward mid-week: the workouts done before it still count', () {
      final sets = [
        lift(week1, 60, 8),
        lift(DateTime(2026, 10, 19), 60, 10),
        lift(DateTime(2026, 10, 22), 60, 12, isDeload: true),
      ];
      final progress = progressOf(sets, DateTime(2026, 10, 23))!;
      expect((progress.latest.isDeload, progress.latest.best.reps, progress.wentUpInBlock), (false, 10, true));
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
      expect(progress.weeks.single.sets, 1);
    });

    test('nothing that counts: no progress at all', () {
      expect(progressOf([lift(week1, 60, 8, isTempo: true)], week3), isNull);
      expect(progressOf(const [], week3), isNull);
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
      expect((progress.excludedSets, progress.blockTrend), (0, LiftTrend.up));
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
    expect((progress.blockTrend, progress.trend), (LiftTrend.up, LiftTrend.up));
  });

  group('E06-REQ-45, 49, 50 the trend over the last 6 finished weeks and this one, deloads left out', () {
    // Mercredi 23 décembre 2026 : la période va du lundi 9 novembre au lundi 21 décembre, comme la maquette 18.3.
    final day = DateTime(2026, 12, 23, 20);
    DateTime on(int month, int d) => DateTime(month == 12 ? 2026 : 2026, month, d, 18);

    test('45.7 bench press 65 × 12 then 80 × 10: Up, +15 kg; squat 60 × 10 then 50 × 17: Down, −10 kg', () {
      final bench = liftProgress([lift(on(11, 17), 65, 12), lift(on(12, 15), 80, 10)], day: day)!;
      expect((bench.trend, bench.delta), (LiftTrend.up, (weight: 15.0, reps: null)));
      final squat = liftProgress([lift(on(11, 17), 60, 10), lift(on(12, 15), 50, 17)], day: day)!;
      expect((squat.trend, squat.delta), (LiftTrend.down, (weight: -10.0, reps: null)));
    });

    test('45.1 done in weeks 2 and 4 of the block, never in week 1: a trend all the same', () {
      final block = blockAt([TrainingBlock(startWeek: DateTime(2026, 11, 23))], day);
      final progress = liftProgress([lift(on(12, 1), 60, 8), lift(on(12, 15), 60, 10)], day: day, block: block)!;
      expect((progress.blockFirst, progress.blockTrend), (null, null), reason: 'le bilan garde sa règle');
      expect(progress.trend, LiftTrend.up);
    });

    test('46.1, 46.2 a muscle on maintain: flat is Holding; down stays Down', () {
      final flat = [lift(on(11, 17), 60, 10), lift(on(12, 15), 60, 10)];
      expect(liftProgress(flat, day: day, isMaintain: true)!.trend, LiftTrend.holding);
      expect(liftProgress(flat, day: day)!.trend, LiftTrend.flat);
      final down = [lift(on(11, 17), 60, 10), lift(on(12, 15), 50, 16)];
      expect(liftProgress(down, day: day, isMaintain: true)!.trend, LiftTrend.down);
    });

    test('49.1 one week out of the deload: no trend, one week; only deload: deload only; none: outside', () {
      final one = liftProgress([lift(on(12, 15), 60, 10), lift(on(12, 22), 40, 10, isDeload: true)], day: day)!;
      expect((one.trend, one.delta, one.periodState), (null, null, LiftPeriodState.oneWeek));
      expect(one.periodLast!.best.weightKg, 60);
      final deload = liftProgress([lift(on(10, 6), 60, 10), lift(on(12, 8), 40, 10, isDeload: true)], day: day)!;
      expect(deload.periodState, LiftPeriodState.deloadOnly);
      final outside = liftProgress([lift(on(10, 6), 60, 10), lift(on(10, 13), 65, 10)], day: day)!;
      expect((outside.trend, outside.periodState, outside.latest.best.weightKg), (null, LiftPeriodState.outside, 65));
    });

    test('50.1, 50.2 eight weeks logged: the trend over the six finished ones and this one, every week kept', () {
      final sets = [
        for (var week = 0; week < 8; week++)
          lift(DateTime(2026, 10, 26 + 7 * week, 18), week < 2 ? 100 : 60.0 + 2.5 * (week - 2), 8),
      ];
      final progress = liftProgress(sets, day: day)!;
      expect(progress.weeks, hasLength(8));
      expect(progress.periodStart, DateTime(2026, 11, 9));
      expect((progress.periodFirst!.monday, progress.periodFirst!.best.weightKg), (DateTime(2026, 11, 9), 60));
      expect((progress.trend, progress.delta), (LiftTrend.up, (weight: 12.5, reps: null)));
      expect(liftBars(progress, day: day), hasLength(9), reason: 'les 8 semaines et la semaine en cours, vide');
    });

    test('50.1 the week of Nov 9 is in the period on Dec 23, the week of Nov 2 is not', () {
      final bench = liftProgress([lift(on(11, 10), 65, 12), lift(on(12, 15), 80, 10)], day: day)!;
      expect(
        (bench.periodState, bench.trend, bench.delta),
        (LiftPeriodState.trend, LiftTrend.up, (weight: 15.0, reps: null)),
      );
      final before = liftProgress([lift(on(11, 3), 65, 12), lift(on(12, 15), 80, 10)], day: day)!;
      expect(before.periodState, LiftPeriodState.oneWeek);
    });

    test('47.2 Up with a lighter load: the change in reps', () {
      final lighter = liftProgress([lift(on(11, 17), 60, 6), lift(on(12, 15), 55, 12)], day: day)!;
      expect((lighter.trend, lighter.delta), (LiftTrend.up, (weight: null, reps: 6)));
    });

    test('a deload week at either end of the period is skipped, not compared', () {
      final sets = [
        lift(on(11, 17), 40, 10, isDeload: true),
        lift(on(11, 24), 60, 8),
        lift(on(12, 8), 62.5, 8),
        lift(on(12, 22), 30, 8, isDeload: true),
      ];
      final progress = liftProgress(sets, day: day)!;
      expect((progress.periodFirst!.best.weightKg, progress.periodLast!.best.weightKg), (60, 62.5));
      expect(progress.trend, LiftTrend.up);
    });

    test('47.5 the best set keeps its session and its day: Wednesday, December 16', () {
      final progress = liftProgress([
        LiftSet(
          performedAt: DateTime(2026, 12, 14, 18),
          set: const DoneSet(weightKg: 75, reps: 10),
          exerciseId: 'row',
          equipment: Equipment.barbell,
          sessionId: 'monday',
        ),
        LiftSet(
          performedAt: DateTime(2026, 12, 16, 18),
          set: const DoneSet(weightKg: 80, reps: 10),
          exerciseId: 'row',
          equipment: Equipment.barbell,
          sessionId: 'wednesday',
        ),
      ], day: day)!;
      final week = progress.latest;
      expect(
        (week.monday, week.bestAt, week.bestSessionId, week.sets),
        (DateTime(2026, 12, 14), DateTime(2026, 12, 16, 18), 'wednesday', 2),
      );
    });

    test('43.12 a corrected set that goes down: the trend follows, read again from the sets', () {
      final before = [lift(on(11, 17), 60, 10), lift(on(12, 15), 65, 10)];
      expect(liftProgress(before, day: day)!.trend, LiftTrend.up);
      final corrected = [lift(on(11, 17), 60, 10), lift(on(12, 15), 50, 10)];
      expect(liftProgress(corrected, day: day)!.trend, LiftTrend.down);
    });
  });

  group('E06-REQ-14.2, 48 the bars of a lift', () {
    final day = DateTime(2026, 12, 23, 20);

    test('one bar per Monday up to this week: deload, gap, block start, this week, best', () {
      final blocks = [TrainingBlock(startWeek: DateTime(2026, 11, 9), deloadWeek: DateTime(2026, 12, 7))];
      final sets = [
        lift(DateTime(2026, 11, 10), 65, 12),
        lift(DateTime(2026, 11, 17), 80, 12),
        lift(DateTime(2026, 12, 8), 80, 9, isDeload: true),
        lift(DateTime(2026, 12, 15), 80, 10),
      ];
      final bars = liftBars(
        liftProgress(sets, day: day)!,
        day: day,
        blocks: blocks,
      );
      expect([for (final b in bars) b.monday.day], [9, 16, 23, 30, 7, 14, 21]);
      expect([for (final b in bars) b.isGap], [false, false, true, true, false, false, true]);
      expect([for (final b in bars) b.isDeload], [false, false, false, false, true, false, false]);
      expect([for (final b in bars) b.isBest], [false, true, false, false, false, false, false]);
      expect([for (final b in bars) b.isCurrent], [false, false, false, false, false, false, true]);
      // Le bloc du 9 novembre finit avec son deload du 7 décembre ; le suivant commence le 14.
      expect([for (final b in bars) b.isBlockStart], [false, false, false, false, false, true, false]);
      expect(bars[1].height, 1);
      expect(
        bars.first.height,
        closeTo(liftScore(const DoneSet(weightKg: 65, reps: 12), isBodyweight: false) / 112, 0.01),
      );
    });

    test('bodyweight: heights by reps; a tie keeps the first best week', () {
      final sets = [
        lift(DateTime(2026, 12, 1), 0, 15, equipment: Equipment.bodyweight),
        lift(DateTime(2026, 12, 15), 0, 15, equipment: Equipment.bodyweight),
      ];
      final bars = liftBars(liftProgress(sets, day: day)!, day: day);
      expect([for (final b in bars) (b.isBest, b.height)], [(true, 1.0), (false, 0.0), (false, 1.0), (false, 0.0)]);
    });

    test('48.3, 48.4 a new program opens a boundary; a free workout neither opens nor breaks one', () {
      final starts = programBoundaries([
        (startedAt: DateTime(2026, 11, 10), programId: 'a'),
        (startedAt: DateTime(2026, 11, 17), programId: null),
        (startedAt: DateTime(2026, 11, 24), programId: 'a'),
        (startedAt: DateTime(2026, 12, 2), programId: 'b'),
        (startedAt: DateTime(2026, 12, 9), programId: null),
        (startedAt: DateTime(2026, 12, 16), programId: 'b'),
      ]);
      expect(starts, {DateTime(2026, 11, 30): 'b'});
      final bars = liftBars(
        liftProgress([lift(DateTime(2026, 11, 10), 60, 8), lift(DateTime(2026, 12, 2), 60, 9)], day: day)!,
        day: day,
        programStarts: {...starts, DateTime(2026, 11, 9): 'a'},
      );
      expect([for (final b in bars) b.programId], [null, null, null, 'b', null, null, null]);
    });

    test('A → B → A in one week: back to the program in force, no boundary; A → B → C: C', () {
      expect(
        programBoundaries([
          (startedAt: DateTime(2026, 11, 10), programId: 'a'),
          (startedAt: DateTime(2026, 11, 16), programId: 'b'),
          (startedAt: DateTime(2026, 11, 18), programId: 'a'),
          (startedAt: DateTime(2026, 11, 24), programId: 'b'),
          (startedAt: DateTime(2026, 11, 26), programId: 'c'),
        ]),
        {DateTime(2026, 11, 23): 'c'},
      );
    });

    test('a deload stronger than the training weeks: not Best; the heights stay at most 1', () {
      final sets = [
        lift(DateTime(2026, 12, 1), 60, 8),
        lift(DateTime(2026, 12, 8), 80, 8, isDeload: true),
        lift(DateTime(2026, 12, 15), 62.5, 8),
      ];
      final bars = liftBars(liftProgress(sets, day: day)!, day: day);
      expect([for (final b in bars) b.isBest], [false, false, true, false]);
      expect(bars[1].height, 1);
      expect([for (final b in bars) b.height], everyElement(lessThanOrEqualTo(1)));
      final deloadOnly = liftBars(
        liftProgress([lift(DateTime(2026, 12, 8), 40, 8, isDeload: true)], day: day)!,
        day: day,
      );
      expect(deloadOnly.first.isBest, isTrue, reason: 'que des deloads : la meilleure de toutes');
    });

    test('no program at all, or only free workouts: no boundary', () {
      expect(programBoundaries([(startedAt: DateTime(2026, 12, 1), programId: null)]), isEmpty);
      expect(programBoundaries(const []), isEmpty);
    });
  });
}
