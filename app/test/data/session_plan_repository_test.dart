// La séance à lancer face à la semaine (E04, story 2) : la séance type et sa version adaptée, lues en base.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/session_plan.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/session_plan_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/adapted_week_fixtures.dart';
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
    plans = SessionPlanRepository(ProgramRepository(db, catalogue), WeekRepository(db, catalogue, now: clock.now));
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
    expect((plan.unchangedCount, plan.hasRemovedSets), (2, false));
    expect(plan.adapted!.estimatedMinutes, lessThanOrEqualTo(60));
  });

  test('E04-REQ-12.1, 12.2 30 min a workout: within the time, sets leave the least late muscle', () async {
    await seedWeekToCatchUp(db, minutes: 30);
    final plan = await load();
    expect(plan.adapted!.estimatedMinutes, lessThanOrEqualTo(30));
    expect(
      [for (final c in plan.changes) (c.item.id, c.plannedSets, c.item.sets, c.isLeastLate)],
      [(rowItem, 3, 5, false), (cableRowItem, 0, 2, false), (raiseItem, 3, 1, true)],
    );
    expect((plan.unchangedCount, plan.hasRemovedSets), (1, true));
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
}
