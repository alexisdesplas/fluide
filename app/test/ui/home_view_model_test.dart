// Accueil : à chaque ouverture, les semaines sans séances prévues sont complétées avec Ta semaine (E01-REQ-24.1) et
// mesurées (E04-REQ-19) ; la séance qui comble le retard vient en tête, avec sa raison (E04-REQ-06, 07).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/ui/home/home_view_model.dart';
import 'package:fluide/ui/home/late_reasons.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/fakes.dart';
import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;

  setUpAll(() {
    catalogue = loadTestCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(23));
  });
  tearDown(() => db.close());

  HomeViewModel open() {
    final vm = HomeViewModel(
      programRepository: ProgramRepository(db, catalogue),
      settingsRepository: SettingsRepository(db),
      workoutRepository: WorkoutRepository(db, catalogue, now: clock.now),
      weekRepository: WeekRepository(db, catalogue, now: clock.now),
      explanationRepository: ExplanationRepository(db),
      restAlarm: FakeRestAlarm(),
      now: clock.now,
    );
    addTearDown(vm.dispose);
    return vm;
  }

  Future<void> done(int day, List<String> exercises) => insertDone(db, december(day), [
    for (final e in exercises) (exercise: e, circuit: null, format: ExerciseFormat.series, sets: 6),
  ]);

  test('opening the home screen two weeks after validation records and measures the missing weeks', () async {
    await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue, sessions: 3, now: december(23)));
    clock.current = DateTime(2027, 1, 5, 7, 30);
    expect(await open().weeksRecorded, isA<Ok<void>>());
    expect(
      [for (final w in await db.select(db.plannedWeeks).get()) (w.weekStart, w.plannedSessions, w.fluideGoal, w.isComplete)],
      [('2026-12-21', 3, 0.0, false), ('2026-12-28', 3, 0.0, false), ('2027-01-04', 3, 0.0, false)],
    );
  });

  test('E04-REQ-06.1, 07.1 Haut done, Jambes missed: Jambes first, with its reason; the others stay', () async {
    await seedWeek(db);
    await done(21, [bench, pullUp]);
    final vm = open();
    await pumpEventQueue();
    expect(vm.proposedTemplate!.name, 'Jambes');
    expect([for (final t in vm.otherTemplates) t.name], ['Haut', 'Vide']);
    expect(lateReasonsOf(vm.lateMuscles), [
      (text: 'Jambes : 12 séries manquent cette semaine', detail: 'Quadris 6 · Ischios 6'),
    ]);
    expect(vm.isDoneToday, isFalse);
  });

  test('E04-REQ-06.1 during a session: no proposal, every template listed', () async {
    await seedWeek(db);
    final vm = open();
    await pumpEventQueue();
    await vm.launch.execute(weekLegsId);
    await pumpEventQueue();
    expect(vm.proposedTemplate, isNull);
    expect(vm.otherTemplates, hasLength(3));
  });

  test('E04-REQ-06.1 opened during a session: never a proposal, not even before the session is read', () async {
    await seedWeek(db);
    okValue(await WorkoutRepository(db, catalogue, now: clock.now).launch(weekLegsId));
    final vm = open();
    final proposed = <String?>{};
    vm.addListener(() {
      if (!vm.loading) proposed.add(vm.proposedTemplate?.name);
    });
    await pumpEventQueue();
    expect(vm.loading, isFalse);
    expect(vm.activeWorkout, isNotNull);
    expect(proposed, {null});
  });

  test('E04-REQ-01.2 back in the app on another day: the week and the proposal are read again', () async {
    await seedWeek(db);
    await done(23, [bench, pullUp]);
    final vm = open();
    await pumpEventQueue();
    expect((vm.proposedTemplate!.name, vm.isDoneToday), ('Jambes', true));
    clock.current = december(24);
    await vm.refresh();
    expect(vm.isDoneToday, isFalse);
    await done(24, [squat, legCurl]);
    // Lundi suivant : tout repart de zéro, la semaine passée garde sa mesure.
    clock.current = december(28);
    await vm.refresh();
    expect((vm.proposedTemplate!.name, vm.lateMuscles.length), ('Haut', 2));
    expect([for (final w in await db.select(db.plannedWeeks).get()) w.weekStart], ['2026-12-21', '2026-12-28']);
  });

  test('E04-REQ-20.1 explained until shown once; gone the next day', () async {
    await seedWeek(db);
    await done(23, [bench, pullUp, squat, legCurl]);
    final upToDate = open();
    await pumpEventQueue();
    expect((upToDate.proposedTemplate != null, upToDate.lateMuscles.isEmpty), (true, true), reason: 'aucune raison');

    clock.current = december(28);
    final first = open();
    await pumpEventQueue();
    expect(first.showExplanation, isTrue);
    await first.explanationShown();
    await first.refresh();
    expect(first.showExplanation, isTrue, reason: 'le même jour, la phrase ne disparaît pas sous les yeux');
    clock.current = december(29);
    await first.refresh();
    expect((first.lateMuscles.isNotEmpty, first.showExplanation), (true, false));

    final second = open();
    await pumpEventQueue();
    expect((second.lateMuscles.isNotEmpty, second.showExplanation), (true, false));
  });

  test('a closed screen ignores a week read late', () async {
    await seedWeek(db);
    final vm = HomeViewModel(
      programRepository: ProgramRepository(db, catalogue),
      settingsRepository: SettingsRepository(db),
      workoutRepository: WorkoutRepository(db, catalogue, now: clock.now),
      weekRepository: WeekRepository(db, catalogue, now: clock.now),
      explanationRepository: ExplanationRepository(db),
      restAlarm: FakeRestAlarm(),
      now: clock.now,
    );
    final refreshing = vm.refresh();
    vm.dispose();
    await refreshing;
  });

  group('E04-REQ-07.1 reasons', () {
    MuscleGap gap(Muscle m, int target, [int done = 0]) => MuscleGap(muscle: m, target: target, done: done);

    test('one line per muscle, most late first, singular for one set', () {
      expect(lateReasonsOf([gap(Muscle.back, 14, 6), gap(Muscle.chest, 10, 9)]), [
        (text: 'Dos : 8 séries manquent cette semaine', detail: null),
        (text: 'Pecs : 1 série manque cette semaine', detail: null),
      ]);
    });

    test('leg muscles share one line, at the place of the first; alone, a leg muscle keeps its name', () {
      expect(lateReasonsOf([gap(Muscle.abs, 4), gap(Muscle.quads, 8), gap(Muscle.back, 14, 6), gap(Muscle.calves, 6, 4)]), [
        (text: 'Abdos : 4 séries manquent cette semaine', detail: null),
        (text: 'Jambes : 10 séries manquent cette semaine', detail: 'Quadris 8 · Mollets 2'),
        (text: 'Dos : 8 séries manquent cette semaine', detail: null),
      ]);
      expect(lateReasonsOf([gap(Muscle.calves, 6)]).single.text, 'Mollets : 6 séries manquent cette semaine');
    });
  });

  test('a target of zero is never late', () async {
    await seedWeek(db);
    await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(0)));
    final vm = open();
    await pumpEventQueue();
    expect(vm.lateMuscles, isEmpty);
    expect(vm.proposedTemplate!.name, 'Haut');
  });
}
