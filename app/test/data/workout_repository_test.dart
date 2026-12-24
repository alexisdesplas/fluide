// Dépôt de séance : matrice de la story 2.1 (lancement, séries, repos, fin, abandon, reprise), écritures coupées ;
// matrice de la story 2.2 (remplacer, raison, séries gardées, favori, séance type à la fin) ;
// story E03 (charges qui avancent seules : deux séances types, RPE, formats intacts, écriture coupée, reps proposées) ;
// story E03 3.2 (rapports du physique visé : squat retenu, rattrapage, sans physique, séances hors fenêtre) ;
// story 3.3 (mouvements à faire progresser : en tête de la Séance avec leur superset, charge qui monte plus tôt) ;
// story 7.1 (EMOM et Tabata : chrono ancré, rounds notés seuls, arrêt, reprise, une rep de plus par round) ;
// E08-REQ-02 à 04 (charge de départ au lancement, préférence en attente, choix transmis, bilan, dernière série) ;
// story 7.2 (AMRAP : circuit, tours finis, fin à l'heure, reprise, un tour de plus, formats déjà menés).

import 'package:drift/drift.dart' show OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/focus_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late WorkoutRepository repository;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    repository = WorkoutRepository(db, catalogue, now: clock.now);
    await seedProgram(db);
  });
  tearDown(() => db.close());

  Future<Map<String, (double?, double?)>> templateLoads() async => {
    for (final i in await db.select(db.templateItems).get()) i.id: (i.referenceWeightKg, i.referenceRpe),
  };

  /// Charge, reps et RPE de référence de chaque élément de séance type.
  Future<Map<String, (double?, int?, double?)>> templateNext() async => {
    for (final i in await db.select(db.templateItems).get())
      i.id: (i.referenceWeightKg, i.referenceReps, i.referenceRpe),
  };

  Future<void> noteAll(String entryId, int count, {double weight = 40, int reps = 10}) async {
    for (var i = 0; i < count; i++) {
      okValue(await repository.noteSet(entryId: entryId, weightKg: weight, reps: reps));
    }
  }

  group('E02-REQ-01 launch (AD-7)', () {
    test('01.1 the Séance copies the exercises, sets, reps, rest and loads of the template', () async {
      final sessionId = okValue(await repository.launch(upperId));
      final session = await db.select(db.sessions).getSingle();
      expect(session.id, sessionId);
      expect(session.name, 'Haut');
      expect(session.templateId, upperId);
      expect(session.startedAt, clock.current.millisecondsSinceEpoch);
      expect(session.endedAt, isNull);
      final place = await db.select(db.places).getSingle();
      expect(place.kind, PlaceKind.gym);
      expect(session.placeId, place.id);

      final w = await active(repository);
      expect(w.entries.map((e) => e.exerciseId), [bench, cableCrunch, pullUp]);
      expect(w.entries.map((e) => (e.plannedSets, e.repsMin, e.repsMax, e.restSeconds, e.plannedWeightKg)), [
        (3, 6, 10, 90, 60),
        (2, 10, 15, 60, lbsToKg(75)),
        (4, 6, 10, 120, 0),
      ]);
      expect(w.currentEntry!.exerciseId, bench);
      expect(w.restEndsAt, isNull);
      expect(w.entries[1].pulleyRatio, 0.5);
      expect(w.entries[1].stack, const StackSetting(fromLbs: 80, stepLbs: 15));
      expect(w.entries[1].equipment, Equipment.cable);
    });

    test('an existing gym place is reused', () async {
      await db
          .into(db.places)
          .insert(
            PlacesCompanion.insert(id: 'gym', kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []),
          );
      okValue(await repository.launch(upperId));
      expect((await db.select(db.sessions).getSingle()).placeId, 'gym');
    });

    test('01.2 a set at another load leaves the template unchanged until the end', () async {
      final before = await templateLoads();
      okValue(await repository.launch(upperId));
      final w = await active(repository);
      okValue(await repository.noteSet(entryId: w.entries.first.id, weightKg: 70, reps: 8, rpe: 9));
      expect(await templateLoads(), before);
    });

    test('a failed write creates nothing', () async {
      repository.beforeCommit = (op) async {
        if (op == 'launch') throw StateError('disque plein');
      };
      expect(await repository.launch(upperId), isA<Error<String>>());
      expect(await db.select(db.sessions).get(), isEmpty);
      expect(await db.select(db.sessionEntries).get(), isEmpty);
      expect(await db.select(db.activeWorkouts).get(), isEmpty);
      expect(await db.select(db.places).get(), isEmpty);
    });

    test('a second launch while a Séance runs, an empty or unknown template: refused', () async {
      Matcher failure(WorkoutFailure f) =>
          isA<Error<String>>().having((e) => (e.error as WorkoutException).failure, 'failure', f);
      expect(await repository.launch(emptyId), failure(WorkoutFailure.emptyTemplate));
      expect(await repository.launch('nope'), failure(WorkoutFailure.templateNotFound));
      okValue(await repository.launch(upperId));
      expect(await repository.launch(fullBodyId), failure(WorkoutFailure.alreadyRunning));
      expect(await db.select(db.sessions).get(), hasLength(1));
    });

    test('timed formats are copied too, with their settings (E07 leads them)', () async {
      okValue(await repository.launch(fullBodyId));
      final w = await active(repository);
      expect(w.entries.map((e) => (e.format, e.isTimed)), [
        (ExerciseFormat.series, false),
        (ExerciseFormat.tabata, true),
      ]);
      final copied = await db.select(db.sessionEntries).get()
        ..sort((a, b) => a.position.compareTo(b.position));
      expect(copied.map((e) => (e.rounds, e.everySeconds, e.workSeconds, e.offSeconds, e.timeSeconds)), [
        (null, null, null, null, null),
        (8, 60, 20, 10, 240),
      ]);
    });
  });

  group('E04-REQ-15.1 launch an adapted workout (AD-7, INV-2)', () {
    /// « Haut » : 5 séries de développé couché, une seule de tractions, puis le développé couché de « Full body » ajouté.
    Future<TemplateOverview> adapted() async {
      final program = okValue<ProgramOverview?>(await ProgramRepository(db, catalogue).loadActiveProgram())!;
      final [upper, full, ...] = program.templates;
      return TemplateOverview(
        id: upper.id,
        name: upper.name,
        weekdays: upper.weekdays,
        items: [
          upper.items[0].withSets(5),
          upper.items[1],
          upper.items[2].withSets(1),
          full.items[0].withSets(2, isAdded: true),
        ],
      );
    }

    test('the copy takes the sets and the added exercise; the rest comes from each template row', () async {
      final before = await db.select(db.templateItems).get();
      okValue(await repository.launch(upperId, adapted: await adapted()));
      final session = await db.select(db.sessions).getSingle();
      expect((session.templateId, session.name), (upperId, 'Haut'));
      final w = await active(repository);
      expect(w.entries.map((e) => (e.exerciseId, e.plannedSets, e.repsMin, e.restSeconds, e.plannedWeightKg)), [
        (bench, 5, 6, 90, 60),
        (cableCrunch, 2, 10, 60, lbsToKg(75)),
        (pullUp, 1, 6, 120, 0),
        (bench, 2, 8, 90, 50),
      ]);
      expect(w.entries.map((e) => e.templateItemId), ['u1', 'u2', 'u3', 'f1']);
      expect(w.entries.map((e) => e.groupKey), everyElement(isNull));
      expect(await db.select(db.templateItems).get(), before, reason: 'ligne pour ligne');
    });

    test('E04-REQ-10.1 an added exercise leaves its superset; the superset of the workout stays', () async {
      await seedSuperset(db);
      final program = okValue<ProgramOverview?>(await ProgramRepository(db, catalogue).loadActiveProgram())!;
      final linked = program.templates.firstWhere((t) => t.id == supersetId);
      final upper = program.templates.first;
      okValue(
        await repository.launch(
          supersetId,
          adapted: TemplateOverview(
            id: linked.id,
            name: linked.name,
            weekdays: const [],
            items: [...linked.items, upper.items[1].withSets(1, isAdded: true)],
          ),
        ),
      );
      expect((await active(repository)).entries.map((e) => e.groupKey), ['g', 'g', null, null]);
      await repository.abandon();
      okValue(
        await repository.launch(
          upperId,
          adapted: TemplateOverview(
            id: upper.id,
            name: upper.name,
            weekdays: const [],
            items: [...upper.items, linked.items[1].withSets(2, isAdded: true)],
          ),
        ),
      );
      expect((await active(repository)).entries.last.groupKey, isNull);
    });

    test('E03-REQ-17 the focus lifts still come first', () async {
      await db
          .into(db.exerciseSettings)
          .insert(ExerciseSettingsCompanion.insert(exerciseId: pullUp, focusedAt: const Value(1)));
      okValue(await repository.launch(upperId, adapted: await adapted()));
      expect((await active(repository)).entries.map((e) => e.templateItemId), ['u3', 'u1', 'u2', 'f1']);
    });

    test('an exercise gone from the templates, or a cut write: nothing is created', () async {
      final version = await adapted();
      repository.beforeCommit = (_) async => throw StateError('disque plein');
      expect(await repository.launch(upperId, adapted: version), isA<Error<String>>());
      repository.beforeCommit = null;
      await (db.delete(db.templateItems)..where((i) => i.id.equals('f1'))).go();
      expect(
        await repository.launch(upperId, adapted: version),
        isA<Error<String>>().having(
          (e) => (e.error as WorkoutException).failure,
          'failure',
          WorkoutFailure.templateNotFound,
        ),
      );
      expect(await db.select(db.sessions).get(), isEmpty);
      expect(await db.select(db.sessionEntries).get(), isEmpty);
      expect(await db.select(db.activeWorkouts).get(), isEmpty);
    });

    test('INV-7 finishing it moves the loads on, and never the sets of the templates', () async {
      okValue(await repository.launch(upperId, adapted: await adapted()));
      Future<Map<String, int?>> sets() async => {for (final i in await db.select(db.templateItems).get()) i.id: i.sets};
      final before = await sets();
      final entries = (await active(repository)).entries;
      await noteAll(entries.first.id, 5, weight: 60, reps: 10);
      okValue(await repository.finish());
      expect(await sets(), before);
      expect((await templateLoads())['u1']!.$1, greaterThan(60));
    });
  });

  group('INV-7 the load after an adapted workout is judged on the sets of the template', () {
    /// « Haut » avec [sets] séries de développé couché, 3 dans la séance type ; tel que prévu sans [sets].
    Future<String> launchBench({int? sets}) async {
      final program = okValue<ProgramOverview?>(await ProgramRepository(db, catalogue).loadActiveProgram())!;
      final upper = program.templates.first;
      final adapted = sets == null
          ? null
          : TemplateOverview(
              id: upper.id,
              name: upper.name,
              weekdays: const [],
              items: [upper.items[0].withSets(sets), ...upper.items.skip(1)],
            );
      okValue(await repository.launch(upperId, adapted: adapted));
      return (await active(repository)).entries.firstWhere((e) => e.exerciseId == bench).id;
    }

    Future<void> noteReps(String entryId, List<(int, double)> sets) async {
      for (final (reps, rpe) in sets) {
        okValue(await repository.noteSet(entryId: entryId, weightKg: 60, reps: reps, rpe: rpe));
      }
    }

    const goodThree = [(10, 8.0), (10, 8.0), (10, 8.5)];
    const weakTwo = [(7, 9.5), (6, 10.0)];

    test('5 sets instead of 3: the 3 first ones raise the load, with their reps and RPE', () async {
      await noteReps(await launchBench(), goodThree);
      okValue(await repository.finish());
      final asPlanned = (await templateNext())['u1']!;
      expect(asPlanned.$1, greaterThan(60));

      await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
        const TemplateItemsCompanion(
          referenceWeightKg: Value(60),
          referenceReps: Value(null),
          referenceRpe: Value(null),
        ),
      );
      final entry = await launchBench(sets: 5);
      await noteReps(entry, [...goodThree, ...weakTwo]);
      final finished = okValue(await repository.finish());
      expect((await templateNext())['u1'], asPlanned, reason: 'comme les 3 séries de la séance type');
      expect(asPlanned.$3, 8.5, reason: 'le RPE de la troisième série');
      expect(finished.nextLoads[entry]!.weightKg, asPlanned.$1);
      expect(finished.entries.first.sets, hasLength(5), reason: 'toutes les séries restent notées');
    });

    test('3 weak sets, then 2 better ones: the load does not go up', () async {
      await noteReps(await launchBench(sets: 5), const [(8, 9), (8, 9), (8, 9), (11, 7), (11, 7)]);
      okValue(await repository.finish());
      expect((await templateLoads())['u1'], (60, 9));
    });

    test('1 set instead of 3, at the top of the range: the load stays; above the range, it goes up', () async {
      await noteReps(await launchBench(sets: 1), const [(10, 8)]);
      okValue(await repository.finish());
      expect((await templateLoads())['u1'], (60, 8));
      await noteReps(await launchBench(sets: 1), const [(11, 8)]);
      okValue(await repository.finish());
      expect((await templateLoads())['u1']!.$1, greaterThan(60));
    });

    test('E03-REQ-18 a focus lift still goes up on a single set', () async {
      await db
          .into(db.exerciseSettings)
          .insert(ExerciseSettingsCompanion.insert(exerciseId: bench, focusedAt: const Value(1)));
      await noteReps(await launchBench(sets: 1), const [(10, 8)]);
      okValue(await repository.finish());
      expect((await templateLoads())['u1']!.$1, greaterThan(60));
    });

    test('not adapted: every set the user adds still counts, a replacement in between included', () async {
      await noteReps(await launchBench(), [...goodThree, ...weakTwo]);
      okValue(await repository.finish());
      expect((await templateLoads())['u1'], (60, 10));

      final entry = await launchBench();
      await noteReps(entry, [...goodThree, (7, 9)]);
      okValue(await repository.replaceExercise(entry, 'developpe-couche-avec-halteres', SwapReason.machineTaken));
      okValue(await repository.finish());
      expect((await templateLoads())['u1'], (60, 9), reason: 'la quatrième série, à 7 reps, retient la charge');
    });
  });

  group('E02-REQ-05, 06 note a set (AD-6, INV-3)', () {
    test('displayed load, pulley ratio, reps and RPE are written at once; RPE stays optional', () async {
      okValue(await repository.launch(upperId));
      final crunch = (await active(repository)).entries[1];
      okValue(await repository.noteSet(entryId: crunch.id, weightKg: 40, pulleyRatio: 0.5, reps: 10, rpe: 8));
      okValue(await repository.noteSet(entryId: crunch.id, weightKg: 40, pulleyRatio: 0.5, reps: 9));
      final sets = await db.select(db.workoutSets).get();
      expect(sets.map((s) => (s.weightKg, s.pulleyRatio, s.reps, s.rpe, s.position)), [
        (40, 0.5, 10, 8, 0),
        (40, 0.5, 9, null, 1),
      ]);
    });

    test('a failed write keeps nothing', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      repository.beforeCommit = (op) async {
        if (op == 'noteSet') throw StateError('disque plein');
      };
      expect(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 8), isA<Error<Object?>>());
      expect(await db.select(db.workoutSets).get(), isEmpty);
    });
  });

  test('E02-REQ-08 a noted set is corrected, then removed', () async {
    okValue(await repository.launch(upperId));
    final first = (await active(repository)).entries.first;
    final setId = okValue(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 8)).setId;
    okValue(await repository.updateSet(setId, weightKg: 62.5, reps: 7, rpe: 9.5));
    final corrected = (await active(repository)).entries.first.sets.single;
    expect((corrected.weightKg, corrected.reps, corrected.rpe), (62.5, 7, 9.5));
    okValue(await repository.removeSet(setId));
    expect((await active(repository)).entries.first.sets, isEmpty);
    expect(await repository.removeSet(setId), isA<Error<void>>());
  });

  group('E02-REQ-09 chain the exercises', () {
    test('after the last planned set, the next exercise is to do', () async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      final second = okValue(await repository.noteSet(entryId: entries[0].id, weightKg: 60, reps: 8));
      expect(second.nextEntryId, entries[0].id);
      expect(second.restSeconds, 90);
      await noteAll(entries[0].id, 1);
      final third = okValue(await repository.noteSet(entryId: entries[0].id, weightKg: 60, reps: 8));
      expect(third.nextEntryId, entries[1].id);
      expect(third.restSeconds, 90, reason: 'rest of the exercise just done');
      expect((await active(repository)).currentEntryId, entries[1].id);
    });

    test('last set of the last exercise: no rest, all sets done', () async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      await noteAll(entries[0].id, 3);
      await noteAll(entries[1].id, 2);
      await noteAll(entries[2].id, 3);
      final last = okValue(await repository.noteSet(entryId: entries[2].id, weightKg: 0, reps: 8));
      expect(last.nextEntryId, isNull);
      expect(last.restSeconds, isNull);
      expect((await active(repository)).allSetsDone, isTrue);
    });

    test('a timed format comes next, then nothing', () async {
      okValue(await repository.launch(fullBodyId));
      final entries = (await active(repository)).entries;
      await noteAll(entries[0].id, 2);
      final last = okValue(await repository.noteSet(entryId: entries[0].id, weightKg: 50, reps: 10));
      expect(last.nextEntryId, entries[1].id);
      expect((await active(repository)).allSetsDone, isFalse, reason: 'the Tabata shows « format à venir »');
      expect(okValue(await repository.nextEntryAfter(entries[1].id)), isNull);
      okValue(await repository.moveCursor(null));
      expect((await active(repository)).allSetsDone, isTrue);
    });

    test('an exercise left incomplete comes back after the last one', () async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      okValue(await repository.moveCursor(entries[2].id));
      await noteAll(entries[2].id, 4);
      expect((await active(repository)).currentEntryId, entries[0].id);
    });
  });

  group('E02-REQ-10, 12 rest anchored on its end time (AD-10)', () {
    test('start, +15 s, −15 s, never before now, then cleared', () async {
      okValue(await repository.launch(upperId));
      final t0 = clock.current;
      final end = okValue(await repository.startRest(90));
      expect(end, t0.add(const Duration(seconds: 90)));
      var w = await active(repository);
      expect(w.restEndsAt, end);
      expect(w.restSeconds, 90);

      expect(okValue(await repository.adjustRest(15)), t0.add(const Duration(seconds: 105)));
      expect((await active(repository)).restSeconds, 105);
      clock.advance(const Duration(seconds: 100));
      expect(okValue(await repository.adjustRest(-15)), clock.current, reason: 'never before now');

      okValue(await repository.clearRest());
      w = await active(repository);
      expect(w.restEndsAt, isNull);
      expect(w.restSeconds, isNull);
    });
  });

  group('E02-REQ-66.2 an exercise never done', () {
    test('never done on a first workout, done before once a set is noted in another one', () async {
      okValue(await repository.launch(upperId));
      final first = await active(repository);
      expect(first.entries.map((e) => e.wasDoneBefore), [false, false, false]);
      // Une série dans la séance en cours ne compte pas.
      okValue(await repository.noteSet(entryId: first.entries.first.id, weightKg: 60, reps: 10));
      expect((await active(repository)).entries.first.wasDoneBefore, isFalse);
      okValue(await repository.finish());

      okValue(await repository.launch(upperId));
      final second = await active(repository);
      expect(second.entries.map((e) => e.wasDoneBefore), [true, false, false], reason: 'only the bench had a set');
      // Le même exercice dans une autre séance type compte aussi.
      okValue(await repository.abandon());
      okValue(await repository.launch(fullBodyId));
      final other = (await active(repository)).entries.where((e) => e.exerciseId == bench);
      expect(other.map((e) => e.wasDoneBefore), [true]);
    });
  });

  group('E02-REQ-21, 22, 26 finish (AD-8)', () {
    test('dated, no longer running; next load, reps and last RPE of each exercise in every template', () async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      okValue(await repository.noteSet(entryId: entries[0].id, weightKg: 60, reps: 10, rpe: 7));
      okValue(await repository.noteSet(entryId: entries[0].id, weightKg: 62.5, reps: 8, rpe: 8.5));
      okValue(await repository.noteSet(entryId: entries[1].id, weightKg: lbsToKg(80), pulleyRatio: 0.5, reps: 12));
      okValue(await repository.noteSet(entryId: entries[2].id, weightKg: 0, reps: 9, rpe: 9));
      clock.advance(const Duration(minutes: 55));

      final finished = okValue(await repository.finish());
      final session = await db.select(db.sessions).getSingle();
      expect(session.endedAt, clock.current.millisecondsSinceEpoch);
      expect(await db.select(db.activeWorkouts).get(), isEmpty);
      expect(okValue(await repository.loadActive()), isNull);

      // Développé couché : la série la plus lourde (62,5 × 8) est la base, dans la fourchette : une rep de plus.
      final next = await templateNext();
      expect(next['u1'], (62.5, 9, 8.5));
      expect(next['f1'], (62.5, 9, 8.5), reason: 'same exercise in another template');
      expect(next['u2'], (lbsToKg(80), 13, null), reason: 'one set of the two planned: the load stays');
      expect(next['u3'], (0, 10, 9), reason: 'bodyweight: reps only');
      expect(next['f2'], (0, null, null), reason: 'a Tabata keeps its own load');

      expect(finished.name, 'Haut');
      expect(finished.endedAt, clock.current);
      expect(finished.entries.map((e) => e.sets.length), [2, 1, 1]);
    });

    test('an exercise without sets keeps its load', () async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      okValue(await repository.noteSet(entryId: entries[0].id, weightKg: 65, reps: 6));
      final finished = okValue(await repository.finish());
      final loads = await templateLoads();
      expect(loads['u2'], (lbsToKg(75), null));
      expect(loads['u3'], (0, null));
      expect(finished.entries.map((e) => e.exerciseId), [bench]);
    });

    test('E02-REQ-72.1, 73.1 the exercises without sets come back as not started, still saved (INV-3)', () async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      okValue(await repository.noteSet(entryId: entries[1].id, weightKg: lbsToKg(80), pulleyRatio: 0.5, reps: 12));
      final live = await active(repository);
      expect(live.notStarted.map((e) => e.id), [entries[0].id, entries[2].id]);
      expect(live.hasSets, isTrue);

      final finished = okValue(await repository.finish());
      expect(finished.entries.map((e) => e.exerciseId), [cableCrunch]);
      expect(finished.notStarted.map((e) => e.exerciseId), [bench, pullUp], reason: 'in the order of the workout');
      expect(finished.notStarted.every((e) => e.sets.isEmpty), isTrue);
      // Rien ne change de ce qui est écrit : les entrées vides restent dans la séance.
      expect(await db.select(db.sessionEntries).get(), hasLength(3));
    });

    test('E02-REQ-73.1 replaced after a set: the original keeps it, the empty replacement is not started', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 10));
      final replacement = okValue(
        await repository.replaceExercise(first.id, 'developpe-couche-avec-halteres', SwapReason.machineTaken),
      );
      final finished = okValue(await repository.finish());
      expect(finished.entries.map((e) => e.id), [first.id]);
      expect(finished.notStarted.map((e) => e.id).take(1), [replacement], reason: 'the replacement, right after it');
      expect(finished.notStarted.map((e) => e.exerciseId), ['developpe-couche-avec-halteres', cableCrunch, pullUp]);
    });

    test('E02-REQ-72.1 every exercise with a set: nothing not started', () async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      for (final e in entries) {
        okValue(await repository.noteSet(entryId: e.id, weightKg: 60, reps: 8));
      }
      expect((await active(repository)).notStarted, isEmpty, reason: 'started, even if short');
      expect(okValue(await repository.finish()).notStarted, isEmpty);
    });

    test('a cut write rolls back: still running, loads unchanged', () async {
      final before = await templateLoads();
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.noteSet(entryId: first.id, weightKg: 70, reps: 8));
      repository.beforeCommit = (op) async {
        if (op == 'finish') throw StateError('coupure');
      };
      expect(await repository.finish(), isA<Error<Object?>>());
      expect((await db.select(db.sessions).getSingle()).endedAt, isNull);
      expect(await db.select(db.activeWorkouts).get(), hasLength(1));
      expect(await templateLoads(), before);
    });
  });

  test('E02-REQ-24 abandon: Séance and sets deleted, templates and loads intact', () async {
    final before = await templateLoads();
    okValue(await repository.launch(upperId));
    final first = (await active(repository)).entries.first;
    okValue(await repository.noteSet(entryId: first.id, weightKg: 70, reps: 8));
    okValue(await repository.startRest(90));
    okValue(await repository.abandon());
    expect(await db.select(db.sessions).get(), isEmpty);
    expect(await db.select(db.sessionEntries).get(), isEmpty);
    expect(await db.select(db.workoutSets).get(), isEmpty);
    expect(await db.select(db.activeWorkouts).get(), isEmpty);
    expect(await templateLoads(), before);
    expect(await db.select(db.sessionTemplates).get(), hasLength(3));
  });

  test('E02-REQ-25 INV-3 after set 2 of exercise 3, the app reopens on set 3 of exercise 3', () async {
    okValue(await repository.launch(upperId));
    final entries = (await active(repository)).entries;
    await noteAll(entries[0].id, 3);
    await noteAll(entries[1].id, 2);
    await noteAll(entries[2].id, 2, weight: 0, reps: 8);
    okValue(await repository.startRest(120));

    // L'app se ferme : un nouveau dépôt relit la même base.
    final reopened = WorkoutRepository(db, catalogue, now: clock.now);
    expect(okValue(await reopened.hasActive()), isTrue);
    final w = await active(reopened);
    expect(w.currentIndex, 2);
    expect(w.currentEntry!.sets, hasLength(2));
    expect(w.currentEntry!.sets.length + 1, 3);
    expect(w.restEndsAt, clock.current.add(const Duration(seconds: 120)));
  });

  test('watchActive follows each note', () async {
    final seen = <int>[];
    final sub = repository.watchActive().listen((r) {
      if (r case Ok(:final value?)) seen.add(value.entries.first.sets.length);
    });
    okValue(await repository.launch(upperId));
    await pumpEventQueue();
    final first = (await active(repository)).entries.first;
    okValue(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 8));
    await pumpEventQueue();
    expect(seen.last, 1);
    // Pas d'attente : l'annulation d'un flux async* attend la prochaine mise à jour de la base.
    sub.cancel().ignore();
  });

  group('E07 story 3 superset', () {
    /// Note une série de l'exercice à faire ; renvoie ce qu'elle a changé.
    Future<NoteOutcome> noteCurrent() async =>
        okValue(await repository.noteSet(entryId: (await active(repository)).currentEntryId!, weightKg: 40, reps: 10));

    Future<void> start({Map<String, int> sets = const {bench: 3, row: 3}, bool followed = true}) async {
      await seedSuperset(db, sets: sets, followed: followed);
      okValue(await repository.launch(supersetId));
    }

    /// Mène la séance jusqu'au bout : l'exercice de chaque série et le repos qui la suit.
    Future<List<(String, int?)>> play() async {
      final out = <(String, int?)>[];
      while ((await active(repository)).currentEntryId != null) {
        final exercise = (await active(repository)).currentEntry!.exerciseId!;
        out.add((exercise, (await noteCurrent()).restSeconds));
      }
      return out;
    }

    test('E07-REQ-15.1, 15.2 bench then row without rest, one rest after the row, 3 rounds', () async {
      await start();
      await noteCurrent();
      var w = await active(repository);
      expect((w.currentEntry!.exerciseId, w.restEndsAt, w.restSeconds), (row, null, null));
      await noteCurrent();
      w = await active(repository);
      expect((w.currentEntry!.exerciseId, w.restSeconds), (bench, 90));
      expect(w.restEndsAt, clock.current.add(const Duration(seconds: 90)));
      expect(await play(), [(bench, null), (row, 90), (bench, null), (row, 90), (pullUp, null)]);
    });

    test('chaining clears the finished rest of the previous round', () async {
      await start();
      await noteCurrent();
      await noteCurrent();
      clock.advance(const Duration(seconds: 100));
      await noteCurrent();
      expect((await active(repository)).restEndsAt, isNull);
    });

    test('E07-REQ-15.3 bench 4 sets, row 3: 4 rounds, no row in the fourth', () async {
      await start(sets: {bench: 4, row: 3});
      final w = await active(repository);
      expect(w.supersetOf(w.entries.first)!.rounds, 4);
      final played = await play();
      expect(played.sublist(6), [(bench, 90), (pullUp, null)]);
      expect(played.where((p) => p.$1 == row), hasLength(3));
    });

    test('a superset that ends the Séance: no rest after its last set, all sets done', () async {
      await start(followed: false);
      expect((await play()).last, (row, null));
      final w = await active(repository);
      expect((w.allSetsDone, w.restEndsAt), (true, null));
    });

    test('INV-3 closed between the two exercises of round 2: reopens on the row of round 2', () async {
      await start();
      for (var i = 0; i < 3; i++) {
        await noteCurrent();
      }
      final w = await active(WorkoutRepository(db, catalogue, now: clock.now));
      expect((w.currentEntry!.exerciseId, w.restEndsAt), (row, null));
      expect(w.supersetOf(w.currentEntry!)!.round, 2);
    });

    test('a cut write keeps neither the set nor the move', () async {
      await start();
      repository.beforeCommit = (_) async => throw StateError('coupure');
      final first = (await active(repository)).entries.first;
      expect(await repository.noteSet(entryId: first.id, weightKg: 40, reps: 10), isA<Error<NoteOutcome>>());
      final w = await active(repository);
      expect((w.currentEntryId, w.hasSets), (first.id, false));
    });

    test('E07-REQ-05.1 a finished superset adds 3 sets to the chest and 3 to the back', () async {
      await start(followed: false);
      await play();
      final done = okValue(await repository.finish());
      final volume = volumeOf([
        for (final e in done.entries) VolumeItem(muscle: e.muscle!, format: e.format, sets: e.sets.length),
      ]);
      expect((volume[Muscle.chest], volume[Muscle.back]), (3, 3));
    });

    for (final replaced in [bench, row, curl]) {
      test('$replaced replaced after round 1 of a triset: the rounds go on without an extra rest', () async {
        const other = 'developpe-couche-avec-halteres';
        await start(sets: {bench: 3, row: 3, curl: 3}, followed: false);
        for (var i = 0; i < 3; i++) {
          await noteCurrent();
        }
        final entry = (await active(repository)).entries.firstWhere((e) => e.exerciseId == replaced);
        final id = okValue(await repository.replaceExercise(entry.id, other, SwapReason.machineTaken));
        var w = await active(repository);
        expect([for (final e in w.entries) e.position], [0, 1, 2, 3]);
        final s = w.supersetOf(w.entries.firstWhere((e) => e.id == id))!;
        expect((s.members.length, s.round, s.rounds), (3, 2, 3));
        okValue(await repository.moveCursor(s.members.first.entry.id));
        final names = [
          for (final e in [bench, row, curl]) e == replaced ? other : e,
        ];
        expect(await play(), [
          for (final last in [false, true]) ...[(names[0], null), (names[1], null), (names[2], last ? null : 90)],
        ]);
      });
    }
  });

  group('story 2.2 replace an exercise', () {
    const dumbbellBench = 'developpe-couche-avec-halteres';
    const smithBench = 'developpe-couche-a-la-smith-machine';
    const pushUp = 'pompe';
    const chinUp = 'traction-en-supination';

    Future<TemplateItem> item(String id) => (db.select(db.templateItems)..where((i) => i.id.equals(id))).getSingle();

    Future<SessionEntry> row(String id) => (db.select(db.sessionEntries)..where((e) => e.id.equals(id))).getSingle();

    Future<Preference?> preferenceOf(String exerciseId) async => (await (db.select(
      db.exerciseSettings,
    )..where((s) => s.exerciseId.equals(exerciseId))).getSingleOrNull())?.preference;

    Future<void> setPreference(String exerciseId, Preference preference) => db
        .into(db.exerciseSettings)
        .insertOnConflictUpdate(
          ExerciseSettingsCompanion.insert(exerciseId: exerciseId, preference: Value(preference)),
        );

    /// Une séance Full body terminée où le développé couché aux haltères est fait 2 × 24 kg, la dernière à RPE 8.
    Future<DateTime> doneWithDumbbells() async {
      okValue(await repository.launch(fullBodyId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      final replaced = (await active(repository)).entries.first;
      okValue(await repository.noteSet(entryId: replaced.id, weightKg: 22, reps: 10));
      okValue(await repository.noteSet(entryId: replaced.id, weightKg: 24, reps: 9, rpe: 8));
      final day = clock.current;
      okValue(await repository.finish());
      clock.advance(const Duration(days: 3));
      return day;
    }

    Matcher failure(WorkoutFailure f) =>
        isA<Error<Object?>>().having((e) => (e.error as WorkoutException).failure, 'failure', f);

    test('the launch copies the template item of each entry', () async {
      okValue(await repository.launch(upperId));
      expect((await active(repository)).entries.map((e) => e.templateItemId), ['u1', 'u2', 'u3']);
    });

    test('E02-REQ-13.1, 13.2, 14.1 the sheet: same movement, then the chest with the favorite first', () async {
      await setPreference(pushUp, Preference.favorite);
      await setPreference(smithBench, Preference.pain);
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      final choices = okValue(await repository.replacements(first.id));
      expect(choices.entryId, first.id);
      expect(choices.exerciseName, 'Barbell bench press');
      expect((choices.originExerciseId, choices.originName), (bench, 'Barbell bench press'));
      expect(choices.templateName, 'Haut');
      expect(choices.muscle, Muscle.chest);
      expect(choices.sameMovement.map((r) => r.exerciseId), [
        dumbbellBench,
        'developpe-couche-a-la-machine',
        'developpe-couche-au-cable',
      ]);
      expect(choices.sameMovement.map((r) => r.equipment), [Equipment.dumbbell, Equipment.machine, Equipment.cable]);
      expect(choices.sameMuscle.first.exerciseId, pushUp);
      expect(choices.sameMuscle.first.isFavorite, isTrue);
      final all = [...choices.sameMovement, ...choices.sameMuscle].map((r) => r.exerciseId);
      expect(all, isNot(contains(bench)));
      expect(all, isNot(contains(smithBench)), reason: 'marked pain');
      expect(choices.sameMovement.first.last, isNull, reason: 'never done');
    });

    test('the sheet shows the last time each exercise was done, in a finished Séance', () async {
      final day = await doneWithDumbbells();
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      final dumbbells = okValue(await repository.replacements(first.id)).sameMovement.first;
      expect(dumbbells.exerciseId, dumbbellBench);
      expect((dumbbells.last!.date, dumbbells.last!.sets, dumbbells.last!.weightKg), (day, 2, 24));
    });

    test('a timed entry or an unknown exercise cannot be replaced', () async {
      okValue(await repository.launch(fullBodyId));
      final entries = (await active(repository)).entries;
      expect(await repository.replacements(entries[1].id), failure(WorkoutFailure.notReplaceable));
      expect(
        await repository.replaceExercise(entries[1].id, pushUp, SwapReason.machineTaken),
        failure(WorkoutFailure.notReplaceable),
      );
      expect(
        await repository.replaceExercise(entries[0].id, 'nope', SwapReason.machineTaken),
        failure(WorkoutFailure.exerciseNotFound),
      );
      expect((await row(entries[0].id)).exerciseId, bench);
    });

    test('E02-REQ-16.1 machine taken: the Séance shows the replacement, the template keeps its exercise', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      expect(okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken)), first.id);
      final w = await active(repository);
      final replaced = w.entries.first;
      expect(replaced.id, first.id);
      expect(replaced.exerciseId, dumbbellBench);
      expect(replaced.name, 'Dumbbell bench press');
      expect(replaced.equipment, Equipment.dumbbell);
      expect((replaced.swappedFromExerciseId, replaced.swapReason), (bench, SwapReason.machineTaken));
      expect(replaced.isKeptInTemplate, isFalse);
      expect((replaced.plannedSets, replaced.repsMin, replaced.repsMax, replaced.restSeconds), (3, 6, 10, 90));
      expect(replaced.plannedWeightKg, 30, reason: 'never done: 60 kg at the bar, half per dumbbell');
      expect(w.currentEntryId, first.id);

      okValue(await repository.noteSet(entryId: replaced.id, weightKg: 24, reps: 10));
      okValue(await repository.finish());
      final u1 = await item('u1');
      expect((u1.exerciseId, u1.referenceWeightKg), (bench, 60));
      expect((await item('f1')).exerciseId, bench);
    });

    test('a cut write keeps the original exercise', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 8));
      repository.beforeCommit = (op) async {
        if (op == 'replaceExercise') throw StateError('disque plein');
      };
      expect(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred), isA<Error<String>>());
      final w = await active(repository);
      expect(w.entries.map((e) => e.exerciseId), [bench, cableCrunch, pullUp]);
      expect(w.entries.first.plannedSets, 3);
      expect(w.currentEntryId, first.id);
    });

    test('E02-REQ-17.1, 17.2 « je préfère » on a 4 × 10 item: the template shows it in 4 × 10, last load', () async {
      await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
        const TemplateItemsCompanion(sets: Value(4), repsMin: Value(10), repsMax: Value(10)),
      );
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      final replaced = (await active(repository)).entries.first;
      expect((replaced.swapReason, replaced.isKeptInTemplate), (SwapReason.preferred, true));
      expect(await item('u1'), isA<TemplateItem>().having((i) => i.exerciseId, 'exerciseId', bench));
      okValue(await repository.noteSet(entryId: replaced.id, weightKg: 26, reps: 10, rpe: 8));
      okValue(await repository.noteSet(entryId: replaced.id, weightKg: 28, reps: 9, rpe: 9));
      okValue(await repository.finish());

      final u1 = await item('u1');
      expect(u1.exerciseId, dumbbellBench);
      expect((u1.sets, u1.repsMin, u1.repsMax, u1.restSeconds, u1.format), (4, 10, 10, 90, ExerciseFormat.series));
      // 28 × 9 sur 4 × 10 : sous le bas de la fourchette, la charge redescend (pas d'en dessous, recalage : 26 kg).
      expect((u1.referenceWeightKg, u1.referenceReps, u1.referenceRpe), (26, 10, 9));
      expect((u1.templateId, u1.position), (upperId, 0));
      expect((await item('f1')).exerciseId, bench, reason: 'only the template of this Séance changes');
    });

    test('« je préfère » without a set: the template takes the planned load (the last one noted)', () async {
      await doneWithDumbbells();
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      expect((await active(repository)).entries.first.plannedWeightKg, 24);
      okValue(await repository.noteSet(entryId: (await active(repository)).entries[1].id, weightKg: 40, reps: 10));
      okValue(await repository.finish());
      final u1 = await item('u1');
      expect((u1.exerciseId, u1.referenceWeightKg, u1.referenceRpe), (dumbbellBench, 24, null));
    });

    test('E02-REQ-24 abandon after « je préfère »: the template is unchanged', () async {
      final before = await db.select(db.templateItems).get();
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      okValue(await repository.noteSet(entryId: first.id, weightKg: 26, reps: 10));
      okValue(await repository.abandon());
      expect(await db.select(db.templateItems).get(), before);
    });

    test(
      'E02-REQ-18.1 2 sets of 4 done, then replaced: 2 / 2 on the original, the replacement takes the other 2',
      () async {
        okValue(await repository.launch(upperId));
        final entries = (await active(repository)).entries;
        okValue(await repository.moveCursor(entries[2].id));
        await noteAll(entries[2].id, 2, weight: 0, reps: 8);
        final toDo = okValue(await repository.replaceExercise(entries[2].id, chinUp, SwapReason.machineTaken));

        final w = await active(repository);
        expect(w.entries.map((e) => e.exerciseId), [bench, cableCrunch, pullUp, chinUp]);
        expect(w.entries.map((e) => e.position), [0, 1, 2, 3]);
        final original = w.entries[2], replacement = w.entries[3];
        expect(
          (original.id, original.sets.length, original.targetSets, original.isComplete),
          (entries[2].id, 2, 2, true),
        );
        expect(original.swappedFromExerciseId, isNull);
        expect(replacement.id, toDo);
        expect(w.currentEntryId, toDo);
        expect(replacement.sets, isEmpty);
        expect((replacement.targetSets, replacement.repsMin, replacement.repsMax, replacement.rest), (2, 6, 10, 120));
        expect((replacement.swappedFromExerciseId, replacement.templateItemId), (pullUp, 'u3'));
      },
    );

    test('a replacement in the middle shifts the following entries', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 8));
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      final w = await active(repository);
      expect(w.entries.map((e) => (e.exerciseId, e.position, e.targetSets)), [
        (bench, 0, 1),
        (dumbbellBench, 1, 2),
        (cableCrunch, 2, 2),
        (pullUp, 3, 4),
      ]);
    });

    test('all sets done, then replaced: the replacement still gets one set', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      await noteAll(first.id, 3);
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      expect((await active(repository)).entries[1].targetSets, 1);
    });

    test('never done: the current load converted for the new equipment (PWA swapExercise)', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.noteSet(entryId: first.id, weightKg: 60, reps: 8));
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      final w = await active(repository);
      expect(w.entries[1].exerciseId, dumbbellBench);
      expect(w.entries[1].plannedWeightKg, 30);
      expect(w.entries[0].plannedWeightKg, 60, reason: 'the original keeps its own');

      final pullUps = w.entries[3];
      okValue(await repository.moveCursor(pullUps.id));
      okValue(await repository.replaceExercise(pullUps.id, 'traction-en-supination', SwapReason.machineTaken));
      expect((await active(repository)).entries[3].plannedWeightKg, 0, reason: 'bodyweight');
      okValue(await repository.replaceExercise(first.id, pushUp, SwapReason.machineTaken));
      expect((await active(repository)).entries[1].plannedWeightKg, 0);
    });

    test('E08-REQ-02 no reference load at all: the starting load, converted for the replacement', () async {
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u1'))).write(const TemplateItemsCompanion(referenceWeightKg: Value(null)));
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      expect(
        (await active(repository)).entries.first.plannedWeightKg,
        20,
        reason: 'barbell bench press started at 40 kg: half per dumbbell',
      );
    });

    test('never done, another movement: its usual load, not the converted one (leg press ≠ squat bulgare)', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.noteSet(entryId: first.id, weightKg: 100, reps: 8));
      okValue(await repository.replaceExercise(first.id, 'developpe-incline-avec-halteres', SwapReason.machineTaken));
      expect((await active(repository)).entries[1].plannedWeightKg, 20, reason: 'not 100 / 2');
      okValue(
        await repository.replaceExercise(
          (await active(repository)).entries[1].id,
          'ecarte-couche-avec-halteres',
          SwapReason.machineTaken,
        ),
      );
      expect((await active(repository)).entries[1].plannedWeightKg, 8, reason: 'isolation');
    });

    test('« je préfère » back to the original after sets on a kept replacement: the template keeps it', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      await noteAll(first.id, 2, weight: 26);
      final toDo = okValue(await repository.replaceExercise(first.id, bench, SwapReason.preferred));
      final w = await active(repository);
      expect(w.entries.map((e) => (e.exerciseId, e.isKeptInTemplate)).take(2), [
        (dumbbellBench, false),
        (bench, false),
      ]);
      expect(w.entries[1].id, toDo);
      await noteAll(toDo, 1, weight: 62.5);
      okValue(await repository.finish());
      final u1 = await item('u1');
      expect((u1.exerciseId, u1.referenceWeightKg), (bench, 62.5));
    });

    test('E08-REQ-03.2 a second replacement keeps the original and the preference; going back clears both', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      okValue(await repository.replaceExercise(first.id, smithBench, SwapReason.machineTaken));
      var e = (await active(repository)).entries.first;
      expect(
        (e.exerciseId, e.swappedFromExerciseId, e.swapReason, e.isKeptInTemplate),
        (smithBench, dumbbellBench, SwapReason.machineTaken, false),
        reason: 'E08-REQ-03.2 : la préférence pour les haltères attend la fin de la séance',
      );
      final choices = okValue(await repository.replacements(first.id));
      expect(choices.originName, 'Barbell bench press');
      final back = choices.sameMovement.firstWhere((r) => r.exerciseId == bench);
      expect(back.photoAssets.first, 'assets/photos/Barbell_Bench_Press_-_Medium_Grip-0.jpg');

      okValue(await repository.replaceExercise(first.id, bench, SwapReason.preferred));
      e = (await active(repository)).entries.first;
      expect((e.exerciseId, e.swappedFromExerciseId, e.swapReason, e.isKeptInTemplate), (bench, null, null, false));
      expect(e.plannedWeightKg, 60, reason: 'back to the template load');
      okValue(await repository.noteSet(entryId: first.id, weightKg: 62.5, reps: 8));
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, bench);
    });

    test('E02-REQ-19.1 a star on a « machine prise » replacement: favorite, kept in the template', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      okValue(await repository.setFavorite(first.id, true));
      final e = (await active(repository)).entries.first;
      expect((e.isFavorite, e.isKeptInTemplate), (true, true));
      expect(await preferenceOf(dumbbellBench), Preference.favorite);
      okValue(await repository.noteSet(entryId: first.id, weightKg: 24, reps: 10));
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, dumbbellBench);
    });

    test('E02-REQ-19.1 star removed before the end: the template keeps the original exercise', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      okValue(await repository.setFavorite(first.id, true));
      okValue(await repository.setFavorite(first.id, false));
      final e = (await active(repository)).entries.first;
      expect((e.isFavorite, e.isKeptInTemplate), (false, false));
      expect(await preferenceOf(dumbbellBench), Preference.neutral);
      okValue(await repository.noteSet(entryId: first.id, weightKg: 24, reps: 10));
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, bench);
    });

    test('star removed from a « je préfère » replacement: still kept', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      okValue(await repository.setFavorite(first.id, true));
      okValue(await repository.setFavorite(first.id, false));
      expect((await active(repository)).entries.first.isKeptInTemplate, isTrue);
    });

    test('a favorite picked with « machine prise » is not kept: only the star in the Séance counts', () async {
      await setPreference(dumbbellBench, Preference.favorite);
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      final e = (await active(repository)).entries.first;
      expect((e.isFavorite, e.isKeptInTemplate), (true, false));
    });

    test('E02-REQ-20.1 a star on a program exercise: favorite, not kept, template unchanged', () async {
      final before = await db.select(db.templateItems).get();
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      okValue(await repository.setFavorite(entries[0].id, true));
      okValue(await repository.setFavorite(entries[1].id, true));
      final w = await active(repository);
      expect(w.entries.map((e) => (e.isFavorite, e.isKeptInTemplate)).take(2), [(true, false), (true, false)]);
      expect((await row(entries[0].id)).isKeptInTemplate, isFalse);
      expect(await preferenceOf(bench), Preference.favorite);
      final crunch = await (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(cableCrunch))).getSingle();
      expect((crunch.preference, crunch.pulleyRatio, crunch.stackStepLbs), (Preference.favorite, 0.5, 15));
      okValue(await repository.abandon());
      expect(await db.select(db.templateItems).get(), before);
      expect(await preferenceOf(bench), Preference.favorite, reason: 'a preference, kept after an abandon');
    });

    test('a cut write leaves the favorite unchanged', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      repository.beforeCommit = (op) async {
        if (op == 'setFavorite') throw StateError('disque plein');
      };
      expect(await repository.setFavorite(first.id, true), isA<Error<void>>());
      expect(await preferenceOf(dumbbellBench), isNull);
      expect((await row(first.id)).isKeptInTemplate, isFalse);
    });

    test('the kept replacement survives a reopening of the app (INV-3)', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      final reopened = WorkoutRepository(db, catalogue, now: clock.now);
      final e = (await active(reopened)).entries.first;
      expect((e.exerciseId, e.swapReason, e.isKeptInTemplate), (dumbbellBench, SwapReason.preferred, true));
    });
  });

  group('story E03 loads that move on their own (AD-8, INV-7)', () {
    /// Lance [template], note chaque série de [done] sur son premier exercice (charge, reps, RPE), puis termine.
    Future<FinishedWorkout> doBench(String template, List<(double, int, double?)> done) async {
      okValue(await repository.launch(template));
      final first = (await active(repository)).entries.first;
      for (final (w, r, rpe) in done) {
        okValue(await repository.noteSet(entryId: first.id, weightKg: w, reps: r, rpe: rpe));
      }
      return okValue(await repository.finish());
    }

    test(
      'E03-REQ-13.1, 13.2, 14.1 bench press in Haut and Full body: both items get their next load and reps',
      () async {
        // Haut : 3 × 6-10 ; Full body : 3 × 8-12. 3 × 10 à 60 kg : haut de la fourchette de Haut, pas de Full body.
        final finished = await doBench(upperId, [(60, 10, null), (60, 10, null), (60, 10, 8)]);
        final next = await templateNext();
        expect(next['u1'], (62.5, 6, 8), reason: 'top of 6-10 reached: one step, back to 6');
        expect(next['f1'], (60, 11, 8), reason: 'within 8-12: same load, one more rep');
        expect(next['u2'], (lbsToKg(75), null, null), reason: 'not done: unchanged');
        final bench = finished.entries.single;
        expect(finished.nextLoads.keys, [bench.id]);
        expect((finished.nextLoads[bench.id]!.weightKg, finished.nextLoads[bench.id]!.reps), (62.5, 6));
      },
    );

    test('E03-REQ-15.1 « machine prise » mid-exercise: the summary shows what the template stores', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      await noteAll(first.id, 2, weight: 60, reps: 10);
      final toDo = okValue(
        await repository.replaceExercise(first.id, 'developpe-couche-avec-halteres', SwapReason.machineTaken),
      );
      okValue(await repository.noteSet(entryId: toDo, weightKg: 24, reps: 10));
      final finished = okValue(await repository.finish());

      // 2 séries de barre sur les 3 de Haut : la charge reste, une rep de plus (bornée au haut de la fourchette),
      // et non la montée que donnerait la prescription réduite à 2 séries de l'entrée.
      final u1 = await (db.select(db.templateItems)..where((i) => i.id.equals('u1'))).getSingle();
      expect((u1.referenceWeightKg, u1.referenceReps), (60, 10));
      final next = finished.nextLoads[first.id]!;
      expect((next.weightKg, next.reps), (u1.referenceWeightKg, u1.referenceReps));
      expect(
        finished.nextLoads.containsKey(toDo),
        isFalse,
        reason: 'a replacement not kept and in no template: nothing is stored, no next time',
      );
    });

    test('E03-REQ-07.1 RPE 10 on a working set: the load is held, reps at the top', () async {
      await doBench(upperId, [(60, 10, 8), (60, 10, 9), (60, 10, 10)]);
      final next = await templateNext();
      expect(next['u1'], (60, 10, 10));
      expect(next['f1'], (60, 11, 10));
    });

    test('E03-REQ-08.1 every working set at RPE 7 or less: one step more', () async {
      await doBench(upperId, [(60, 10, 7), (60, 10, 6), (60, 10, 7)]);
      expect((await templateNext())['u1'], (65, 6, 7));
    });

    test('E03-REQ-06.1 heavier than planned: the next load starts from the heaviest set', () async {
      await doBench(upperId, [(65, 8, null), (65, 8, null), (65, 8, null)]);
      expect((await templateNext())['u1'], (65, 9, null));
    });

    test('E03-REQ-01.1 timed formats and circuits do not progress: a Tabata set leaves every item unchanged', () async {
      okValue(await repository.launch(fullBodyId));
      final entries = (await active(repository)).entries;
      await noteAll(entries[0].id, 3, weight: 50, reps: 12);
      okValue(await repository.noteSet(entryId: entries[1].id, weightKg: 0, reps: 8));
      final finished = okValue(await repository.finish());
      final next = await templateNext();
      expect(next['f1'], (52.5, 8, null), reason: '3 × 12 at the top of 8-12: one step');
      expect(next['u1'], (55, 6, null), reason: '12 > 10 in Haut: fitted on the 1RM, more than one step');
      expect(next['f2'], (0, null, null), reason: 'the Tabata itself');
      expect(next['u3'], (0, null, null), reason: 'pull-ups in sets are not moved by a Tabata of pull-ups');
      expect(finished.entries.map((e) => e.exerciseId), [bench, pullUp]);
      expect(finished.nextLoads.keys, [entries[0].id], reason: 'no next time for the Tabata');
    });

    test('E03-REQ-13.1 a cut write: still running, no template changed (load, reps, RPE)', () async {
      final before = await db.select(db.templateItems).get();
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      await noteAll(first.id, 3, weight: 60, reps: 10);
      repository.beforeCommit = (op) async {
        if (op == 'finish') throw StateError('coupure');
      };
      expect(await repository.finish(), isA<Error<FinishedWorkout>>());
      expect((await db.select(db.sessions).getSingle()).endedAt, isNull);
      expect(okValue(await repository.hasActive()), isTrue);
      expect(await db.select(db.templateItems).get(), before);
    });

    test('E03-REQ-02.1 the next launch proposes the load and reps written in the template', () async {
      await doBench(upperId, [(60, 10, null), (60, 10, null), (60, 10, null)]);
      clock.advance(const Duration(days: 2));
      okValue(await repository.launch(upperId));
      final bench = (await active(repository)).entries.first;
      expect((bench.plannedWeightKg, bench.plannedReps), (62.5, 6));
      final row = await (db.select(db.sessionEntries)..where((e) => e.id.equals(bench.id))).getSingle();
      expect(row.plannedReps, 6);
    });

    test('a replacement does not take the reps of the template exercise; going back to it does', () async {
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u1'))).write(const TemplateItemsCompanion(referenceReps: Value(7)));
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      expect(first.plannedReps, 7);
      okValue(await repository.replaceExercise(first.id, 'developpe-couche-avec-halteres', SwapReason.machineTaken));
      expect((await active(repository)).entries.first.plannedReps, isNull);
      okValue(await repository.replaceExercise(first.id, bench, SwapReason.machineTaken));
      expect((await active(repository)).entries.first.plannedReps, 7);
    });

    test('a kept replacement without a set takes the planned load and no reps', () async {
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u1'))).write(const TemplateItemsCompanion(referenceReps: Value(7)));
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, 'developpe-couche-avec-halteres', SwapReason.preferred));
      okValue(await repository.noteSet(entryId: (await active(repository)).entries[1].id, weightKg: 40, reps: 10));
      okValue(await repository.finish());
      final u1 = await (db.select(db.templateItems)..where((i) => i.id.equals('u1'))).getSingle();
      expect((u1.exerciseId, u1.referenceWeightKg, u1.referenceReps), ('developpe-couche-avec-halteres', 30, null));
    });
  });

  group('story E03 3.2 loads that respect the target physique (INV-8)', () {
    const squat = 'squat-avec-barre';

    /// Squat à la barre en fin de « Haut » : 3 × 6-8 à 62,5 kg.
    Future<void> addSquat() => db
        .into(db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: 'u4',
            templateId: upperId,
            position: 3,
            exerciseId: const Value(squat),
            format: ExerciseFormat.series,
            sets: const Value(3),
            repsMin: const Value(6),
            repsMax: const Value(8),
            referenceWeightKg: const Value(62.5),
          ),
        );

    Future<void> setPhysique(PhysiqueTarget physique) =>
        db.into(db.profiles).insertOnConflictUpdate(profileRow(GlobalGoal.muscleGain, physique, clock.current));

    /// « Haut » : développé couché 3 × [benchReps] à [benchKg], squat 3 × 8 à 62,5 kg, puis fin.
    /// Développé 60 × 10 : pecs 80. Squat 62,5 × 8 : jambes 79,2, soit 0,99. Sa montée à 65 kg × 6 demande
    /// 65 × (1 + 8/30) = 82,3, soit 1,03.
    Future<FinishedWorkout> benchAndSquat({double benchKg = 60, int benchReps = 10}) async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      await noteAll(entries.first.id, 3, weight: benchKg, reps: benchReps);
      await noteAll(entries.firstWhere((e) => e.exerciseId == squat).id, 3, weight: 62.5, reps: 8);
      return okValue(await repository.finish());
    }

    Future<(double?, int?)> squatItem() async {
      final u4 = await (db.select(db.templateItems)..where((i) => i.id.equals('u4'))).getSingle();
      return (u4.referenceWeightKg, u4.referenceReps);
    }

    setUp(addSquat);

    test('E03-REQ-11.1, 12.1 Gymnaste: the squat increase would make legs 1.03, the done load is kept', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      final finished = await benchAndSquat();
      expect(await squatItem(), (62.5, 8), reason: 'the load of the template and the top of the range, like RPE 10');
      final entry = finished.entries.firstWhere((e) => e.exerciseId == squat);
      final next = finished.nextLoads[entry.id]!;
      expect(
        (next.weightKg, next.reps, next.hint, next.ratioGroup),
        (62.5, 8, ProgressionHint.ratio, MuscleGroup.legs),
      );
      final bench = finished.nextLoads[finished.entries.first.id]!;
      expect((bench.weightKg, bench.hint, bench.ratioGroup), (62.5, ProgressionHint.step, null));
      expect((await templateNext())['u1'], (62.5, 6, null), reason: 'the bench increase leaves every ratio in place');
    });

    test(
      'E06-REQ-67.3, INV-8 Progress shows the ratio that kept the squat load: legs 0.99 for 0.9, on target',
      () async {
        await setPhysique(PhysiqueTarget.gymnast);
        final finished = await benchAndSquat();
        final squatEntry = finished.entries.firstWhere((e) => e.exerciseId == squat);
        expect(finished.nextLoads[squatEntry.id]!.ratioGroup, MuscleGroup.legs);
        final progress = okValue(
          await ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: clock.now), now: clock.now).load(),
        );
        // Développé 60 × 10 : pecs 80 ; squat 62,5 × 8 : jambes 79,2, soit 0,99 (Epley, sans plafond, E03).
        expect(progress.physiqueLoads[MuscleGroup.chest], closeTo(80, 1e-9));
        final legs = progress.physiqueRatios.firstWhere((r) => r.group == MuscleGroup.legs);
        expect((legs.state, legs.target, legs.band), (PhysiqueState.ratio, 0.9, RatioBand.within));
        expect(legs.ratio, closeTo(62.5 * (1 + 8 / 30) / 80, 1e-9));
      },
    );

    test('E03-REQ-11.2 Sprinter (legs 1.4): the same increase brings legs closer to the target, accepted', () async {
      await setPhysique(PhysiqueTarget.sprinter);
      final finished = await benchAndSquat();
      expect(await squatItem(), (65, 6));
      // Le développé monte aussi, même si les jambes (0,99 pour 1,4) traînent : les pecs ne sont jamais retenus.
      final bench = finished.nextLoads[finished.entries.first.id]!;
      expect((bench.weightKg, bench.reps, bench.ratioGroup), (62.5, 6, null));
    });

    test('E03-REQ-11.1 no physique (no profile): double progression alone', () async {
      await benchAndSquat();
      expect(await squatItem(), (65, 6));
    });

    test('INV-8 only the finished Séances of the 8 weeks before the end count, the current one included', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      // Un développé à 100 × 10 (pecs 133) mettrait les jambes à 0,6 : la montée du squat les rapprocherait de 0,9.
      okValue(await repository.launch(upperId));
      await noteAll((await active(repository)).entries.first.id, 3, weight: 100, reps: 10);
      okValue(await repository.finish());

      clock.advance(const Duration(days: 57));
      await benchAndSquat();
      expect(await squatItem(), (62.5, 8), reason: '57 days before: out of the window, chest 80 from this Séance');

      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u4'))).write(const TemplateItemsCompanion(referenceWeightKg: Value(62.5)));
      okValue(await repository.launch(upperId));
      await noteAll((await active(repository)).entries.first.id, 3, weight: 100, reps: 10);
      okValue(await repository.finish());
      clock.advance(const Duration(days: 55));
      await benchAndSquat();
      expect(await squatItem(), (65, 6), reason: '55 days before: in the window, chest 133');
    });

    test('E07-REQ-21.1 the rounds of an EMOM or a Tabata stay out of the group loads; the Séance ends well', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      // Développé à 100 × 10, en EMOM puis en Tabata : comptés, ils mettraient les pecs à 133 et feraient passer la
      // montée du squat (test des 8 semaines plus haut).
      for (final (i, format) in [ExerciseFormat.emom, ExerciseFormat.tabata].indexed) {
        await db
            .into(db.templateItems)
            .insert(
              TemplateItemsCompanion.insert(
                id: 'r$i',
                templateId: upperId,
                position: 4 + i,
                exerciseId: const Value(bench),
                format: format,
                rounds: const Value(4),
                referenceWeightKg: const Value(100),
              ),
            );
      }
      Future<void> doRounds() async {
        for (final e in (await active(repository)).entries.where((e) => e.isInterval)) {
          okValue(await repository.startClock(e.id, weightKg: 100, reps: 10));
          expect(okValue(await repository.noteRounds(e.id, upTo: 4, weightKg: 100, reps: 10)), 4);
        }
      }

      // Dans une séance passée de la fenêtre, puis dans la séance qui se termine.
      okValue(await repository.launch(upperId));
      await doRounds();
      okValue(await repository.finish());
      clock.advance(const Duration(days: 2));
      okValue(await repository.launch(upperId));
      await doRounds();
      final entries = (await active(repository)).entries;
      await noteAll(entries.first.id, 3, weight: 60, reps: 10);
      await noteAll(entries.firstWhere((e) => e.exerciseId == squat).id, 3, weight: 62.5, reps: 8);
      final finished = okValue(await repository.finish());

      expect(await squatItem(), (62.5, 8), reason: 'chest 80 from the sets alone, the increase is still held');
      final rounds = finished.entries.where((e) => e.isInterval).map((e) => e.id);
      expect(finished.nextRoundReps.keys, unorderedEquals(rounds));
      expect(finished.nextLoads.keys.toSet().intersection(rounds.toSet()), isEmpty);
    });

    test('E07-REQ-20.1, 21.1 the rounds of an AMRAP stay out of the group loads and move no load', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      // Développé à 100 × 10 en AMRAP : compté, il mettrait les pecs à 133 et ferait passer la montée du squat.
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'r0',
              templateId: upperId,
              position: 4,
              exerciseId: const Value(bench),
              format: ExerciseFormat.amrap,
              sets: const Value(3),
              referenceWeightKg: const Value(100),
            ),
          );
      Future<String> doRounds() async {
        final id = (await active(repository)).entries.firstWhere((e) => e.isAmrap).id;
        okValue(await repository.startAmrap(id));
        for (var i = 0; i < 4; i++) {
          expect(okValue(await repository.noteAmrapSet(id, weightKg: 100, reps: 10)), isTrue);
        }
        return id;
      }

      // Dans une séance passée de la fenêtre, puis dans la séance qui se termine.
      okValue(await repository.launch(upperId));
      await doRounds();
      okValue(await repository.finish());
      clock.advance(const Duration(days: 2));
      okValue(await repository.launch(upperId));
      final amrapEntry = await doRounds();
      final entries = (await active(repository)).entries;
      await noteAll(entries.first.id, 3, weight: 60, reps: 10);
      await noteAll(entries.firstWhere((e) => e.exerciseId == squat).id, 3, weight: 62.5, reps: 8);
      final finished = okValue(await repository.finish());

      expect(await squatItem(), (62.5, 8), reason: 'chest 80 from the sets alone, the increase is still held');
      expect(finished.nextLoads.keys, isNot(contains(amrapEntry)));
      expect(finished.nextAmraps, {amrapEntry: (rounds: 5, weightKg: 100.0)});
      expect((await templateNext())['r0'], (100, null, null));
    });

    test('an abandoned Séance does not count', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      okValue(await repository.launch(upperId));
      await noteAll((await active(repository)).entries.first.id, 3, weight: 100, reps: 10);
      okValue(await repository.abandon());
      await benchAndSquat();
      expect(await squatItem(), (62.5, 8));
    });

    test(
      'the equipment set on the exercise is the one of its factor: a leg press set to barbell counts as a bar',
      () async {
        // Sans réglage, la presse à cuisses (machine) compte 0,6 ; réglée sur la barre, elle compte comme un squat.
        await setPhysique(PhysiqueTarget.gymnast);
        await (db.update(
          db.templateItems,
        )..where((i) => i.id.equals('u4'))).write(const TemplateItemsCompanion(exerciseId: Value('presse-a-cuisses')));
        await db
            .into(db.exerciseSettings)
            .insert(
              ExerciseSettingsCompanion.insert(
                exerciseId: 'presse-a-cuisses',
                equipment: const Value(Equipment.barbell),
              ),
            );
        okValue(await repository.launch(upperId));
        final entries = (await active(repository)).entries;
        await noteAll(entries.first.id, 3, weight: 60, reps: 10);
        await noteAll(entries.last.id, 3, weight: 62.5, reps: 8);
        okValue(await repository.finish());
        expect(await squatItem(), (62.5, 8));
      },
    );

    /// Presse à cuisses à la place du squat de « Haut » (3 × 6-8 à 230 lb), développé 60 × 10 (pecs 80), presse 3 × 8.
    /// 230 lb (104,3 kg) × 8 : 132,1 × 0,6 = 79,3, soit 0,99. Le cran suivant (235 lb) × 6 demande 81, soit 1,01.
    Future<(double?, int?)> pressAfterBench() async {
      await (db.update(db.templateItems)..where((i) => i.id.equals('u4'))).write(
        TemplateItemsCompanion(exerciseId: const Value('presse-a-cuisses'), referenceWeightKg: Value(lbsToKg(230))),
      );
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      await noteAll(entries.first.id, 3, weight: 60, reps: 10);
      await noteAll(entries.last.id, 3, weight: lbsToKg(230), reps: 8);
      okValue(await repository.finish());
      return squatItem();
    }

    /// Une séance avec un squat léger (40 × 8), terminée il y a [daysAgo] jours.
    Future<void> lightSquat({required int daysAgo}) async {
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      await noteAll(entries.firstWhere((e) => e.exerciseId == squat).id, 1, reps: 8);
      okValue(await repository.finish());
      clock.advance(Duration(days: daysAgo));
    }

    test('E03-REQ-10.4 a squat 55 days ago: the leg press is not checked, it goes up', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      await lightSquat(daysAgo: 55);
      final (weight, reps) = await pressAfterBench();
      expect(weight, greaterThan(lbsToKg(230) + 1));
      expect(reps, 6);
    });

    test('E03-REQ-10.5 last squat 9 weeks ago: the leg press makes the legs, its increase is held', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      await lightSquat(daysAgo: 63);
      expect(await pressAfterBench(), (lbsToKg(230), 8));
    });

    /// « Haut » avec le squat en 3 × 8-12, jambes déjà à 1,225 des pecs : squat 70 × 12 (98) pour un développé à 80.
    Future<FinishedWorkout> legsAlreadyAhead() async {
      await (db.update(db.templateItems)..where((i) => i.id.equals('u4'))).write(
        const TemplateItemsCompanion(repsMin: Value(8), repsMax: Value(12), referenceWeightKg: Value(70)),
      );
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      await noteAll(entries.first.id, 3, weight: 60, reps: 10);
      await noteAll(entries.firstWhere((e) => e.exerciseId == squat).id, 3, weight: 70, reps: 12);
      return okValue(await repository.finish());
    }

    test(
      'E03-REQ-11.1 legs already above the tolerance: the squat does not go up, even for less than its 1RM',
      () async {
        await setPhysique(PhysiqueTarget.gymnast);
        final finished = await legsAlreadyAhead();
        // La montée à 72,5 demande 96,7, sous les 98 déjà montrés : le rapport reste sorti, donc la charge reste.
        expect(await squatItem(), (70, 12));
        expect(finished.nextLoads.values.map((n) => n.ratioGroup), contains(MuscleGroup.legs));
      },
    );

    test('E03-REQ-06, 11.1 squat done heavier than planned, legs out: the template keeps its load', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      await noteAll(entries.first.id, 3, weight: 60, reps: 10);
      final id = entries.firstWhere((e) => e.exerciseId == squat).id;
      await noteAll(id, 3, weight: 75, reps: 6);
      final finished = okValue(await repository.finish());
      expect(await squatItem(), (62.5, 8), reason: 'legs 90 / 80 = 1.125 for 0.9: 75 kg is not written');
      expect(finished.nextLoads[id]!.weightKg, 62.5);
      expect(finished.nextLoads[id]!.ratioGroup, MuscleGroup.legs);
    });

    /// Squat choisi comme mouvement à faire progresser : une seule série touche le haut de 6-8, à 62,5 kg.
    Future<FinishedWorkout> focusSquat() async {
      okValue(await FocusRepository(db, catalogue, now: clock.now).choose(squat));
      okValue(await repository.launch(upperId));
      final entries = (await active(repository)).entries;
      await noteAll(entries.firstWhere((e) => e.exerciseId == bench).id, 3, weight: 60, reps: 10);
      final id = entries.firstWhere((e) => e.exerciseId == squat).id;
      for (final reps in [8, 7, 7]) {
        okValue(await repository.noteSet(entryId: id, weightKg: 62.5, reps: reps));
      }
      return okValue(await repository.finish());
    }

    test('stories 3.2 and 3.3: a focus movement whose group leaves its ratio keeps its load too', () async {
      await setPhysique(PhysiqueTarget.gymnast);
      final finished = await focusSquat();
      expect(await squatItem(), (62.5, 8));
      final entry = finished.entries.firstWhere((e) => e.exerciseId == squat);
      expect(finished.nextLoads[entry.id]!.ratioGroup, MuscleGroup.legs);
    });

    test('stories 3.2 and 3.3: within its ratio, a focus movement still goes up on one set at the top', () async {
      await setPhysique(PhysiqueTarget.sprinter);
      await focusSquat();
      expect(await squatItem(), (65, 6));
    });
  });

  group('E08-REQ-02 to 04 loads, preferences and summary', () {
    const x = 'developpe-couche-avec-halteres';
    const y = 'developpe-couche-a-la-smith-machine';
    const z = 'developpe-incline-avec-halteres';

    Future<TemplateItem> item(String id) => (db.select(db.templateItems)..where((i) => i.id.equals(id))).getSingle();

    /// Lance Haut ; renvoie l'entrée du développé couché.
    Future<String> launched() async {
      okValue(await repository.launch(upperId));
      return (await active(repository)).entries.first.id;
    }

    Future<String> replace(String entryId, String exerciseId, SwapReason reason) async =>
        okValue(await repository.replaceExercise(entryId, exerciseId, reason));

    /// Les entrées de l'élément u1 : exercice, exercice remplacé, gardé.
    Future<List<(String?, String?, bool)>> element() async => [
      for (final e in (await active(repository)).entries)
        if (e.templateItemId == 'u1') (e.exerciseId, e.swappedFromExerciseId, e.isKeptInTemplate),
    ];

    Future<void> note(String entryId, double weight, {int reps = 8, double? rpe}) async =>
        okValue(await repository.noteSet(entryId: entryId, weightKg: weight, reps: reps, rpe: rpe));

    Future<void> focusOn(String exerciseId, {int at = 100}) => db
        .into(db.exerciseSettings)
        .insert(ExerciseSettingsCompanion.insert(exerciseId: exerciseId, focusedAt: Value(at)));

    Future<Map<String, int>> focus() async => {
      for (final s in await db.select(db.exerciseSettings).get()) s.exerciseId: ?s.focusedAt,
    };

    /// Un ancien programme, inactif, qui fait [exerciseId] en séries à [weight].
    Future<void> oldProgram(String exerciseId, double weight) async {
      await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'a-old', name: 'Ancien', isActive: false));
      await db
          .into(db.sessionTemplates)
          .insert(SessionTemplatesCompanion.insert(id: 'a-old-t', programId: 'a-old', name: 'Ancien', position: 0));
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'a-old-i',
              templateId: 'a-old-t',
              position: 0,
              exerciseId: Value(exerciseId),
              format: ExerciseFormat.series,
              sets: const Value(3),
              repsMin: const Value(8),
              repsMax: const Value(12),
              referenceWeightKg: Value(weight),
            ),
          );
    }

    test('E08-REQ-02.2 launch without references: no loaded exercise at 0 kg; the template is not written', () async {
      await db.update(db.templateItems).write(const TemplateItemsCompanion(referenceWeightKg: Value(null)));
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u2'))).write(const TemplateItemsCompanion(referenceWeightKg: Value(0)));
      final before = await db.select(db.templateItems).get();
      await launched();
      final entries = (await active(repository)).entries;
      expect(entries[0].plannedWeightKg, 40, reason: 'jamais fait : charge courante à la barre');
      expect(entries[1].plannedWeightKg, greaterThan(0), reason: '0 kg à la poulie n\'est pas une charge');
      expect(entries[2].plannedWeightKg, isNull, reason: 'tractions sans charge');
      expect(await db.select(db.templateItems).get(), before);
    });

    test('E08-REQ-02.1 launch without a reference: the last load done in sets', () async {
      final first = await launched();
      await note(first, 72.5);
      okValue(await repository.finish());
      clock.advance(const Duration(days: 2));
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u1'))).write(const TemplateItemsCompanion(referenceWeightKg: Value(null)));
      await launched();
      expect((await active(repository)).entries.first.plannedWeightKg, 72.5);
    });

    test('E08-REQ-02 replaced, then back to an exercise without a reference: its starting load again', () async {
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u1'))).write(const TemplateItemsCompanion(referenceWeightKg: Value(null)));
      final first = await launched();
      await replace(first, x, SwapReason.machineTaken);
      await replace(first, bench, SwapReason.machineTaken);
      expect((await active(repository)).entries.first.plannedWeightKg, 40);
    });

    test(
      'E08-REQ-03.1 a focus movement replaced for good: the template and the choice go to the replacement',
      () async {
        await focusOn(bench);
        final first = await launched();
        await replace(first, x, SwapReason.preferred);
        await note(first, 24);
        expect(await focus(), {bench: 100}, reason: 'rien avant la fin');
        okValue(await repository.finish());
        expect((await item('u1')).exerciseId, x);
        expect(await focus(), {x: 100});
      },
    );

    test('E08-REQ-03.1 both already chosen: no duplicate, the replacement keeps its rank', () async {
      await focusOn(bench);
      await focusOn(x, at: 200);
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await note(first, 24);
      okValue(await repository.finish());
      expect(await focus(), {x: 200});
    });

    test('E08-REQ-03.1 INV-2 machine taken: the choice stays', () async {
      await focusOn(bench);
      final first = await launched();
      await replace(first, x, SwapReason.machineTaken);
      await note(first, 24);
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, bench);
      expect(await focus(), {bench: 100});
    });

    test('E08-REQ-03.1 INV-3 the end is cut: still running, neither the template nor the choice moves', () async {
      await focusOn(bench);
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await note(first, 24);
      final items = await db.select(db.templateItems).get();
      repository.beforeCommit = (op) async {
        if (op == 'finish') throw StateError('disque plein');
      };
      expect(await repository.finish(), isA<Error<Object?>>());
      expect(await db.select(db.templateItems).get(), items);
      expect(await focus(), {bench: 100});
      expect((await active(repository)).entries.first.isKeptInTemplate, isTrue);
    });

    test('E08-REQ-03.2 X preferred without a set, then Y and Z machine taken: the template takes X', () async {
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await replace(first, y, SwapReason.machineTaken);
      expect(await element(), [(y, x, false)]);
      await replace(first, z, SwapReason.machineTaken);
      expect(await element(), [(z, x, false)]);
      await note(first, 20);
      okValue(await repository.finish());
      final u1 = await item('u1');
      expect((u1.exerciseId, u1.referenceReps, u1.referenceRpe), (x, null, null));
      expect(u1.referenceWeightKg, 20, reason: 'jamais fait, plus d\'entrée : sa charge de départ');
      expect((await item('f1')).exerciseId, bench);
    });

    test('E08-REQ-03.2 X preferred with sets, then Y machine taken: X with its last load, Y in the Séance', () async {
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await note(first, 26, rpe: 8);
      final second = await replace(first, y, SwapReason.machineTaken);
      expect(await element(), [(x, bench, true), (y, bench, false)]);
      await note(second, 50);
      okValue(await repository.finish());
      final u1 = await item('u1');
      expect((u1.exerciseId, u1.referenceWeightKg, u1.referenceRpe), (x, 26, 8));
    });

    test(
      'E08-REQ-03.1, 03.2 X preferred and done, then Y preferred and done: Y wins, with its load and the choice',
      () async {
        await focusOn(bench);
        final first = await launched();
        await replace(first, x, SwapReason.preferred);
        await note(first, 26, rpe: 8);
        final second = await replace(first, y, SwapReason.preferred);
        await note(second, 50, rpe: 9);
        expect(await element(), [(x, bench, true), (y, bench, true)]);
        okValue(await repository.finish());
        final u1 = await item('u1');
        expect((u1.exerciseId, u1.referenceWeightKg, u1.referenceRpe), (y, 50, 9));
        expect(await focus(), {y: 100});
      },
    );

    test('E08-REQ-03.2 X preferred, Y done, then Z machine taken: Y keeps the preference for X', () async {
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await replace(first, y, SwapReason.machineTaken);
      await note(first, 50);
      final second = await replace(first, z, SwapReason.machineTaken);
      expect(await element(), [(y, x, false), (z, bench, false)]);
      await note(second, 20);
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, x);
    });

    test('E08-REQ-03.2 X preferred, Y, then X again even as « machine prise »: X is kept', () async {
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await replace(first, y, SwapReason.machineTaken);
      final choices = okValue(await repository.replacements(first));
      expect((choices.originExerciseId, choices.preferredExerciseId), (bench, x));
      await replace(first, x, SwapReason.machineTaken);
      expect(await element(), [(x, bench, true)]);
      expect((await active(repository)).entries.first.swapReason, SwapReason.preferred);
      await note(first, 26);
      okValue(await repository.finish());
      expect(((await item('u1')).exerciseId, (await item('u1')).referenceWeightKg), (x, 26));
    });

    test('E08-REQ-03.2 X preferred, then the template exercise as « machine prise »: X waits', () async {
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await replace(first, bench, SwapReason.machineTaken);
      expect(await element(), [(bench, x, false)]);
      final e = (await active(repository)).entries.first;
      expect((e.isReplacement, e.plannedWeightKg), (false, 60));
      await repository.setFavorite(first, true);
      expect(await element(), [
        (bench, x, false),
      ], reason: 'un favori sur l\'exercice prévu : une préférence, rien d\'autre');
      await note(first, 60);
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, x);
    });

    for (final sets in [0, 1]) {
      test('E08-REQ-03.2 X preferred ($sets set), Y, then the template exercise preferred: unchanged', () async {
        await focusOn(bench);
        var entry = await launched();
        await replace(entry, x, SwapReason.preferred);
        if (sets > 0) await note(entry, 26);
        entry = await replace(entry, y, SwapReason.machineTaken);
        if (sets > 0) await note(entry, 50);
        entry = await replace(entry, bench, SwapReason.preferred);
        expect((await element()).last, (bench, null, false));
        expect((await element()).map((e) => e.$3), everyElement(isFalse));
        await note(entry, 60);
        okValue(await repository.finish());
        expect((await item('u1')).exerciseId, bench);
        expect(await focus(), {bench: 100});
      });
    }

    test('E08-REQ-03.2 Y done while X waits, then the template exercise preferred: nothing waits any more', () async {
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await replace(first, y, SwapReason.machineTaken);
      await note(first, 50);
      final second = await replace(first, bench, SwapReason.preferred);
      expect(await element(), [(y, bench, false), (bench, null, false)]);
      await note(second, 60);
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, bench);
    });

    test('E08-REQ-03.2 a star on Y keeps Y; removed, X waits again', () async {
      final first = await launched();
      await replace(first, x, SwapReason.preferred);
      await replace(first, y, SwapReason.machineTaken);
      okValue(await repository.setFavorite(first, true));
      expect(await element(), [(y, x, true)]);
      okValue(await repository.setFavorite(first, false));
      expect(await element(), [(y, x, false)]);
      await note(first, 50);
      okValue(await repository.finish());
      expect((await item('u1')).exerciseId, x);
    });

    test('E08-REQ-04.1 26 kg in an old program, 24 kg in the current one: the summary tells the current one', () async {
      // L'ancien est rangé avant en base, avec une fourchette plus haute (8-12) qui ne ferait pas monter la charge.
      await oldProgram(x, 26);
      await (db.delete(db.templateItems)..where((i) => i.id.equals('f1'))).go();
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'f1',
              templateId: fullBodyId,
              position: 0,
              exerciseId: const Value(x),
              format: ExerciseFormat.series,
              sets: const Value(3),
              repsMin: const Value(6),
              repsMax: const Value(10),
              referenceWeightKg: const Value(24),
            ),
          );
      final first = await launched();
      await replace(first, x, SwapReason.machineTaken);
      for (var i = 0; i < 3; i++) {
        await note(first, 24, reps: 10);
      }
      final next = okValue(await repository.finish()).nextLoads[first]!;
      final f1 = await item('f1'), old = await item('a-old-i');
      expect((next.weightKg, next.reps), (f1.referenceWeightKg, f1.referenceReps));
      expect((f1.referenceWeightKg, f1.referenceReps), (26, 6));
      expect((old.referenceWeightKg, old.referenceReps), (24, 11), reason: 'l\'ancien programme est écrit comme avant');
    });

    test('E08-REQ-04.1 an exercise only an old program does: no next time announced', () async {
      await oldProgram(x, 26);
      final first = await launched();
      await replace(first, x, SwapReason.machineTaken);
      await note(first, 24);
      final finished = okValue(await repository.finish());
      expect(finished.nextLoads, isEmpty);
      expect((await item('a-old-i')).referenceWeightKg, 24);
    });

    test('E08-REQ-04.2 the last set clears the finished rest with it; cut, neither is written (INV-3)', () async {
      await (db.delete(db.templateItems)..where((i) => i.id.isIn(['u2', 'u3']))).go();
      final first = await launched();
      await note(first, 60);
      await note(first, 60);
      okValue(await repository.startRest(90));
      clock.advance(const Duration(seconds: 91));
      repository.beforeCommit = (op) async {
        if (op == 'noteSet') throw StateError('disque plein');
      };
      expect(await repository.noteSet(entryId: first, weightKg: 60, reps: 8), isA<Error<Object?>>());
      var w = await active(repository);
      expect((w.entries.single.sets.length, w.restEndsAt != null, w.restSeconds), (2, true, 90));
      repository.beforeCommit = null;
      await note(first, 60);
      w = await active(repository);
      expect((w.allSetsDone, w.currentEntryId, w.restEndsAt, w.restSeconds), (true, null, null, null));
    });
  });

  group('story 3.3 focus movements (E03-REQ-17, 18)', () {
    late FocusRepository focus;
    setUp(() => focus = FocusRepository(db, catalogue, now: clock.now));

    Future<List<(String, int, String?)>> templateOrder(String templateId) async => [
      for (final i
          in await (db.select(db.templateItems)
                ..where((i) => i.templateId.equals(templateId))
                ..orderBy([(i) => OrderingTerm(expression: i.position)]))
              .get())
        (i.id, i.position, i.groupKey),
    ];

    test('17.1 pull-ups chosen: first in the Séance, then the order of Haut; Haut unchanged', () async {
      okValue(await focus.choose(pullUp));
      final before = await templateOrder(upperId);
      okValue(await repository.launch(upperId));
      final w = await active(repository);
      expect(w.entries.map((e) => e.exerciseId), [pullUp, bench, cableCrunch]);
      expect(w.entries.map((e) => e.position), [0, 1, 2]);
      expect(w.currentEntry!.exerciseId, pullUp, reason: 'the first exercise to do');
      expect(w.entries.map((e) => e.templateItemId), ['u3', 'u1', 'u2']);
      expect(await templateOrder(upperId), before);
    });

    test('17.1 with its superset: the crunch and pull-ups first, in their order; then the rest', () async {
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.isIn(['u2', 'u3']))).write(const TemplateItemsCompanion(groupKey: Value('ss')));
      okValue(await focus.choose(pullUp));
      okValue(await repository.launch(upperId));
      final w = await active(repository);
      expect(w.entries.map((e) => (e.exerciseId, e.groupKey)), [(cableCrunch, 'ss'), (pullUp, 'ss'), (bench, null)]);
    });

    test('17.1 two chosen in the same Séance: both first, in the order of the template', () async {
      okValue(await focus.choose(pullUp));
      okValue(await focus.choose(cableCrunch));
      okValue(await repository.launch(upperId));
      expect((await active(repository)).entries.map((e) => e.exerciseId), [cableCrunch, pullUp, bench]);
    });

    test('16.3 removed: back in its place at the next launch', () async {
      okValue(await focus.choose(pullUp));
      okValue(await focus.remove(pullUp));
      okValue(await repository.launch(upperId));
      expect((await active(repository)).entries.map((e) => e.exerciseId), [bench, cableCrunch, pullUp]);
    });

    /// Lance Haut, note [done] sur le développé couché (3 × 6-10 dans Haut, 3 × 8-12 dans Full body), termine.
    Future<FinishedWorkout> doBench(List<(double, int, double?)> done) async {
      okValue(await repository.launch(upperId));
      final entry = (await active(repository)).entries.firstWhere((e) => e.exerciseId == bench);
      for (final (w, r, rpe) in done) {
        okValue(await repository.noteSet(entryId: entry.id, weightKg: w, reps: r, rpe: rpe));
      }
      return okValue(await repository.finish());
    }

    test('18.1 bench chosen, one set at the top of Haut (60 × 10, 8, 7): the load goes up in Haut', () async {
      okValue(await focus.choose(bench));
      final finished = await doBench([(60, 10, null), (60, 8, null), (60, 7, null)]);
      final next = await templateNext();
      expect(next['u1'], (62.5, 6, null), reason: 'focus: one set touches the top of 6-10, one step');
      expect(next['f1'], (60, 8, null), reason: 'no set at the top of 8-12 in Full body: reps first');
      final entry = finished.entries.single;
      expect((finished.nextLoads[entry.id]!.weightKg, finished.nextLoads[entry.id]!.reps), (62.5, 6));
    });

    test('18.1 the set at the top noted RPE 10: the load is held (E03-REQ-07)', () async {
      okValue(await focus.choose(bench));
      await doBench([(60, 10, 10), (60, 8, null), (60, 7, null)]);
      expect((await templateNext())['u1'], (60, 10, null));
    });

    test('16.3 not chosen, or removed: same load, one more rep (story 1 rule)', () async {
      okValue(await focus.choose(bench));
      okValue(await focus.remove(bench));
      await doBench([(60, 10, null), (60, 8, null), (60, 7, null)]);
      expect((await templateNext())['u1'], (60, 8, null));
    });

    test('INV-5 choose, launch and finish touch only the local base: no network in this path', () async {
      // Base en mémoire, aucun client réseau injecté : le parcours entier passe sans connexion.
      okValue(await focus.choose('developpe-militaire'));
      final added = await (db.select(
        db.templateItems,
      )..where((i) => i.exerciseId.equals('developpe-militaire'))).getSingle();
      expect(added.templateId, upperId, reason: 'no shoulder item anywhere: first template of the program');
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      expect(first.exerciseId, 'developpe-militaire');
      expect(first.plannedWeightKg, 30);
      await noteAll(first.id, 1, weight: 30, reps: 12);
      okValue(await repository.finish());
      expect(
        (await (db.select(db.templateItems)..where((i) => i.id.equals(added.id))).getSingle()).referenceWeightKg,
        32.5,
        reason: 'one set at the top of 8-12: one step',
      );
    });
  });

  group('story 7.1 EMOM and Tabata (E07, AD-10)', () {
    setUp(() => seedFormats(db));

    Future<CurrentWorkout> launchFormats() async {
      okValue(await repository.launch(formatsId));
      return active(repository);
    }

    Matcher failure(WorkoutFailure f) =>
        isA<Error<Object?>>().having((e) => (e.error as WorkoutException).failure, 'failure', f);

    test('the Séance reads the settings of each format, and the moves and muscle of a circuit', () async {
      final w = await launchFormats();
      final [emom, tabata, amrap, circuitAmrap] = w.entries;
      expect(
        (emom.isInterval, emom.rounds, emom.everySeconds, emom.roundReps, emom.plannedWeightKg),
        (true, 10, 60, 5, 20),
      );
      expect(emom.intervalPlan!.totalSeconds, 600);
      expect(
        (tabata.isInterval, tabata.isCircuit, tabata.name, tabata.muscle),
        (true, true, 'Tabata épaules', Muscle.shoulders),
      );
      expect((tabata.rounds, tabata.workSeconds, tabata.offSeconds, tabata.roundReps), (10, 30, 30, 12));
      expect(tabata.moves, shoulderMoves);
      expect(tabata.moveOf(1), 'Élévations latérales');
      expect(tabata.moveOf(11), 'Élévations latérales');
      expect((amrap.isInterval, amrap.isTimed), (false, true));
      expect((amrap.isAmrap, amrap.timeSeconds, amrap.rounds), (true, 600, null));
      // Les 10 rounds de son Tabata ne sont pas des tours visés.
      expect((circuitAmrap.isAmrap, circuitAmrap.rounds), (true, null));
      expect(circuitAmrap.moves, shoulderMoves);
    });

    test('a circuit without copied settings takes its own (Tabata épaules from the PWA)', () async {
      await (db.update(db.templateItems)..where((i) => i.id.equals('x2'))).write(
        const TemplateItemsCompanion(
          rounds: Value(null),
          workSeconds: Value(null),
          offSeconds: Value(null),
          repsMin: Value(null),
          repsMax: Value(null),
          referenceWeightKg: Value(null),
        ),
      );
      final tabata = (await launchFormats()).entries[1];
      expect(
        (tabata.rounds, tabata.workSeconds, tabata.offSeconds, tabata.roundReps, tabata.plannedWeightKg),
        (10, 30, 30, 12, 5),
      );
    });

    test('E07-REQ-06.1 the clock writes its end time and its entry; the rest in progress stops', () async {
      final w = await launchFormats();
      okValue(await repository.startRest(90));
      final endsAt = okValue(await repository.startClock(w.entries.first.id, weightKg: 20, reps: 5));
      expect(endsAt, clock.current.add(const Duration(seconds: 600)));
      final after = await active(repository);
      expect((after.clockEntryId, after.clockEndsAt, after.restEndsAt), (w.entries.first.id, endsAt, null));
      expect(after.clockEntry!.id, w.entries.first.id);
      // Le même chrono relancé rend la même heure de fin.
      clock.advance(const Duration(seconds: 5));
      expect(okValue(await repository.startClock(w.entries.first.id, weightKg: 20, reps: 5)), endsAt);
    });

    test('the arrows do not stop the clock; a second clock waits for the first', () async {
      final w = await launchFormats();
      final endsAt = okValue(await repository.startClock(w.entries[0].id, weightKg: 20, reps: 5));
      okValue(await repository.moveCursor(w.entries[1].id));
      expect((await active(repository)).clockEndsAt, endsAt);
      expect(await repository.startClock(w.entries[1].id, weightKg: 20, reps: 5), failure(WorkoutFailure.clockRunning));
      clock.advance(const Duration(minutes: 11));
      // Le premier est fini : le second se lance, et les rounds du premier pas encore écrits le sont (INV-3).
      expect(await repository.startClock(w.entries[1].id, weightKg: 5, reps: 12), isA<Ok<DateTime>>());
      final after = await active(repository);
      expect(after.clockEntryId, w.entries[1].id);
      expect(after.entries[0].sets.map((s) => (s.weightKg, s.reps)), List.filled(10, (20.0, 5)));
      expect(after.entries[1].sets, isEmpty);
    });

    test('the end time returned is the one read back, whatever the microseconds of the phone', () async {
      clock.current = DateTime(2026, 12, 21, 18, 30, 0, 123, 456);
      final w = await launchFormats();
      final endsAt = okValue(await repository.startClock(w.entries.first.id, weightKg: 20, reps: 5));
      expect((await active(repository)).clockEndsAt, endsAt);
    });

    test('no interval clock for sets or an AMRAP; no relaunch once a round is noted', () async {
      okValue(await repository.launch(upperId));
      final series = (await active(repository)).entries.first;
      expect(await repository.startClock(series.id, weightKg: 20, reps: 5), failure(WorkoutFailure.notInterval));
      okValue(await repository.abandon());
      final w = await launchFormats();
      expect(await repository.startClock(w.entries[2].id, weightKg: 20, reps: 5), failure(WorkoutFailure.notInterval));
      expect(
        await repository.noteRounds(w.entries[2].id, upTo: 1, weightKg: 0, reps: 8),
        failure(WorkoutFailure.notInterval),
      );
      // Sans chrono, aucun round ne s'écrit : un rattrapage en retard ne note rien après l'arrêt.
      expect(okValue(await repository.noteRounds(w.entries[0].id, upTo: 1, weightKg: 20, reps: 5)), 0);
      okValue(await repository.startClock(w.entries[0].id, weightKg: 20, reps: 5));
      okValue(await repository.noteRounds(w.entries[0].id, upTo: 1, weightKg: 20, reps: 5));
      okValue(await repository.stopClock());
      expect(
        await repository.startClock(w.entries[0].id, weightKg: 20, reps: 5),
        failure(WorkoutFailure.roundsAlreadyNoted),
      );
    });

    test('E07-REQ-08.1, 09.1 EMOM 10 × 5 reps at 20 kg: rounds noted alone, idempotent, capped; round 3 corrected '
        'to 4', () async {
      final emom = (await launchFormats()).entries.first;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      expect(okValue(await repository.noteRounds(emom.id, upTo: 3, weightKg: 20, reps: 5)), 3);
      expect(okValue(await repository.noteRounds(emom.id, upTo: 3, weightKg: 20, reps: 5)), 3);
      expect(okValue(await repository.noteRounds(emom.id, upTo: 2, weightKg: 20, reps: 5)), 3);
      var noted = (await active(repository)).entries.first.sets;
      okValue(await repository.updateSet(noted[2].id, weightKg: 20, reps: 4));
      expect(okValue(await repository.noteRounds(emom.id, upTo: 12, weightKg: 20, reps: 5)), 10);
      final w = await active(repository);
      noted = w.entries.first.sets;
      expect(noted.map((s) => (s.weightKg, s.reps)), [for (var i = 1; i <= 10; i++) (20.0, i == 3 ? 4 : 5)]);
      expect(noted.map((s) => s.position), List.generate(10, (i) => i));
      expect((w.clockEntryId, w.clockEndsAt), (null, null), reason: 'every round noted: the clock is done');
    });

    test('E07-REQ-08.1 a failed round write keeps nothing; the next call writes it', () async {
      final emom = (await launchFormats()).entries.first;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      repository.beforeCommit = (op) async {
        if (op == 'noteRounds') throw StateError('disque plein');
      };
      expect(await repository.noteRounds(emom.id, upTo: 2, weightKg: 20, reps: 5), isA<Error<int>>());
      expect(await db.select(db.workoutSets).get(), isEmpty);
      repository.beforeCommit = null;
      expect(okValue(await repository.noteRounds(emom.id, upTo: 2, weightKg: 20, reps: 5)), 2);
    });

    test('E07-REQ-10.1 stop during round 6: 5 rounds kept, clock cleared', () async {
      final emom = (await launchFormats()).entries.first;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      okValue(await repository.noteRounds(emom.id, upTo: 5, weightKg: 20, reps: 5));
      okValue(await repository.stopClock());
      final w = await active(repository);
      expect(w.entries.first.sets, hasLength(5));
      expect((w.clockEntryId, w.clockEndsAt), (null, null));
    });

    test('E07-REQ-29.1 the clock survives a reopening: same entry, same end time', () async {
      final emom = (await launchFormats()).entries.first;
      final endsAt = okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      okValue(await repository.noteRounds(emom.id, upTo: 3, weightKg: 20, reps: 5));
      final reopened = WorkoutRepository(db, catalogue, now: clock.now);
      final w = await active(reopened);
      expect((w.clockEntryId, w.clockEndsAt, w.currentEntryId), (emom.id, endsAt, emom.id));
      expect((w.clockWeightKg, w.clockReps), (20, 5));
      expect(w.entries.first.sets, hasLength(3));
    });

    test(
      'changing the exercise of an EMOM (E01-REQ-13.4) keeps its format: the clock runs with the replacement',
      () async {
        okValue(await ProgramRepository(db, catalogue).replaceTemplateExercise('x1', pullUp));
        final emom = (await launchFormats()).entries.first;
        expect(
          (emom.exerciseId, emom.format, emom.rounds, emom.everySeconds, emom.roundReps),
          (pullUp, ExerciseFormat.emom, 10, 60, 5),
        );
        final endsAt = okValue(await repository.startClock(emom.id, weightKg: 0, reps: 5));
        expect(endsAt, clock.current.add(const Duration(seconds: 600)));
      },
    );

    test('Suivant skips an EMOM that already has its rounds, and still offers one not started', () async {
      final w = await launchFormats();
      final emom = w.entries[0], tabata = w.entries[1], amrap = w.entries[2];
      expect(okValue(await repository.nextEntryAfter(emom.id)), tabata.id);
      okValue(await repository.startClock(tabata.id, weightKg: 5, reps: 12));
      okValue(await repository.noteRounds(tabata.id, upTo: 10, weightKg: 5, reps: 12));
      expect(okValue(await repository.nextEntryAfter(emom.id)), amrap.id);
    });

    test(
      'E07-REQ-19.1 every round at or above the target: one more rep per round in the template, same load',
      () async {
        final emom = (await launchFormats()).entries.first;
        okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
        okValue(await repository.noteRounds(emom.id, upTo: 10, weightKg: 20, reps: 5));
        final finished = okValue(await repository.finish());
        expect(finished.nextRoundReps, {emom.id: 6});
        expect(finished.nextLoads, isEmpty);
        final next = await templateNext();
        expect(next['x1'], (20, 6, null), reason: 'load unchanged, 6 reps per round');
        expect(next['u1'], (60, null, null), reason: 'E07-REQ-21.1 bench in sets is not moved by the rounds');
        expect(next['f1'], (50, null, null));
        // La séance suivante propose 6 reps par round.
        okValue(await repository.launch(formatsId));
        expect((await active(repository)).entries.first.roundReps, 6);
      },
    );

    test('E07-REQ-18.1 one round under the target, or stopped before the end: same reps, same load', () async {
      var emom = (await launchFormats()).entries.first;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      okValue(await repository.noteRounds(emom.id, upTo: 10, weightKg: 20, reps: 5));
      final third = (await active(repository)).entries.first.sets[2];
      okValue(await repository.updateSet(third.id, weightKg: 20, reps: 4));
      expect(okValue(await repository.finish()).nextRoundReps, {emom.id: 5});
      expect((await templateNext())['x1'], (20, null, null));

      emom = (await launchFormats()).entries.first;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      okValue(await repository.noteRounds(emom.id, upTo: 6, weightKg: 20, reps: 5));
      okValue(await repository.finish());
      expect((await templateNext())['x1'], (20, null, null));
    });

    test(
      'E07-REQ-21.1 an exercise done in EMOM here and in sets elsewhere: its load in sets ignores the rounds',
      () async {
        // Développé couché en séries dans Haut, en EMOM dans Formats, dans la même séance.
        final emom = (await launchFormats()).entries.first;
        okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
        okValue(await repository.noteRounds(emom.id, upTo: 10, weightKg: 100, reps: 12));
        final finished = okValue(await repository.finish());
        expect(finished.nextLoads, isEmpty);
        final next = await templateNext();
        expect(next['u1'], (60, null, null));
        expect(next['f1'], (50, null, null));
        expect(next['x1']!.$1, 20, reason: 'the EMOM load itself never moves at the end');
      },
    );

    test(
      'E07-REQ-01.1 a Tabata done counts through countedSets: Tabata épaules 10 × 30 s = 4 sets of shoulders',
      () async {
        final tabata = (await launchFormats()).entries[1];
        okValue(await repository.startClock(tabata.id, weightKg: 20, reps: 5));
        okValue(await repository.noteRounds(tabata.id, upTo: 10, weightKg: 5, reps: 12));
        final done = okValue(await repository.finish()).entries.single;
        final volume = volumeOf([
          VolumeItem(muscle: done.muscle!, format: done.format, sets: done.sets.length, workSeconds: done.workSeconds),
        ]);
        expect(volume[Muscle.shoulders], 4);
      },
    );
  });

  group('story 7.2 AMRAP (E07-REQ-12 to 14, 20, 30, AD-10)', () {
    Future<CurrentWorkout> launchAmrap({int sets = 3, int? timeSeconds}) async {
      await seedAmrap(db, sets: sets, timeSeconds: timeSeconds);
      okValue(await repository.launch(amrapId));
      return active(repository);
    }

    Amrap amrapOf(CurrentWorkout w) => w.amrapOf(w.entries.first)!;

    Matcher failure(WorkoutFailure f) =>
        isA<Error<Object?>>().having((e) => (e.error as WorkoutException).failure, 'failure', f);

    /// Fait [count] exercices du circuit, dans l'ordre, 10 s chacun.
    Future<void> doExercises(int count, {double weight = 16, int reps = 10}) async {
      for (var i = 0; i < count; i++) {
        final current = amrapOf(await active(repository)).current;
        expect(okValue(await repository.noteAmrapSet(current.id, weightKg: weight, reps: reps)), isTrue);
        clock.advance(const Duration(seconds: 10));
      }
    }

    /// Séries notées de chaque exercice du circuit : « 2 1 1 ».
    String setCounts(CurrentWorkout w) => w.entries.take(3).map((e) => e.sets.length).join(' ');

    test('E07-REQ-14.1 9 planned sets = 12 min, 3 = 8 min, 20 and more = 20 min; a set duration is kept', () async {
      final w = await launchAmrap();
      expect(amrapOf(w).members.map((e) => e.exerciseId), amrapCircuit);
      expect(amrapOf(w).seconds, 12 * 60);
      Amrap planned(int sets, [int? time]) => Amrap([
        WorkoutEntry(
          id: 'e',
          position: 0,
          name: 'x',
          equipment: Equipment.kettlebell,
          format: ExerciseFormat.amrap,
          isCircuit: false,
          plannedSets: sets,
          timeSeconds: time,
          sets: const [],
        ),
      ]);
      expect([planned(3).seconds, planned(20).seconds, planned(3, 600).seconds], [480, 1200, 600]);
    });

    test(
      'E07-REQ-12.1 the circuit starts on its first exercise: anchored clock, rest stopped, settings kept',
      () async {
        final w = await launchAmrap();
        final [press, row, lunge, _] = w.entries;
        okValue(await repository.startRest(90));
        final endsAt = okValue(await repository.startAmrap(row.id, drafts: {row.id: (weightKg: 20, reps: 8)}));
        expect(endsAt, clock.current.add(const Duration(minutes: 12)));
        final after = await active(repository);
        expect((after.clockEntryId, after.clockEndsAt, after.restEndsAt), (press.id, endsAt, null));
        expect((after.entries[1].plannedWeightKg, after.entries[1].roundReps), (20, 8));
        expect((after.entries[2].plannedWeightKg, after.entries[2].roundReps), (16, 10));
        expect((await templateNext())['k1'], (16, null, null), reason: 'the template is not touched');
        // Relancé depuis un autre exercice du circuit : la même heure de fin.
        clock.advance(const Duration(seconds: 5));
        expect(okValue(await repository.startAmrap(lunge.id)), endsAt);
      },
    );

    test('E07-REQ-12.1 each exercise done leads to the next one without rest, the last back to the first', () async {
      final w = await launchAmrap();
      okValue(await repository.startAmrap(w.entries.first.id));
      final seen = <String>[];
      for (var i = 0; i < 4; i++) {
        final now = await active(repository);
        seen.add(amrapOf(now).current.exerciseId!);
        await doExercises(1);
        expect((await active(repository)).restEndsAt, isNull);
      }
      expect(seen, [...amrapCircuit, kettlebellPress]);
      final after = await active(repository);
      expect((amrapOf(after).roundsDone, setCounts(after)), (1, '2 1 1'));
    });

    test('a second tap for the same exercise, or a tap without clock, notes nothing', () async {
      final w = await launchAmrap();
      final press = w.entries.first;
      expect(okValue(await repository.noteAmrapSet(press.id, weightKg: 16, reps: 10)), isFalse);
      okValue(await repository.startAmrap(press.id));
      expect(okValue(await repository.noteAmrapSet(press.id, weightKg: 16, reps: 10)), isTrue);
      expect(okValue(await repository.noteAmrapSet(press.id, weightKg: 16, reps: 10)), isFalse);
      expect(setCounts(await active(repository)), '1 0 0');
      expect(await repository.noteAmrapSet(w.entries[3].id, weightKg: 0, reps: 8), failure(WorkoutFailure.notAmrap));
      expect(await repository.startAmrap(w.entries[3].id), failure(WorkoutFailure.notAmrap));
    });

    test('a failed write keeps nothing: the exercise stays to do', () async {
      final w = await launchAmrap();
      okValue(await repository.startAmrap(w.entries.first.id));
      repository.beforeCommit = (op) async {
        if (op == 'noteAmrapSet') throw StateError('disque plein');
      };
      expect(await repository.noteAmrapSet(w.entries.first.id, weightKg: 16, reps: 10), isA<Error<bool>>());
      repository.beforeCommit = null;
      final after = await active(repository);
      expect((amrapOf(after).current.id, setCounts(after)), (w.entries.first.id, '0 0 0'));
    });

    test('E07-REQ-13.1, 13.2 time over in the middle of the 6th round: 5 rounds kept, circuit stopped', () async {
      final w = await launchAmrap();
      final endsAt = okValue(await repository.startAmrap(w.entries.first.id));
      await doExercises(16);
      okValue(await repository.closeEndedAmrap());
      expect(setCounts(await active(repository)), '6 5 5', reason: 'before the end time, nothing stops');
      clock.current = endsAt;
      // Un tap à l'heure de fin ne note rien : il arrête le circuit.
      expect(okValue(await repository.noteAmrapSet(w.entries[1].id, weightKg: 16, reps: 10)), isFalse);
      final after = await active(repository);
      expect((setCounts(after), after.clockEntryId, after.clockEndsAt), ('5 5 5', null, null));
      okValue(await repository.closeEndedAmrap());
      expect(setCounts(await active(repository)), '5 5 5', reason: 'idempotent');
    });

    test('E07-REQ-13.2 closeEndedAmrap at the end time; an ended clock is closed before another starts', () async {
      final w = await launchAmrap();
      final endsAt = okValue(await repository.startAmrap(w.entries.first.id));
      await doExercises(4);
      clock.current = endsAt;
      okValue(await repository.closeEndedAmrap());
      final after = await active(repository);
      expect((setCounts(after), after.clockEntryId), ('1 1 1', null));
      expect(await repository.startAmrap(w.entries.first.id), failure(WorkoutFailure.roundsAlreadyNoted));
    });

    test('stop before the end: the finished rounds stay; without any, the circuit can start again', () async {
      final w = await launchAmrap();
      okValue(await repository.startAmrap(w.entries.first.id));
      await doExercises(2);
      expect((await active(repository)).hasSets, isFalse, reason: 'no finished round: nothing to record yet');
      okValue(await repository.stopClock());
      expect(setCounts(await active(repository)), '0 0 0');
      expect(await repository.startAmrap(w.entries.first.id), isA<Ok<DateTime>>());
      await doExercises(7);
      okValue(await repository.stopClock());
      final after = await active(repository);
      expect((setCounts(after), after.clockEndsAt, after.hasSets), ('2 2 2', null, true));
    });

    test('INV-3 killed in the 3rd round, reopened: 2 rounds, same exercise to do, same end time', () async {
      final w = await launchAmrap();
      final endsAt = okValue(await repository.startAmrap(w.entries.first.id));
      await doExercises(7);
      final reopened = await active(WorkoutRepository(db, catalogue, now: clock.now));
      final amrap = amrapOf(reopened);
      expect((amrap.roundsDone, amrap.current.exerciseId, amrap.next.exerciseId), (2, kettlebellRow, kettlebellLunge));
      expect((reopened.clockEntryId, reopened.clockEndsAt), (w.entries.first.id, endsAt));
    });

    test('a round removed takes the set of every exercise; the numbering goes on', () async {
      final w = await launchAmrap();
      okValue(await repository.startAmrap(w.entries.first.id));
      await doExercises(7);
      final row = (await active(repository)).entries[1];
      okValue(await repository.removeAmrapRound(row.sets.first.id));
      expect(setCounts(await active(repository)), '2 1 1');
      await doExercises(2);
      expect(setCounts(await active(repository)), '2 2 2');
      expect(await repository.removeAmrapRound('inconnue'), failure(WorkoutFailure.setNotFound));
    });

    test('Suivant leaves the whole circuit; an AMRAP already done is not offered again', () async {
      final w = await launchAmrap();
      expect(okValue(await repository.nextEntryAfter(w.entries.first.id)), w.entries[3].id);
      okValue(await repository.startAmrap(w.entries.first.id));
      await doExercises(3);
      okValue(await repository.stopClock());
      okValue(await repository.noteSet(entryId: w.entries[3].id, weightKg: 0, reps: 8));
      expect((await active(repository)).allSetsDone, isTrue);
    });

    test('E07-REQ-20.1, 04.1 5 rounds: 6 aimed next time, same load; 5 sets for chest, back and legs', () async {
      final w = await launchAmrap();
      okValue(await repository.startAmrap(w.entries.first.id));
      // 16 exercices : 5 tours, et un exercice du 6e que Terminer retire.
      await doExercises(16, weight: 20);
      final finished = okValue(await repository.finish());
      expect(finished.entries.map((e) => e.sets.length), [5, 5, 5]);
      // Fait à 20 kg : la prochaine fois reste à la charge de la séance type.
      expect(finished.nextAmraps, {for (final e in w.entries.take(3)) e.id: (rounds: 6, weightKg: 16.0)});
      expect(finished.nextLoads, isEmpty);
      expect(finished.nextRoundReps, isEmpty);
      final items = [
        for (final i in await db.select(db.templateItems).get())
          if (i.templateId == amrapId) (i.id, i.rounds, i.referenceWeightKg, i.referenceReps),
      ];
      expect(items, [('k0', 6, 16.0, null), ('k1', 6, 16.0, null), ('k2', 6, 16.0, null), ('k3', null, 0.0, null)]);
      final volume = volumeOf([
        for (final e in finished.entries) VolumeItem(muscle: e.muscle!, format: e.format, sets: e.sets.length),
      ]);
      expect([volume[Muscle.chest], volume[Muscle.back], volume[Muscle.quads]], [5, 5, 5]);
      // La séance suivante vise 6 tours ; la durée ne bouge pas.
      okValue(await repository.launch(amrapId));
      final next = amrapOf(await active(repository));
      expect((next.targetRounds, next.seconds, next.lead.plannedWeightKg), (6, 720, 16));
    });

    test('E07-REQ-20.1 no finished round: nothing recorded for the circuit, the aim does not move', () async {
      final w = await launchAmrap();
      okValue(await repository.startAmrap(w.entries.first.id));
      await doExercises(2);
      okValue(await repository.stopClock());
      okValue(await repository.noteSet(entryId: w.entries[3].id, weightKg: 0, reps: 8));
      // E02-REQ-72.1 : sans tour fini, rien du circuit n'est enregistré : ses exercices ne sont pas commencés.
      final live = await active(repository);
      expect(live.notStarted.map((e) => e.id), [for (final e in w.entries.take(3)) e.id]);
      final finished = okValue(await repository.finish());
      expect(finished.entries.map((e) => e.exerciseId), [pullUp]);
      expect(finished.notStarted.map((e) => e.exerciseId), amrapCircuit);
      expect(finished.nextAmraps, isEmpty);
      expect((await db.select(db.templateItems).get()).map((i) => i.rounds).nonNulls, [8], reason: 'the Tabata only');
    });

    test('two exercises in AMRAP without a group, and a circuit of moves, each lead alone', () async {
      await seedFormats(db);
      okValue(await repository.launch(formatsId));
      final w = await active(repository);
      final pullUps = w.entries[2], shoulders = w.entries[3];
      expect(w.amrapOf(pullUps)!.members, [pullUps]);
      expect(w.amrapOf(shoulders)!.members, [shoulders]);
      expect(w.amrapOf(w.entries[0]), isNull);
      okValue(await repository.startAmrap(pullUps.id));
      for (var i = 0; i < 3; i++) {
        expect(okValue(await repository.noteAmrapSet(pullUps.id, weightKg: 0, reps: 8)), isTrue);
      }
      expect(await repository.startAmrap(shoulders.id), failure(WorkoutFailure.clockRunning));
      okValue(await repository.stopClock());
      expect((await active(repository)).entries[2].sets, hasLength(3));
    });

    test('an EMOM whose clock is over writes its rounds when an AMRAP starts, and the other way round', () async {
      await seedFormats(db);
      okValue(await repository.launch(formatsId));
      final [emom, tabata, pullUps, _] = (await active(repository)).entries;
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      clock.advance(const Duration(minutes: 11));
      okValue(await repository.startAmrap(pullUps.id));
      expect((await active(repository)).entries.first.sets, hasLength(10));
      okValue(await repository.noteAmrapSet(pullUps.id, weightKg: 0, reps: 8));
      clock.advance(const Duration(minutes: 11));
      okValue(await repository.startClock(tabata.id, weightKg: 5, reps: 12));
      final after = await active(repository);
      expect((after.clockEntryId, after.entries[2].sets.length), (tabata.id, 1));
    });

    test('E07-REQ-30.3 a format is « already led » once a set is noted in it, session after session', () async {
      await seedAmrap(db);
      await seedFormats(db);
      okValue(await repository.launch(formatsId));
      final emom = (await active(repository)).entries.first;
      expect((await active(repository)).ledFormats, isEmpty);
      okValue(await repository.startClock(emom.id, weightKg: 20, reps: 5));
      expect((await active(repository)).ledFormats, isEmpty);
      okValue(await repository.noteRounds(emom.id, upTo: 1, weightKg: 20, reps: 5));
      expect((await active(repository)).ledFormats, {ExerciseFormat.emom});
      okValue(await repository.finish());

      okValue(await repository.launch(amrapId));
      expect((await active(repository)).ledFormats, {ExerciseFormat.emom}, reason: 'the first AMRAP is explained');
      okValue(await repository.startAmrap((await active(repository)).entries.first.id));
      await doExercises(3);
      okValue(await repository.finish());
      okValue(await repository.launch(amrapId));
      expect((await active(repository)).ledFormats, {ExerciseFormat.emom, ExerciseFormat.amrap});
    });
  });

  group('E06-REQ-51.2, 57.1 the session copies its program and the equipment of its exercises (AD-15, AD-17)', () {
    Future<void> equip(String exerciseId, Equipment equipment) => db
        .into(db.exerciseSettings)
        .insertOnConflictUpdate(ExerciseSettingsCompanion.insert(exerciseId: exerciseId, equipment: Value(equipment)));

    Future<Map<String?, Equipment?>> equipmentOf(String sessionId) async => {
      for (final e in await (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(sessionId))).get())
        e.exerciseId: e.equipment,
    };

    test('launch: the program of the template, the equipment in use; none set: the catalogue (null)', () async {
      await equip(bench, Equipment.dumbbell);
      final id = okValue(await repository.launch(upperId));
      final session = await db.select(db.sessions).getSingle();
      expect(session.programId, 'prog');
      expect(await equipmentOf(id), {bench: Equipment.dumbbell, cableCrunch: null, pullUp: null});
    });

    test('51.3 the equipment changed after 3 sessions: the 3 keep theirs', () async {
      await equip(bench, Equipment.dumbbell);
      final ids = <String>[];
      for (var day = 1; day <= 3; day++) {
        clock.current = DateTime(2026, 12, day, 18);
        ids.add(okValue(await repository.launch(upperId)));
        okValue(await repository.noteSet(entryId: (await active(repository)).entries.first.id, weightKg: 20, reps: 8));
        okValue(await repository.finish());
      }
      await equip(bench, Equipment.machine);
      clock.current = DateTime(2026, 12, 4, 18);
      final fourth = okValue(await repository.launch(upperId));
      for (final id in ids) {
        expect((await equipmentOf(id))[bench], Equipment.dumbbell);
      }
      expect((await equipmentOf(fourth))[bench], Equipment.machine);
    });

    test('a replacement takes the equipment in use of the new exercise, even after sets are done', () async {
      const x = 'developpe-couche-avec-halteres';
      await equip(x, Equipment.machine);
      final id = okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first.id;
      okValue(await repository.noteSet(entryId: first, weightKg: 60, reps: 8));
      okValue(await repository.replaceExercise(first, x, SwapReason.machineTaken));
      final entries = await (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(id))).get();
      expect({for (final e in entries) e.exerciseId: e.equipment}, containsPair(x, Equipment.machine));
      expect({for (final e in entries) e.exerciseId: e.equipment}, containsPair(bench, null));
    });

    test('57.3 the template deleted: the session stays, with its program', () async {
      final id = okValue(await repository.launch(upperId));
      okValue(await repository.noteSet(entryId: (await active(repository)).entries.first.id, weightKg: 60, reps: 8));
      okValue(await repository.finish());
      await (db.delete(db.sessionTemplates)..where((t) => t.id.equals(upperId))).go();
      final session = await (db.select(db.sessions)..where((s) => s.id.equals(id))).getSingle();
      expect((session.templateId, session.programId), (null, 'prog'));
    });
  });
}
