// Les badges écrits et lus dans la base (E06, story 12) : le début du décompte, la mesure des badges de chaque semaine,
// le maintien de chaque bloc fini, et les 9 familles lues avec Progress. Décembre 2026 : le 21 est un lundi.

import 'package:drift/drift.dart' show OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/backup/backup_format.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/repositories/badge_repository.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/progress_fixtures.dart';
import '../fixtures/pwa_export.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  // Écrit avant la salle seule : les lieux rallumés, comme en 1.19.0 (E05-REQ-28).
  setUp(() => placesEnabled = true);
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

  Future<Badges> badges() async => okValue(await progress.load()).badges!;
  Future<void> openApp() => db.transaction(() => recordDueMeasures(db, catalogue, clock.now()));
  Future<void> since(String monday) => db
      .into(db.badgeSettings)
      .insertOnConflictUpdate(BadgeSettingsCompanion.insert(id: const Value(1), sinceWeek: monday));
  Future<PlannedWeek> weekRow(String monday) =>
      (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals(monday))).getSingle();
  Future<void> setStatus(Muscle muscle, MuscleStatus status) => (db.update(
    db.muscleSettings,
  )..where((m) => m.muscle.equalsValue(muscle))).write(MuscleSettingsCompanion(status: Value(status)));

  group('E06-REQ-66 putting the badges into service', () {
    test('66.1 the first opening starts the count on its Monday, once', () async {
      await openApp();
      expect(await readBadgesSince(db), DateTime(2026, 12, 21));
      clock.current = DateTime(2027, 1, 6);
      await openApp();
      expect(await readBadgesSince(db), DateTime(2026, 12, 21));
    });

    test('63.1 day 1, no workout since: the 9 families, Not yet', () async {
      await insertLifts(db, december(14), [DoneLift(bench, List.filled(6, (40, 8)))]);
      await openApp();
      final read = await badges();
      expect([for (final l in read.levels) l.family], BadgeFamily.values);
      expect([for (final l in read.levels) l.level], everyElement(0));
      expect(read.since, DateTime(2026, 12, 21));
    });

    test('66.2, 66.3 workouts before the Monday are ignored, those of the Monday count', () async {
      for (final day in [14, 15, 16, 17, 18]) {
        await insertLifts(db, december(day), [
          DoneLift(bench, const [(40, 8)]),
        ]);
      }
      await insertLifts(db, december(21, 7), [
        DoneLift(bench, const [(40, 8)]),
      ]);
      await insertLifts(db, december(22), [
        DoneLift(bench, const [(40, 8)]),
      ]);
      await insertLifts(db, december(23, 7), [
        DoneLift(bench, const [(40, 8)]),
      ]);
      await openApp();
      final workouts = (await badges()).of(BadgeFamily.workouts);
      expect((workouts.value, workouts.level, workouts.next), (3, 0, 5));
    });

    test('62.3 five workouts since the Monday: Workouts level 1', () async {
      await since('2026-12-14');
      for (final day in [14, 15, 16, 17, 18]) {
        await insertLifts(db, december(day), [
          DoneLift(bench, const [(40, 8)]),
        ]);
      }
      final workouts = (await badges()).of(BadgeFamily.workouts);
      expect((workouts.value, workouts.level, workouts.next), (5, 1, 15));
    });

    test('66.4 a full PWA reimport keeps the start, a restored backup keeps the earliest', () async {
      await since('2026-12-14');
      final imports = ImportRepository(db, catalogue, now: clock.now);
      final backup = okValue(await imports.exportBackup());
      expect(await imports.replaceAll(translatePwaExport(sampleExport(), catalogue).data), isA<Ok<void>>());
      expect(await readBadgesSince(db), DateTime(2026, 12, 14));

      await since('2026-12-21');
      final file = okValue(imports.readFile(backup));
      expect(await imports.replaceWith(file), isA<Ok<void>>());
      expect(await readBadgesSince(db), DateTime(2026, 12, 14), reason: 'la date la plus ancienne');

      await since('2026-12-07');
      expect(await imports.replaceWith(file), isA<Ok<void>>());
      expect(await readBadgesSince(db), DateTime(2026, 12, 7));
    });

    test('a backup from before the badges leaves the app start as it is', () async {
      await since('2026-12-21');
      final imports = ImportRepository(db, catalogue, now: clock.now);
      final tables = decodeBackup(
        decodeImportJson(okValue(await imports.exportBackup())),
        schema: db.schemaVersion,
        migrations: const {},
      )..remove('badge_settings');
      final file = okValue(imports.readFile(encodeBackup(schema: 16, exportedAt: DateTime.utc(2026), tables: tables)));
      expect(await imports.replaceWith(file), isA<Ok<void>>());
      expect(await readBadgesSince(db), DateTime(2026, 12, 21));
    });
  });

  group('E06-REQ-43.7, 43.15 the badge measure of each week', () {
    // La semaine en cours a ses séances prévues, comme Today les écrit.
    setUp(
      () => db.into(db.plannedWeeks).insert(PlannedWeeksCompanion.insert(weekStart: '2026-12-21', plannedSessions: 4)),
    );
    test('a weak point at 90 % of its target in guarded volume is reached; below, not', () async {
      await setStatus(Muscle.chest, MuscleStatus.weakPoint);
      await openApp();
      // 6 séries visées : 5 font 83 %, 6 font 100 %.
      await insertLifts(db, december(22), [DoneLift(bench, List.filled(5, (40, 8)))]);
      await openApp();
      expect((await weekRow('2026-12-21')).weakSpotReached, isFalse);
      await insertLifts(db, december(23, 7), [
        DoneLift(bench, const [(40, 8)]),
      ]);
      await openApp();
      expect((await weekRow('2026-12-21')).weakSpotReached, isTrue);
    });

    test('65.2 twelve sets in one workout count as ten', () async {
      await (db.update(db.muscleSettings)..where((m) => m.muscle.equalsValue(Muscle.chest))).write(
        const MuscleSettingsCompanion(status: Value(MuscleStatus.weakPoint), targetSets: Value(12)),
      );
      await openApp();
      await insertLifts(db, december(22), [DoneLift(bench, List.filled(12, (40, 8)))]);
      await openApp();
      expect((await weekRow('2026-12-21')).weakSpotReached, isFalse, reason: '10 sur 12 : 83 %');
    });

    test('D18 a week before the start gets no badge measure', () async {
      await since('2026-12-21');
      await setStatus(Muscle.chest, MuscleStatus.weakPoint);
      await insertLifts(db, december(15), [DoneLift(bench, List.filled(6, (40, 8)))]);
      await db.into(db.plannedWeeks).insert(PlannedWeeksCompanion.insert(weekStart: '2026-12-14', plannedSessions: 4));
      await recordWeekMeasure(db, catalogue, december(15));
      final row = await weekRow('2026-12-14');
      expect((row.isComplete, row.weakSpotReached, row.physiqueInBand), (false, null, null));
    });

    test('without a physique target there is nothing to measure for Physique', () async {
      await openApp();
      await insertLifts(db, december(22), [
        DoneLift(bench, const [(40, 8)]),
      ]);
      await openApp();
      expect((await weekRow('2026-12-21')).physiqueInBand, isNull);
    });
  });

  group('E06-REQ-76.6, 76.8 an interrupted block is not a block', () {
    // Bloc du 2/11 interrompu : la semaine du 16/11 n'est pas faite. Bloc du 23/11 complet, deload le 21/12, fait : un
    // bloc compte quand son deload est fait (W5).
    setUp(() async {
      await since('2026-11-02');
      await startBlock(db, '2026-11-02');
      await markWeeksDone(db, const [
        '2026-11-02',
        '2026-11-09',
        '2026-11-23',
        '2026-11-30',
        '2026-12-07',
        '2026-12-14',
        '2026-12-21',
      ]);
      for (final day in [december(23), december(30)]) {
        clock.current = day;
        await db.transaction(() => settleEarnedBlocks(db, day));
      }
      await openApp();
    });
    Future<List<(String, String?)>> rows() async => [
      for (final b in await (db.select(db.blocks)..orderBy([(b) => OrderingTerm(expression: b.startWeek)])).get())
        (b.startWeek, b.deloadWeek),
    ];

    test('76.6 Blocks counts one block, the one that reached its deload; a single review, on its 4 weeks', () async {
      expect(await rows(), [('2026-11-02', null), ('2026-11-23', '2026-12-21'), ('2026-12-28', null)]);
      expect((await badges()).of(BadgeFamily.blocks).value, 1);
      final blocks = await readTrainingBlocks(db);
      final deloads = [
        for (var w = 0; w < 9; w++)
          if (blockAt(blocks, DateTime(2026, 11, 2 + 7 * w)) case final p? when p.isDeload) (p.start, p.weeksDone),
      ];
      expect(deloads, [(DateTime(2026, 11, 23), 4)]);
      expect(okValue(await progress.load()).blockNumber, 2, reason: 'le bloc du 23/11, puis celui en cours');
    });

    test('76.8 a workout deleted in the finished block: the block, its deload and the Blocks badge stay', () async {
      okValue(await WorkoutRepository(db, catalogue, now: clock.now).deletePastWorkout('done-2026-12-07T09:00:00.000'));
      expect(await rows(), [('2026-11-02', null), ('2026-11-23', '2026-12-21'), ('2026-12-28', null)]);
      expect((await badges()).of(BadgeFamily.blocks).value, 1);
      expect((await readBlock(db, december(23)))!.isDeload, isTrue);
    });
  });

  group('E06-REQ-43.16, 43.17 Maintain, measured at the end of the deload', () {
    // Bloc du 23/11 : 4 semaines, deload le 21/12 ; lu le mercredi 30 décembre.
    setUp(() async {
      await since('2026-11-23');
      await startBlock(db, '2026-11-23');
      await setStatus(Muscle.back, MuscleStatus.maintain);
      clock.current = december(30);
    });
    Future<bool?> held() async => (await (db.select(
      db.blockResults,
    )..where((r) => r.startWeek.equals('2026-11-23'))).getSingleOrNull())?.isMaintainHeld;

    test('the row holding over the block: held, and the Maintain badge reaches level 1', () async {
      await insertLifts(db, DateTime(2026, 11, 24), [
        DoneLift(row, const [(50, 10), (50, 10)]),
      ]);
      await insertLifts(db, december(15), [
        DoneLift(row, const [(50, 10), (50, 10)]),
      ]);
      // Le deload est fait : ses 4 séances.
      await db.into(db.plannedWeeks).insert(PlannedWeeksCompanion.insert(weekStart: '2026-12-21', plannedSessions: 1));
      await insertLifts(db, december(22), [
        DoneLift(bench, const [(20, 10)]),
      ], isDeload: true);
      await openApp();
      expect(await held(), isTrue);
      final read = await badges();
      expect((read.of(BadgeFamily.blocks).level, read.of(BadgeFamily.maintain).level), (1, 1));
    });

    test('a row going down: not held', () async {
      await insertLifts(db, DateTime(2026, 11, 24), [
        DoneLift(row, const [(50, 10)]),
      ]);
      await insertLifts(db, december(15), [
        DoneLift(row, const [(40, 8)]),
      ]);
      await openApp();
      expect(await held(), isFalse);
    });

    test('no back exercise measured in the block: the block does not count', () async {
      await insertLifts(db, DateTime(2026, 11, 24), [
        DoneLift(bench, const [(50, 10)]),
      ]);
      await insertLifts(db, december(15), [
        DoneLift(bench, const [(50, 10)]),
      ]);
      await openApp();
      expect(await db.select(db.blockResults).get(), hasLength(1));
      expect(await held(), isNull);
    });

    test('43.9 a workout of the finished block corrected: the block is measured again', () async {
      await insertLifts(db, DateTime(2026, 11, 24), [
        DoneLift(row, const [(50, 10)]),
      ]);
      await insertLifts(db, december(15), [
        DoneLift(row, const [(50, 10)]),
      ]);
      await openApp();
      expect(await held(), isTrue);
      await (db.update(db.workoutSets)..where((s) => s.entryId.isIn(['lifts-${december(15).toIso8601String()}-0'])))
          .write(const WorkoutSetsCompanion(weightKg: Value(40), reps: Value(8)));
      await openApp();
      expect(await held(), isTrue, reason: 'mesuré une fois : rien ne le remesure sans correction');
      await recordBlockResults(db, catalogue, clock.now(), changed: [december(15)]);
      expect(await held(), isFalse);
    });
  });

  test('E06-REQ-65.3 a record beaten only at RPE 10 is not counted, the next one is', () async {
    await since('2026-12-21');
    await insertLifts(db, december(14), [
      DoneLift(bench, const [(40, 8)]),
    ]);
    await insertLifts(db, december(21, 7), [
      DoneLift(bench, const [(45, 8)], rpe: 10),
    ]);
    expect((await badges()).of(BadgeFamily.records).value, 0);
    await insertLifts(db, december(23, 7), [
      DoneLift(bench, const [(50, 8)], rpe: 8),
    ]);
    expect((await badges()).of(BadgeFamily.records).value, 1);
  });

  test('E06-REQ-61.2 Variety counts place × format pairs since the start', () async {
    await since('2026-12-21');
    await insertLifts(db, december(21, 7), [
      DoneLift(bench, const [(40, 8)]),
    ]);
    await insertLifts(db, december(22), [
      DoneLift(bench, const [(20, 10)], format: ExerciseFormat.tabata),
      DoneLift(bench, const [(20, 10)], format: ExerciseFormat.emom),
    ]);
    expect((await badges()).of(BadgeFamily.variety).value, 3);
  });
}
