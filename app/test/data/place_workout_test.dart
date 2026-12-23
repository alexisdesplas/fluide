// Une séance lancée à un autre lieu (E05-REQ-17, 23) : la copie adaptée, le remplacement à la main compté, et la fin
// qui laisse les séances types intactes.

import 'package:drift/drift.dart' show OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/place_adaptation.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/load_measures_repository.dart';
import 'package:fluide/data/repositories/place_adaptation_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/adapted_week_fixtures.dart' show seedDeload;
import '../fixtures/place_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

const _dumbbellBench = 'developpe-couche-avec-halteres';
const _lateralRaise = 'elevation-laterale-avec-halteres';
const _shoulderId = 't-epaules';
const _floorPress = 'developpe-couche-au-sol-avec-halteres';
const _chestId = 't-pecs';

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

  Future<PlaceAdaptation> adapt(String templateId, PlaceKind place) async {
    final program = okValue(await ProgramRepository(db, catalogue).loadActiveProgram())!;
    final adaptations = PlaceAdaptationRepository(
      db,
      catalogue,
      placesRepository: PlacesRepository(db),
      weekRepository: WeekRepository(db, catalogue, now: clock.now),
    );
    return okValue(await adaptations.adapt(program.templates.firstWhere((t) => t.id == templateId), place));
  }

  /// Lance la séance type adaptée à [place], comme « Start ».
  Future<CurrentWorkout> launchAt(String templateId, PlaceKind place) async {
    final adaptation = await adapt(templateId, place);
    okValue(await repository.launch(templateId, adapted: adaptation.adapted, place: place));
    return active(repository);
  }

  Future<List<Map<String, Object?>>> templateItems() async => [
    for (final row in await db.customSelect('SELECT * FROM template_items ORDER BY id').get()) row.data,
  ];

  Future<List<SessionEntry>> rows() =>
      (db.select(db.sessionEntries)..orderBy([(e) => OrderingTerm(expression: e.position)])).get();

  Future<void> note(String entryId, int count, {required double kg, int reps = 10}) async {
    for (var i = 0; i < count; i++) {
      okValue(await repository.noteSet(entryId: entryId, weightKg: kg, reps: reps));
    }
  }

  /// Une séance type d'élévations latérales à [kg], 3 × 8–12, et l'élément qu'elle donne.
  Future<void> seedRaises(double? kg) async {
    await db
        .into(db.sessionTemplates)
        .insert(SessionTemplatesCompanion.insert(id: _shoulderId, programId: 'prog', name: 'Épaules', position: 5));
    await db
        .into(db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: 'e1',
            templateId: _shoulderId,
            position: 0,
            exerciseId: const Value(_lateralRaise),
            format: ExerciseFormat.series,
            sets: const Value(3),
            repsMin: const Value(8),
            repsMax: const Value(12),
            restSeconds: const Value(60),
            referenceWeightKg: Value(kg),
            referenceReps: const Value(9),
          ),
        );
  }

  /// Une séance type de développé au sol avec haltères (ou [exercise]) à [kg], [sets] × 8–12, repos 1:30, et l'élément
  /// qu'elle donne.
  Future<void> seedPress(double kg, {int sets = 3, String exercise = _floorPress}) async {
    await db
        .into(db.sessionTemplates)
        .insert(SessionTemplatesCompanion.insert(id: _chestId, programId: 'prog', name: 'Pecs', position: 6));
    await db
        .into(db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: 'p1',
            templateId: _chestId,
            position: 0,
            exerciseId: Value(exercise),
            format: ExerciseFormat.series,
            sets: Value(sets),
            repsMin: const Value(8),
            repsMax: const Value(12),
            restSeconds: const Value(90),
            referenceWeightKg: Value(kg),
            referenceReps: const Value(9),
          ),
        );
  }

  group('E05-REQ-10, 19, 21 slow tempo', () {
    test('E05-REQ-10.1, 19.1 planned at 8 kg, 5 kg dumbbells at Home: same exercise, same sets, 5 kg, 15–20 reps, '
        'marked tempo; rest and template unchanged', () async {
      await seedPress(8);
      await describePlace(db, homeWith([5]));
      final before = await templateItems();
      final entry = (await launchAt(_chestId, PlaceKind.home)).entries.single;
      expect((entry.exerciseId, entry.swapReason, entry.isTempo), (_floorPress, null, true));
      expect(
        (entry.plannedWeightKg, entry.plannedSets, entry.repsMin, entry.repsMax, entry.plannedReps, entry.restSeconds),
        (5, 3, 15, 20, 15, 90),
      );
      expect(await templateItems(), before);
    });

    test('at the gym, or with a close load: never tempo', () async {
      await seedPress(8);
      await describePlace(db, homeWith([5, 8]));
      expect((await launchAt(_chestId, PlaceKind.home)).entries.single.isTempo, isFalse);
      okValue(await repository.abandon());
      expect((await launchAt(_chestId, PlaceKind.gym)).entries.single.isTempo, isFalse);
    });

    test('E05-REQ-19.1 deload: the sets are halved once, tempo and 15–20 kept', () async {
      await seedPress(8, sets: 4);
      await seedDeload(db);
      await describePlace(db, homeWith([5]));
      final entry = (await launchAt(_chestId, PlaceKind.home)).entries.single;
      expect((entry.plannedSets, entry.isTempo, entry.repsMin, entry.repsMax), (2, true, 15, 20));
    });

    test(
      'E05-REQ-21.1, 22.1 three tempo sets done: chest +3 this week, the reference still 8 kg, no best set',
      () async {
        await seedPress(8);
        await db
            .into(db.muscleSettings)
            .insert(
              MuscleSettingsCompanion.insert(
                muscle: Muscle.chest,
                status: MuscleStatus.progress,
                targetSets: 12,
                goal: TrainingGoal.hypertrophy,
              ),
            );
        await describePlace(db, homeWith([5]));
        final before = await templateItems();
        final entry = (await launchAt(_chestId, PlaceKind.home)).entries.single;
        await note(entry.id, 3, kg: 5, reps: 20);
        final summary = okValue(await repository.finish());
        expect(summary.nextLoads, isEmpty);
        expect(await templateItems(), before);
        final week = okValue(await WeekRepository(db, catalogue, now: clock.now).load());
        expect(week.gaps.firstWhere((g) => g.muscle == Muscle.chest).done, 3);
        expect(okValue(await LoadMeasuresRepository(db).bestByWeek(_floorPress)), isEmpty);
      },
    );

    test('the load of a tempo is never proposed to a replacement afterwards', () async {
      await seedPress(8);
      await describePlace(db, homeWith([5]));
      final entry = (await launchAt(_chestId, PlaceKind.home)).entries.single;
      await note(entry.id, 3, kg: 5, reps: 15);
      okValue(await repository.finish());
      clock.advance(const Duration(days: 1));
      final bench = (await launchAt(upperId, PlaceKind.gym)).entries.first;
      final choices = okValue(await repository.replacements(bench.id));
      final press = [...choices.sameMovement, ...choices.sameMuscle].firstWhere((r) => r.exerciseId == _floorPress);
      expect(press.last, isNull);
    });

    test('E05-REQ-21.1 replaced by hand: the replacement isn\'t in tempo, at the reps of the template', () async {
      await seedPress(8);
      await describePlace(db, homeWith([5]));
      final entry = (await launchAt(_chestId, PlaceKind.home)).entries.single;
      okValue(await repository.replaceExercise(entry.id, 'pompe', SwapReason.machineTaken));
      final replaced = (await active(repository)).entries.single;
      expect(
        (replaced.exerciseId, replaced.isTempo, replaced.repsMin, replaced.repsMax, replaced.plannedReps),
        ('pompe', false, 8, 12, null),
      );
    });

    test('replaced by the same movement never done: its load is converted from the planned 8 kg, not the 5 kg of the '
        'tempo', () async {
      await seedPress(8, exercise: _dumbbellBench);
      await describePlace(db, homeWith([5], extras: [PlaceExtra.bench]));
      final entry = (await launchAt(_chestId, PlaceKind.home)).entries.single;
      expect((entry.exerciseId, entry.isTempo, entry.plannedWeightKg), (_dumbbellBench, true, 5));
      okValue(await repository.replaceExercise(entry.id, bench, SwapReason.machineTaken));
      final replaced = (await active(repository)).entries.single;
      final fromPlanned = convertWeight(Equipment.dumbbell, Equipment.barbell, 8);
      expect(fromPlanned, isNot(convertWeight(Equipment.dumbbell, Equipment.barbell, 5)));
      expect((replaced.exerciseId, replaced.isTempo, replaced.plannedWeightKg), (bench, false, fromPlanned));
    });

    test('replaced by hand after tempo sets: those stay in tempo, the new entry doesn\'t', () async {
      await seedPress(8);
      await describePlace(db, homeWith([5]));
      final entry = (await launchAt(_chestId, PlaceKind.home)).entries.single;
      await note(entry.id, 1, kg: 5, reps: 15);
      okValue(await repository.replaceExercise(entry.id, 'pompe', SwapReason.machineTaken));
      final entries = (await active(repository)).entries;
      expect(
        [for (final e in entries) (e.exerciseId, e.isTempo, e.repsMin, e.repsMax, e.plannedSets)],
        [(_floorPress, true, 15, 20, 1), ('pompe', false, 8, 12, 2)],
      );
    });
  });

  group('E05-REQ-17.1 launch at a place', () {
    test('the copy has the replacement, where it comes from and why; the place is recorded', () async {
      await describePlace(db, homeWith([10, 30], extras: [PlaceExtra.bench]));
      final workout = await launchAt(upperId, PlaceKind.home);
      final first = workout.entries.first;
      expect(
        (first.exerciseId, first.originExerciseId, first.swappedFromExerciseId, first.swapReason),
        (_dumbbellBench, bench, bench, SwapReason.place),
      );
      expect(
        (first.plannedWeightKg, first.plannedSets, first.repsMin, first.repsMax, first.restSeconds),
        (30, 3, 6, 10, 90),
      );
      expect((first.templateItemId, first.plannedReps, first.isAtGym), ('u1', null, false));
      expect([for (final r in await rows()) r.isReplacedByHand], everyElement(isFalse));
      final session = await db.select(db.sessions).getSingle();
      final place = await (db.select(db.places)..where((p) => p.id.equals(session.placeId))).getSingle();
      expect(place.kind, PlaceKind.home);
      expect((await db.select(db.templateItems).get()).map((i) => i.exerciseId), containsAll([bench, cableCrunch]));
    });

    test('a removed line isn\'t copied; the others keep their order', () async {
      await describePlace(db, streetPark);
      await forbidReplacements(db, catalogue, Muscle.abs);
      final workout = await launchAt(upperId, PlaceKind.street);
      expect([for (final e in workout.entries) e.templateItemId], ['u1', 'u3']);
      expect([for (final r in await rows()) r.position], [0, 1]);
    });

    test('at the gym, as before: every line from the template, no swap', () async {
      final workout = await launchAt(upperId, PlaceKind.gym);
      expect(
        [for (final e in workout.entries) (e.exerciseId, e.swapReason)],
        [(bench, null), (cableCrunch, null), (pullUp, null)],
      );
      expect((await db.select(db.places).getSingle()).kind, PlaceKind.gym);
    });

    test('a focused movement passes first with its replacement', () async {
      await describePlace(db, streetPark);
      await db
          .into(db.exerciseSettings)
          .insertOnConflictUpdate(
            ExerciseSettingsCompanion.insert(exerciseId: cableCrunch, focusedAt: const Value(1000)),
          );
      final workout = await launchAt(upperId, PlaceKind.street);
      expect(workout.entries.first.templateItemId, 'u2');
      expect(workout.entries.first.exerciseId, isNot(cableCrunch));
    });

    test('a place never described, or a write cut short: nothing is written', () async {
      final refused = await repository.launch(upperId, place: PlaceKind.home);
      expect((refused as Error<String>).error, isA<PlaceNotDescribed>());
      await describePlace(db, streetPark);
      final adapted = (await adapt(upperId, PlaceKind.street)).adapted;
      repository.beforeCommit = (_) => throw StateError('coupé');
      expect(await repository.launch(upperId, adapted: adapted, place: PlaceKind.street), isA<Error<String>>());
      expect(await db.select(db.sessions).get(), isEmpty);
      expect(await db.select(db.sessionEntries).get(), isEmpty);
      expect(await db.select(db.activeWorkouts).get(), isEmpty);
    });
  });

  group('E05-REQ-23.1 replaced by hand', () {
    test('street, one replacement: the place and one entry marked', () async {
      await describePlace(db, streetPark);
      final workout = await launchAt(upperId, PlaceKind.street);
      final entry = workout.entries.first;
      expect(entry.exerciseId, isNot(bench));
      okValue(await repository.replaceExercise(entry.id, 'pompes-en-declinaison', SwapReason.machineTaken));
      expect([for (final r in await rows()) r.isReplacedByHand], [true, false, false]);
      final changed = (await active(repository)).entries.first;
      expect((changed.swapReason, changed.originExerciseId), (SwapReason.machineTaken, bench));
    });

    test('with sets already done, the new entry is the marked one', () async {
      await describePlace(db, streetPark);
      final entry = (await launchAt(upperId, PlaceKind.street)).entries.first;
      await note(entry.id, 1, kg: 0);
      okValue(await repository.replaceExercise(entry.id, 'pompes-en-declinaison', SwapReason.machineTaken));
      expect([for (final r in await rows().then((r) => r.take(2))) r.isReplacedByHand], [false, true]);
    });

    test('back to an exercise the place had changed: marked; one it had kept: not', () async {
      await describePlace(db, streetPark);
      final entries = (await launchAt(upperId, PlaceKind.street)).entries;
      // Deux remplacements puis le retour : la ligne ne dit plus que le lieu l'avait changée.
      okValue(await repository.replaceExercise(entries.first.id, 'pompes-en-declinaison', SwapReason.machineTaken));
      okValue(await repository.replaceExercise(entries.first.id, bench, SwapReason.machineTaken));
      okValue(await repository.replaceExercise(entries.last.id, 'traction-en-supination', SwapReason.machineTaken));
      okValue(await repository.replaceExercise(entries.last.id, pullUp, SwapReason.machineTaken));
      expect(
        {for (final r in await rows()) r.templateItemId: r.isReplacedByHand},
        {'u1': true, 'u2': false, 'u3': false},
      );
    });

    test('at the gym too, replaced then back: nothing left to count', () async {
      final entry = (await launchAt(upperId, PlaceKind.gym)).entries.first;
      okValue(await repository.replaceExercise(entry.id, _dumbbellBench, SwapReason.machineTaken));
      expect((await rows()).first.isReplacedByHand, isTrue);
      okValue(await repository.replaceExercise(entry.id, bench, SwapReason.machineTaken));
      expect((await rows()).first.isReplacedByHand, isFalse);
    });
  });

  group('a band chosen or replaced by hand', () {
    const barbellRdl = 'souleve-de-terre-roumain', bandRdl = 'souleve-de-terre-roumain-avec-elastique';
    setUp(
      () => (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
        const TemplateItemsCompanion(exerciseId: Value(barbellRdl), referenceWeightKg: Value(80)),
      ),
    );
    Future<double?> replaced(String entryId, String exerciseId) async {
      okValue(await repository.replaceExercise(entryId, exerciseId, SwapReason.machineTaken));
      return (await active(repository)).entries.firstWhere((e) => e.exerciseId == exerciseId).plannedWeightKg;
    }

    test('never done, it doesn\'t take the 80 kg of the barbell either', () async {
      final entry = (await launchAt(upperId, PlaceKind.gym)).entries.first;
      expect(await replaced(entry.id, bandRdl), 20);
    });

    for (final (bandKg, target, kg) in [
      (60.0, barbellRdl, 40.0),
      (60.0, 'souleve-de-terre-roumain-avec-halteres', 20.0),
      (10.0, barbellRdl, 10.0),
      (10.0, 'souleve-de-terre-roumain-avec-halteres', 5.0),
    ]) {
      test('loaded at $bandKg kg, $target never done takes the lighter of its load and the usual one', () async {
        await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
          TemplateItemsCompanion(exerciseId: const Value(bandRdl), referenceWeightKg: Value(bandKg)),
        );
        final entry = (await launchAt(upperId, PlaceKind.gym)).entries.first;
        expect(entry.plannedWeightKg, bandKg);
        expect(await replaced(entry.id, target), kg);
      });
    }

    test('noted at 0 last time, it never takes the 80 kg of the barbell', () async {
      final first = (await launchAt(upperId, PlaceKind.gym)).entries.first;
      await replaced(first.id, bandRdl);
      await note(first.id, 1, kg: 0);
      okValue(await repository.finish());
      final entry = (await launchAt(upperId, PlaceKind.gym)).entries.first;
      expect(await replaced(entry.id, bandRdl), 20);
    });

    for (final (target, kg) in [
      (barbellRdl, 20.0),
      ('souleve-de-terre-roumain-avec-halteres', 10.0),
      ('souleve-de-terre-roumain-a-la-smith-machine', 20.0),
    ]) {
      for (final isNoted in [false, true]) {
        test('without a load, ${isNoted ? '0 kg just noted' : 'never done'}: $target at $kg kg', () async {
          await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
            const TemplateItemsCompanion(exerciseId: Value(bandRdl), referenceWeightKg: Value(0)),
          );
          final entry = (await launchAt(upperId, PlaceKind.gym)).entries.first;
          if (isNoted) await note(entry.id, 1, kg: 0);
          expect(await replaced(entry.id, target), kg);
        });
      }
    }
  });

  group('E05-REQ-17.1 finish', () {
    test('an adapted session done with its replacements: every template is the same', () async {
      await describePlace(db, streetPark);
      final before = await templateItems();
      final workout = await launchAt(upperId, PlaceKind.street);
      for (final e in workout.entries.take(2)) {
        await note(e.id, e.targetSets, kg: 0, reps: e.repsMax!);
      }
      final summary = okValue(await repository.finish());
      expect(await templateItems(), before);
      expect(summary.nextLoads, isEmpty);
    });

    test(
      'a favorite set at home, on the place\'s replacement or on one chosen by hand, never changes a template',
      () async {
        await describePlace(db, streetPark);
        final before = await templateItems();
        final entries = (await launchAt(upperId, PlaceKind.street)).entries;
        okValue(await repository.setFavorite(entries[0].id, true));
        okValue(await repository.replaceExercise(entries[1].id, 'planche', SwapReason.machineTaken));
        okValue(await repository.setFavorite(entries[1].id, true));
        await note(entries[0].id, 1, kg: 0);
        okValue(await repository.finish());
        expect(await templateItems(), before);
      },
    );

    test('« I prefer this one » is still an agreement: the template takes it', () async {
      await describePlace(db, streetPark);
      final entry = (await launchAt(upperId, PlaceKind.street)).entries.first;
      okValue(await repository.replaceExercise(entry.id, 'pompes-en-declinaison', SwapReason.preferred));
      await note(entry.id, 1, kg: 0);
      okValue(await repository.finish());
      final item = await (db.select(db.templateItems)..where((i) => i.id.equals('u1'))).getSingle();
      expect(
        (item.exerciseId, item.sets, item.repsMin, item.repsMax, item.restSeconds),
        ('pompes-en-declinaison', 3, 6, 10, 90),
      );
    });

    test('a load lowered by the place never lowers the reference, and the summary says nothing', () async {
      await seedRaises(5.5);
      await describePlace(db, homeWith([5]));
      final before = await templateItems();
      final entry = (await launchAt(_shoulderId, PlaceKind.home)).entries.single;
      expect(entry.plannedWeightKg, 5);
      await note(entry.id, 3, kg: 5, reps: 8);
      final summary = okValue(await repository.finish());
      expect(await templateItems(), before);
      expect(summary.nextLoads, isEmpty);
    });

    test('a load lowered by the place, every set at the top: the reference may still go up', () async {
      await seedRaises(5.5);
      await describePlace(db, homeWith([5]));
      final entry = (await launchAt(_shoulderId, PlaceKind.home)).entries.single;
      await note(entry.id, 3, kg: 5, reps: 12);
      final summary = okValue(await repository.finish());
      final item = await (db.select(db.templateItems)..where((i) => i.id.equals('e1'))).getSingle();
      expect(item.referenceWeightKg, 6);
      expect(summary.nextLoads[entry.id]!.weightKg, 6);
    });

    test('a load made heavier by the place, too few reps: the reference stays, and the summary says nothing', () async {
      await seedRaises(10);
      await describePlace(db, homeWith([12]));
      final before = await templateItems();
      final entry = (await launchAt(_shoulderId, PlaceKind.home)).entries.single;
      expect(entry.plannedWeightKg, 12);
      await note(entry.id, 3, kg: 12, reps: 2);
      final summary = okValue(await repository.finish());
      expect(await templateItems(), before);
      expect(summary.nextLoads, isEmpty);
    });

    test('an AMRAP made heavier by the place: its rounds aren\'t the ones of the template', () async {
      await seedAmrap(db, timeSeconds: 600);
      await (db.update(db.templateItems)..where((i) => i.templateId.equals(amrapId))).write(
        const TemplateItemsCompanion(rounds: Value(8), referenceWeightKg: Value(14)),
      );
      await describePlace(
        db,
        PlaceDescription(kind: PlaceKind.home, families: const [EquipmentFamily.kettlebell], kettlebellsKg: const [16]),
      );
      final before = await templateItems();
      final circuit = (await launchAt(amrapId, PlaceKind.home)).entries.where((e) => e.isAmrap).toList();
      expect([for (final e in circuit) (e.swapReason, e.plannedWeightKg)], everyElement((null, 16)));
      for (final e in circuit) {
        await note(e.id, 1, kg: 16);
      }
      expect(okValue(await repository.finish()).nextAmraps, isEmpty);
      expect(await templateItems(), before);
    });

    test('replaced then back to an exercise at the place\'s load: still protected', () async {
      await seedRaises(5.5);
      await describePlace(db, homeWith([5]));
      final before = await templateItems();
      final entry = (await launchAt(_shoulderId, PlaceKind.home)).entries.single;
      okValue(
        await repository.replaceExercise(entry.id, 'elevation-laterale-assise-avec-halteres', SwapReason.machineTaken),
      );
      okValue(await repository.replaceExercise(entry.id, _lateralRaise, SwapReason.machineTaken));
      await note(entry.id, 3, kg: 5, reps: 8);
      okValue(await repository.finish());
      expect(await templateItems(), before);
    });

    test('the replacement is also in another template, heavier there: its reference stays', () async {
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'f3',
              templateId: fullBodyId,
              position: 2,
              exerciseId: const Value(_dumbbellBench),
              format: ExerciseFormat.series,
              sets: const Value(3),
              repsMin: const Value(8),
              repsMax: const Value(12),
              referenceWeightKg: const Value(34),
            ),
          );
      await describePlace(db, homeWith([28], extras: [PlaceExtra.bench]));
      final before = await templateItems();
      final entry = (await launchAt(upperId, PlaceKind.home)).entries.first;
      expect((entry.exerciseId, entry.plannedWeightKg), (_dumbbellBench, 28));
      await note(entry.id, 3, kg: 28, reps: 8);
      final summary = okValue(await repository.finish());
      expect(await templateItems(), before);
      expect(summary.nextLoads, isEmpty);
    });

    test('an exercise done as planned away from the gym progresses as usual, up or down', () async {
      await seedRaises(8);
      await describePlace(db, homeWith([8, 6]));
      final entry = (await launchAt(_shoulderId, PlaceKind.home)).entries.single;
      expect(entry.swapReason, isNull);
      await note(entry.id, 3, kg: 8, reps: 12);
      okValue(await repository.finish());
      final item = await (db.select(db.templateItems)..where((i) => i.id.equals('e1'))).getSingle();
      expect(item.referenceWeightKg, 9);
    });

    test('an EMOM or an AMRAP changed by the place moves neither reps nor rounds; at the gym, it does', () async {
      await seedFormats(db);
      await seedAmrap(db, timeSeconds: 600);
      await describePlace(db, streetPark);
      final before = await templateItems();
      final emom = (await launchAt(formatsId, PlaceKind.street)).entries.first;
      expect((emom.format, emom.rounds, emom.swapReason), (ExerciseFormat.emom, 10, SwapReason.place));
      await note(emom.id, 10, kg: 0, reps: 5);
      final emomDone = okValue(await repository.finish());
      expect(emomDone.nextRoundReps, isEmpty);

      final circuit = (await launchAt(amrapId, PlaceKind.street)).entries.where((e) => e.isAmrap).toList();
      expect(circuit, isNotEmpty);
      for (final e in circuit) {
        await note(e.id, 2, kg: 0);
      }
      final amrapDone = okValue(await repository.finish());
      expect(amrapDone.nextAmraps, isEmpty);
      expect(await templateItems(), before);
    });

    test('an AMRAP that only lost an exercise: its rounds aren\'t the ones of the template', () async {
      await seedAmrap(db, timeSeconds: 600);
      // Le développé au sol et la fente se font avec les kettlebells ; le rowing sort de la séance.
      await describePlace(
        db,
        PlaceDescription(kind: PlaceKind.home, families: const [EquipmentFamily.kettlebell], kettlebellsKg: const [16]),
      );
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals('k1'))).write(const TemplateItemsCompanion(exerciseId: Value(row)));
      await forbidReplacements(db, catalogue, Muscle.back);
      final before = await templateItems();
      final circuit = (await launchAt(amrapId, PlaceKind.home)).entries.where((e) => e.isAmrap).toList();
      expect([for (final e in circuit) e.templateItemId], ['k0', 'k2']);
      for (var round = 0; round < 3; round++) {
        for (final e in circuit) {
          await note(e.id, 1, kg: 16);
        }
      }
      expect(okValue(await repository.finish()).nextAmraps, isEmpty);
      expect(await templateItems(), before);
    });

    test('a place that can\'t be read any more doesn\'t stop the finish', () async {
      await describePlace(db, streetPark);
      final entry = (await launchAt(upperId, PlaceKind.street)).entries.first;
      await note(entry.id, 1, kg: 0);
      await db.customStatement("UPDATE places SET equipment_families = 'x' WHERE kind = 'street'");
      expect(await repository.finish(), isA<Ok<FinishedWorkout>>());
    });
  });
}
