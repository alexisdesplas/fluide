// Progress lu dans la base (E06, story 2) : l'objectif de chaque semaine du bloc, les exercices, leur ordre et ce qui
// n'y entre pas. Bloc commencé le lundi 7 décembre 2026 : le mercredi 23 est en semaine 3.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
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
    for (final w in o.blockWeeks) (w.week, w.stage, w.goal == null ? null : goalPercent(w.goal!)),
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
        (2, BlockWeekStage.done, 13),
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
    test(
      'two focus lifts and ten lifts done: both first, in the order they were chosen, then the latest done',
      () async {
        await seedSixWeeks(db);
        final overview = await load();
        expect([for (final l in overview.focusLifts) l.exerciseId], [bench, pullUp]);
        expect([for (final l in overview.otherLifts) l.exerciseId], otherLifts);
        expect(overview.focusLiftsGoingUp, 2);
        expect(overview.liftOf(bench)!.progress!.weeks, hasLength(6));
      },
    );

    test('E06-REQ-17.1 slow tempo and Tabata sets are not in it', () async {
      await seedSixWeeks(db);
      final latest = (await load()).liftOf(bench)!.progress!.latest;
      expect((latest.best.weightKg, latest.best.reps), (40, 8));
    });

    test('a focus lift never done is there, without progress; alone, there is nothing to open', () async {
      await chooseFocus(db, bench, 1);
      final overview = await load();
      expect((overview.focusLifts.single.progress, overview.hasLifts), (null, false));
    });

    test('the running workout, another equipment and an unknown exercise stay out', () async {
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
      expect([for (final l in overview.otherLifts) l.exerciseId], [bench]);
      expect(overview.otherLifts.single.progress!.latest.best.weightKg, 40);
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
      expect((lift.progress!.latest.isDeload, lift.hasProgressed), (true, true));
    });
  });

  test('a new choice of focus lift is seen without reopening', () async {
    await seedSixWeeks(db);
    final seen = progress.watch().map((r) => okValue(r).focusLifts.length);
    final expectation = expectLater(seen, emitsThrough(3));
    await pumpEventQueue();
    await chooseFocus(db, squat, 3);
    await expectation;
  });

  test('an unreadable base is an error, not an empty week', () async {
    await db.customStatement('DROP TABLE blocks');
    expect(await progress.load(), isA<Error<ProgressOverview>>());
  });
}
