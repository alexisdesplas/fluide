// La séance adaptée au lieu (E05-REQ-07 à 18) : charge visée, remplacement, retrait, séries manquantes, rien d'écrit.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/place_adaptation.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/repositories/place_adaptation_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/place_fixtures.dart';
import '../fixtures/week_fixtures.dart' hide squat;
import '../fixtures/workout_fixtures.dart';

const _squat = 'squat-avec-barre';
const _dumbbellBench = 'developpe-couche-avec-halteres';
const _lateralRaise = 'elevation-laterale-avec-halteres';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late PlaceAdaptationRepository repository;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(22));
    repository = PlaceAdaptationRepository(
      db,
      catalogue,
      placesRepository: PlacesRepository(db),
      weekRepository: WeekRepository(db, catalogue, now: clock.now),
    );
  });
  tearDown(() => db.close());

  Future<TemplateOverview> template(String id) async =>
      okValue(await ProgramRepository(db, catalogue).loadActiveProgram())!.templates.firstWhere((t) => t.id == id);

  Future<PlaceAdaptation> adapt(String id, PlaceKind place) async =>
      okValue(await repository.adapt(await template(id), place));

  /// Une séance type d'un seul programme, avec ces lignes : exercice, charge, et leurs réglages.
  Future<void> seed(
    List<({String exercise, double? kg, int sets, ExerciseFormat format, String? group, int rest})> items,
  ) async {
    await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'p', name: 'P', isActive: true));
    await db
        .into(db.sessionTemplates)
        .insert(SessionTemplatesCompanion.insert(id: 't', programId: 'p', name: 'T', position: 0));
    for (final (i, e) in items.indexed) {
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'i$i',
              templateId: 't',
              position: i,
              exerciseId: Value(e.exercise),
              format: e.format,
              sets: Value(e.sets),
              repsMin: const Value(6),
              repsMax: const Value(10),
              restSeconds: Value(e.rest),
              referenceWeightKg: Value(e.kg),
              referenceReps: const Value(8),
              groupKey: Value(e.group),
              rounds: Value(e.format == ExerciseFormat.emom ? 9 : null),
            ),
          );
    }
  }

  ({String exercise, double? kg, int sets, ExerciseFormat format, String? group, int rest}) item(
    String exercise, {
    double? kg,
    int sets = 3,
    ExerciseFormat format = ExerciseFormat.series,
    String? group,
    int rest = 90,
  }) => (exercise: exercise, kg: kg, sets: sets, format: format, group: group, rest: rest);

  /// [exercise] fait à [kg] dans une séance terminée.
  Future<void> doneBefore(String exercise, List<double> kg, {int day = 14}) async {
    await insertDone(db, december(day), [
      (exercise: exercise, circuit: null, format: ExerciseFormat.series, sets: kg.length),
    ]);
    final id = 'done-${december(day).toIso8601String()}';
    await (db.update(
      db.sessions,
    )..where((s) => s.id.equals(id))).write(SessionsCompanion(endedAt: Value(december(day).millisecondsSinceEpoch)));
    for (final (i, weight) in kg.indexed) {
      await (db.update(
        db.workoutSets,
      )..where((s) => s.id.equals('$id-0-$i'))).write(WorkoutSetsCompanion(weightKg: Value(weight)));
    }
  }

  test('E05-REQ-07.1 at the gym nothing changes, even with places that can\'t be read', () async {
    await seedWeek(db);
    await db.customStatement('DROP TABLE places');
    final planned = await template(weekLegsId);
    final result = okValue(await repository.adapt(planned, PlaceKind.gym));
    expect(result.adapted, same(planned));
    expect((result.isChanged, result.changedCount), (false, 0));
  });

  test('a place never described is an error, never a bodyweight session made up', () async {
    await seedWeek(db);
    final result = await repository.adapt(await template(weekLegsId), PlaceKind.home);
    expect((result as Error<PlaceAdaptation>).error, isA<PlaceNotDescribed>());
  });

  test('E05-REQ-06.3 a place where everything can be done: no change', () async {
    await seed([item(pullUp, kg: 0), item('pompe', kg: 0)]);
    await describePlace(db, streetPark);
    final result = await adapt('t', PlaceKind.street);
    expect(result.isChanged, isFalse);
    expect(result.adapted.items, result.planned.items);
  });

  test('E05-REQ-11.1, 14.1, 17.1 barbell bench at 40, 20 kg dumbbells: dumbbell bench at 20; the rest of the line '
      'stays', () async {
    await seed([item(bench, kg: 40, sets: 4, rest: 120)]);
    await describePlace(db, homeWith([10, 20], extras: [PlaceExtra.bench]));
    final result = await adapt('t', PlaceKind.home);
    final line = result.adapted.items.single;
    expect(
      (line.id, line.exerciseId, line.equipment, line.referenceWeightKg),
      ('i0', _dumbbellBench, Equipment.dumbbell, 20),
    );
    expect((line.sets, line.repsMin, line.repsMax, line.restSeconds), (4, 6, 10, 120));
    expect(line.referenceReps, isNull, reason: 'les reps visées étaient celles de la barre');
    final change = result.changes.single as ExerciseSwapped;
    expect((change.isSameMovement, change.obstacle), (true, const MissingEquipment(Equipment.barbell)));
    expect(change.planned.name, catalogue.byId(bench)!.name);
  });

  test('E05-REQ-14.1 a replacement done before comes back at the heaviest load of its last workout', () async {
    await seed([item(bench, kg: 40)]);
    await describePlace(db, homeWith([14, 16, 20], extras: [PlaceExtra.bench]));
    await doneBefore(_dumbbellBench, [20], day: 7);
    await doneBefore(_dumbbellBench, [14, 16, 14]);
    expect((await adapt('t', PlaceKind.home)).adapted.items.single.referenceWeightKg, 16);
  });

  group('E05-REQ-14.1 a band', () {
    const barbellRdl = 'souleve-de-terre-roumain', bandRdl = 'souleve-de-terre-roumain-avec-elastique';
    final bandsOnly = PlaceDescription(
      kind: PlaceKind.home,
      families: const [EquipmentFamily.band],
      extras: const [PlaceExtra.chair],
    );

    test(
      'never done or last noted at 0 kg, it replaces an 80 kg barbell: its usual load, and the history stays',
      () async {
        await seed([item(barbellRdl, kg: 80)]);
        await describePlace(db, bandsOnly);
        expect((await adapt('t', PlaceKind.home)).adapted.items.single.referenceWeightKg, 20, reason: 'jamais fait');
        await doneBefore(bandRdl, [0, 0]);
        final adapted = (await adapt('t', PlaceKind.home)).adapted.items.single;
        expect((adapted.exerciseId, adapted.referenceWeightKg), (bandRdl, 20));
        expect([for (final s in await db.select(db.workoutSets).get()) s.weightKg], [0, 0]);
      },
    );

    test('loaded, it is replaced: the usual load of an exercise never done, its own once done', () async {
      const dumbbellRdl = 'souleve-de-terre-roumain-avec-halteres';
      await seed([item(bandRdl, kg: 60)]);
      await describePlace(db, homeWith([10, 20, 30, 34]));
      Future<(String?, double?)> replacement() async {
        final item = (await adapt('t', PlaceKind.home)).adapted.items.single;
        return (item.exerciseId, item.referenceWeightKg);
      }

      expect(await replacement(), (dumbbellRdl, 20), reason: 'pas 30 kg par haltère');
      await (db.update(db.templateItems)).write(const TemplateItemsCompanion(referenceWeightKg: Value(20)));
      expect(await replacement(), (dumbbellRdl, 10), reason: 'élastique léger : pas 20 kg par haltère');
      await doneBefore(dumbbellRdl, [34]);
      expect(await replacement(), (dumbbellRdl, 34));
    });

    test('its own earlier load still counts', () async {
      await seed([item(barbellRdl, kg: 80)]);
      await describePlace(db, bandsOnly);
      await doneBefore(bandRdl, [10], day: 7);
      await doneBefore(bandRdl, [0]);
      expect((await adapt('t', PlaceKind.home)).adapted.items.single.referenceWeightKg, 10);
    });

    test('last noted at 0 kg, it is replaced: the same load as if it had never been done', () async {
      await seed([item(bandRdl, kg: 0)]);
      await describePlace(db, homeWith([10, 20, 40]));
      final never = (await adapt('t', PlaceKind.home)).adapted.items.single;
      await doneBefore(bandRdl, [0]);
      final noted = (await adapt('t', PlaceKind.home)).adapted.items.single;
      expect((never.exerciseId, never.referenceWeightKg), ('souleve-de-terre-roumain-avec-halteres', 10));
      expect((noted.exerciseId, noted.referenceWeightKg), (never.exerciseId, never.referenceWeightKg));
    });
  });

  test(
    'E05-REQ-09.1 the planned exercise without a reference is judged on its last load, then on the usual one',
    () async {
      await seed([item(_lateralRaise)]);
      await describePlace(db, homeWith([5]));
      final first = (await adapt('t', PlaceKind.home)).changes.single;
      expect((first as SlowTempo).plannedKg, 8, reason: '8 kg, charge courante : 5 kg en fait 62 %');
      await doneBefore(_lateralRaise, [5]);
      expect((await adapt('t', PlaceKind.home)).isChanged, isFalse);
    },
  );

  test('only the load changes: it is a change, with both loads', () async {
    await seed([item(_lateralRaise, kg: 5.5)]);
    await describePlace(db, homeWith([5]));
    final result = await adapt('t', PlaceKind.home);
    final change = result.changes.single as LoadChanged;
    expect((change.plannedKg, change.item.referenceWeightKg, change.item.referenceReps), (5.5, 5, 8));
  });

  test('E05-REQ-12.1 pain is never proposed; a favorite comes first', () async {
    await seed([item('tirage-vertical-a-la-poulie', kg: 45)]);
    await describePlace(db, streetPark);
    expect((await adapt('t', PlaceKind.street)).adapted.items.single.exerciseId, pullUp);
    Future<void> prefer(String id, Preference preference) => db
        .into(db.exerciseSettings)
        .insert(ExerciseSettingsCompanion.insert(exerciseId: id, preference: Value(preference)));
    await prefer(pullUp, Preference.pain);
    expect((await adapt('t', PlaceKind.street)).adapted.items.single.exerciseId, 'traction-en-supination');
    await prefer('traction-en-prise-neutre', Preference.favorite);
    expect((await adapt('t', PlaceKind.street)).adapted.items.single.exerciseId, 'traction-en-prise-neutre');
  });

  test('the equipment set on an exercise counts, not the one of the catalogue', () async {
    await seed([item(pullUp, kg: 20)]);
    await describePlace(db, streetPark);
    await db
        .into(db.exerciseSettings)
        .insert(ExerciseSettingsCompanion.insert(exerciseId: pullUp, equipment: const Value(Equipment.machine)));
    final change = (await adapt('t', PlaceKind.street)).changes.single as ExerciseSwapped;
    expect(change.obstacle, const MissingEquipment(Equipment.machine));
  });

  group('E05-REQ-13.1, 15.1 removed', () {
    test('nothing left of a muscle: one change for the muscle, first, with the sets still missing this week', () async {
      await seedWeek(db);
      await describePlace(db, streetPark);
      await forbidReplacements(db, catalogue, Muscle.hamstrings);
      // 6 séries visées, 3 déjà faites : 3 des 6 manquent encore.
      await insertDone(db, december(21), [(exercise: legCurl, circuit: null, format: ExerciseFormat.series, sets: 3)]);
      final result = await adapt(weekLegsId, PlaceKind.street);
      expect(result.adapted.items, hasLength(1));
      expect((result.changedCount, result.isNothingFeasible), (2, false));
      final removed = result.changes.first as MuscleRemoved;
      expect((removed.muscle, removed.sets, removed.missingSets), (Muscle.hamstrings, 6, 3));
      expect(result.changes.last, isA<ExerciseSwapped>());
    });

    test(
      'the muscle keeps another exercise: only this one is removed, and what the other covers isn\'t missing',
      () async {
        await seed([item('tirage-vertical-a-la-poulie', kg: 45, sets: 4), item(pullUp, kg: 0, sets: 3)]);
        await db
            .into(db.muscleSettings)
            .insert(
              MuscleSettingsCompanion.insert(
                muscle: Muscle.back,
                status: MuscleStatus.progress,
                targetSets: 5,
                goal: TrainingGoal.hypertrophy,
              ),
            );
        await describePlace(db, streetPark);
        await forbidReplacements(db, catalogue, Muscle.back);
        final removed = (await adapt('t', PlaceKind.street)).changes.single as ExerciseRemoved;
        expect(
          (removed.item.id, removed.sets, removed.missingSets),
          ('i0', 4, 2),
          reason: '5 visées, 3 faites ce jour',
        );
      },
    );

    test('the week can\'t be read: still adapted, no missing sets announced', () async {
      await seedWeek(db);
      await describePlace(db, streetPark);
      await forbidReplacements(db, catalogue, Muscle.hamstrings);
      await db.customStatement('DROP TABLE planned_weeks');
      await db.customStatement('DROP TABLE muscle_settings');
      expect(((await adapt(weekLegsId, PlaceKind.street)).changes.first as MuscleRemoved).missingSets, 0);
    });

    test('nothing feasible at all; an empty template is not that', () async {
      await seedWeek(db);
      await describePlace(db, streetPark);
      await forbidReplacements(db, catalogue, Muscle.hamstrings);
      await forbidReplacements(db, catalogue, Muscle.quads);
      expect((await adapt(weekLegsId, PlaceKind.street)).isNothingFeasible, isTrue);
      expect((await adapt(weekEmptyId, PlaceKind.street)).isNothingFeasible, isFalse);
    });

    test('a circuit stays as it is and still works its muscle', () async {
      await seedProgram(db);
      await seedFormats(db);
      await describePlace(db, streetPark);
      final result = await adapt(formatsId, PlaceKind.street);
      expect([for (final i in result.adapted.items) i.id], ['x1', 'x2', 'x3', 'x4']);
      expect(result.adapted.items.first.format, ExerciseFormat.emom);
      expect(result.adapted.items.first.rounds, 10);
      expect((result.changes.single as ExerciseSwapped).planned.id, 'x1');
    });
  });

  test(
    'E05-REQ-16.1 a superset that loses its last exercise: the shorter rest; sets and minutes never go up',
    () async {
      await seed([
        item(pullUp, kg: 0, group: 'g', rest: 120),
        item(legCurl, kg: 30, group: 'g', rest: 60),
        item(_squat, kg: 80, sets: 4),
        item(bench, kg: 60, format: ExerciseFormat.emom),
      ]);
      await describePlace(db, streetPark);
      await describePlace(db, homeWith([5]));
      await forbidReplacements(db, catalogue, Muscle.hamstrings);
      for (final place in [PlaceKind.home, PlaceKind.street]) {
        final result = await adapt('t', place);
        if (place == PlaceKind.street) expect(result.adapted.items.first.restSeconds, 60);
        expect(result.adapted.plannedSets, lessThanOrEqualTo(result.planned.plannedSets));
        expect(result.adapted.estimatedMinutes, lessThanOrEqualTo(result.planned.estimatedMinutes));
        final before = _volume(result.planned), after = _volume(result.adapted);
        for (final m in after.keys) {
          expect(after[m], lessThanOrEqualTo(before[m] ?? 0), reason: '$m');
        }
      }
    },
  );

  test('INV-2 adapting writes nothing', () async {
    await seedWeek(db);
    await describePlace(db, streetPark);
    final before = await _dump(db);
    await adapt(weekLegsId, PlaceKind.street);
    expect(await _dump(db), before);
    expect(okValue(await WorkoutRepository(db, catalogue).hasActive()), isFalse);
  });
}

Map<Muscle, int> _volume(TemplateOverview t) {
  final out = <Muscle, int>{};
  for (final i in t.items) {
    out[i.muscle!] = (out[i.muscle!] ?? 0) + i.countedVolume;
  }
  return out;
}

Future<Map<String, List<Map<String, Object?>>>> _dump(AppDatabase db) async => {
  for (final table in db.allTables)
    table.actualTableName: [
      for (final row in await db.customSelect('SELECT * FROM "${table.actualTableName}"').get()) row.data,
    ],
};
