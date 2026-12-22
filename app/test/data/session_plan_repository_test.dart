// La séance à lancer face à la semaine (E04, story 2) : la séance type et sa version adaptée, lues en base.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/place_adaptation.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/session_plan.dart';
import 'package:fluide/data/repositories/session_plan_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/adapted_week_fixtures.dart';
import '../fixtures/place_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late SessionPlanRepository plans;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    // Dimanche : dernière séance.
    clock = TestClock(december(27));
    plans = sessionPlans(db, catalogue, clock.now);
  });
  tearDown(() => db.close());

  Future<SessionPlan> load([String template = upperTemplate]) async => okValue(await plans.load(template));
  List<(String?, int?)> sets(TemplateOverview t) => [for (final i in t.items) (i.id, i.sets)];
  Future<void> setting(String exercise, {Preference? preference, bool? absent, int? focusedAt}) => db
      .into(db.exerciseSettings)
      .insert(
        ExerciseSettingsCompanion.insert(
          exerciseId: exercise,
          preference: Value.absentIfNull(preference),
          isAbsentAtGym: Value.absentIfNull(absent),
          focusedAt: Value(focusedAt),
        ),
      );

  test('E04-REQ-08.1, 08.2, 10.1, 14.1 last workout, 8 sets of Back missing: both versions and the changes', () async {
    await seedWeekToCatchUp(db);
    final plan = await load();
    expect((plan.remainingSessions, plan.isLastSession, plan.minutesPerSession), (1, true, 60));
    expect(sets(plan.planned), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
    expect(sets(plan.adapted!), [(benchItem, 3), (rowItem, 5), (raiseItem, 3), (cableRowItem, 3)]);
    expect(
      [for (final c in plan.changes) (c.item.id, c.setsDelta, c.gap.muscle, c.gap.missing, c.originTemplateName)],
      [(rowItem, 2, Muscle.back, 8, null), (cableRowItem, 3, Muscle.back, 8, 'Pull')],
    );
    final added = plan.adapted!.items.last;
    expect(added.referenceWeightKg, lbsToKg(80), reason: 'sa charge de référence');
    expect(added.groupKey, isNull, reason: 'hors de son superset');
    expect((plan.unchangedCount(isSuggested: true), plan.hasRemovedSets), (2, false));
    expect(plan.adapted!.estimatedMinutes, lessThanOrEqualTo(60));
  });

  test('E04-REQ-12.1, 12.2 30 min a workout: within the time, sets leave the least late muscle', () async {
    await seedWeekToCatchUp(db, minutes: 30);
    final plan = await load();
    expect(plan.adapted!.estimatedMinutes, lessThanOrEqualTo(30));
    expect(
      [for (final c in plan.changes) (c.item.id, c.plannedSets, c.item.sets)],
      [(rowItem, 3, 5), (cableRowItem, 0, 2), (raiseItem, 3, 1)],
    );
    expect((plan.unchangedCount(isSuggested: true), plan.hasRemovedSets), (1, true));
  });

  test('two workouts left: the share of the day only', () async {
    await seedWeekToCatchUp(db);
    clock.current = december(26);
    final plan = await load();
    // 8 séries sur 2 séances : 4 par séance, 3 prévues.
    expect(sets(plan.adapted!), [(benchItem, 3), (rowItem, 4), (raiseItem, 3)]);
    expect(plan.isLastSession, isFalse);
  });

  test('nothing to adapt: the planned workout alone', () async {
    await seedWeekToCatchUp(db, backTarget: 6);
    final plan = await load();
    expect(plan.adapted, isNull);
    expect(plan.changes, isEmpty);
    expect(plan.planned.id, upperTemplate);
  });

  test('a painful exercise, or one missing from the gym, is never added; a focus lift keeps its sets', () async {
    await seedWeekToCatchUp(db, minutes: 30);
    await setting(row, preference: Preference.pain);
    await setting(pullUp, absent: true);
    await setting(lateralRaise, focusedAt: 1);
    final plan = await load();
    expect(sets(plan.adapted!), [(benchItem, 3), (rowItem, 5), (raiseItem, 3)]);
    final raise = plan.planned.items.last;
    expect((raise.muscle, raise.isFocus, raise.isDiscarded), (Muscle.shoulders, true, false));
  });

  test('without Your week: no workout left to plan, no adaptation', () async {
    await seedWeekToCatchUp(db);
    await db.delete(db.weekSettings).go();
    final plan = await load();
    expect((plan.adapted, plan.minutesPerSession), (null, null));
  });

  test('8.7 a table that can\'t be read, or an unknown template: an error, never « nothing to adapt »', () async {
    await seedWeekToCatchUp(db);
    expect(await plans.load('nope'), isA<Error<SessionPlan>>());
    await db.customStatement('ALTER TABLE muscle_settings RENAME TO hidden');
    expect(await plans.load(upperTemplate), isA<Error<SessionPlan>>());
    await db.customStatement('ALTER TABLE hidden RENAME TO muscle_settings');
    expect(await plans.load(upperTemplate), isA<Ok<SessionPlan>>());
    await db.customStatement('DROP TABLE program_week_days');
    expect(await plans.load(upperTemplate), isA<Error<SessionPlan>>());
  });

  test('INV-1, INV-2 comparing writes nothing', () async {
    await seedWeekToCatchUp(db);
    final before = await templateRows(db);
    await load();
    expect(await templateRows(db), before);
    expect(await db.select(db.sessions).get(), hasLength(1), reason: 'la séance de lundi seulement');
  });

  group('E06-REQ-05, 08, 09 adapted, in a deload week', () {
    /// Lance [adapted] ; les séries de la Séance copiée, dans l'ordre.
    Future<List<(String?, int?)>> launchedSets(TemplateOverview? adapted) async {
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: adapted));
      final entries = (await active(workouts)).entries;
      okValue(await workouts.abandon());
      return [for (final e in entries) (e.templateItemId, e.plannedSets)];
    }

    test('the lateness is caught up in full: each set is halved once, by the launch', () async {
      // Cible de Dos divisée : 24 → 12 ; 6 faites, il en manque 6.
      await seedWeekToCatchUp(db, backTarget: 24);
      await seedDeload(db);
      final plan = await load();
      expect(plan.isDeload, isTrue);
      expect(
        [for (final c in plan.changes) (c.item.id, c.plannedSets, c.item.sets, c.gap.missing)],
        [(rowItem, 2, 4, 6), (cableRowItem, 0, 2, 6)],
      );
      // Entière, la séance prévue garde ses 3 séries partout.
      expect(sets(plan.planned), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
      final launched = await launchedSets(plan.adapted);
      expect(launched, [(benchItem, 2), (rowItem, 4), (raiseItem, 2), (cableRowItem, 2)]);
      expect(launched, sets(plan.asLaunched(plan.adapted!)));
      expect(await launchedSets(null), sets(plan.asLaunched(plan.planned)));
    });

    test('whatever the time and the target, what is shown is what the launch copies', () async {
      await seedWeekToCatchUp(db);
      await seedDeload(db);
      var adapted = 0, reduced = 0;
      for (final target in [14, 18, 20, 24, 40]) {
        await (db.update(
          db.muscleSettings,
        )..where((m) => m.muscle.equalsValue(Muscle.back))).write(MuscleSettingsCompanion(targetSets: Value(target)));
        for (final minutes in [15, 18, 20, 25, 60]) {
          await db.update(db.weekSettings).write(WeekSettingsCompanion(minutesPerSession: Value(minutes)));
          final plan = await load();
          if (plan.adapted == null) continue;
          adapted++;
          if (plan.hasRemovedSets) reduced++;
          final reason = '$target séries, $minutes min', shown = plan.asLaunched(plan.adapted!);
          expect(await launchedSets(plan.adapted), sets(shown), reason: reason);
          expect(shown.estimatedMinutes, lessThanOrEqualTo(minutes), reason: reason);
          for (final c in plan.changes) {
            expect(shown.items.firstWhere((i) => i.id == c.item.id).sets, c.item.sets, reason: reason);
          }
        }
      }
      expect(adapted, greaterThan(5), reason: 'des séances adaptées sont bien passées');
      expect(reduced, greaterThan(0), reason: 'et des séries retirées');
    });

    test('the halved workout already covers the halved target: nothing to adapt', () async {
      await seedWeekToCatchUp(db);
      await seedDeload(db);
      expect((await load()).adapted, isNull);
    });
  });

  group('E05 the week first, then the place of the day', () {
    /// Une maison sans barre ni poulie : haltères de 6 et 20 kg.
    final home = homeWith([6, 20]);
    List<(String?, String?, int?, double?)> copy(TemplateOverview t) => [
      for (final i in t.items) (i.id, i.exerciseId, i.sets, i.referenceWeightKg),
    ];

    test('E05-REQ-06.2, 16.1 both versions at home: equipment missing in both, the week\'s sets kept', () async {
      await seedWeekToCatchUp(db);
      await describePlace(db, home, chosen: true);
      final plan = await load();
      expect((plan.place, plan.needsReview, plan.isNothingFeasible), (PlaceKind.home, true, false));
      expect(sets(plan.planned), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)], reason: 'la séance type, intacte');
      expect(sets(plan.asPlanned), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
      expect(sets(plan.adapted!), [(benchItem, 3), (rowItem, 5), (raiseItem, 3), (cableRowItem, 3)]);
      expect(plan.plannedAtPlace.changedIds, {benchItem, rowItem});
      expect(plan.adaptedAtPlace!.changedIds, {benchItem, rowItem, cableRowItem});
      for (final version in [plan.asPlanned, plan.adapted!]) {
        for (final i in version.items) {
          expect(i.equipment, anyOf(Equipment.dumbbell, Equipment.bodyweight), reason: i.name);
        }
        expect({for (final i in version.items) i.exerciseId}, hasLength(version.items.length), reason: 'aucun doublon');
        final back = version.items.where((i) => i.muscle == Muscle.back).fold(0, (sum, i) => sum + i.countedVolume);
        expect(back, lessThanOrEqualTo(maxAdaptedSetsPerMuscle));
        expect(version.estimatedMinutes, lessThanOrEqualTo(60));
      }
      expect((plan.unchangedCount(isSuggested: true), plan.unchangedCount(isSuggested: false)), (1, 1));
    });

    test('E05-REQ-16.1 12 more sets of Back missing: 10 at most, within the time, at home', () async {
      await seedWeekToCatchUp(db, backTarget: 30);
      await describePlace(db, home, chosen: true);
      final adapted = (await load()).adapted!;
      final back = adapted.items.where((i) => i.muscle == Muscle.back).fold(0, (sum, i) => sum + i.countedVolume);
      expect(back, maxAdaptedSetsPerMuscle);
      expect(adapted.estimatedMinutes, lessThanOrEqualTo(60));
    });

    test('E05-REQ-13.1, 15.1 a late muscle the place can\'t train: no sets added nor cut for it', () async {
      // 30 minutes : rattraper le dos retirerait des séries d'épaules.
      await seedWeekToCatchUp(db, minutes: 30);
      expect((await load()).hasRemovedSets, isTrue, reason: 'à la salle');
      await forbidReplacements(db, catalogue, Muscle.back);
      for (final id in [barbellRow, row]) {
        await (db.delete(db.exerciseSettings)..where((s) => s.exerciseId.equals(id))).go();
      }
      await describePlace(db, home, chosen: true);
      final plan = await load();
      expect(plan.adapted, isNull);
      expect(plan.changes, isEmpty);
      expect(sets(plan.asPlanned), [(benchItem, 3), (raiseItem, 3)]);
      final removed = plan.plannedAtPlace.changes.first as MuscleRemoved;
      expect((removed.muscle, removed.sets, removed.missingSets), (Muscle.back, 3, 3));
    });

    test('E05-REQ-06.3 nothing to catch up and everything can be done there: nothing to review', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      expect((await load()).needsReview, isFalse, reason: 'à la salle');
      await describePlace(db, home, chosen: true);
      expect((await load()).needsReview, isTrue);
      await (db.delete(db.templateItems)..where((i) => i.id.isIn([benchItem, rowItem]))).go();
      expect((await load()).needsReview, isFalse);
    });

    test('places that can\'t be read: as at the gym', () async {
      await seedWeekToCatchUp(db);
      await describePlace(db, home, chosen: true);
      await db.customStatement("UPDATE places SET equipment_families = 'x'");
      final plan = await load();
      expect((plan.place, plan.plannedAtPlace.isChanged), (PlaceKind.gym, false));
      expect(await plans.placeOfTheDay(), PlaceKind.gym);
    });

    for (final isSuggested in [true, false]) {
      test('E05-REQ-17.1, E06-REQ-05, 09 a deload at home, ${isSuggested ? 'suggested' : 'as planned'}: each set is '
          'halved once', () async {
        await seedWeekToCatchUp(db, backTarget: 24);
        await seedDeload(db);
        await describePlace(db, home, chosen: true);
        final before = await templateRows(db);
        final plan = await load();
        final version = isSuggested ? plan.adapted! : plan.asPlanned;
        expect(sets(plan.asPlanned), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)], reason: 'entière');
        final shown = plan.asLaunched(version);
        final swapped = (isSuggested ? plan.adaptedAtPlace! : plan.plannedAtPlace).changes.whereType<ExerciseSwapped>();
        expect(
          {for (final s in swapped) s.item.id: s.item.sets},
          {
            for (final i in shown.items)
              if (i.id != raiseItem) i.id: i.sets,
          },
          reason: 'les séries dites sont celles de la séance',
        );
        final repository = WorkoutRepository(db, catalogue, now: clock.now);
        okValue(await repository.launch(upperTemplate, adapted: version, place: plan.place));
        final workout = okValue(await repository.loadActive())!;
        expect([
          for (final e in workout.entries) (e.templateItemId, e.exerciseId, e.targetSets, e.plannedWeightKg),
        ], copy(shown));
        expect([for (final e in workout.entries.take(3)) e.targetSets], isSuggested ? [2, 4, 2] : [2, 2, 2]);
        expect(await templateRows(db), before, reason: 'INV-2');
      });
    }

    test('E05-REQ-15.1 a muscle removed in a deload: its halved sets, against halved targets', () async {
      await seedWeekToCatchUp(db, backTarget: 24);
      await seedDeload(db);
      await forbidReplacements(db, catalogue, Muscle.back);
      await describePlace(db, home, chosen: true);
      final removed = (await load()).plannedAtPlace.changes.first as MuscleRemoved;
      // 24 séries visées, 12 pendant le deload, 6 faites : il en manque 6 ; 3 prévues, 2 pendant le deload.
      expect((removed.muscle, removed.sets, removed.missingSets), (Muscle.back, 2, 2));
    });
  });
}
