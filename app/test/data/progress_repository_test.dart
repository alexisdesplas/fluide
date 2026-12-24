// Progress lu dans la base (E06, stories 2 et 6) : l'objectif de chaque semaine du bloc, les exercices, leur ordre et ce
// qui n'y entre pas ; la série, le calendrier, le numéro du bloc et l'historique repris. Bloc commencé le lundi 7 décembre 2026 : le mercredi 23 est en semaine 3.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/physique_reader.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart' show profileRow;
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

  group('E06, story 9 muscles', () {
    const raise = 'elevation-laterale-avec-halteres', crunch = 'crunchs-abdominaux';
    Future<void> setMuscle(Muscle m, MuscleStatus status, int target) => db
        .into(db.muscleSettings)
        .insertOnConflictUpdate(
          MuscleSettingsCompanion.insert(muscle: m, status: status, targetSets: target, goal: TrainingGoal.hypertrophy),
        );
    List<DoneLift> lifts(String id, int sets) => [DoneLift(id, List.filled(sets, (10, 12)))];

    test('E06-REQ-54.4 at equal status, the lowest share done first; an equal share keeps the order of the muscles, '
        'whatever the sets missing', () {
      MuscleGap gap(Muscle m, int done, int target) => MuscleGap(muscle: m, target: target, done: done);
      final muscles = muscleOverviews(
        // L'ordre de Today, qui départage par les séries manquantes : 2 sur 12 avant 1 sur 6.
        gaps: [gap(Muscle.glutes, 2, 12), gap(Muscle.biceps, 1, 6), gap(Muscle.chest, 3, 8), gap(Muscle.back, 3, 8)],
        weeks: const {},
        statuses: {
          for (final m in [Muscle.glutes, Muscle.biceps, Muscle.chest, Muscle.back]) m: MuscleStatus.maintain,
        },
      );
      expect(
        [
          for (final m in muscles)
            if (m.gap != null) m.muscle,
        ],
        [Muscle.biceps, Muscle.glutes, Muscle.chest, Muscle.back],
      );
    });

    test('E06-REQ-54.4 the order of 15.1 (Dec 23, illustrative): abs and shoulders, then by share done', () {
      const weak = {Muscle.shoulders, Muscle.abs};
      final week = {
        Muscle.shoulders: (7, 18),
        Muscle.abs: (4, 16),
        Muscle.chest: (3, 8),
        Muscle.back: (3, 8),
        Muscle.quads: (2, 6),
        Muscle.biceps: (1, 6),
        Muscle.triceps: (1, 6),
        Muscle.hamstrings: (1, 6),
        Muscle.glutes: (1, 4),
        Muscle.calves: (0, 4),
      };
      final muscles = muscleOverviews(
        gaps: muscleGaps(
          targets: {for (final MapEntry(:key, :value) in week.entries) key: value.$2},
          done: {for (final MapEntry(:key, :value) in week.entries) key: value.$1},
        ),
        weeks: const {},
        statuses: {for (final m in week.keys) m: weak.contains(m) ? MuscleStatus.weakPoint : MuscleStatus.maintain},
      );
      expect(
        [
          for (final m in muscles)
            if (m.gap case final gap?) '${m.muscle.key} ${gap.done}/${gap.target}',
        ],
        [
          'abs 4/16',
          'shoulders 7/18',
          'calves 0/4',
          'biceps 1/6',
          'triceps 1/6',
          'hamstrings 1/6',
          'glutes 1/4',
          'quads 2/6',
          'chest 3/8',
          'back 3/8',
        ],
      );
    });

    test('E06-REQ-12.2, 54.3 weak points first, then progress, then maintain; at equal status the most behind first; '
        'muscles without a target last', () async {
      await setMuscle(Muscle.shoulders, MuscleStatus.weakPoint, 18);
      await setMuscle(Muscle.abs, MuscleStatus.weakPoint, 16);
      await setMuscle(Muscle.back, MuscleStatus.maintain, 8);
      await insertLifts(db, december(22), [
        ...lifts(raise, 7),
        ...lifts(crunch, 4),
        ...lifts(pullUp, 3),
        ...lifts(bench, 3),
        ...lifts(barbellCurl, 2),
      ]);
      final overview = await load();
      expect(
        [for (final m in overview.muscles) (m.muscle, m.status, m.gap?.done, m.gap?.target)],
        [
          // 4 sur 16 (75 % à faire) avant 7 sur 18 (61 %).
          (Muscle.abs, MuscleStatus.weakPoint, 4, 16),
          (Muscle.shoulders, MuscleStatus.weakPoint, 7, 18),
          // À faire progresser, le plus en retard d'abord : rien sur 6, puis 3 sur 6.
          (Muscle.quads, MuscleStatus.progress, 0, 6),
          (Muscle.hamstrings, MuscleStatus.progress, 0, 6),
          (Muscle.chest, MuscleStatus.progress, 3, 6),
          (Muscle.back, MuscleStatus.maintain, 3, 8),
          // Sans cible : dans l'ordre des muscles.
          (Muscle.biceps, null, null, null),
          (Muscle.triceps, null, null, null),
          (Muscle.glutes, null, null, null),
          (Muscle.calves, null, null, null),
        ],
      );
      // La semaine en cours, la même que Today (AD-16) ; les séries de la semaine, le même compteur.
      final today = okValue(await WeekRepository(db, catalogue, now: clock.now).load());
      for (final gap in today.gaps) {
        final muscle = overview.muscleOf(gap.muscle)!;
        expect((muscle.gap!.done, muscle.gap!.target), (gap.done, gap.target), reason: '${gap.muscle}');
        expect(muscle.weeks.lastOrNull?.sets ?? 0, gap.done, reason: '${gap.muscle}');
      }
      expect(overview.muscleOf(Muscle.shoulders)!.targetSets, 18);
      expect(overview.muscleOf(Muscle.biceps)!.setsThisWeek, 2);
      expect(overview.muscleOf(Muscle.warmup), isNull);
    });

    test('E06-REQ-53.3, 48.6, 57.4 every week of the history in raw sets: empty weeks at 0, the deload marked, every '
        'program and the PWA counted, the running workout and secondary muscles left out', () async {
      await setMuscle(Muscle.shoulders, MuscleStatus.weakPoint, 18);
      // Bloc du 9 novembre : 4 semaines, puis le deload du 7 décembre ; le 14, un nouveau bloc.
      await startBlock(db, '2026-11-09');
      await insertLifts(db, DateTime(2026, 11, 10, 18), lifts(raise, 6), programId: 'a');
      await insertLifts(db, DateTime(2026, 11, 17, 18), lifts(raise, 4), programId: 'b');
      await insertDone(db, DateTime(2026, 11, 19, 18), [
        (exercise: raise, circuit: null, format: ExerciseFormat.series, sets: 6),
      ]);
      await insertLifts(db, DateTime(2026, 12, 1, 18), lifts(raise, 10));
      await insertLifts(db, december(8), lifts(raise, 15), isDeload: true);
      await insertLifts(db, december(15), lifts(raise, 20));
      await insertLifts(db, december(22), [...lifts(raise, 7), ...lifts(bench, 8)]);
      await insertLifts(db, december(23, 9), lifts(raise, 5), isRunning: true);
      final overview = await load();
      final shoulders = overview.muscleOf(Muscle.shoulders)!;
      expect(
        [for (final w in shoulders.weeks) (w.monday, w.sets, w.isDeload, w.isCurrent)],
        [
          (DateTime(2026, 11, 9), 6, false, false),
          (DateTime(2026, 11, 16), 10, false, false),
          (DateTime(2026, 11, 23), 0, false, false),
          (DateTime(2026, 11, 30), 10, false, false),
          (DateTime(2026, 12, 7), 15, true, false),
          (DateTime(2026, 12, 14), 20, false, false),
          (DateTime(2026, 12, 21), 7, false, true),
        ],
      );
      expect(shoulders.pastWeeks, hasLength(6));
      expect((shoulders.gap!.done, shoulders.gap!.target, shoulders.setsThisWeek), (7, 18, 7));
      // Le développé couché compte pour les pecs seuls.
      expect([for (final w in overview.muscleOf(Muscle.chest)!.weeks) w.sets], [8]);
      expect(overview.muscleOf(Muscle.triceps)!.weeks, isEmpty);
    });

    test('E06-REQ-53.2 a deload week: the target halved, this week marked', () async {
      await setMuscle(Muscle.shoulders, MuscleStatus.weakPoint, 18);
      await startBlock(db, '2026-11-23');
      await insertLifts(db, december(22), lifts(raise, 4), isDeload: true);
      final shoulders = (await load()).muscleOf(Muscle.shoulders)!;
      expect((shoulders.gap!.done, shoulders.gap!.target), (4, 9));
      expect(shoulders.weeks.single.isDeload, isTrue);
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

  group('E06, story 10 the target physique, read as the load refusal reads it (INV-8)', () {
    const barbellRow = 'rowing-barre-buste-penche', legPress = 'presse-a-cuisses';

    Future<void> setPhysique(PhysiqueTarget physique) =>
        db.into(db.profiles).insertOnConflictUpdate(profileRow(GlobalGoal.muscleGain, physique, clock.current));

    /// Développé 60 × 10 (pecs 80), rowing 51 × 10 (dos 68 : 0,85), curl 20 × 10 (bras 26,7 : 0,33), squat 75 × 10
    /// (jambes 100 : 1,25), le mardi 22 décembre.
    Future<void> allFour() => insertLifts(db, december(22), const [
      DoneLift(bench, [(60, 10), (55, 10)]),
      DoneLift(barbellRow, [(51, 10)]),
      DoneLift(barbellCurl, [(20, 10)]),
      DoneLift(squat, [(75, 10)]),
    ]);

    (MuscleGroup, PhysiqueState, double?, double?, RatioBand?) summary(GroupRatio r) =>
        (r.group, r.state, r.ratio == null ? null : (r.ratio! * 1000).round() / 1000, r.target, r.band);

    test(
      'E06-REQ-67.1, 67.2 Boxer, bench, row, curl and squat in the 8 weeks: back on, arms below, legs above',
      () async {
        await setPhysique(PhysiqueTarget.boxer);
        await allFour();
        final overview = await load();
        expect(overview.physique, PhysiqueTarget.boxer);
        expect(
          [for (final r in overview.physiqueRatios) summary(r)],
          [
            (MuscleGroup.back, PhysiqueState.ratio, 0.85, 0.85, RatioBand.within),
            (MuscleGroup.arms, PhysiqueState.ratio, 0.333, 0.45, RatioBand.below),
            (MuscleGroup.legs, PhysiqueState.ratio, 1.25, 1.1, RatioBand.above),
          ],
        );
      },
    );

    test('E06-REQ-67.3 the loads of Progress are those the end of a workout reads at the same date', () async {
      await setPhysique(PhysiqueTarget.boxer);
      await allFour();
      // Une séance encore en cours n'est pas finie : ni Progress ni le refus de charge ne la lisent.
      await insertLifts(db, december(23, 8), const [
        DoneLift(bench, [(120, 10)]),
      ], isRunning: true);
      final overview = await load();
      final refusal = await readPhysiqueAt(db, catalogue, clock.current);
      expect(overview.physiqueLoads, refusal.loads);
      expect(overview.physiqueRatios, physiqueRatios(refusal.target, refusal.loads));
      expect(
        {for (final MapEntry(:key, :value) in overview.physiqueLoads.entries) key: value.toStringAsFixed(2)},
        {MuscleGroup.chest: '80.00', MuscleGroup.back: '68.00', MuscleGroup.arms: '26.67', MuscleGroup.legs: '100.00'},
      );
    });

    test('E06-REQ-67.6 no profile (a program taken from an import): every group noPhysique', () async {
      await allFour();
      final overview = await load();
      expect(overview.physique, isNull);
      expect(overview.physiqueRatios.map((r) => r.state), everyElement(PhysiqueState.noPhysique));
      expect(overview.physiqueRatios, hasLength(3));
    });

    test('E06-REQ-67.4 the only bench press is 9 weeks old: every group noChest', () async {
      await setPhysique(PhysiqueTarget.boxer);
      await insertLifts(db, DateTime(2026, 10, 21, 18), const [
        DoneLift(bench, [(60, 10)]),
      ]);
      await insertLifts(db, december(22), const [
        DoneLift(barbellRow, [(51, 10)]),
        DoneLift(squat, [(75, 10)]),
      ]);
      final ratios = (await load()).physiqueRatios;
      expect(
        [for (final r in ratios) (r.group, r.state, r.target)],
        [
          (MuscleGroup.back, PhysiqueState.noChest, 0.85),
          (MuscleGroup.arms, PhysiqueState.noChest, 0.45),
          (MuscleGroup.legs, PhysiqueState.noChest, 1.1),
        ],
      );
    });

    test('E06-REQ-67.5 bench, row and curl but no squat, leg press or hack squat: legs noGroup, the others keep their '
        'ratio; a leg press alone gives legs theirs', () async {
      await setPhysique(PhysiqueTarget.boxer);
      await insertLifts(db, december(22), const [
        DoneLift(bench, [(60, 10)]),
        DoneLift(barbellRow, [(51, 10)]),
        DoneLift(barbellCurl, [(27, 10)]),
      ]);
      expect(
        [for (final r in (await load()).physiqueRatios) summary(r)],
        [
          (MuscleGroup.back, PhysiqueState.ratio, 0.85, 0.85, RatioBand.within),
          (MuscleGroup.arms, PhysiqueState.ratio, 0.45, 0.45, RatioBand.within),
          (MuscleGroup.legs, PhysiqueState.noGroup, null, 1.1, null),
        ],
      );
      // Presse 150 × 10 : 200 × 0,6 = 120, soit 1,5.
      await insertLifts(db, december(23, 8), const [
        DoneLift(legPress, [(150, 10)]),
      ]);
      expect(summary((await load()).physiqueRatios.last), (
        MuscleGroup.legs,
        PhysiqueState.ratio,
        1.5,
        1.1,
        RatioBand.above,
      ));
    });

    test('a target physique chosen is seen without reopening', () async {
      await allFour();
      final seen = progress.watch().map((r) => okValue(r).physique);
      final expectation = expectLater(seen, emitsThrough(PhysiqueTarget.swimmer));
      await pumpEventQueue();
      await setPhysique(PhysiqueTarget.swimmer);
      await expectation;
    });
  });

  test('an unreadable base is an error, not an empty week', () async {
    await db.customStatement('DROP TABLE blocks');
    expect(await progress.load(), isA<Error<ProgressOverview>>());
  });
}
