// Dépôt des mouvements à faire progresser (E03, story 3.3) : trois au plus dans l'ordre du choix (E03-REQ-16),
// ajout en tête de la séance type qui travaille le plus le muscle (E03-REQ-19), rien d'autre ne touche aux séances
// types (INV-1), écriture coupée, cartes de l'écran.

import 'package:drift/drift.dart' show BooleanExpressionOperators, OrderingTerm, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/focus.dart';
import 'package:fluide/data/repositories/focus_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/workout_fixtures.dart';

const _press = 'developpe-militaire';
const _lateralRaise = 'elevation-laterale-avec-halteres';
const _dumbbellPress = 'developpe-epaules-avec-halteres';
const _facePull = 'face-pull-a-la-poulie';
const _row = 'rowing-barre-buste-penche';
const _calfRaise = 'elevation-des-mollets-assis';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late FocusRepository repository;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    repository = FocusRepository(db, catalogue, now: clock.now);
    await seedProgram(db);
  });
  tearDown(() => db.close());

  Future<FocusOverview> overview() async => okValue(await repository.loadFocus());
  Future<List<String>> focusIds() async => [for (final m in (await overview()).movements) m.exerciseId];
  Future<List<TemplateItem>> templateItems() => (db.select(
    db.templateItems,
  )..orderBy([(i) => OrderingTerm(expression: i.templateId), (i) => OrderingTerm(expression: i.position)])).get();
  Future<List<(String, int, String?)>> itemsOf(String templateId) async => [
    for (final i
        in await (db.select(db.templateItems)
              ..where((i) => i.templateId.equals(templateId))
              ..orderBy([(i) => OrderingTerm(expression: i.position)]))
            .get())
      (i.id, i.position, i.exerciseId),
  ];

  test('the exercise ids used here are in the catalogue', () {
    for (final id in [_press, _lateralRaise, _dumbbellPress, _facePull, _row, _calfRaise]) {
      expect(catalogue.byId(id), isNotNull, reason: id);
    }
    expect(catalogue.byId(_calfRaise)!.muscle, Muscle.calves);
  });

  group('E03-REQ-16 three at most', () {
    test('16.1 choose A, B, C: the three, in the order of the choice', () async {
      for (final id in [pullUp, bench, cableCrunch]) {
        okValue(await repository.choose(id));
      }
      expect(await focusIds(), [pullUp, bench, cableCrunch]);
    });

    test('16.2 a fourth choice: the oldest leaves, its settings row stays', () async {
      for (final id in [pullUp, bench, cableCrunch]) {
        okValue(await repository.choose(id));
        clock.advance(const Duration(minutes: 1));
      }
      okValue(await repository.choose(_press));
      expect(await focusIds(), [bench, cableCrunch, _press]);
      final row = await (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(pullUp))).getSingle();
      expect(row.focusedAt, isNull);
    });

    test('16.2 chosen again: it becomes the most recent, nothing leaves', () async {
      for (final id in [pullUp, bench, cableCrunch, pullUp]) {
        okValue(await repository.choose(id));
      }
      expect(await focusIds(), [bench, cableCrunch, pullUp]);
    });

    test('16.3 removed: no longer chosen; the row keeps its other settings (pulley, stack)', () async {
      okValue(await repository.choose(cableCrunch));
      okValue(await repository.choose(bench));
      okValue(await repository.remove(cableCrunch));
      expect(await focusIds(), [bench]);
      final row = await (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(cableCrunch))).getSingle();
      expect((row.focusedAt, row.pulleyRatio, row.stackFromLbs, row.stackStepLbs), (null, 0.5, 80, 15));
    });

    test('removing an exercise never chosen does nothing', () async {
      okValue(await repository.remove(_press));
      expect(await db.select(db.exerciseSettings).get(), hasLength(1));
    });

    test('a choice keeps the other settings of the exercise and writes the time of the choice', () async {
      okValue(await repository.choose(cableCrunch));
      final row = await (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(cableCrunch))).getSingle();
      expect((row.pulleyRatio, row.focusedAt), (0.5, clock.current.millisecondsSinceEpoch));
    });
  });

  group('INV-1 a movement already in the program', () {
    test('no template changes, whatever its format (pull-ups: sets in Haut, Tabata in Full body)', () async {
      final before = await templateItems();
      expect(okValue(await repository.choose(bench)), isNull);
      expect(okValue(await repository.choose(pullUp)), isNull);
      expect(await templateItems(), before);
    });
  });

  group('E03-REQ-19 a movement outside the program', () {
    /// Programme « Haut A / Haut B » : Haut A a deux éléments d'épaules, Haut B un.
    Future<void> seedShoulders() async {
      await (db.update(
        db.programs,
      )..where((p) => p.id.equals('prog'))).write(const ProgramsCompanion(isActive: Value(false)));
      await db.into(db.programs).insert(ProgramsCompanion.insert(id: 'ab', name: 'Haut A / B', isActive: true));
      await db
          .into(db.sessionTemplates)
          .insert(SessionTemplatesCompanion.insert(id: 'hb', programId: 'ab', name: 'Haut B', position: 1));
      await db
          .into(db.sessionTemplates)
          .insert(SessionTemplatesCompanion.insert(id: 'ha', programId: 'ab', name: 'Haut A', position: 0));
      Future<void> item(
        String id,
        String template,
        int position,
        String exercise,
        int sets,
        int lo,
        int hi,
        int rest,
      ) => db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: id,
              templateId: template,
              position: position,
              exerciseId: Value(exercise),
              format: ExerciseFormat.series,
              sets: Value(sets),
              repsMin: Value(lo),
              repsMax: Value(hi),
              restSeconds: Value(rest),
              referenceWeightKg: const Value(20),
            ),
          );
      await item('a1', 'ha', 0, bench, 3, 6, 10, 120);
      await item('a2', 'ha', 1, _lateralRaise, 4, 12, 15, 60);
      await item('a3', 'ha', 2, _dumbbellPress, 3, 8, 12, 90);
      await item('b1', 'hb', 0, _row, 3, 8, 12, 90);
      await item('b2', 'hb', 1, _facePull, 3, 15, 20, 45);
    }

    /// Une séance où [exerciseId] a été fait en séries à [weights] ; en cours sans [endedAt].
    Future<void> session(
      String id,
      int startedAt,
      int? endedAt,
      List<double> weights, {
      String exerciseId = _press,
      Equipment? on,
      bool isTempo = false,
    }) async {
      await db
          .into(db.places)
          .insertOnConflictUpdate(
            PlacesCompanion.insert(id: 'p', kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []),
          );
      await db
          .into(db.sessions)
          .insert(
            SessionsCompanion.insert(id: id, name: 'Haut', placeId: 'p', startedAt: startedAt, endedAt: Value(endedAt)),
          );
      await db
          .into(db.sessionEntries)
          .insert(
            SessionEntriesCompanion.insert(
              id: '$id-e',
              sessionId: id,
              position: 0,
              exerciseId: Value(exerciseId),
              format: ExerciseFormat.series,
              equipmentOverride: Value(on),
              isTempo: Value(isTempo),
            ),
          );
      for (final (i, w) in weights.indexed) {
        await db
            .into(db.workoutSets)
            .insert(WorkoutSetsCompanion.insert(id: '$id-$i', entryId: '$id-e', position: i, weightKg: w, reps: 8));
      }
    }

    test('19.1, 19.2 added first in Haut A (2 shoulder items against 1), without a question', () async {
      await seedShoulders();
      final otherProgram = await (db.select(
        db.templateItems,
      )..where((i) => i.templateId.isIn([upperId, fullBodyId]))).get();
      expect(okValue(await repository.choose(_press)), 'Haut A');
      final ha = await itemsOf('ha');
      expect([for (final (_, p, e) in ha) (p, e)], [(0, _press), (1, bench), (2, _lateralRaise), (3, _dumbbellPress)]);
      expect(await itemsOf('hb'), [('b1', 0, _row), ('b2', 1, _facePull)], reason: 'Haut B unchanged');
      expect(
        await (db.select(db.templateItems)..where((i) => i.templateId.isIn([upperId, fullBodyId]))).get(),
        otherProgram,
        reason: 'the program not in progress is not touched',
      );
      expect(await focusIds(), [_press]);
    });

    test('the added item copies the first shoulder item of Haut A; its load is the usual one, never done', () async {
      await seedShoulders();
      okValue(await repository.choose(_press));
      final added = await (db.select(db.templateItems)..where((i) => i.exerciseId.equals(_press))).getSingle();
      expect(
        (added.templateId, added.format, added.sets, added.repsMin, added.repsMax, added.restSeconds),
        ('ha', ExerciseFormat.series, 4, 12, 15, 60),
      );
      expect(added.referenceWeightKg, typicalLoad(Equipment.barbell, Muscle.shoulders, 'Développé militaire'));
      expect(added.referenceWeightKg, 30);
      expect((added.referenceReps, added.referenceRpe, added.groupKey), (null, null, null));
    });

    test('already done: the heaviest load of the last finished Séance, on the equipment scale', () async {
      await seedShoulders();
      await session('old', 1000, 2000, [50, 50]);
      await session('last', 3000, 4000, [35, 37.6, 36]);
      await session('running', 5000, null, [60]);
      await session('dumbbells', 4500, 4600, [17], on: Equipment.dumbbell);
      okValue(await repository.choose(_press));
      final added = await (db.select(db.templateItems)..where((i) => i.exerciseId.equals(_press))).getSingle();
      expect(added.referenceWeightKg, 37.5, reason: 'the later Séance on dumbbells does not count');
    });

    test('E08-REQ-02 slow-tempo sets do not count: the last real load', () async {
      await session('sets', 1000, 2000, [50]);
      await session('tempo', 3000, 4000, [20], isTempo: true);
      expect(await startingWeight(db, catalogue.byId(_press)!), 50);
    });

    test('E08-REQ-02 70 kg, then a later Séance at 0 kg: 70 kg', () async {
      await session('sets', 1000, 2000, [70]);
      await session('zero', 3000, 4000, [0, 0]);
      expect(await startingWeight(db, catalogue.byId(_press)!), 70);
    });

    test('E08-REQ-02 a load too small for the equipment scale: the usual load, not none', () async {
      await session('tiny', 1000, 2000, [0.1], exerciseId: _lateralRaise);
      final e = catalogue.byId(_lateralRaise)!;
      expect(await startingWeight(db, e), typicalLoad(e.equipment, e.muscle, e.name));
    });

    test('E03-REQ-19 a bodyweight movement never done: added at 0 kg, its card tells its next reps', () async {
      await seedShoulders();
      okValue(await repository.choose(pullUp));
      final added = await (db.select(
        db.templateItems,
      )..where((i) => i.exerciseId.equals(pullUp) & i.templateId.isIn(['ha', 'hb']))).getSingle();
      expect(added.referenceWeightKg, 0);
      final m = (await overview()).movements.single;
      expect(m.nextWeightKg, 0);
      expect(m.nextReps, isNotNull);
    });

    test('a model item without sets, low reps nor rest: the defaults fill only what it does not say', () async {
      await seedShoulders();
      await (db.update(db.templateItems)..where((i) => i.id.equals('a2'))).write(
        const TemplateItemsCompanion(sets: Value(null), repsMin: Value(null), restSeconds: Value(null)),
      );
      okValue(await repository.choose(_press));
      final added = await (db.select(db.templateItems)..where((i) => i.exerciseId.equals(_press))).getSingle();
      expect((added.sets, added.repsMin, added.repsMax, added.restSeconds), (3, 8, 15, 90));
    });

    test('19.1 no template works the muscle: first of the first template, 3 × 8-12, 90 s', () async {
      expect(okValue(await repository.choose(_calfRaise)), 'Haut');
      expect(
        [for (final (_, p, e) in await itemsOf(upperId)) (p, e)],
        [(0, _calfRaise), (1, bench), (2, cableCrunch), (3, pullUp)],
      );
      final added = await (db.select(db.templateItems)..where((i) => i.exerciseId.equals(_calfRaise))).getSingle();
      expect((added.sets, added.repsMin, added.repsMax, added.restSeconds), (3, 8, 12, 90));
    });

    test('19.1 without a program: chosen, nothing added', () async {
      await (db.update(db.programs)).write(const ProgramsCompanion(isActive: Value(false)));
      final before = await templateItems();
      expect(okValue(await repository.choose(_press)), isNull);
      expect(await focusIds(), [_press]);
      expect(await templateItems(), before);
      expect((await overview()).hasProgram, isFalse);
    });

    test('19.2 a cut write: nothing chosen, nothing added, the oldest still chosen', () async {
      for (final id in [pullUp, bench, cableCrunch]) {
        okValue(await repository.choose(id));
      }
      final before = await templateItems();
      repository.beforeCommit = (op) async {
        if (op == 'choose') throw StateError('disque plein');
      };
      expect(await repository.choose(_press), isA<Error<String?>>());
      expect(await focusIds(), [pullUp, bench, cableCrunch]);
      expect(await templateItems(), before);
    });

    test('a cut write on remove: still chosen', () async {
      okValue(await repository.choose(bench));
      repository.beforeCommit = (op) async {
        if (op == 'remove') throw StateError('disque plein');
      };
      expect(await repository.remove(bench), isA<Error<void>>());
      expect(await focusIds(), [bench]);
    });

    test('an exercise absent from the catalogue is refused', () async {
      final result = await repository.choose('inconnu');
      expect(
        result,
        isA<Error<String?>>().having(
          (e) => (e.error as FocusException).failure,
          'failure',
          FocusFailure.exerciseNotFound,
        ),
      );
      expect(await db.select(db.exerciseSettings).get(), hasLength(1));
    });
  });

  group('cards of the screen', () {
    test('muscle, equipment, first template of the program, next load and reps', () async {
      await (db.update(db.templateItems)..where((i) => i.id.equals('u1'))).write(
        const TemplateItemsCompanion(referenceWeightKg: Value(62.5), referenceReps: Value(6)),
      );
      okValue(await repository.choose(bench));
      okValue(await repository.choose(cableCrunch));
      final o = await overview();
      final b = o.movements.first;
      expect(
        (b.name, b.muscle, b.equipment, b.templateName, b.nextWeightKg, b.nextReps),
        ('Développé couché avec barre', Muscle.chest, Equipment.barbell, 'Haut', 62.5, 6),
      );
      final c = o.movements.last;
      expect(
        (c.templateName, c.nextWeightKg, c.nextReps, c.pulleyRatio),
        ('Haut', lbsToKg(75), 15, 0.5),
        reason: 'no reference reps yet: the top of the range, as the Séance proposes',
      );
      expect(o.programExerciseIds, {bench, cableCrunch, pullUp});
      expect(o.hasProgram, isTrue);
    });

    test('in no template: no template, no next load', () async {
      await (db.update(db.programs)).write(const ProgramsCompanion(isActive: Value(false)));
      okValue(await repository.choose(bench));
      final m = (await overview()).movements.single;
      expect((m.templateName, m.nextWeightKg, m.nextReps), (null, null, null));
    });

    test('watchFocus follows each choice and each removal', () async {
      final seen = <List<String>>[];
      final sub = repository.watchFocus().listen((r) {
        if (r case Ok(:final value)) seen.add([for (final m in value.movements) m.exerciseId]);
      });
      await pumpEventQueue();
      okValue(await repository.choose(bench));
      await pumpEventQueue();
      okValue(await repository.remove(bench));
      await pumpEventQueue();
      expect(seen.first, isEmpty);
      expect(seen, contains(equals([bench])));
      expect(seen.last, isEmpty);
      // Pas d'attente : l'annulation d'un flux async* attend la prochaine mise à jour de la base.
      sub.cancel().ignore();
    });
  });
}
