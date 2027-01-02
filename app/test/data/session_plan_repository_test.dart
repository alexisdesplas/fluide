// La séance à lancer face à la semaine (E04, story 2) : la séance type et sa version adaptée, lues en base.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/place_adaptation.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/session_plan.dart';
import 'package:fluide/data/repositories/session_plan_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/adapted_week_fixtures.dart';
import '../fixtures/place_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  // Écrit avant la salle seule : les lieux rallumés, comme en 1.19.0 (E05-REQ-28).
  setUp(() => placesEnabled = true);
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
      expect((plan.unchangedCount(isSuggested: true), plan.hasRemovedSets), (0, true));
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
      expect(plan.unchangedCount(isSuggested: true), 2);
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

  group('E04, E05, E07, E06 the three adaptations together, then the deload', () {
    // Une séance faite le 1er décembre : plus de deux semaines d'historique, sans aucun format.
    Future<void> oldHistory() =>
        insertDone(db, december(1), [(exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3)]);

    /// Ce que [plan] montre en Suggested (sans suggestion, As planned), et ce que son lancement copie : l'élément,
    /// l'exercice, les séries, les rounds, le format et le groupe.
    Future<(List<Object?>, List<Object?>)> shownAndLaunched(SessionPlan plan) async {
      // Rien à suggérer : la séance prévue, au lieu.
      final version = plan.adapted ?? plan.asPlanned;
      final shown = plan.asLaunched(version);
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: version, place: plan.place));
      final entries = (await active(workouts)).entries;
      okValue(await workouts.abandon());
      return (
        [for (final i in shown.items) (i.id, i.exerciseId, i.sets, i.rounds, i.format, i.groupKey)],
        [for (final e in entries) (e.templateItemId, e.exerciseId, e.plannedSets, e.rounds, e.format, e.groupKey)],
      );
    }

    test('the week, the place, then the format: one proposal, launched as shown, the template untouched', () async {
      await seedWeekToCatchUp(db);
      await oldHistory();
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final before = await templateRows(db);
      final plan = await load();
      expect(plan.changes, isNotEmpty, reason: 'la semaine');
      expect(plan.adaptedAtPlace!.isChanged, isTrue, reason: 'le lieu');
      // À la maison, le format de la maison (E07-REQ-34.5) : il prend aussi ce que la semaine et le lieu changent.
      expect(plan.format?.reason, FormatReason.home, reason: 'le format');
      expect(
        plan.format!.ids.intersection({...plan.adaptedAtPlace!.changedIds, for (final c in plan.changes) c.item.id}),
        isNotEmpty,
      );
      final (shown, launched) = await shownAndLaunched(plan);
      expect(launched, shown);
      expect(await templateRows(db), before);
    });

    test(
      'E05-REQ-10.1, E07-REQ-23 short on time at home with 5 kg: the slow-tempo raise is never in a superset',
      () async {
        await seedWeekToCatchUp(db, minutes: 15, backTarget: 24);
        // Sans le développé couché, le rowing n'a que l'élévation latérale pour partenaire.
        await (db.delete(db.templateItems)..where((i) => i.id.equals(benchItem))).go();
        await describePlace(db, homeWith([5]), chosen: true);
        final plan = await load();
        final tempo = (plan.adaptedAtPlace ?? plan.plannedAtPlace).changes.whereType<SlowTempo>().map((c) => c.item.id);
        expect(tempo, [raiseItem], reason: 'l\'élévation latérale prévue à 6 kg, en tempo lent à 5 kg');
        for (final group in plan.format?.proposal.groups ?? const <List<FormattedItem>>[]) {
          expect(group.map((i) => i.id), isNot(contains(raiseItem)));
        }
        final raise = (plan.adapted ?? plan.asPlanned).items.firstWhere((i) => i.id == raiseItem);
        expect((raise.isTempo, raise.groupKey, raise.format), (true, null, ExerciseFormat.series), reason: 'seule');
        final (shown, launched) = await shownAndLaunched(plan);
        expect(launched, shown);
      },
    );

    test('E07-REQ-34.2 short on time in a deload, at home: the home format, each set halved once, launched as '
        'shown', () async {
      // 20 min : la semaine juge le temps sans supersets à la maison (E07-REQ-33.1). À 15 min, elle ne trouve plus de
      // place pour le dos et ne change rien ; à 20, elle ajoute 2 séries de rowing et en retire ailleurs pour le temps.
      await seedWeekToCatchUp(db, minutes: 20, backTarget: 24);
      await seedDeload(db);
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final plan = await load();
      expect(plan.isDeload, isTrue);
      expect(plan.changes, isNotEmpty, reason: 'la semaine');
      expect(plan.adaptedAtPlace!.isChanged, isTrue, reason: 'le lieu');
      expect(plan.hasRemovedSets, isTrue, reason: 'court en temps');
      // Pas de supersets à la maison : ses formats passent avant (E07-REQ-34.2).
      expect(plan.format?.reason, FormatReason.home);
      final (shown, launched) = await shownAndLaunched(plan);
      expect(launched, shown);
      // Entière, la suggérée garde 2s − 1 séries : divisée une fois, elle revient aux séries de l'écran.
      final whole = {for (final i in plan.adapted!.items) i.id: i.sets};
      for (final i in plan.asLaunched(plan.adapted!).items) {
        if (whole[i.id] case final sets?) expect(i.sets, (sets + 1) ~/ 2, reason: i.name);
      }
    });
  });

  group('E07, story 5 at home, the home format', () {
    Future<void> goal(Muscle muscle, TrainingGoal goal) => (db.update(
      db.muscleSettings,
    )..where((m) => m.muscle.equalsValue(muscle))).write(MuscleSettingsCompanion(goal: Value(goal)));
    Future<void> legs({required TrainingGoal quads, required TrainingGoal hamstrings, int target = 6}) async {
      for (final (muscle, g) in [(Muscle.quads, quads), (Muscle.hamstrings, hamstrings)]) {
        await db
            .into(db.muscleSettings)
            .insert(
              MuscleSettingsCompanion.insert(
                muscle: muscle,
                status: MuscleStatus.progress,
                targetSets: target,
                goal: g,
              ),
            );
      }
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'a-rdl',
              templateId: legsTemplate,
              position: 1,
              exerciseId: const Value(romanianDeadlift),
              format: ExerciseFormat.series,
              sets: const Value(3),
              repsMin: const Value(8),
              repsMax: const Value(12),
              restSeconds: const Value(90),
              referenceWeightKg: const Value(40),
            ),
          );
    }

    List<(String?, ExerciseFormat, int?, String?)> formats(TemplateOverview t) => [
      for (final i in t.items) (i.id, i.format, i.rounds, i.groupKey == null ? null : 'g'),
    ];

    test('E07-REQ-34.1, 34.3, 35.1 Upper at home, chest and back in endurance: a Tabata of both, the slow-tempo raise '
        'in sets, the template untouched (INV-2)', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await goal(Muscle.chest, TrainingGoal.endurance);
      await goal(Muscle.back, TrainingGoal.endurance);
      await describePlace(db, homeWith([5]), chosen: true);
      final before = await templateRows(db);
      final plan = await load();
      expect((plan.format?.reason, plan.format?.format), (FormatReason.home, TrainingFormat.tabata));
      final shown = plan.asLaunched(plan.adapted!);
      expect(formats(shown), [
        (benchItem, ExerciseFormat.tabata, 12, 'g'),
        (rowItem, ExerciseFormat.tabata, 12, 'g'),
        (raiseItem, ExerciseFormat.series, null, null),
      ]);
      final tabata = shown.items.take(2);
      expect({for (final i in tabata) (i.workSeconds, i.offSeconds, i.groupKey)}, hasLength(1), reason: 'un groupe');
      expect((tabata.first.workSeconds, tabata.first.offSeconds), (20, 10));
      expect(shown.items.last.isTempo, isTrue);
      expect(plan.unchangedCount(isSuggested: true), 0);

      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted, place: plan.place));
      // À l'écran, un seul Tabata de 24 rounds en 3 blocs, à la place du développé couché.
      final w = await active(workouts);
      expect(w.entries, hasLength(2));
      final group = w.entries.first;
      expect((group.isTabataGroup, group.rounds, group.intervalPlan!.blocks, group.moves.length), (true, 24, 3, 2));
      expect(group.moveOrder.take(4), [0, 1, 0, 1], reason: 'les muscles alternent (E07-REQ-35.2)');
      okValue(await workouts.finish());
      expect(await templateRows(db), before);
    });

    test('E07-REQ-35.3, 35.4 the home Tabata in the session: each round on its own move, at its load; chest +3, '
        'back +3', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await goal(Muscle.chest, TrainingGoal.endurance);
      await goal(Muscle.back, TrainingGoal.endurance);
      await describePlace(db, homeWith([5]), chosen: true);
      final plan = await load();
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted, place: plan.place));
      Future<Map<Muscle, int>> done() async => {
        for (final g in (await readWeekProgress(db, catalogue, clock.now())).gaps) g.muscle: g.done,
      };
      final week = await done();
      final group = (await active(workouts)).entries.first;
      okValue(await workouts.startClock(group.id, weightKg: 0, reps: 12));
      expect(okValue(await workouts.noteRounds(group.id, upTo: 3, weightKg: 0, reps: 12)), 3);
      var shown = (await active(workouts)).entries.first;
      expect(shown.sets.map((s) => s.reps), [12, 12, 12]);
      final session = (await db.select(db.activeWorkouts).getSingle()).sessionId;
      final raw = await (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(session))).get();
      final sets = await db.select(db.workoutSets).get();
      int setsOf(String item) =>
          sets.where((s) => s.entryId == raw.firstWhere((e) => e.templateItemId == item).id).length;
      expect((setsOf(benchItem), setsOf(rowItem)), (2, 1), reason: 'A B A');
      final row = raw.firstWhere((e) => e.templateItemId == rowItem);
      expect(
        sets.where((s) => s.entryId == row.id).single.weightKg,
        row.plannedWeightKg ?? 0,
        reason: 'la charge prévue du remplaçant du rowing, au lieu',
      );
      // Rappelé avec le même round : rien de plus.
      expect(okValue(await workouts.noteRounds(group.id, upTo: 3, weightKg: 0, reps: 12)), 3);
      expect(okValue(await workouts.noteRounds(group.id, upTo: 24, weightKg: 0, reps: 12)), 24);
      shown = (await active(workouts)).entries.first;
      expect(shown.sets, hasLength(24));
      expect((await active(workouts)).clockEntryId, isNull, reason: 'tous les rounds notés');
      okValue(await workouts.finish());
      final after = await done();
      expect((after[Muscle.chest]! - week[Muscle.chest]!, after[Muscle.back]! - week[Muscle.back]!), (3, 3));
    });

    test('E07-REQ-34.6, 34.7 hypertrophy: an AMRAP of the exercises with 3 sets, aiming for 3 rounds', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final plan = await load();
      expect((plan.format?.reason, plan.format?.format), (FormatReason.home, TrainingFormat.amrap));
      final shown = plan.asLaunched(plan.adapted!);
      expect(formats(shown), [
        (benchItem, ExerciseFormat.amrap, 3, 'g'),
        (rowItem, ExerciseFormat.amrap, 3, 'g'),
        (raiseItem, ExerciseFormat.amrap, 3, 'g'),
      ]);
      expect({for (final i in shown.items) i.sets}, {3}, reason: 'les séries prévues gardées');
    });

    test('E07-REQ-34.4, 34.5 the week and the place first: the swapped and added exercises enter the format', () async {
      await seedWeekToCatchUp(db);
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final plan = await load();
      expect(plan.changes, isNotEmpty, reason: 'la semaine');
      expect(plan.adaptedAtPlace!.changedIds, containsAll([benchItem, cableRowItem]), reason: 'le lieu');
      expect(plan.format?.reason, FormatReason.home);
      expect(plan.format!.ids, containsAll([benchItem, cableRowItem]));
      // L'AMRAP garde les séries de chaque muscle : le rowing à 5 séries reste en séries (E07-REQ-25.1).
      final shown = plan.asLaunched(plan.adapted!);
      expect(shown.items.firstWhere((i) => i.id == rowItem).format, ExerciseFormat.series);
    });

    test('E07-REQ-36.4 Legs at home, quads and hamstrings in endurance: the squat becomes a burpee, the Romanian '
        'deadlift keeps its exercise; launched as a place swap', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await legs(quads: TrainingGoal.endurance, hamstrings: TrainingGoal.endurance);
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final plan = await load(legsTemplate);
      expect((plan.format?.reason, plan.format?.format), (FormatReason.home, TrainingFormat.tabata));
      final shown = plan.asLaunched(plan.adapted!);
      // La semaine ajoute 2 séries à chacun : 5 séries, 20 rounds ; le développé couché ajouté reste en séries.
      expect(
        [for (final i in shown.items) (i.id, i.exerciseId == 'burpee', i.format, i.rounds)],
        [
          ('a-squat', true, ExerciseFormat.tabata, 20),
          ('a-rdl', false, ExerciseFormat.tabata, 20),
          (benchItem, false, ExerciseFormat.series, null),
        ],
      );
      final burpee = shown.items.first;
      expect((burpee.name, burpee.equipment, burpee.referenceWeightKg), ('Burpee', Equipment.bodyweight, 0));
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(await workouts.launch(legsTemplate, adapted: plan.adapted, place: plan.place));
      final entry = await (db.select(db.sessionEntries)..where((e) => e.templateItemId.equals('a-squat'))).getSingle();
      expect(
        (entry.exerciseId, entry.swappedFromExerciseId, entry.swapReason, entry.plannedWeightKg, entry.plannedSets),
        ('burpee', squat, SwapReason.place, 0, null),
      );
      // Ses rounds comptent pour les quadriceps (E07-REQ-36.1).
      final group = (await active(workouts)).entries.first;
      okValue(await workouts.startClock(group.id, weightKg: 0, reps: 10));
      okValue(await workouts.noteRounds(group.id, upTo: 40, weightKg: 0, reps: 10));
      okValue(await workouts.finish());
      final done = {for (final g in (await readWeekProgress(db, catalogue, clock.now())).gaps) g.muscle: g.done};
      expect((done[Muscle.quads], done[Muscle.hamstrings]), (5, 5));
    });

    test('E07-REQ-36.4 the ticket row: quads in endurance, hamstrings at their default goal: 12 burpee rounds '
        'instead of the lunges, the Romanian deadlift keeps its 3 sets', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await legs(quads: TrainingGoal.endurance, hamstrings: TrainingGoal.hypertrophy, target: 3);
      await (db.update(db.templateItems)..where((i) => i.id.equals('a-squat'))).write(
        const TemplateItemsCompanion(exerciseId: Value('fentes-avec-halteres')),
      );
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final plan = await load(legsTemplate);
      final shown = plan.asLaunched(plan.adapted!);
      // Le développé couché ajouté par la semaine (pompes à la maison) et le soulevé de terre roumain, 3 séries chacun
      // et en hypertrophie : un AMRAP (E07-REQ-34.7) ; le soulevé de terre roumain garde son exercice et ses 3 séries.
      expect(
        [for (final i in shown.items) (i.id, i.exerciseId == 'burpee', i.format, i.rounds, i.sets)],
        [
          ('a-squat', true, ExerciseFormat.tabata, 12, null),
          ('a-rdl', false, ExerciseFormat.amrap, 3, 3),
          (benchItem, false, ExerciseFormat.amrap, 3, 3),
        ],
      );
      expect(
        shown.items[1].exerciseId,
        'souleve-de-terre-roumain-avec-halteres',
        reason: 'celui du lieu, pas un burpee',
      );
    });

    test('E07-REQ-36.1 a burpee Tabata from a template, not swapped for the place, counts for no muscle', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await legs(quads: TrainingGoal.endurance, hamstrings: TrainingGoal.hypertrophy);
      await insertDone(db, december(22), [(exercise: 'burpee', circuit: null, format: ExerciseFormat.tabata, sets: 8)]);
      final done = {for (final g in (await readWeekProgress(db, catalogue, clock.now())).gaps) g.muscle: g.done};
      expect(done[Muscle.quads], 0);
    });

    test('E07-REQ-33.1 short on time at home, nothing fits the home format: no superset proposed', () async {
      await seedWeekToCatchUp(db, minutes: 10, backTarget: 6);
      for (final (item, sets) in [(benchItem, 2), (rowItem, 3), (raiseItem, 4)]) {
        await (db.update(
          db.templateItems,
        )..where((i) => i.id.equals(item))).write(TemplateItemsCompanion(sets: Value(sets)));
      }
      // 2, 3 et 4 séries : pas d'AMRAP de la maison (aucun nombre de séries partagé), et 10 min ne suffisent pas même
      // après les séries retirées. À la salle, des supersets pour le temps.
      final atGym = await load();
      expect((atGym.format?.format, atGym.format?.reason), (TrainingFormat.superset, FormatReason.time));
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final plan = await load();
      expect(plan.format?.format, isNot(TrainingFormat.superset));
      expect([for (final i in (plan.adapted ?? plan.asPlanned).items) i.groupKey], everyElement(isNull));
    });

    test('E07-REQ-36.5 a priority squat stays in sets, without a burpee', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await legs(quads: TrainingGoal.endurance, hamstrings: TrainingGoal.endurance);
      await setting(squat, focusedAt: 1);
      await describePlace(db, homeWith([6, 20]), chosen: true);
      final plan = await load(legsTemplate);
      final shown = plan.asLaunched(plan.adapted ?? plan.asPlanned);
      final squatItem = shown.items.firstWhere((i) => i.id == 'a-squat');
      expect(squatItem.format, ExerciseFormat.series);
      expect(squatItem.exerciseId, isNot('burpee'));
      expect(shown.items.any((i) => i.exerciseId == 'burpee'), isFalse);
    });

    test('E07-REQ-36.3 at the gym: no home format, the story 4 rules', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await goal(Muscle.chest, TrainingGoal.endurance);
      await goal(Muscle.back, TrainingGoal.endurance);
      final plan = await load();
      expect(plan.format?.reason, isNot(FormatReason.home));
      expect((plan.adapted ?? plan.asPlanned).items.any((i) => i.format == ExerciseFormat.tabata), isFalse);
    });
  });

  group('E07, story 6 at the street, calisthenics', () {
    Future<void> goal(Muscle muscle, TrainingGoal goal) => db
        .into(db.muscleSettings)
        .insertOnConflictUpdate(
          MuscleSettingsCompanion.insert(muscle: muscle, status: MuscleStatus.progress, targetSets: 6, goal: goal),
        );
    List<(String?, ExerciseFormat, int?, String?)> formats(TemplateOverview t) => [
      for (final i in t.items) (i.id, i.format, i.rounds, i.groupKey),
    ];

    test('E07-REQ-37.1, 38.1, 38.2, 38.5 Upper at the street, back in strength: an EMOM of pull-ups, 9 rounds of 4 '
        'reps; a superset of push-ups and pike push-ups, two pushes, in the place of the bench press', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await goal(Muscle.back, TrainingGoal.strength);
      await describePlace(db, streetPark, chosen: true);
      final plan = await load();
      // Le superset prend la place du développé couché, premier de la séance : le format du premier exercice changé.
      expect((plan.format?.reason, plan.format?.format), (FormatReason.street, TrainingFormat.superset));
      expect(plan.changes, isEmpty, reason: 'rien à rattraper');
      final shown = plan.asLaunched(plan.adapted!);
      expect(formats(shown), [
        (benchItem, ExerciseFormat.series, null, 'format-1'),
        (raiseItem, ExerciseFormat.series, null, 'format-1'),
        (rowItem, ExerciseFormat.emom, 9, null),
      ]);
      final byId = {for (final i in shown.items) i.id: i};
      final emom = byId[rowItem]!;
      expect(
        (emom.exerciseId, emom.format, emom.rounds, emom.everySeconds, emom.repsMin),
        (pullUp, ExerciseFormat.emom, 9, 60, 4),
      );
      expect(plan.format!.proposal.unpaired, isEmpty);
    });

    test('E07-REQ-37.6, INV-1, INV-2 Suggested, then the workout finished: nothing kept, the template untouched, even '
        'when asked to keep', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await goal(Muscle.back, TrainingGoal.strength);
      await describePlace(db, streetPark, chosen: true);
      final before = await templateRows(db);
      final plan = await load();
      expect(plan.format!.reason.isPlace, isTrue);
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      okValue(
        await workouts.launch(upperTemplate, adapted: plan.adapted, place: plan.place, keep: plan.format!.proposal),
      );
      okValue(await workouts.finish());
      expect(await templateRows(db), before);
    });

    test('E07-REQ-37.2 short on time at the street: the street formats, not the supersets for the time', () async {
      await seedWeekToCatchUp(db, backTarget: 6, minutes: 15);
      final atGym = await load();
      expect(atGym.format?.reason, FormatReason.time);
      await describePlace(db, streetPark, chosen: true);
      final plan = await load();
      expect(plan.format?.reason, FormatReason.street);
      // Les paires du street (tirage d'abord, le pike push-up seul), aucune du temps court.
      expect(plan.format!.proposal.groups.map((g) => [for (final c in g) c.id]), [
        [rowItem, benchItem],
      ]);
      expect(plan.format!.proposal.unpaired, [raiseItem]);
      final shown = plan.asLaunched(plan.adapted!);
      expect([for (final i in shown.items) i.id], [rowItem, benchItem, raiseItem]);
      expect(plan.format!.proposal.minutesAfter, shown.estimatedMinutes, reason: 'la durée de la règle du street');
    });

    test('nothing taken at the street, over the time: the same week sets as at the gym, and the supersets for the '
        'time (story 4)', () async {
      // Tout ce que le street prendrait est un mouvement prioritaire.
      await seedWeekToCatchUp(db, minutes: 30);
      for (final e in [bench, barbellRow, lateralRaise, row]) {
        await setting(e, focusedAt: 1);
      }
      // Deux exercices de muscles non suivis, faisables au street avec des haltères : le street ne les prend pas, la
      // story 4 peut les lier pour le temps.
      for (final (n, (id, exercise)) in const [
        ('a-wrist-curl', 'flexion-des-poignets-debout-avec-halteres'),
        ('a-dead-hang', 'suspension-passive'),
      ].indexed) {
        await db
            .into(db.templateItems)
            .insert(
              TemplateItemsCompanion.insert(
                id: id,
                templateId: upperTemplate,
                position: 3 + n,
                exerciseId: Value(exercise),
                format: ExerciseFormat.series,
                sets: const Value(3),
                repsMin: const Value(10),
                repsMax: const Value(12),
                restSeconds: const Value(90),
              ),
            );
      }
      List<(String?, int)> weekSets(SessionPlan p) => [for (final c in p.changes) (c.item.id, c.setsDelta)];
      final atGym = await load();
      expect(atGym.format?.reason, FormatReason.time);
      await describePlace(
        db,
        PlaceDescription(
          kind: PlaceKind.street,
          families: const [EquipmentFamily.bodyweight, EquipmentFamily.dumbbell],
          dumbbellsKg: [for (var kg = 2.0; kg <= 40; kg += 2) kg],
          extras: const [PlaceExtra.pullup, PlaceExtra.dips],
        ),
        chosen: true,
      );
      final plan = await load();
      expect(plan.format?.reason, FormatReason.time);
      expect(plan.format!.ids, atGym.format!.ids, reason: 'les mêmes supersets du temps');
      expect(weekSets(plan), weekSets(atGym));
    });

    test('E07-REQ-37.4, 38.4 the exercises the place swaps go into the format of their muscle: the pull-up with the '
        'push-up, pull first', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await describePlace(db, streetPark, chosen: true);
      final plan = await load();
      expect(plan.plannedAtPlace.changedIds, containsAll([benchItem, rowItem]), reason: 'le lieu');
      expect(plan.format!.proposal.groups.map((g) => [for (final c in g) c.id]), [
        [rowItem, benchItem],
      ]);
      expect(plan.format!.proposal.unpaired, [raiseItem], reason: 'le pike push-up, seul');
    });

    test('E07-REQ-37.5 a late week at the street: one proposal, the week, the place, then the format, launched as '
        'shown', () async {
      await seedWeekToCatchUp(db);
      await describePlace(db, streetPark, chosen: true);
      final plan = await load();
      expect(plan.changes, isNotEmpty, reason: 'la semaine');
      expect(plan.adaptedAtPlace!.isChanged, isTrue, reason: 'le lieu');
      expect(plan.format?.reason, FormatReason.street, reason: 'le format');
      expect(plan.format!.ids, contains(cableRowItem), reason: 'l\'exercice ajouté par la semaine');
      final workouts = WorkoutRepository(db, catalogue, now: clock.now);
      final shown = plan.asLaunched(plan.adapted!);
      okValue(await workouts.launch(upperTemplate, adapted: plan.adapted, place: plan.place));
      final entries = (await active(workouts)).entries;
      expect(
        [for (final e in entries) (e.templateItemId, e.exerciseId, e.format, e.groupKey)],
        [for (final i in shown.items) (i.id, i.exerciseId, i.format, i.groupKey)],
      );
    });

    test('E07-REQ-39.3 the back at the street: no muscle-up nor front lever chosen by Fluide', () async {
      await seedWeekToCatchUp(db, backTarget: 12);
      await describePlace(db, streetPark, chosen: true);
      for (final template in [upperTemplate, legsTemplate]) {
        final plan = await load(template);
        for (final i in (plan.adapted ?? plan.asPlanned).items) {
          expect(i.exerciseId, isNot(anyOf(contains('muscle-up'), contains('levier'), 'planche-arriere')));
        }
      }
    });

    test('E07-REQ-39.1, 39.2 Legs at the street, quads in endurance: the squat stays a squat, no burpee', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await goal(Muscle.quads, TrainingGoal.endurance);
      await describePlace(db, streetPark, chosen: true);
      final plan = await load(legsTemplate);
      final shown = plan.adapted ?? plan.asPlanned;
      expect(shown.items.any((i) => i.exerciseId == burpeeExerciseId), isFalse);
      // Le squat au poids du corps du lieu, gardé.
      expect(shown.items.firstWhere((i) => i.id == 'a-squat').exerciseId, 'squat');
    });

    test('nothing fits the street formats: the rules of story 4', () async {
      await seedWeekToCatchUp(db, backTarget: 6);
      await describePlace(db, streetPark, chosen: true);
      for (final e in [bench, row, lateralRaise]) {
        await setting(e, focusedAt: 1);
      }
      final plan = await load();
      expect(plan.format?.reason, isNot(FormatReason.street));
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
      // La semaine et le lieu ; le format de la maison vient après eux (E07, story 5).
      final adapted = plan.adaptedAtPlace!.adapted;
      expect(sets(adapted), [(benchItem, 3), (rowItem, 5), (raiseItem, 3), (cableRowItem, 3)]);
      expect(plan.plannedAtPlace.changedIds, {benchItem, rowItem});
      expect(plan.adaptedAtPlace!.changedIds, {benchItem, rowItem, cableRowItem});
      for (final version in [plan.asPlanned, adapted]) {
        for (final i in version.items) {
          expect(i.equipment, anyOf(Equipment.dumbbell, Equipment.bodyweight), reason: i.name);
        }
        expect({for (final i in version.items) i.exerciseId}, hasLength(version.items.length), reason: 'aucun doublon');
        final back = version.items.where((i) => i.muscle == Muscle.back).fold(0, (sum, i) => sum + i.countedVolume);
        expect(back, lessThanOrEqualTo(maxAdaptedSetsPerMuscle));
        expect(version.estimatedMinutes, lessThanOrEqualTo(60));
      }
      // Suggested : l'élévation entre dans l'AMRAP de la maison.
      expect((plan.unchangedCount(isSuggested: true), plan.unchangedCount(isSuggested: false)), (0, 1));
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
      expect(plan.adaptedAtPlace, isNull);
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
        // La semaine et le lieu, sans le format de la maison (voir E07, story 5).
        final version = isSuggested ? plan.adaptedAtPlace!.adapted : plan.asPlanned;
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
