// Dépôt de séance : matrice de la story 2.1 (lancement, séries, repos, fin, abandon, reprise), écritures coupées.

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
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

  group('E02-REQ-21, 22, 26 finish (AD-8)', () {
    test('dated, no longer running, last load and RPE of each exercise kept in every template', () async {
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

      final loads = await templateLoads();
      expect(loads['u1'], (62.5, 8.5));
      expect(loads['f1'], (62.5, 8.5), reason: 'same exercise in another template');
      expect(loads['u2'], (lbsToKg(80), null));
      expect(loads['u3'], (0, 9));
      expect(loads['f2'], (0, null), reason: 'a Tabata keeps its own load');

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
}
