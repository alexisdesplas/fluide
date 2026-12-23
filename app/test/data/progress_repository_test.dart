// Progress lu dans la base (E06, stories 2 et 6) : l'objectif de chaque semaine du bloc, les exercices, leur ordre et ce
// qui n'y entre pas ; la série, le calendrier, le numéro du bloc et l'historique repris. Bloc commencé le lundi 7 décembre 2026 : le mercredi 23 est en semaine 3.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late ProgressRepository progress;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(23));
    progress = ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: clock.now), now: clock.now);
    await seedWeek(db);
  });
  tearDown(() => db.close());

  Future<ProgressOverview> load() async => okValue(await progress.load());
  List<(int, BlockWeekStage, int?)> weeksOf(ProgressOverview o) => [
    for (final w in o.blockWeeks) (w.week, w.stage, w.percent),
  ];

  group('E06-REQ-13.1 the weeks of the block', () {
    // Quatre muscles, 6 séries chacun : une série vaut 1 / 24.
    Future<void> trained(int day, int sets) =>
        insertLifts(db, december(day), [DoneLift(bench, List.filled(sets, (40, 8)))]);

    test('weeks 1 to 3 logged: each with its percentage, the rest to come', () async {
      await startBlock(db, '2026-12-07');
      await trained(8, 6);
      await trained(15, 3);
      await trained(22, 12);
      expect(weeksOf(await load()), [
        (1, BlockWeekStage.done, 25),
        // 3 sur 24 : 12,5 %, arrondi vers le bas comme Today (AD-16).
        (2, BlockWeekStage.done, 12),
        (3, BlockWeekStage.current, 25),
        (4, BlockWeekStage.upcoming, null),
        (5, BlockWeekStage.upcoming, null),
      ]);
    });

    test('a past week keeps the goal measured at the time, whatever the targets are now', () async {
      await startBlock(db, '2026-12-07');
      await trained(8, 6);
      await db
          .into(db.plannedWeeks)
          .insert(
            PlannedWeeksCompanion.insert(weekStart: '2026-12-07', plannedSessions: 4, fluideGoal: const Value(0.82)),
          );
      expect(weeksOf(await load()).first, (1, BlockWeekStage.done, 82));
    });

    test(
      'a deload brought forward: the skipped weeks have no percentage, the deload counts half the targets',
      () async {
        await startBlock(db, '2026-12-07', deload: '2026-12-21');
        await trained(22, 3);
        final overview = await load();
        expect(weeksOf(overview), [
          (1, BlockWeekStage.done, 0),
          (2, BlockWeekStage.done, 0),
          (3, BlockWeekStage.skipped, null),
          (4, BlockWeekStage.skipped, null),
          (5, BlockWeekStage.current, 25),
        ]);
        expect(overview.blockWeeks.last.isDeload, isTrue);
      },
    );

    test('no block yet: no weeks', () async {
      expect((await load()).blockWeeks, isEmpty);
    });
  });

  group('E06-REQ-14, 15 lifts', () {
    test('E06-REQ-55.1, 54.1, 15.2 two focus lifts and eight lifts done: grouped by muscle, the set ones first, each focus '
        'lift on top of its muscle', () async {
      await seedSixWeeks(db);
      final overview = await load();
      expect([for (final l in overview.focusLifts) l.exerciseId], [bench, pullUp]);
      // Pecs, dos, quadriceps et ischios ont un réglage (à faire progresser) ; biceps et abdos, aucun : en dernier.
      expect(
        [for (final g in overview.liftGroups) (g.muscle, g.status, g.lifts.map((l) => l.exerciseId).join(', '))],
        [
          (Muscle.chest, MuscleStatus.progress, bench),
          (Muscle.back, MuscleStatus.progress, '$pullUp, $row'),
          (Muscle.quads, MuscleStatus.progress, '$squat, souleve-de-terre, extension-des-jambes'),
          (Muscle.hamstrings, MuscleStatus.progress, legCurl),
          (Muscle.biceps, null, '$barbellCurl, curl-prise-marteau'),
          (Muscle.abs, null, 'crunchs-abdominaux'),
        ],
      );
      expect(overview.liftOf(bench)!.progress!.weeks, hasLength(6));
      // E06-REQ-45.7 : 35 kg × 8 le 17 novembre, 40 kg × 8 cette semaine ; les tractions de 5 à 8 reps.
      expect(
        (overview.liftOf(bench)!.trend, overview.liftOf(bench)!.progress!.delta),
        (LiftTrend.up, (weight: 5.0, reps: null)),
      );
      expect(overview.liftOf(pullUp)!.progress!.delta, (weight: null, reps: 3));
      expect(overview.trendCounts, {LiftTrend.up: 2});
      expect((overview.oneWeekLifts, overview.deloadOnlyLifts), (8, 0));
      expect(overview.liftOf(bench)!.bars, hasLength(6));
    });

    test('E06-REQ-17.1 slow tempo and Tabata sets are not in it', () async {
      await seedSixWeeks(db);
      final latest = (await load()).liftOf(bench)!.progress!.latest;
      expect((latest.best.weightKg, latest.best.reps), (40, 8));
    });

    test('a focus lift never done is there, without progress; alone, there is nothing to open', () async {
      await chooseFocus(db, bench, 1);
      final overview = await load();
      expect((overview.focusLifts.single.progress, overview.hasLifts), (null, false));
      expect([for (final l in overview.lifts) l.exerciseId], [bench], reason: 'dans son muscle, sans progression');
    });

    test('the running workout and an unknown exercise stay out; another equipment is its own history', () async {
      await insertLifts(db, december(21), const [
        DoneLift(bench, [(40, 8)]),
        DoneLift(bench, [(30, 8)], equipment: Equipment.barbell),
        DoneLift(barbellCurl, [(20, 8)], equipment: Equipment.machine),
        DoneLift('inconnu', [(20, 8)]),
      ]);
      await insertLifts(db, december(23, 17), const [
        DoneLift(bench, [(60, 8)]),
      ], isRunning: true);
      final overview = await load();
      expect([for (final l in overview.lifts) l.exerciseId], [bench, barbellCurl]);
      expect(overview.liftOf(bench)!.progress!.latest.best.weightKg, 40);
      // E06-REQ-51.1 : le curl fait à la machine (PWA) se compare à lui-même, sous sa clé.
      expect(overview.liftOf(barbellCurl)!.equipment, Equipment.machine);
    });

    test('a deload workout is known as such: it hides no progress', () async {
      await startBlock(db, '2026-11-23');
      await insertLifts(db, DateTime(2026, 11, 24), const [
        DoneLift(bench, [(40, 8)]),
      ]);
      await insertLifts(db, december(15), const [
        DoneLift(bench, [(42.5, 8)]),
      ]);
      await insertLifts(db, december(22), const [
        DoneLift(bench, [(30, 8)]),
      ], isDeload: true);
      final lift = (await load()).liftOf(bench)!;
      expect((lift.progress!.latest.isDeload, lift.wentUpInBlock, lift.trend), (true, true, LiftTrend.up));
    });

    test('E06-REQ-46.1 a muscle on maintain today: flat is Holding; set to progress, it is Flat again', () async {
      await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(status: Value(MuscleStatus.maintain)));
      for (final day in [1, 15]) {
        await insertLifts(db, december(day), const [
          DoneLift(bench, [(40, 8)]),
        ]);
      }
      final overview = await load();
      expect(
        (overview.liftOf(bench)!.trend, overview.liftGroups.single.status),
        (LiftTrend.holding, MuscleStatus.maintain),
      );
      await (db.update(db.muscleSettings)..where((m) => m.muscle.equals(Muscle.chest.key))).write(
        const MuscleSettingsCompanion(status: Value(MuscleStatus.weakPoint)),
      );
      expect((await load()).liftOf(bench)!.trend, LiftTrend.flat);
    });

    test('15.1 the trend counts in the order of the chips: Up, Holding, Flat, Down', () async {
      await (db.update(db.muscleSettings)..where((m) => m.muscle.equals(Muscle.chest.key))).write(
        const MuscleSettingsCompanion(status: Value(MuscleStatus.maintain)),
      );
      for (final (day, kg) in [(1, 40.0), (15, 45.0)]) {
        await insertLifts(db, december(day), [
          DoneLift(legCurl, [(kg == 40 ? 50 : 40, 10)]),
          DoneLift(squat, [(60, 8)]),
          DoneLift(bench, [(40, 8)]),
          DoneLift(row, [(kg, 10)]),
        ]);
      }
      final counts = (await load()).trendCounts;
      expect(counts.keys, [LiftTrend.up, LiftTrend.holding, LiftTrend.flat, LiftTrend.down]);
      expect(counts.values, [1, 1, 1, 1]);
    });

    test('18.1 a format done: a line in its muscle, even with no lift in sets there', () async {
      await insertLifts(db, december(15), const [
        DoneLift(bench, [(40, 8)]),
        DoneLift(bench, [(20, 20)], format: ExerciseFormat.tabata),
        DoneLift(squat, [(20, 10)], format: ExerciseFormat.emom),
      ]);
      final groups = {for (final g in (await load()).liftGroups) g.muscle: g};
      final chest = groups[catalogue.byId(bench)!.muscle]!, legs = groups[catalogue.byId(squat)!.muscle]!;
      expect([for (final l in chest.lifts) l.exerciseId], [bench]);
      expect(chest.formats, [ExerciseFormat.tabata]);
      expect(legs.lifts, isEmpty);
      expect(legs.formats, [ExerciseFormat.emom]);
    });

    test('E06-REQ-54.1 weak points first, then progress, then maintain', () async {
      for (final (muscle, status) in [
        (Muscle.chest, MuscleStatus.maintain),
        (Muscle.back, MuscleStatus.weakPoint),
        (Muscle.quads, MuscleStatus.progress),
      ]) {
        await (db.update(
          db.muscleSettings,
        )..where((m) => m.muscle.equals(muscle.key))).write(MuscleSettingsCompanion(status: Value(status)));
      }
      await insertLifts(db, december(15), const [
        DoneLift(bench, [(40, 8)]),
        DoneLift(squat, [(60, 8)]),
        DoneLift(row, [(30, 10)]),
      ]);
      expect([for (final g in (await load()).liftGroups) g.muscle], [Muscle.back, Muscle.quads, Muscle.chest]);
    });

    test('E06-REQ-43.12 a set corrected down: the trend is read again, down', () async {
      for (final (day, kg) in [(1, 40.0), (15, 45.0)]) {
        await insertLifts(db, december(day), [
          DoneLift(bench, [(kg, 8)]),
        ]);
      }
      expect((await load()).liftOf(bench)!.trend, LiftTrend.up);
      await (db.update(
        db.workoutSets,
      )..where((s) => s.weightKg.equals(45))).write(const WorkoutSetsCompanion(weightKg: Value(35)));
      expect((await load()).liftOf(bench)!.trend, LiftTrend.down);
    });

    test(
      'E06-REQ-48.3, 48.4 a new program: a boundary named after it; deleted: Previous program; free: none',
      () async {
        await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'old', name: 'Old', isActive: false));
        for (final (day, program) in [(1, 'old'), (8, null), (15, 'week'), (22, 'gone')]) {
          await insertLifts(db, december(day), const [
            DoneLift(bench, [(40, 8)]),
          ], programId: program);
        }
        final lift = (await load()).liftOf(bench)!;
        expect([for (final b in lift.bars) b.programId], [null, null, 'week', 'gone']);
        expect((lift.programNames['week'], lift.programNames['gone']), ('Haut / Jambes', null));
        expect(
          [for (final b in lift.bars) b.week?.bestSessionId],
          [
            'lifts-${december(1).toIso8601String()}',
            'lifts-${december(8).toIso8601String()}',
            'lifts-${december(15).toIso8601String()}',
            'lifts-${december(22).toIso8601String()}',
          ],
        );
      },
    );
  });

  test('a new choice of focus lift is seen without reopening', () async {
    await seedSixWeeks(db);
    final seen = progress.watch().map((r) => okValue(r).focusLifts.length);
    final expectation = expectLater(seen, emitsThrough(3));
    await pumpEventQueue();
    await chooseFocus(db, squat, 3);
    await expectation;
  });

  group('E06-REQ-51, 57 one history per lift, judged with the equipment of each session', () {
    test('51.3 the equipment changed after 3 sessions: the 3 keep theirs, the lift keeps its key', () async {
      for (final day in [7, 14, 21]) {
        await insertLifts(db, december(day), const [
          DoneLift(bench, [(20, 8)], copiedEquipment: Equipment.dumbbell),
        ]);
      }
      await db
          .into(db.exerciseSettings)
          .insert(ExerciseSettingsCompanion.insert(exerciseId: bench, equipment: const Value(Equipment.machine)));
      final lift = (await load()).liftOf(bench)!;
      expect(lift.equipment, Equipment.dumbbell);
      expect((lift.progress!.weeks.length, lift.progress!.excludedSets), (3, 0));
    });

    test('51.1 sets at another pulley ratio are out of the trend, and counted as excluded', () async {
      await insertLifts(db, december(7), const [
        DoneLift(row, [(40, 10), (40, 10)], pulleyRatio: 0.5),
      ]);
      await insertLifts(db, december(21), const [
        DoneLift(row, [(30, 10)], pulleyRatio: 1),
      ]);
      final progress = (await load()).liftOf(row)!.progress!;
      // E06-REQ-51.5 : « 2 sets left out (other equipment) ».
      expect((progress.weeks.length, progress.excludedSets), (1, 2));
      expect(progress.key.pulleyRatio, 1);
    });

    test('57.2 two programs and the PWA: one history; 57.3 the deleted template keeps its session', () async {
      await insertLifts(db, december(1), const [
        DoneLift(bench, [(40, 8)]),
      ]);
      await insertLifts(db, december(8), const [
        DoneLift(bench, [(42.5, 8)]),
      ], programId: 'old');
      await insertLifts(db, december(15), const [
        DoneLift(bench, [(45, 8)]),
      ], programId: 'new');
      final lift = (await load()).liftOf(bench)!;
      expect([for (final w in lift.progress!.weeks) w.best.weightKg], [40, 42.5, 45]);
    });
  });

  test('E06-REQ-39.3 47 of 84 sets: Today and Progress read the same goal, 55% this week of the block', () async {
    await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(21)));
    await startBlock(db, '2026-12-21');
    await insertLifts(db, december(22), [
      DoneLift(bench, List.filled(20, (40, 8))),
      DoneLift(pullUp, List.filled(17, (0, 8))),
      DoneLift(squat, List.filled(10, (60, 8))),
    ]);
    final today = okValue(await WeekRepository(db, catalogue, now: clock.now).load()).goal;
    final overview = await load();
    expect(today, (done: 47, target: 84));
    expect(overview.week.goal, today);
    final current = overview.blockWeeks.singleWhere((w) => w.stage == BlockWeekStage.current);
    expect((goalPercentOf(today!.done, today.target), current.percent), (55, 55));
  });

  group('O6.3, O6.4 re-reads', () {
    /// Une série notée, comme pendant une séance : une ligne de séance par série.
    Future<void> logTen(int hour) async {
      for (var i = 0; i < 10; i++) {
        await insertLifts(db, december(22, hour, i), const [
          DoneLift(bench, [(40, 8)]),
        ]);
      }
    }

    test('10 sets logged unwatched: no read; watched, one read; 10 more in a row: one grouped re-read', () async {
      final repository = ProgressRepository(
        db,
        catalogue,
        WeekRepository(db, catalogue, now: clock.now),
        now: clock.now,
      );
      final stream = repository.watch();
      await logTen(10);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(repository.readCount, 0, reason: 'personne n\'écoute : rien n\'est lu (O6.4)');

      final results = <Result<ProgressOverview>>[];
      final subscription = stream.listen(results.add);
      addTearDown(subscription.cancel);
      while (results.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(repository.readCount, 1);

      await logTen(12);
      expect(repository.readCount, 1, reason: 'rien relu pendant les séries');
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect((repository.readCount, results.length), (2, 2), reason: 'une relecture, 300 ms après la dernière (O6.3)');
      expect(okValue(results.last).liftOf(bench), isNotNull);
    });
  });

  group('E06, story 6 regularity', () {
    Future<void> plan(String monday, int sessions, {bool? isPerfect, bool isAssumed = false}) => db
        .into(db.plannedWeeks)
        .insert(
          PlannedWeeksCompanion.insert(
            weekStart: monday,
            plannedSessions: sessions,
            isPerfect: Value(isPerfect),
            isAssumed: Value(isAssumed),
          ),
        );
    Future<void> trainedAt(DateTime at) => insertLifts(db, at, [
      DoneLift(bench, [(40, 8)]),
    ]);

    test('E06-REQ-35, AD-19 three weeks done in a row, one missed before: streak 3, best 3, the marks', () async {
      await startBlock(db, '2026-11-09', deload: '2026-11-30');
      await startBlock(db, '2026-12-07');
      await plan('2026-11-23', 2);
      await plan('2026-11-30', 2);
      await plan('2026-12-07', 2, isPerfect: true);
      await plan('2026-12-14', 2, isPerfect: false);
      for (final at in [
        DateTime(2026, 11, 24, 18),
        DateTime(2026, 12, 1, 18),
        DateTime(2026, 12, 3, 18),
        december(8),
        december(9),
        december(15),
        december(16),
      ]) {
        await trainedAt(at);
      }
      final overview = await load();
      final regularity = overview.regularity;
      expect((regularity.streak, regularity.best, regularity.workouts), (3, 3, 7));
      expect(regularity.since, DateTime(2026, 11, 23));
      expect(
        [for (final w in regularity.weeks) (w.monday.day, w.mark)],
        [
          (23, CalendarMark.notDone),
          (30, CalendarMark.deloadDone),
          (7, CalendarMark.perfect),
          (14, CalendarMark.done),
          (21, CalendarMark.current),
        ],
      );
      expect(regularity.current!.plannedSessions, 4, reason: 'la semaine en cours : celle de Today');
      expect(overview.blockNumber, 2);
      expect(overview.importedHistory, isNull, reason: 'rien de repris de la PWA');
    });

    test('AD-19 a past week without planned sessions is not done; the calendar shows the settings\' count', () async {
      await startBlock(db, '2026-12-07');
      for (final day in [8, 9, 10, 11]) {
        await trainedAt(december(day));
      }
      final week = (await load()).regularity.weeks.first;
      expect(
        (week.monday, week.isDone, week.plannedSessions, week.mark),
        (DateTime(2026, 12, 7), false, 4, CalendarMark.notDone),
      );
    });

    test('E06-REQ-35.2 the current week done without its planned_weeks row still adds to the streak', () async {
      await startBlock(db, '2026-12-07');
      await plan('2026-12-14', 2);
      await trainedAt(december(15));
      await trainedAt(december(16));
      for (final at in [
        DateTime(2026, 12, 21, 8),
        DateTime(2026, 12, 21, 18),
        december(22),
        DateTime(2026, 12, 23, 7),
      ]) {
        await trainedAt(at);
      }
      final regularity = (await load()).regularity;
      expect(regularity.current!.isDone, isTrue, reason: '4 de 4 séances, les séances prévues de Today');
      expect((regularity.streak, regularity.best), (2, 2));
    });

    test('E06-REQ-36.2 a skipped deload, without row nor workout, is still labelled Deload', () async {
      await startBlock(db, '2026-11-09', deload: '2026-11-30');
      await startBlock(db, '2026-12-07');
      await trainedAt(DateTime(2026, 11, 24, 18));
      await trainedAt(december(8));
      final weeks = (await load()).regularity.weeks;
      expect(
        [for (final w in weeks) (w.monday.day, w.isDeload, w.sessions.length)],
        [(23, false, 1), (30, true, 0), (7, false, 1), (14, false, 0), (21, false, 0)],
      );
    });

    test('E06-REQ-32.5 the current week between two blocks: no block number, No block on the week', () async {
      // Le bloc repris de la PWA finit au deload du 7 décembre ; le suivant, enregistré, commence le 28 : entre les deux,
      // aucun bloc (E06-REQ-71).
      await startBlock(db, '2026-11-09', deload: '2026-12-07');
      await startBlock(db, '2026-12-28');
      await trainedAt(december(22));
      final overview = await load();
      expect(overview.blockNumber, isNull);
      expect(overview.regularity.current!.hasBlock, isFalse);
    });

    test('nothing logged: no workouts, the current week alone', () async {
      final overview = await load();
      expect(overview.hasWorkouts, isFalse);
      expect([for (final w in overview.regularity.weeks) w.monday], [DateTime(2026, 12, 21)]);
      expect((overview.regularity.streak, overview.regularity.best), (0, 0));
    });

    test('E06-REQ-32.7, 32.11 the sessions of the PWA weeks, until the banner is read', () async {
      await plan('2026-11-30', 4, isAssumed: true);
      await plan('2026-12-07', 4, isAssumed: true);
      for (final at in [DateTime(2026, 12, 1, 18), december(8), december(10)]) {
        await trainedAt(at);
      }
      await trainedAt(december(22));
      final history = (await load()).importedHistory!;
      expect((history.workouts, history.first, history.last), (3, DateTime(2026, 12, 1, 18), december(10)));
      okValue(await ExplanationRepository(db).markSeen(Explanation.historyIn));
      expect((await load()).importedHistory, isNull);
    });
  });

  test('an unreadable base is an error, not an empty week', () async {
    await db.customStatement('DROP TABLE blocks');
    expect(await progress.load(), isA<Error<ProgressOverview>>());
  });
}
