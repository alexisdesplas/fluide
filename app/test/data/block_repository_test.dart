// Les blocs en base (E06, stories 1 et 17) : départ à la mise en place, deload au lancement et à la fin d'une séance,
// bloc mérité sur les semaines faites. Décembre 2026 : le 21 est un lundi ; un bloc commencé le 23 a son deload la semaine du 18 janvier 2027.

import 'package:drift/drift.dart' show ComparableExpr, OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/week_overview.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart' show adoptionFor;
import '../fixtures/pwa_export.dart' show fullExport;
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

final _deloadDay = DateTime(2027, 1, 20, 18);

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late BlockRepository blocks;
  late WorkoutRepository workouts;
  late WeekRepository weeks;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(23));
    blocks = BlockRepository(db, catalogue, now: clock.now);
    workouts = WorkoutRepository(db, catalogue, now: clock.now);
    weeks = WeekRepository(db, catalogue, now: clock.now);
  });
  tearDown(() => db.close());

  Future<List<(String, String?)>> stored() async => [
    for (final b in await (db.select(db.blocks)..orderBy([(b) => OrderingTerm(expression: b.startWeek)])).get())
      (b.startWeek, b.deloadWeek),
  ];

  /// « Week n » ou « deload » au jour de l'horloge.
  Future<String> position() async => switch (await readBlock(db, clock.current)) {
    null => 'none',
    final b => b.isDeload ? 'deload' : 'week ${b.week}',
  };

  Future<WeekOverview> week() async => okValue(await weeks.load());
  Future<List<TemplateItem>> templateItems() => db.select(db.templateItems).get();

  /// [sets] séries notées sur chaque exercice en séries, puis la fin.
  Future<FinishedWorkout> finishAll({double weight = 40, int reps = 10, int? sets}) async {
    for (final e in (await active(workouts)).entries) {
      if (e.format != ExerciseFormat.series) continue;
      for (var i = 0; i < (sets ?? e.plannedSets ?? defaultPlannedSets); i++) {
        okValue(await workouts.noteSet(entryId: e.id, weightKg: weight, reps: reps, rpe: 7));
      }
    }
    return okValue(await workouts.finish());
  }

  group('E06-REQ-02 the first block', () {
    test('02.1, 03.1 a program set up on a Wednesday: week 1 now, week 2 on Monday', () async {
      okValue(await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue, now: december(23))));
      expect(await stored(), [('2026-12-21', null)]);
      expect(await position(), 'week 1');
      clock.current = december(28, 0);
      expect(await position(), 'week 2');
    });

    test('a program generated again keeps the block', () async {
      final programs = ProgramRepository(db, catalogue);
      okValue(await programs.adoptProgram(adoptionFor(catalogue, now: december(23))));
      clock.current = DateTime(2027, 1, 6);
      okValue(await programs.adoptProgram(adoptionFor(catalogue, now: clock.current)));
      expect(await stored(), [('2026-12-21', null)]);
      expect(await position(), 'week 3');
    });

    test('importing the PWA starts one, the week of the import', () async {
      final import = ImportRepository(db, catalogue, now: clock.now);
      okValue(await import.replaceAll(translatePwaExport(fullExport(), catalogue).data));
      expect(await stored(), [('2026-12-21', null)]);
    });

    test('INV-1 a base from before the blocks gets its own at the opening, once; without a program, none', () async {
      okValue(await blocks.ensureStarted());
      expect(await stored(), isEmpty);
      await seedWeek(db);
      expect((await week()).block, isNull);
      okValue(await blocks.ensureStarted());
      clock.current = december(27);
      okValue(await blocks.ensureStarted());
      expect(await stored(), [('2026-12-21', null)]);
    });
  });

  group('E06-REQ-05 to 09 a deload week', () {
    setUp(() async {
      await seedProgram(db);
      okValue(await blocks.ensureStarted());
      // Ses 4 semaines faites : le bloc est arrivé à son deload, sa ligne est acquise (E06-REQ-76.3).
      await db.update(db.blocks).write(const BlocksCompanion(deloadWeek: Value('2027-01-18')));
      clock.current = _deloadDay;
    });

    test('01.1, 05.1, 09.1 week 5: half the sets at the same loads, the template untouched', () async {
      final before = await templateItems();
      okValue(await workouts.launch(upperId));
      expect((await db.select(db.sessions).getSingle()).isDeload, isTrue);
      expect(
        [for (final e in (await active(workouts)).entries) (e.plannedSets, e.plannedWeightKg, e.repsMin, e.repsMax)],
        [(2, 60, 6, 10), (1, lbsToKg(75), 10, 15), (2, 0, 6, 10)],
      );
      expect(await templateItems(), before);
    });

    test('06.1 EMOM 10, Tabata 10, AMRAP 10 min: 5, 5 and 5 min; intervals and loads unchanged', () async {
      await seedFormats(db);
      okValue(await workouts.launch(formatsId));
      final entries = (await active(workouts)).entries;
      expect(
        [for (final e in entries) (e.format, e.rounds, e.timeSeconds)],
        [
          (ExerciseFormat.emom, 5, null),
          (ExerciseFormat.tabata, 5, null),
          (ExerciseFormat.amrap, null, 300),
          (ExerciseFormat.amrap, null, 300),
        ],
      );
      expect((entries[0].everySeconds, entries[0].plannedWeightKg), (60, 20));
      expect((entries[1].workSeconds, entries[1].offSeconds), (30, 30));
    });

    test('06.1 AMRAP whose time comes from its sets: 12 min, then 6, whatever is kept in the template', () async {
      await seedAmrap(db);
      okValue(await workouts.launch(amrapId));
      final w = await active(workouts);
      expect([for (final e in w.entries.take(3)) (e.plannedSets, e.timeSeconds)], [(2, 360), (2, 360), (2, 360)]);
      expect({for (final i in await templateItems()) i.timeSeconds}..remove(240), {null});
    });

    test('06.1 rounds kept only on the circuit, or nowhere: worked out, then halved', () async {
      await seedDefaults(db);
      okValue(await workouts.launch('t-default'));
      expect(
        [for (final e in (await active(workouts)).entries) (e.format, e.rounds, e.plannedSets)],
        [
          (ExerciseFormat.tabata, 5, null),
          (ExerciseFormat.emom, 5, null),
          (ExerciseFormat.tabata, 4, null),
          (ExerciseFormat.series, null, 2),
        ],
      );
    });

    test('07.1 top of the range reached: load, reps and RPE of the template unchanged, and announced so', () async {
      await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
        const TemplateItemsCompanion(referenceReps: Value(8), referenceRpe: Value(9)),
      );
      final before = await templateItems();
      okValue(await workouts.launch(upperId));
      final finished = await finishAll(weight: 60, reps: 10);
      expect(await templateItems(), before);
      final first = finished.entries.first;
      expect((finished.nextLoads[first.id]!.weightKg, finished.nextLoads[first.id]!.reps), (60, 8));
      expect(finished.nextLoads, hasLength(3));
    });

    test('E02-REQ-73.1 a deload finished with exercises left: they come back as not started', () async {
      okValue(await workouts.launch(upperId));
      expect((await db.select(db.sessions).getSingle()).isDeload, isTrue);
      final entries = (await active(workouts)).entries;
      okValue(await workouts.noteSet(entryId: entries.first.id, weightKg: 60, reps: 10));
      final finished = okValue(await workouts.finish());
      expect(finished.entries.map((e) => e.exerciseId), [bench]);
      expect(finished.notStarted.map((e) => e.exerciseId), [cableCrunch, pullUp]);
    });

    test('07.1 the same workout out of a deload does progress', () async {
      clock.current = december(23);
      okValue(await workouts.launch(upperId));
      await finishAll(weight: 60, reps: 10);
      final bench = (await templateItems()).firstWhere((i) => i.id == 'u1');
      expect(bench.referenceWeightKg, greaterThan(60));
      expect(bench.referenceRpe, 7);
    });

    test('07.1 an EMOM and an AMRAP done in a deload aim for the same as before', () async {
      await seedFormats(db);
      await seedAmrap(db);
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.isIn(['k0', 'k1', 'k2']))).write(const TemplateItemsCompanion(rounds: Value(6)));
      final before = await templateItems();

      okValue(await workouts.launch(formatsId));
      final emom = (await active(workouts)).entries.first;
      okValue(await workouts.startClock(emom.id, weightKg: 20, reps: 5));
      clock.advance(const Duration(minutes: 5, seconds: 1));
      okValue(await workouts.noteRounds(emom.id, upTo: 5, weightKg: 20, reps: 5));
      final intervals = okValue(await workouts.finish());
      expect(intervals.nextRoundReps, {emom.id: 5});

      okValue(await workouts.launch(amrapId));
      final circuit = (await active(workouts)).entries.first;
      expect(circuit.rounds, 3, reason: 'tours visés divisés avec la durée');
      okValue(await workouts.startAmrap(circuit.id));
      for (var i = 0; i < 12; i++) {
        final member = (await active(workouts)).entries[i % 3];
        okValue(await workouts.noteAmrapSet(member.id, weightKg: 20, reps: 10));
      }
      final amrap = okValue(await workouts.finish());
      expect(amrap.nextAmraps, {for (final e in amrap.entries) e.id: (rounds: 6, weightKg: 16.0)});
      expect(await templateItems(), before);
    });

    test('07.1, INV-9 a replacement kept in the template still replaces, without the RPE of the deload', () async {
      okValue(await workouts.launch(upperId));
      final first = (await active(workouts)).entries.first;
      okValue(await workouts.replaceExercise(first.id, row, SwapReason.preferred));
      await finishAll(weight: 40, reps: 10);
      final item = (await templateItems()).firstWhere((i) => i.id == 'u1');
      expect((item.exerciseId, item.sets, item.referenceRpe), (row, 3, null));
    });

    test('09.1, 10.1 a workout started in the deload stays one the next Monday; the next one is week 1', () async {
      clock.current = DateTime(2027, 1, 24, 23, 50);
      okValue(await workouts.launch(upperId));
      final before = await templateItems();
      clock.current = DateTime(2027, 1, 25, 0, 30);
      expect(await position(), 'week 1');
      await finishAll(weight: 60, reps: 10);
      expect(await templateItems(), before);
      okValue(await workouts.launch(upperId));
      final session = await (db.select(db.sessions)..where((s) => s.endedAt.isNull())).getSingle();
      expect(session.isDeload, isFalse);
      expect((await active(workouts)).entries.first.plannedSets, 3);
      expect(await stored(), [
        ('2026-12-21', '2027-01-18'),
        ('2027-01-25', null),
      ], reason: 'le bloc suivant (E06-REQ-76.4)');
    });
  });

  group('E06-REQ-08 the week in a deload', () {
    setUp(() async {
      await seedWeek(db);
      await seedWeekFormats(db);
      await (db.update(
        db.muscleSettings,
      )..where((m) => m.muscle.equalsValue(Muscle.chest))).write(const MuscleSettingsCompanion(targetSets: Value(12)));
      okValue(await blocks.ensureStarted());
      // Le bloc arrivé à son deload (E06-REQ-76.3).
      await db.update(db.blocks).write(const BlocksCompanion(deloadWeek: Value('2027-01-18')));
    });

    test('08.1 chest target 12: 6 in the deload, 12 the weeks around it', () async {
      int chest(WeekOverview w) => w.gaps.firstWhere((g) => g.muscle == Muscle.chest).target;
      expect(chest(await week()), 12);
      clock.current = _deloadDay;
      final deload = await week();
      expect((chest(deload), deload.isDeload), (6, true));
      expect(deload.proposal!.coveredSets, 6, reason: 'les séries de la séance divisée');
      clock.current = DateTime(2027, 1, 25);
      expect(chest(await week()), 12);
    });

    test('the program shows the sets the launch copies', () async {
      clock.current = _deloadDay;
      final overview = await ProgramRepository(db, catalogue).loadActiveProgram();
      final templates = okValue(overview)!.templates;
      for (final id in [weekUpperId, weekFormatsId]) {
        final shown = templates.firstWhere((t) => t.id == id).inDeload();
        okValue(await workouts.launch(id));
        expect(
          [for (final i in shown.items) (i.sets, i.rounds, i.timeSeconds)],
          [for (final e in (await active(workouts)).entries) (e.plannedSets, e.rounds, e.timeSeconds)],
        );
        okValue(await workouts.abandon());
      }
    });

    test('08.1 half the usual sets reach every target of a deload week', () async {
      okValue(await SettingsRepository(db).recordPlannedWeeks(_deloadDay));
      await (db.delete(db.muscleSettings)..where((m) => m.muscle.equalsValue(Muscle.shoulders))).go();
      clock.current = _deloadDay;
      for (final template in [weekUpperId, weekLegsId]) {
        okValue(await workouts.launch(template));
        for (final e in (await active(workouts)).entries) {
          for (var i = 0; i < 6; i++) {
            okValue(await workouts.noteSet(entryId: e.id, weightKg: 40, reps: 10));
          }
        }
        okValue(await workouts.finish());
      }
      final measured = await (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals('2027-01-18'))).getSingle();
      expect(measured.fluideGoal, 1);
    });
  });

  group('E06-REQ-76 the block moves on only with weeks done', () {
    // Bloc du 21/12 ; deux séances prévues par semaine, écrites à la main : l'ouverture ne complète pas les semaines.
    setUp(() async {
      await seedWeek(db);
      okValue(await blocks.ensureStarted());
    });

    /// La semaine du lundi [monday] : [of] séances prévues, [done] faites, le lundi, le mardi…
    Future<void> train(DateTime monday, {int of = 2, int done = 2}) async {
      await db
          .into(db.plannedWeeks)
          .insertOnConflictUpdate(PlannedWeeksCompanion.insert(weekStart: plannedWeekKey(monday), plannedSessions: of));
      for (var i = 0; i < done; i++) {
        await insertDone(db, DateTime(monday.year, monday.month, monday.day + i, 18), [
          (exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3),
        ]);
      }
    }

    /// L'ouverture de l'app au jour [day], puis la semaine du bloc.
    Future<String> openOn(DateTime day) async {
      clock.current = day;
      okValue(await blocks.ensureStarted());
      return position();
    }

    Future<String> sessionIn(DateTime monday) async =>
        (await (db.select(db.sessions)
                  ..where((s) => s.startedAt.isBiggerOrEqualValue(monday.millisecondsSinceEpoch))
                  ..orderBy([(s) => OrderingTerm(expression: s.startedAt)])
                  ..limit(1))
                .getSingle())
            .id;

    test('76.1 weeks 1 and 2 done: week 3 the next Monday', () async {
      await train(december(21));
      await train(december(28));
      expect(await openOn(DateTime(2027, 1, 4, 8)), 'week 3');
      expect(await stored(), [('2026-12-21', null)]);
    });

    test('76.2 week 1 done, then two weeks without the gym: still week 1, never week 3', () async {
      await train(december(21));
      expect(await openOn(DateTime(2027, 1, 13)), 'week 1');
      expect((await week()).block!.week, 1, reason: 'Today lit la même semaine');
      expect(await stored(), [('2026-12-21', null), ('2027-01-04', null), ('2027-01-11', null)]);
    });

    test('AD-19, E04-REQ-19.2 a past week with workouts and no planned-weeks row: judged on Ta semaine (4), as in the '
        'calendar', () async {
      for (var i = 0; i < 3; i++) {
        await insertDone(db, december(21 + i), [
          (exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3),
        ]);
      }
      expect(await openOn(DateTime(2026, 12, 30)), 'week 1', reason: '3 séances sur 4');
      await db.delete(db.blocks).go();
      await db.delete(db.plannedWeeks).go();
      clock.current = december(23);
      okValue(await blocks.ensureStarted());
      await insertDone(db, december(24), [(exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3)]);
      expect(await openOn(DateTime(2026, 12, 30)), 'week 2', reason: '4 séances sur 4');
      expect((await db.select(db.plannedWeeks).get()).single.isAssumed, isTrue);
    });

    test('76.2 week 3 with 1 workout out of 2 (a partial week): week 1 the next Monday', () async {
      await train(december(21));
      await train(december(28));
      await train(DateTime(2027, 1, 4), done: 1);
      expect(await openOn(DateTime(2027, 1, 6)), 'week 3', reason: 'la semaine en cours ne recule pas (76.5)');
      expect(await openOn(DateTime(2027, 1, 11, 7)), 'week 1');
    });

    test(
      '76.3, 76.4 four weeks done: the deload on the fifth, acquired; without a workout, the next block in week 1',
      () async {
        for (final monday in [december(21), december(28), DateTime(2027, 1, 4), DateTime(2027, 1, 11)]) {
          await train(monday);
        }
        expect(await openOn(_deloadDay), 'deload');
        expect(await stored(), [('2026-12-21', '2027-01-18')]);
        okValue(await workouts.launch(weekUpperId));
        expect((await db.select(db.sessions).get()).where((s) => s.isDeload).length, 1, reason: 'E06-REQ-09');
        okValue(await workouts.abandon());
        expect(await openOn(DateTime(2027, 1, 27)), 'week 1');
        expect(await stored(), [('2026-12-21', '2027-01-18'), ('2027-01-25', null)]);
      },
    );

    test('76.5 on the Wednesday of week 3, one workout out of 2: week 3, in Today too', () async {
      await train(december(21));
      await train(december(28));
      await train(DateTime(2027, 1, 4), done: 1);
      expect(await openOn(DateTime(2027, 1, 6)), 'week 3');
      expect((await week()).block!.week, 3);
    });

    test('76.8 a workout deleted that undoes week 2 of the current block: week 3 becomes week 1', () async {
      await train(december(21));
      await train(december(28));
      expect(await openOn(DateTime(2027, 1, 6)), 'week 3');
      okValue(await workouts.deletePastWorkout(await sessionIn(december(28))));
      expect(await position(), 'week 1');
      expect(await stored(), [('2026-12-21', null), ('2027-01-04', null)]);
    });

    test('76.8 a workout deleted in a block that reached its deload: the block stays acquired', () async {
      for (final monday in [december(21), december(28), DateTime(2027, 1, 4), DateTime(2027, 1, 11)]) {
        await train(monday);
      }
      expect(await openOn(_deloadDay), 'deload');
      okValue(await workouts.deletePastWorkout(await sessionIn(december(28))));
      expect(await position(), 'deload');
      expect(await stored(), [('2026-12-21', '2027-01-18')]);
      expect(await openOn(DateTime(2027, 1, 27)), 'week 1');
      expect((await readBlock(db, _deloadDay))!.isDeload, isTrue);
    });

    test('76.8 a correction of a past set reads the current block again', () async {
      // L'app n'a pas été rouverte depuis le 23/12 : la semaine du 21, une séance sur deux, n'est pas encore jugée.
      await train(december(21), done: 1);
      clock.current = DateTime(2026, 12, 30);
      expect(await stored(), [('2026-12-21', null)]);
      final set = (await db.select(db.workoutSets).get()).first;
      okValue(await workouts.correctPastSet(set.id, weightKg: 12, reps: 10));
      expect(await stored(), [('2026-12-21', null), ('2026-12-28', null)]);
      expect(await position(), 'week 1');
    });

    test(
      '76.5 a workout still running after midnight on Sunday: its week waits for it, then brings the deload',
      () async {
        for (final monday in [december(21), december(28), DateTime(2027, 1, 4)]) {
          await train(monday);
        }
        await train(DateTime(2027, 1, 11), done: 1);
        clock.current = DateTime(2027, 1, 17, 23);
        okValue(await workouts.launch(weekUpperId));
        expect(await openOn(DateTime(2027, 1, 18, 0, 30)), 'deload', reason: 'rien n\'est jugé : le calendrier');
        expect(await stored(), [('2026-12-21', null)]);
        await finishAll();
        expect(await stored(), [('2026-12-21', '2027-01-18')]);
        expect(await position(), 'deload');
      },
    );

    test('76.2 a workout running then abandoned: its week is judged without it', () async {
      for (final monday in [december(21), december(28), DateTime(2027, 1, 4)]) {
        await train(monday);
      }
      await train(DateTime(2027, 1, 11), done: 1);
      clock.current = DateTime(2027, 1, 17, 23);
      okValue(await workouts.launch(weekUpperId));
      clock.current = DateTime(2027, 1, 18, 7);
      okValue(await workouts.abandon());
      expect(await stored(), [('2026-12-21', null), ('2027-01-18', null)]);
      expect(await position(), 'week 1');
    });

    test(
      'E06-REQ-09 the app left open since Sunday: the launch reads the earned block, no deload without 4 weeks done',
      () async {
        for (final monday in [december(21), december(28), DateTime(2027, 1, 4)]) {
          await train(monday);
        }
        // Pas d'ouverture le lundi 18 : au calendrier, ce serait le deload.
        clock.current = DateTime(2027, 1, 18, 7);
        okValue(await workouts.launch(weekUpperId));
        expect((await db.select(db.sessions).get()).where((s) => s.isDeload), isEmpty);
        expect(await position(), 'week 1');
      },
    );
  });
}

/// Séance type « Défauts » : un Tabata réglé sur son circuit, un EMOM et un Tabata sans rounds, des séries sans nombre.
Future<void> seedDefaults(AppDatabase db) async {
  await db
      .into(db.sessionTemplates)
      .insert(SessionTemplatesCompanion.insert(id: 't-default', programId: 'prog', name: 'Défauts', position: 5));
  await db
      .into(db.circuits)
      .insert(
        CircuitsCompanion.insert(
          id: 'c-default',
          name: 'Épaules',
          muscle: Muscle.shoulders,
          equipment: Equipment.dumbbell,
          moves: shoulderMoves,
          rounds: const Value(10),
        ),
      );
  for (final (i, (format, exercise)) in const [
    (ExerciseFormat.tabata, null),
    (ExerciseFormat.emom, bench),
    (ExerciseFormat.tabata, pullUp),
    (ExerciseFormat.series, bench),
  ].indexed) {
    await db
        .into(db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: 'd$i',
            templateId: 't-default',
            position: i,
            exerciseId: Value(exercise),
            circuitId: Value(exercise == null ? 'c-default' : null),
            format: format,
          ),
        );
  }
}
