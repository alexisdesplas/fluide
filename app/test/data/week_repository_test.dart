// La semaine en base (E04, story 1) : séances et séries comptées, séance type proposée, semaine mesurée (OKR-2).
// Programme : Haut (pecs 6, dos 6), Jambes (quadris 6, ischios 6), Vide ; cibles égales ; 4 séances prévues.

import 'dart:async';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/week_overview.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late WeekRepository weeks;
  late WorkoutRepository workouts;
  late SettingsRepository settings;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(23));
    weeks = WeekRepository(db, catalogue, now: clock.now);
    workouts = WorkoutRepository(db, catalogue, now: clock.now);
    settings = SettingsRepository(db);
    await seedWeek(db);
  });
  tearDown(() => db.close());

  Future<WeekOverview> week() async => okValue(await weeks.load());
  Future<PlannedWeek> stored(String monday) =>
      (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals(monday))).getSingle();
  MuscleGap gapOf(WeekOverview w, Muscle m) => w.gaps.firstWhere((g) => g.muscle == m);

  /// Séance type [template] lancée à [start], [sets] séries sur chacun de ses exercices, terminée à [end].
  Future<void> train(String template, DateTime start, {int sets = 6, DateTime? end, bool finish = true}) async {
    clock.current = start;
    okValue(await workouts.launch(template));
    for (final e in (await active(workouts)).entries) {
      for (var i = 0; i < sets; i++) {
        okValue(await workouts.noteSet(entryId: e.id, weightKg: 40, reps: 10));
      }
    }
    if (end != null) clock.current = end;
    if (finish) okValue(await workouts.finish());
  }

  test('E04-REQ-06.1, 07.1 Haut done, Jambes missed, Wednesday: Jambes, 12 sets missing, 3 sessions left', () async {
    await train(weekUpperId, december(21));
    clock.current = december(23);
    final w = await week();
    expect(w.proposal!.templateId, weekLegsId);
    expect(w.proposal!.coveredSets, 12);
    expect(
      [for (final g in w.proposal!.lateMuscles) (g.muscle, g.missing)],
      [(Muscle.quads, 6), (Muscle.hamstrings, 6)],
    );
    expect((w.plannedSessions, w.doneSessions, w.remainingSessions, w.isDoneToday), (4, 1, 3, false));
    expect(w.setsPerSessionOf(gapOf(w, Muscle.quads)), 2);
    expect(gapOf(w, Muscle.chest).missing, 0);
  });

  test('E04-REQ-06.2 same volume covered: the least recently done; done today is known', () async {
    await train(weekLegsId, december(15));
    await train(weekUpperId, december(17));
    clock.current = december(21);
    expect((await week()).proposal!.templateId, weekLegsId);
    await train(weekLegsId, december(21));
    final w = await week();
    expect((w.proposal!.templateId, w.isDoneToday, w.remainingSessions), (weekUpperId, true, 3));
  });

  test('E04-REQ-18.1 the last time each template was done, any week; never done: absent', () async {
    await train(weekUpperId, december(15));
    await train(weekLegsId, december(17));
    await train(weekUpperId, december(21));
    clock.current = december(23);
    expect((await week()).lastDoneAt, {weekUpperId: december(21), weekLegsId: december(17)});
  });

  test('E04-REQ-01.2 a session started Sunday 23:30 counts on Sunday, finished after midnight or not', () async {
    await train(weekUpperId, december(27, 23, 30), end: december(28, 0, 20));
    expect(gapOf(await week(), Muscle.chest).done, 0);
    clock.current = december(27, 23, 59);
    expect(gapOf(await week(), Muscle.chest).done, 6);
  });

  test('E04-REQ-01.2, 07.1 Sunday, session done: nothing proposed before Monday, then from zero', () async {
    await train(weekUpperId, december(27, 10));
    clock.current = december(27, 20);
    expect((await week()).proposal, isNull);
    clock.current = december(28, 7);
    final monday = await week();
    expect(monday.proposal!.templateId, weekLegsId);
    expect(gapOf(monday, Muscle.chest).missing, 6);
  });

  test('E04-REQ-02.1 formats count through the volume counter, circuits for their muscle', () async {
    await seedWeekFormats(db);
    // 8 rounds d'EMOM au dos : 3 séries ; 10 rounds de Tabata épaules à 30 s (réglages du circuit) : 4 séries.
    await insertDone(db, december(22), [
      (exercise: pullUp, circuit: null, format: ExerciseFormat.emom, sets: 8),
      (exercise: null, circuit: shoulderCircuitId, format: ExerciseFormat.tabata, sets: 10),
    ]);
    final w = await week();
    expect((gapOf(w, Muscle.back).done, gapOf(w, Muscle.shoulders).done), (3, 4));
    // Prévu : Tabata épaules sans réglage, ceux du circuit valent 4 séries ; seul volume épaules du programme.
    await train(weekUpperId, december(23, 8));
    await train(weekLegsId, december(23, 10));
    clock.current = december(24);
    await (db.update(
      db.muscleSettings,
    )..where((m) => m.muscle.equalsValue(Muscle.shoulders))).write(const MuscleSettingsCompanion(targetSets: Value(9)));
    final after = await week();
    expect((after.proposal!.templateId, after.proposal!.coveredSets), (weekFormatsId, 4));
  });

  test('E04-REQ-02.1 AMRAP: a round done is a set for each exercise; a template plans its aimed rounds', () async {
    await insertDone(db, december(22), [
      (exercise: bench, circuit: null, format: ExerciseFormat.amrap, sets: 5),
      (exercise: pullUp, circuit: null, format: ExerciseFormat.amrap, sets: 5),
    ]);
    final w = await week();
    expect((gapOf(w, Muscle.chest).done, gapOf(w, Muscle.back).done), (5, 5));
    // Haut en AMRAP : 6 séries prévues la première fois, puis ses tours visés.
    Future<int> coveredByUpper({int? rounds}) async {
      await (db.update(db.templateItems)..where((i) => i.templateId.equals(weekUpperId))).write(
        TemplateItemsCompanion(format: const Value(ExerciseFormat.amrap), rounds: Value(rounds)),
      );
      return (await week()).proposal!.coveredSets;
    }

    await db.delete(db.sessions).go();
    await (db.delete(db.sessionTemplates)..where((t) => t.id.equals(weekLegsId))).go();
    expect(await coveredByUpper(), 12);
    expect(await coveredByUpper(rounds: 4), 8);
  });

  test('an imported session without an end counts as done; the running one and an empty one do not', () async {
    await insertDone(db, december(21), [(exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 5)]);
    await insertDone(db, december(22), const []);
    await train(weekLegsId, december(23), finish: false);
    final w = await week();
    expect((w.doneSessions, gapOf(w, Muscle.chest).done, gapOf(w, Muscle.quads).done), (1, 5, 0));
  });

  test('an exercise swapped during the session counts for the muscle really worked', () async {
    clock.current = december(22);
    okValue(await workouts.launch(weekUpperId));
    final first = (await active(workouts)).entries.first;
    final id = okValue(await workouts.replaceExercise(first.id, squat, SwapReason.machineTaken));
    okValue(await workouts.noteSet(entryId: id, weightKg: 40, reps: 10));
    okValue(await workouts.finish());
    final w = await week();
    expect((gapOf(w, Muscle.chest).done, gapOf(w, Muscle.quads).done), (0, 1));
  });

  test('an empty template is never proposed; without a program nothing is', () async {
    await (db.delete(db.templateItems)..where((i) => i.templateId.equals(weekUpperId))).go();
    await train(weekLegsId, december(22));
    clock.current = december(23);
    expect((await week()).proposal!.templateId, weekLegsId);
    await db.update(db.programs).write(const ProgramsCompanion(isActive: Value(false)));
    expect((await week()).proposal, isNull);
  });

  test('watch reads the week again when a session ends (AD-1)', () async {
    final seen = <String?>[];
    final sub = weeks.watch().listen((r) => seen.add(okValue(r).proposal?.templateId));
    // Le flux attend un changement de la base : son annulation ne s'attend pas.
    addTearDown(() => unawaited(sub.cancel()));
    await pumpEventQueue();
    expect(seen.last, weekUpperId);
    await train(weekUpperId, december(23));
    await pumpEventQueue();
    expect(seen.last, weekLegsId);
  });

  group('O6.1 several weeks read at once', () {
    test('readWeeksProgress gives each week what readWeekProgress gives it', () async {
      await train(weekUpperId, december(8), sets: 2);
      await train(weekUpperId, december(15), sets: 5);
      await train(weekLegsId, december(16), sets: 3);
      await train(weekUpperId, december(21), sets: 4);
      final mondays = [december(7), december(14), december(21), december(28)];
      final all = await readWeeksProgress(db, catalogue, mondays);
      expect(all.keys, [for (final m in mondays) weekStart(m)]);
      for (final monday in mondays) {
        final one = await readWeekProgress(db, catalogue, monday);
        final many = all[weekStart(monday)]!;
        expect(many.sessions, one.sessions, reason: '$monday');
        expect(
          [for (final g in many.gaps) (g.muscle, g.done, g.target)],
          [for (final g in one.gaps) (g.muscle, g.done, g.target)],
          reason: '$monday',
        );
      }
      expect(fluideGoalSets(all[weekStart(december(14))]!.gaps), (done: 16, target: 24));
    });

    test(
      'a week measured before schema 13 keeps its share; one measured since, its sets; one never, computed',
      () async {
        await train(weekUpperId, december(15), sets: 6);
        await db
            .into(db.plannedWeeks)
            .insert(
              PlannedWeeksCompanion.insert(weekStart: '2026-11-30', plannedSessions: 4, fluideGoal: const Value(0.555)),
            );
        await db
            .into(db.plannedWeeks)
            .insert(
              PlannedWeeksCompanion.insert(
                weekStart: '2026-12-07',
                plannedSessions: 4,
                fluideGoal: const Value(47 / 84),
                goalDoneSets: const Value(47),
                goalTargetSets: const Value(84),
              ),
            );
        final goals = await readWeekGoals(db, catalogue, [december(1), december(7), december(14)]);
        expect(goals[weekStart(december(1))]!.percent, 55, reason: 'floor(fluide_goal × 100)');
        expect(goals[weekStart(december(7))]!.percent, 55, reason: '47 sur 84');
        expect(goals[weekStart(december(14))]!.percent, 50, reason: 'jamais mesurée : 12 sur 24');
      },
    );
  });

  group('E04-REQ-19.1 (OKR-2) measured week', () {
    test('4 sessions on 4, Pecs above target: 100 % at most each, complete, stored with the last session', () async {
      okValue(await settings.recordPlannedWeeks(december(21)));
      await train(weekUpperId, december(21));
      var w = await stored('2026-12-21');
      expect((w.fluideGoal, w.isComplete), (0.5, false));
      await train(weekUpperId, december(22));
      await train(weekUpperId, december(24));
      await train(weekLegsId, december(26), sets: 3);
      w = await stored('2026-12-21');
      // Pecs et Dos plafonnés à 6 sur 6, Quadris et Ischios à 3 sur 6.
      expect((w.fluideGoal, w.isComplete), (0.75, true));
    });

    test('the last session of Sunday, ended on Monday, measures its own week', () async {
      okValue(await settings.recordPlannedWeeks(december(21)));
      await train(weekUpperId, december(27, 23, 30), end: december(28, 0, 20));
      expect((await stored('2026-12-21')).fluideGoal, 0.5);
    });

    test('opening measures the current week and the weeks never measured, even without a session', () async {
      okValue(await settings.recordPlannedWeeks(december(14)));
      await insertDone(db, december(15), [(exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 6)]);
      okValue(await settings.recordPlannedWeeks(december(23)));
      okValue(await weeks.recordMeasures());
      final before = await stored('2026-12-14'), current = await stored('2026-12-21');
      expect((before.fluideGoal, before.isComplete), (0.25, false));
      expect((current.fluideGoal, current.isComplete), (0.0, false));
    });

    test('a past week keeps its measure when a target changes; the current week follows', () async {
      okValue(await settings.recordPlannedWeeks(december(14)));
      await train(weekUpperId, december(15));
      okValue(await settings.recordPlannedWeeks(december(21)));
      await train(weekUpperId, december(21));
      await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(12)));
      clock.current = december(23);
      okValue(await weeks.recordMeasures());
      expect((await stored('2026-12-14')).fluideGoal, 0.5);
      expect((await stored('2026-12-21')).fluideGoal, 0.25);
    });

    test('a restored past week without a measure keeps its targets when a new program is adopted', () async {
      okValue(await settings.recordPlannedWeeks(december(14)));
      await insertDone(db, december(15), [
        (exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 6),
        (exercise: pullUp, circuit: null, format: ExerciseFormat.series, sets: 6),
      ]);
      expect((await stored('2026-12-14')).fluideGoal, isNull);
      await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue, sessions: 3, now: december(23)));
      okValue(await weeks.recordMeasures());
      expect((await stored('2026-12-14')).fluideGoal, 0.5);
    });

    test('a new program measures its week at once, with its own targets', () async {
      await train(weekUpperId, december(21));
      final adoption = adoptionFor(catalogue, sessions: 3, now: december(23));
      expect(await ProgramRepository(db, catalogue).adoptProgram(adoption), isA<Ok<void>>());
      final total = adoption.muscles.values.fold(0, (sum, m) => sum + m.targetSets);
      final w = await stored('2026-12-21');
      expect(w.fluideGoal, closeTo(12 / total, 1e-9));
      expect(w.isComplete, isFalse);
    });

    test('a week without planned sessions is not measured, and finishing still works', () async {
      await train(weekUpperId, december(21));
      expect(await db.select(db.plannedWeeks).get(), isEmpty);
    });

    test(
      'E06-REQ-39.5 the end of a session writes the sets of the week with its share, in the same transaction',
      () async {
        okValue(await settings.recordPlannedWeeks(december(21)));
        await train(weekUpperId, december(21), sets: 4);
        var w = await stored('2026-12-21');
        // Pecs 4 / 6, Dos 4 / 6, Quadris et Ischios 0 / 6 : 8 sur 24.
        expect((w.goalDoneSets, w.goalTargetSets, w.fluideGoal), (8, 24, 8 / 24));
        await train(weekUpperId, december(22), sets: 4);
        w = await stored('2026-12-21');
        expect((w.goalDoneSets, w.goalTargetSets), (12, 24), reason: 'plafonnés à leur cible');
      },
    );

    test('E06-REQ-39.5 a cut at the end of a session writes no sets either', () async {
      okValue(await settings.recordPlannedWeeks(december(21)));
      await train(weekUpperId, december(21), finish: false);
      workouts.beforeCommit = (_) async => throw StateError('coupure');
      expect(await workouts.finish(), isA<Error<Object?>>());
      final w = await stored('2026-12-21');
      expect((w.goalDoneSets, w.goalTargetSets), (null, null));
    });

    test('E06-REQ-39.3 the week carries its goal in sets: the one number Today and Progress show', () async {
      await train(weekUpperId, december(21), sets: 4);
      final w = await week();
      expect(w.goal, (done: 8, target: 24));
      expect(goalPercentOf(w.goal!.done, w.goal!.target), 33);
    });

    test('E06-REQ-34.4 the end of a session writes whether the week is perfect, on the guarded volume', () async {
      okValue(await settings.recordPlannedWeeks(december(21)));
      // Haut, 6 séries par exercice : Pecs et Dos à 6 sur 6, la moitié des 24 séries visées.
      await train(weekUpperId, december(21));
      expect((await stored('2026-12-21')).isPerfect, isFalse);
      expect((await week()).isPerfect, isFalse);
      // Jambes, 5 séries : 22 sur 24, 91 %.
      await train(weekLegsId, december(22), sets: 5);
      expect((await stored('2026-12-21')).isPerfect, isTrue);
      expect((await week()).isPerfect, isTrue);
    });

    test('E06-REQ-34.2 12 sets of a muscle in one session count 10: the week is not perfect', () async {
      okValue(await settings.recordPlannedWeeks(december(21)));
      await (db.update(db.muscleSettings)..where((m) => m.muscle.isIn([Muscle.chest.key, Muscle.back.key]))).write(
        const MuscleSettingsCompanion(targetSets: Value(12)),
      );
      await (db.delete(db.muscleSettings)..where((m) => m.muscle.isIn([Muscle.quads.key, Muscle.hamstrings.key]))).go();
      // Développé 12 séries, tractions 12, en une séance : 24 sur 24 au compteur, 10 + 10 gardées, 83 %.
      await train(weekUpperId, december(21), sets: 12);
      final w = await stored('2026-12-21');
      expect((w.goalDoneSets, w.goalTargetSets, w.isPerfect), (24, 24, false));
    });

    test('without any target, the week has no goal', () async {
      await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(0)));
      expect((await week()).goal, isNull);
    });

    group('E04-REQ-19.2, 19.3 weeks of the PWA, without planned sessions', () {
      /// Séance de la PWA : pecs et dos à leur cible, soit la moitié de l'objectif de la semaine.
      Future<void> upperOn(DateTime at) => insertDone(db, at, [
        (exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 6),
        (exercise: pullUp, circuit: null, format: ExerciseFormat.series, sets: 6),
      ]);

      /// 3 séances la semaine du 23/11, aucune la suivante, 4 celle du 7/12.
      Future<void> history() async {
        for (final at in [
          for (final day in [23, 25, 27]) DateTime(2026, 11, day, 18),
          for (final day in [7, 8, 10, 13]) december(day),
        ]) {
          await upperOn(at);
        }
      }

      Future<List<Object>> measured() async => [
        for (final w in okValue(await settings.plannedWeeks()))
          (w.weekStart, w.plannedSessions, w.fluideGoal, w.isComplete, w.isAssumed),
      ];
      const assumed = [('2026-11-23', 4, 0.5, false, true), ('2026-12-07', 4, 0.5, true, true)];

      test('3, 0 and 4 sessions, Ta semaine at 4: incomplete, no measure, complete; marked as assumed', () async {
        await history();
        okValue(await settings.recordPlannedWeeks(december(23)));
        okValue(await weeks.recordMeasures());
        expect(await measured(), [...assumed, ('2026-12-21', 4, 0.0, false, false)]);
      });

      test('measured once: a new program at 3 sessions, then another opening, change nothing', () async {
        await history();
        await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue, sessions: 3, now: december(23)));
        expect((await measured()).take(2), assumed);
        okValue(await settings.recordPlannedWeeks(december(24)));
        okValue(await weeks.recordMeasures());
        expect((await measured()).take(2), assumed);
        expect(await measured(), hasLength(3));
      });

      test('measured before any planned week is recorded: the empty weeks since then stay empty', () async {
        await history();
        okValue(await weeks.recordMeasures());
        expect(await measured(), assumed);
        okValue(await settings.recordPlannedWeeks(december(23)));
        expect(
          [for (final w in okValue(await settings.plannedWeeks())) w.weekStart],
          ['2026-11-23', '2026-12-07', '2026-12-21'],
        );
      });

      test('without Ta semaine, nothing is assumed', () async {
        await history();
        await db.delete(db.weekSettings).go();
        okValue(await weeks.recordMeasures());
        expect(await measured(), isEmpty);
      });
    });

    test('INV-3 a write that fails at the end of a session changes neither the session nor the measure', () async {
      okValue(await settings.recordPlannedWeeks(december(21)));
      await train(weekUpperId, december(21), finish: false);
      workouts.beforeCommit = (_) async => throw StateError('coupure');
      expect(await workouts.finish(), isA<Error<Object?>>());
      expect((await stored('2026-12-21')).fluideGoal, isNull);
      expect(await workouts.hasActive(), isA<Ok<bool>>().having((r) => r.value, 'running', isTrue));
    });
  });
}
