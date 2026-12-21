// Dépôt de séance : matrice de la story 2.1 (lancement, séries, repos, fin, abandon, reprise), écritures coupées ;
// matrice de la story 2.2 (remplacer, raison, séries gardées, favori, séance type à la fin).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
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
      expect(choices.exerciseName, 'Développé couché avec barre');
      expect((choices.originExerciseId, choices.originName), (bench, 'Développé couché avec barre'));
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
      expect(replaced.name, 'Développé couché avec haltères');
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
      expect((u1.referenceWeightKg, u1.referenceRpe), (28, 9));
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

    test('never done, no load at all: no planned load', () async {
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('u1'))).write(const TemplateItemsCompanion(referenceWeightKg: Value(null)));
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.machineTaken));
      expect(
        (await active(repository)).entries.first.plannedWeightKg,
        20,
        reason: 'nothing to convert: the usual load of a dumbbell press on a big muscle',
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

    test('a second replacement keeps the original; going back to it clears the replacement', () async {
      okValue(await repository.launch(upperId));
      final first = (await active(repository)).entries.first;
      okValue(await repository.replaceExercise(first.id, dumbbellBench, SwapReason.preferred));
      okValue(await repository.replaceExercise(first.id, smithBench, SwapReason.machineTaken));
      var e = (await active(repository)).entries.first;
      expect(
        (e.exerciseId, e.swappedFromExerciseId, e.swapReason, e.isKeptInTemplate),
        (smithBench, bench, SwapReason.machineTaken, false),
      );
      final choices = okValue(await repository.replacements(first.id));
      expect(choices.originName, 'Développé couché avec barre');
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
}
