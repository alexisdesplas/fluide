// La séance à lancer face à la semaine (E04, story 2) : la séance type et sa version adaptée, lues en base.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/session_plan.dart';
import 'package:fluide/data/repositories/format_history_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/session_plan_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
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
    plans = SessionPlanRepository(
      ProgramRepository(db, catalogue),
      WeekRepository(db, catalogue, now: clock.now),
      FormatHistoryRepository(db, now: clock.now),
    );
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

  test(
    'E04-REQ-12.1, 12.2, E07-REQ-33.1 30 min a workout: a superset first, then sets leave the least late muscle',
    () async {
      await seedWeekToCatchUp(db, minutes: 30);
      final plan = await load();
      expect(plan.adapted!.estimatedMinutes, lessThanOrEqualTo(30));
      // Le superset du développé et du rowing garde une série de plus au tirage horizontal et une aux épaules.
      expect(
        [for (final c in plan.changes) (c.item.id, c.plannedSets, c.item.sets)],
        [(rowItem, 3, 5), (cableRowItem, 0, 3), (raiseItem, 3, 2)],
      );
      expect((plan.format!.format, plan.format!.reason), (TrainingFormat.superset, FormatReason.time));
      expect(plan.format!.ids, {benchItem, rowItem});
      expect((plan.unchangedCount, plan.hasRemovedSets), (0, true));
    },
  );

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
          if (plan.changes.isNotEmpty) {
            expect(shown.estimatedMinutes, lessThanOrEqualTo(minutes), reason: reason);
          } else {
            // Rien à retirer pour la semaine : les supersets rapprochent du temps sans toujours l'atteindre (E07-REQ-23.1).
            expect(plan.format?.reason, FormatReason.time, reason: reason);
            expect(shown.estimatedMinutes, lessThan(plan.asLaunched(plan.planned).estimatedMinutes), reason: reason);
          }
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

  group('E07, story 4 a format at launch', () {
    // Une séance faite le 1er décembre : 26 jours d'historique, sans aucun format.
    Future<void> oldHistory() =>
        insertDone(db, december(1), [(exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3)]);
    TemplateItemOverview itemOf(TemplateOverview t, String id) => t.items.firstWhere((i) => i.id == id);

    test('E07-REQ-24.1, 26.1, 27.1 no EMOM for 2 weeks: the raise in EMOM, for the day only', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await oldHistory();
      final before = await templateRows(db);
      final plan = await load();
      expect(plan.changes, isEmpty, reason: 'rien à rattraper');
      expect((plan.format!.format, plan.format!.reason), (TrainingFormat.emom, FormatReason.variety));
      expect(plan.format!.ids, {raiseItem});
      final raise = itemOf(plan.adapted!, raiseItem);
      expect(
        (raise.format, raise.sets, raise.rounds, raise.everySeconds, raise.repsMin, raise.repsMax, raise.referenceReps),
        (ExerciseFormat.emom, null, 9, 60, 6, 6, null),
      );
      expect(raise.referenceWeightKg, 6, reason: 'la même charge');
      expect(plan.format!.before[raiseItem]!.sets, 3);
      expect(plan.unchangedCount, 2);
      expect(countedSets(raise.format, raise.rounds!), 3, reason: 'le même volume (E07-REQ-25.1)');

      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted));
      final entry = (await active(workouts)).entries.firstWhere((e) => e.templateItemId == raiseItem);
      expect(
        (entry.format, entry.rounds, entry.everySeconds, entry.plannedSets, entry.repsMin, entry.repsMax),
        (ExerciseFormat.emom, 9, 60, null, 6, 6),
      );
      expect(await templateRows(db), before, reason: 'la séance type ne change pas sans « Keep » (INV-2)');
    });

    test('E07-REQ-24.1, 27.1 EMOM and Tabata done 2 weeks ago, AMRAP never: the row and the raise in AMRAP', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await oldHistory();
      await insertDone(db, december(10), [
        (exercise: lateralRaise, circuit: null, format: ExerciseFormat.emom, sets: 9),
        (exercise: lateralRaise, circuit: null, format: ExerciseFormat.tabata, sets: 8),
      ]);
      final plan = await load();
      expect(plan.format!.format, TrainingFormat.amrap);
      expect(plan.format!.ids, {rowItem, raiseItem});
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted));
      final entries = (await active(workouts)).entries;
      expect(
        [for (final e in entries) (e.templateItemId, e.format, e.plannedSets, e.timeSeconds)],
        [
          (benchItem, ExerciseFormat.series, 3, null),
          (rowItem, ExerciseFormat.amrap, 3, null),
          (raiseItem, ExerciseFormat.amrap, 3, null),
        ],
      );
      expect(entries[1].groupKey, isNotNull);
      expect(entries[2].groupKey, entries[1].groupKey);
    });

    test('E07-REQ-24.1 a deload week: no change of pace', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await oldHistory();
      await seedDeload(db);
      final plan = await load();
      expect((plan.adapted, plan.format), (null, null));
    });

    test('E07-REQ-22.2, 32.1 the week and the format in one proposal: the week first, then the format', () async {
      await seedWeekToCatchUp(db);
      await oldHistory();
      final plan = await load();
      expect(
        [for (final c in plan.changes) (c.item.id, c.plannedSets, c.item.sets)],
        [(rowItem, 3, 5), (cableRowItem, 0, 3)],
      );
      expect(plan.format!.format, TrainingFormat.emom);
      expect(plan.format!.ids, {raiseItem});
      expect(sets(plan.adapted!), [(benchItem, 3), (rowItem, 5), (raiseItem, null), (cableRowItem, 3)]);
    });

    test('E07-REQ-28.1, 31.2 Keep: the EMOM written in Upper, never the sets of the week', () async {
      await seedWeekToCatchUp(db);
      await oldHistory();
      final before = {for (final r in await templateRows(db)) r.id: r};
      final plan = await load();
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted, keep: plan.format!.proposal));
      final after = {for (final r in await templateRows(db)) r.id: r};
      final raise = after[raiseItem]!;
      expect(
        (raise.format, raise.sets, raise.rounds, raise.everySeconds, raise.repsMin, raise.repsMax, raise.referenceReps),
        (ExerciseFormat.emom, null, 9, 60, 6, 6, null),
      );
      expect((raise.referenceWeightKg, raise.restSeconds, raise.position), (6, 90, 2));
      // Le rowing garde ses 3 séries, le rowing à la poulie reste dans Pull.
      expect(after[rowItem], before[rowItem]);
      expect(after[cableRowItem], before[cableRowItem]);
      expect(after[benchItem], before[benchItem]);
      expect((await load()).format, isNull, reason: 'un EMOM est déjà dans la séance');
    });

    test('E07-REQ-28.1 Keep supersets: their group and their order in Upper, the sets as planned', () async {
      await seedWeekToCatchUp(db, minutes: 30);
      final before = {for (final r in await templateRows(db)) r.id: r};
      final plan = await load();
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted, keep: plan.format!.proposal));
      final after = {for (final r in await templateRows(db)) r.id: r};
      final key = after[benchItem]!.groupKey;
      expect(key, isNotNull);
      expect(after[rowItem]!.groupKey, key);
      expect(
        [
          for (final id in [benchItem, rowItem, raiseItem]) (after[id]!.position, after[id]!.sets),
        ],
        [(0, 3), (1, 3), (2, 3)],
      );
      expect(after[raiseItem], before[raiseItem]);
      expect(after[cableRowItem], before[cableRowItem]);
    });

    test('INV-7 an EMOM for the day only: the workout ends, the template keeps its sets and its load', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await oldHistory();
      final before = await templateRows(db);
      final plan = await load();
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted));
      final entry = (await active(workouts)).entries.firstWhere((e) => e.templateItemId == raiseItem);
      // Tous les rounds faits, et des reps au-dessus de ce que proposait le jour.
      okValue(await workouts.startClock(entry.id, weightKg: 6, reps: 12));
      okValue(await workouts.noteRounds(entry.id, upTo: 9, weightKg: 6, reps: 12));
      okValue(await workouts.finish());
      expect(await templateRows(db), before);
    });

    test('INV-7 an EMOM kept: the template follows the EMOM done', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await oldHistory();
      final plan = await load();
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted, keep: plan.format!.proposal));
      final entry = (await active(workouts)).entries.firstWhere((e) => e.templateItemId == raiseItem);
      okValue(await workouts.startClock(entry.id, weightKg: 6, reps: 8));
      okValue(await workouts.noteRounds(entry.id, upTo: 9, weightKg: 6, reps: 8));
      okValue(await workouts.finish());
      final raise = (await templateRows(db)).firstWhere((r) => r.id == raiseItem);
      expect((raise.format, raise.rounds), (ExerciseFormat.emom, 9));
      expect(raise.referenceReps, isNotNull, reason: 'la progression de l\'EMOM (E07-REQ-12)');
    });
  });
}
