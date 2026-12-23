// Séance passée (E06, story 7 ; E06-REQ-40 à 43, W1, W7) : relire une séance faite, corriger une série, la supprimer ;
// la semaine remesurée aux cibles d'aujourd'hui, la charge de référence écrite par la séance réparée, chaque écriture en
// une transaction (AD-8). Séance type « Haut » : développé couché 3 × 6–10 à 60 kg, crunch poulie 2 × 10–15 à 75 lbs,
// tractions 4 × 6–10.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/past_workout.dart';
import 'package:fluide/data/repositories/place_adaptation_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/place_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

/// Charge, reps, RPE et séance de référence d'un élément de séance type.
typedef Reference = (double?, int?, double?, String?);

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

  Matcher failure(WorkoutFailure f) =>
      isA<Error<void>>().having((e) => (e.error as WorkoutException).failure, 'failure', f);

  Future<Map<String, Reference>> referencesOf(AppDatabase db) async => {
    for (final i in await db.select(db.templateItems).get())
      i.id: (i.referenceWeightKg, i.referenceReps, i.referenceRpe, i.referenceSessionId),
  };
  Future<Map<String, Reference>> references() => referencesOf(db);

  /// La référence d'avant gardée sur l'élément [id] : charge, reps, RPE.
  Future<(double?, int?, double?)> previousOf(String id) async {
    final i = await (db.select(db.templateItems)..where((i) => i.id.equals(id))).getSingle();
    return (i.previousReferenceWeightKg, i.previousReferenceReps, i.previousReferenceRpe);
  }

  /// « Haut » fait dans [db] : [bench] séries de développé couché à [benchKg] × 10, RPE 8, 2 crunchs à 75 lbs × 12 ;
  /// la séance finie dure une heure.
  Future<String> doUpperIn(
    AppDatabase db,
    WorkoutRepository repository,
    TestClock clock, {
    double benchKg = 60,
    int bench = 3,
  }) async {
    final id = okValue(await repository.launch(upperId));
    final w = await active(repository);
    for (var i = 0; i < bench; i++) {
      okValue(await repository.noteSet(entryId: w.entries[0].id, weightKg: benchKg, reps: 10, rpe: 8));
    }
    for (var i = 0; i < 2; i++) {
      okValue(await repository.noteSet(entryId: w.entries[1].id, weightKg: lbsToKg(75), reps: 12));
    }
    clock.advance(const Duration(hours: 1));
    okValue(await repository.finish());
    return id;
  }

  Future<String> doUpper({double benchKg = 60, int bench = 3}) =>
      doUpperIn(db, repository, clock, benchKg: benchKg, bench: bench);

  Future<PastWorkout> past(String id) async {
    // Typé à part : `okValue(...)!` déduirait `Result<PastWorkout>` et ne reconnaîtrait pas le résultat.
    final PastWorkout? workout = okValue(await repository.readPastWorkout(id));
    return workout!;
  }

  /// Les séries du développé couché de la séance [id].
  Future<List<String>> benchSets(String id) async => [for (final s in (await past(id)).entries.first.sets) s.id];

  /// Les références, la séance [sessionId] nommée « same » : comparables d'une base à l'autre.
  Map<String, Reference> named(Map<String, Reference> refs, String sessionId) => {
    for (final MapEntry(:key, value: (kg, reps, rpe, session)) in refs.entries)
      key: (kg, reps, rpe, session == sessionId ? 'same' : session),
  };

  /// Une autre base, où « Haut » a été noté tel que corrigé : ce que la réparation doit retrouver.
  Future<Map<String, Reference>> asIfNoted(double benchKg) async {
    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    await seedProgram(other);
    final otherClock = TestClock();
    final id = await doUpperIn(
      other,
      WorkoutRepository(other, catalogue, now: otherClock.now),
      otherClock,
      benchKg: benchKg,
    );
    return named(await referencesOf(other), id);
  }

  Future<void> replaceBenchByHand() async =>
      okValue(await ProgramRepository(db, catalogue).replaceTemplateExercise('u1', 'developpe-incline-avec-halteres'));

  /// Une séance importée de la PWA, le 15 décembre : ni séance type, ni rien de prévu ; une série à 60 kg × 10.
  Future<void> insertImported() async {
    await db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(
            id: 'pwa',
            name: 'Haut',
            placeId: (await db.select(db.places).get()).first.id,
            startedAt: DateTime(2026, 12, 15, 18).millisecondsSinceEpoch,
            endedAt: Value(DateTime(2026, 12, 15, 19).millisecondsSinceEpoch),
          ),
        );
    await db
        .into(db.sessionEntries)
        .insert(
          SessionEntriesCompanion.insert(
            id: 'pwa-e',
            sessionId: 'pwa',
            position: 0,
            exerciseId: const Value(bench),
            format: ExerciseFormat.series,
          ),
        );
    await db
        .into(db.workoutSets)
        .insert(WorkoutSetsCompanion.insert(id: 'pwa-s', entryId: 'pwa-e', position: 0, weightKg: 60, reps: 10));
  }

  group('E06-REQ-43.3 the end of a workout notes the session that wrote each load', () {
    test('every item written points to the workout; the others stay empty', () async {
      final id = await doUpper();
      final refs = await references();
      // Le développé couché est aussi dans « Full body » : son élément est écrit par la même séance.
      for (final item in ['u1', 'u2', 'f1']) {
        expect(refs[item]!.$4, id, reason: item);
      }
      // La référence d'avant la séance, gardée pour la remettre (E06-REQ-43.5).
      expect(await previousOf('u1'), (60.0, null, null));
      expect(await previousOf('u2'), (lbsToKg(75), null, null));
      expect(await previousOf('f1'), (50.0, null, null));
      expect(await previousOf('u3'), (null, null, null));
      expect(refs['u3']!.$4, isNull, reason: 'pull-ups not done');
      expect(refs['f2']!.$4, isNull, reason: 'Tabata');
    });

    test('a deload writes no reference', () async {
      okValue(await repository.launch(upperId));
      final w = await active(repository);
      await db.update(db.sessions).write(const SessionsCompanion(isDeload: Value(true)));
      okValue(await repository.noteSet(entryId: w.entries[0].id, weightKg: 50, reps: 10));
      okValue(await repository.finish());
      expect([for (final r in (await references()).values) r.$4], everyElement(isNull));
    });

    test('changing the exercise of a template by hand clears its reference (E06-REQ-43.14)', () async {
      await doUpper();
      await replaceBenchByHand();
      expect((await references())['u1']!.$4, isNull);
      expect(await previousOf('u1'), (null, null, null));
    });
  });

  group('E06-REQ-40 read a past workout', () {
    test('40.1, 40.2 its name, day, place, exercises and sets, with the equipment copied in the workout', () async {
      final id = await doUpper();
      // Le réglage d'aujourd'hui change : la séance passée garde son matériel.
      await db
          .into(db.exerciseSettings)
          .insertOnConflictUpdate(
            const ExerciseSettingsCompanion(exerciseId: Value(bench), equipment: Value(Equipment.smith)),
          );
      final w = await past(id);
      expect(w.name, 'Haut');
      expect(w.startedAt, DateTime(2026, 12, 21, 18, 30));
      expect(w.place, PlaceKind.gym);
      expect(w.isDeload, isFalse);
      expect(w.seriesEntries.map((e) => (e.exerciseId, e.sets.length)), [(bench, 3), (cableCrunch, 2)]);
      expect(w.entries.first.equipment, Equipment.barbell);
      expect(w.entries[1].equipment, Equipment.cable);
      expect(w.seriesSets, 5);
      expect(w.entries.first.plannedWeightKg, 60);
    });

    test('40.4 an imported workout has nothing planned', () async {
      await doUpper();
      await insertImported();
      final entry = (await past('pwa')).entries.single;
      expect((entry.plannedWeightKg, entry.plannedSets, entry.repsMin, entry.repsMax), (null, null, null, null));
    });

    test(
      'a circuit done in sets (PWA) is an exercise with sets to correct, counted as sets like the calendar',
      () async {
        await doUpper();
        await insertImported();
        await seedFormats(db);
        await db
            .into(db.sessionEntries)
            .insert(
              SessionEntriesCompanion.insert(
                id: 'pwa-c',
                sessionId: 'pwa',
                position: 1,
                circuitId: const Value(shoulderCircuitId),
                format: ExerciseFormat.series,
              ),
            );
        for (var i = 0; i < 3; i++) {
          await db
              .into(db.workoutSets)
              .insert(WorkoutSetsCompanion.insert(id: 'pwa-c$i', entryId: 'pwa-c', position: i, weightKg: 5, reps: 12));
        }
        final imported = await past('pwa');
        expect(imported.seriesEntries.map((e) => e.id), ['pwa-e', 'pwa-c']);
        expect(imported.formatEntries, isEmpty);
        expect(imported.seriesSets, 4);
        expect((await readDoneSessions(db)).singleWhere((s) => s.id == 'pwa').sets, imported.seriesSets);
      },
    );

    test('40.5, 41.4 the running workout is not a past workout: read as gone, edits refused', () async {
      final id = okValue(await repository.launch(upperId));
      final w = await active(repository);
      okValue(await repository.noteSet(entryId: w.entries[0].id, weightKg: 60, reps: 10));
      expect(okValue(await repository.readPastWorkout(id)), isNull);
      final setId = (await active(repository)).entries.first.sets.single.id;
      expect(await repository.correctPastSet(setId, weightKg: 28, reps: 10), failure(WorkoutFailure.stillRunning));
      expect(await repository.deletePastWorkout(id), failure(WorkoutFailure.stillRunning));
      expect((await active(repository)).entries.first.sets.single.weightKg, 60);
    });

    test('a workout gone reads as null; a set or workout unknown: an error and nothing changes', () async {
      final id = await doUpper();
      final before = await references();
      expect(okValue(await repository.readPastWorkout('nope')), isNull);
      expect(await repository.correctPastSet('nope', weightKg: 1, reps: 1), failure(WorkoutFailure.setNotFound));
      expect(await repository.deletePastWorkout('nope'), failure(WorkoutFailure.workoutNotFound));
      expect(await references(), before);
      expect((await past(id)).seriesSets, 5);
    });

    test('the watch follows a correction', () async {
      final id = await doUpper();
      final setId = (await benchSets(id)).first;
      final seen = <double>[];
      final sub = repository.watchPastWorkout(id).listen((r) {
        if (r case Ok(value: final w?)) seen.add(w.entries.first.sets.first.weightKg);
      });
      await pumpEventQueue();
      okValue(await repository.correctPastSet(setId, weightKg: 28, reps: 10, rpe: 8));
      await pumpEventQueue();
      // Pas d'attente : l'annulation d'un flux async* attend la prochaine mise à jour de la base.
      sub.cancel().ignore();
      expect(seen.first, 60);
      expect(seen.last, 28);
    });
  });

  group('E06-REQ-41 correct a set', () {
    test('41.1, 41.2 60 kg to 28 kg: the set is at 28 kg; reps and effort as saved', () async {
      final id = await doUpper();
      final setId = (await benchSets(id))[1];
      okValue(await repository.correctPastSet(setId, weightKg: 28, reps: 9, rpe: 9));
      final set = (await past(id)).entries.first.sets[1];
      expect((set.weightKg, set.reps, set.rpe), (28, 9, 9));
      okValue(await repository.correctPastSet(setId, weightKg: 28, reps: 9));
      expect((await past(id)).entries.first.sets[1].rpe, isNull);
    });

    test('43.4 every set corrected from 60 to 28 kg: the load comes out as if noted at 28 kg', () async {
      final id = await doUpper();
      for (final setId in await benchSets(id)) {
        okValue(await repository.correctPastSet(setId, weightKg: 28, reps: 10, rpe: 8));
      }
      final refs = await references();
      expect(named(refs, id), await asIfNoted(28));
      expect(refs['u1']!.$1, lessThan(60));
      expect(refs['u1']!.$4, id, reason: 'the reference stays with the workout');
    });

    test('43.4 800 kg corrected to 80 kg: recomputed by the end-of-workout rule', () async {
      final id = await doUpper(benchKg: 800);
      expect((await references())['u1']!.$1, greaterThan(100));
      for (final setId in await benchSets(id)) {
        okValue(await repository.correctPastSet(setId, weightKg: 80, reps: 10, rpe: 8));
      }
      expect(named(await references(), id), await asIfNoted(80));
    });

    test('43.14 a load chosen by hand since then is kept', () async {
      final id = await doUpper();
      await replaceBenchByHand();
      final before = (await references())['u1'];
      for (final setId in await benchSets(id)) {
        okValue(await repository.correctPastSet(setId, weightKg: 28, reps: 10, rpe: 8));
      }
      expect((await references())['u1'], before);
    });

    test('an item turned into a Tabata since then keeps its rounds target', () async {
      final id = await doUpper();
      expect((await references())['u1']!.$4, id);
      // Comme un format gardé au lancement d'avant le correctif : l'élément garde sa séance de référence.
      await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
        const TemplateItemsCompanion(format: Value(ExerciseFormat.tabata), referenceReps: Value(12)),
      );
      final before = await (db.select(db.templateItems)..where((i) => i.id.equals('u1'))).getSingle();
      for (final setId in await benchSets(id)) {
        okValue(await repository.correctPastSet(setId, weightKg: 28, reps: 10, rpe: 8));
      }
      okValue(await repository.deletePastWorkout(id));
      expect(await (db.select(db.templateItems)..where((i) => i.id.equals('u1'))).getSingle(), before);
    });

    test('43.6 a deload or an imported workout corrected: the proposed loads do not move', () async {
      okValue(await repository.launch(upperId));
      final w = await active(repository);
      await db.update(db.sessions).write(const SessionsCompanion(isDeload: Value(true)));
      okValue(await repository.noteSet(entryId: w.entries[0].id, weightKg: 50, reps: 10));
      okValue(await repository.finish());
      final before = await references();
      final setId = (await db.select(db.workoutSets).getSingle()).id;
      okValue(await repository.correctPastSet(setId, weightKg: 20, reps: 5));
      expect(await references(), before);

      await insertImported();
      okValue(await repository.correctPastSet('pwa-s', weightKg: 28, reps: 10));
      expect(await references(), before);
    });

    test('a failed write changes nothing (AD-8)', () async {
      final id = await doUpper();
      final setId = (await benchSets(id)).first;
      final before = await references();
      repository.beforeCommit = (op) async {
        if (op == 'correctPastSet') throw StateError('disque plein');
      };
      expect(await repository.correctPastSet(setId, weightKg: 28, reps: 10), isA<Error<void>>());
      expect((await past(id)).entries.first.sets.first.weightKg, 60);
      expect(await references(), before);
    });
  });

  group('E06-REQ-42, 43.5 delete a workout', () {
    test('the workout, its entries and sets go; the loads it wrote come back to the planned ones', () async {
      final before = await references();
      final id = await doUpper();
      expect((await references())['u1']!.$1, isNot(60));
      okValue(await repository.deletePastWorkout(id));
      expect(await db.select(db.sessions).get(), isEmpty);
      expect(await db.select(db.sessionEntries).get(), isEmpty);
      expect(await db.select(db.workoutSets).get(), isEmpty);
      expect(okValue(await repository.readPastWorkout(id)), isNull);
      // La référence d'avant revient partout, « Full body » compris, qui n'était pas dans la séance (E06-REQ-43.5).
      expect(await references(), before);
      for (final item in ['u1', 'u2', 'f1']) {
        expect(await previousOf(item), (null, null, null), reason: item);
      }
    });

    test(
      'deleting a Haut that wrote the Full body bench gives Full body its 50 kg back, with its reps and RPE',
      () async {
        await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
          const TemplateItemsCompanion(referenceReps: Value(9), referenceRpe: Value(8)),
        );
        await (db.update(db.templateItems)..where((i) => i.id.equals('f1'))).write(
          const TemplateItemsCompanion(referenceReps: Value(11), referenceRpe: Value(7.5)),
        );
        final id = await doUpper();
        expect((await references())['f1']!.$4, id);
        okValue(await repository.deletePastWorkout(id));
        final refs = await references();
        expect(refs['u1'], (60.0, 9, 8.0, null));
        expect(refs['f1'], (50.0, 11, 7.5, null));
      },
    );

    test('a load chosen by hand since then is kept', () async {
      final id = await doUpper();
      await replaceBenchByHand();
      final before = (await references())['u1'];
      okValue(await repository.deletePastWorkout(id));
      expect((await references())['u1'], before);
    });

    test('a failed write keeps the workout and the loads (AD-8)', () async {
      final id = await doUpper();
      final before = await references();
      repository.beforeCommit = (op) async {
        if (op == 'deletePastWorkout') throw StateError('disque plein');
      };
      expect(await repository.deletePastWorkout(id), isA<Error<void>>());
      expect((await past(id)).seriesSets, 5);
      expect(await references(), before);
    });
  });

  group('E06-REQ-43.1, 43.2, 43.13 the week is measured again at today\'s targets (W1)', () {
    Future<PlannedWeek> week() =>
        (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals('2026-12-21'))).getSingle();

    setUp(() async {
      await db.into(db.plannedWeeks).insert(PlannedWeeksCompanion.insert(weekStart: '2026-12-21', plannedSessions: 1));
      await db
          .into(db.muscleSettings)
          .insert(
            MuscleSettingsCompanion.insert(
              muscle: Muscle.chest,
              status: MuscleStatus.progress,
              targetSets: 10,
              goal: TrainingGoal.hypertrophy,
            ),
          );
    });

    test('a correction measures the week again, with the target of today', () async {
      final id = await doUpper();
      expect((await week()).goalTargetSets, 10);
      expect((await week()).isComplete, isTrue);
      await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(12)));
      okValue(await repository.correctPastSet((await benchSets(id)).first, weightKg: 28, reps: 10));
      expect((await week()).goalTargetSets, 12);
      expect((await week()).goalDoneSets, 3);
    });

    test('a deletion: the week is no longer done, and the streak counts it no more (43.13)', () async {
      final progress = ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: clock.now), now: clock.now);
      Future<int> streak() async => okValue(await progress.load()).regularity.streak;
      final id = await doUpper();
      expect((await week()).isComplete, isTrue);
      final before = await streak();
      expect(before, greaterThan(0));
      okValue(await repository.deletePastWorkout(id));
      expect((await week()).isComplete, isFalse);
      expect((await week()).goalDoneSets, 0);
      expect(await streak(), lessThan(before));
    });
  });

  group('E06-REQ-40.1, 40.3 the calendar knows the workouts of each day', () {
    test('two workouts the same day: both, in order, with place and sets', () async {
      final first = await doUpper();
      clock.advance(const Duration(hours: 1));
      final second = await doUpper(bench: 1);
      final done = await readDoneSessions(db);
      expect(done.map((s) => (s.id, s.name, s.place, s.sets, s.rounds)), [
        (first, 'Haut', PlaceKind.gym, 5, 0),
        (second, 'Haut', PlaceKind.gym, 3, 0),
      ]);
      final progress = ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: clock.now), now: clock.now);
      final overview = okValue(await progress.load());
      final week = overview.regularity.weeks.singleWhere((w) => w.monday == DateTime(2026, 12, 21));
      expect(week.workoutsOn(DateTime(2026, 12, 21)).map((w) => w.id), [first, second]);
      expect(week.workoutsOn(DateTime(2026, 12, 22)), isEmpty);
    });

    test('rounds of a format count as rounds, with their format', () async {
      okValue(await repository.launch(fullBodyId));
      final w = await active(repository);
      await db
          .into(db.workoutSets)
          .insert(WorkoutSetsCompanion.insert(id: 'r1', entryId: w.entries[1].id, position: 0, weightKg: 0, reps: 8));
      await db.delete(db.activeWorkouts).go();
      final done = (await readDoneSessions(db)).single;
      expect((done.sets, done.rounds), (0, 1));
      expect(done.formats, {ExerciseFormat.tabata});
    });
  });

  group('E05-REQ-17.1, E06-REQ-43.5 at home, the place\'s lighter load', () {
    const raise = 'elevation-laterale-avec-halteres';

    /// « Épaules » : élévations latérales 3 × 8–12, référence 11 kg × 9 à RPE 8 ; la maison a des haltères de 10 kg.
    /// (12.5 kg ne se réécrit pas d'une séance à 10 kg : le pas d'après, 12 kg, est plus léger et le lieu le tient.)
    Future<String> doRaisesAtHome({required int reps}) async {
      await db
          .into(db.sessionTemplates)
          .insert(SessionTemplatesCompanion.insert(id: 't-epaules', programId: 'prog', name: 'Épaules', position: 5));
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'e1',
              templateId: 't-epaules',
              position: 0,
              exerciseId: const Value(raise),
              format: ExerciseFormat.series,
              sets: const Value(3),
              repsMin: const Value(8),
              repsMax: const Value(12),
              restSeconds: const Value(60),
              referenceWeightKg: const Value(11),
              referenceReps: const Value(9),
              referenceRpe: const Value(8),
            ),
          );
      await describePlace(db, homeWith([10]));
      final program = okValue(await ProgramRepository(db, catalogue).loadActiveProgram())!;
      final adaptation = okValue(
        await PlaceAdaptationRepository(
          db,
          catalogue,
          placesRepository: PlacesRepository(db),
          weekRepository: WeekRepository(db, catalogue, now: clock.now),
        ).adapt(program.templates.firstWhere((t) => t.id == 't-epaules'), PlaceKind.home),
      );
      final id = okValue(await repository.launch('t-epaules', adapted: adaptation.adapted, place: PlaceKind.home));
      final entry = (await active(repository)).entries.single;
      expect(entry.plannedWeightKg, 10);
      for (var i = 0; i < 3; i++) {
        okValue(await repository.noteSet(entryId: entry.id, weightKg: 10, reps: reps, rpe: 8));
      }
      clock.advance(const Duration(hours: 1));
      okValue(await repository.finish());
      return id;
    }

    test('the workout wrote the reference; deleted, 11 kg comes back', () async {
      final id = await doRaisesAtHome(reps: 12);
      final written = (await references())['e1']!;
      expect(written.$4, id, reason: 'every set at the top: the reference is written');
      expect(written.$1, greaterThan(11));
      expect(await previousOf('e1'), (11.0, 9, 8.0));
      okValue(await repository.deletePastWorkout(id));
      expect((await references())['e1'], (11.0, 9, 8.0, null));
    });

    test('corrected lower: the reference never goes under the 11 kg from before', () async {
      final id = await doRaisesAtHome(reps: 12);
      for (final s in (await past(id)).entries.single.sets) {
        okValue(await repository.correctPastSet(s.id, weightKg: 10, reps: 5, rpe: 10));
      }
      expect((await references())['e1'], (11.0, 9, 8.0, null));
    });
  });
}
