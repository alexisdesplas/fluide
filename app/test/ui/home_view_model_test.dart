// Accueil : à chaque ouverture, les semaines sans séances prévues sont complétées avec Ta semaine (E01-REQ-24.1) et
// mesurées (E04-REQ-19) ; la séance qui comble le retard vient en tête, avec sa raison (E04-REQ-06, 07).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/place_adaptation.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/week_overview.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/place_adaptation_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/ui/home/home_view_model.dart';
import 'package:fluide/ui/home/late_reasons.dart';
import 'package:fluide/ui/home/session_changes_view_model.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/block_review_fixtures.dart';
import '../fixtures/fakes.dart';
import '../fixtures/onboarding.dart';
import '../fixtures/place_fixtures.dart';
import '../fixtures/pwa_export.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

/// Une adaptation qui ne se calcule pas hors de la salle.
class _FailingAdaptations extends PlaceAdaptationRepository {
  _FailingAdaptations(super.db, super.catalogue, {required super.placesRepository, required super.weekRepository});

  @override
  Future<Result<PlaceAdaptation>> adapt(TemplateOverview template, PlaceKind kind, {WeekOverview? week}) async =>
      kind == PlaceKind.gym ? super.adapt(template, kind, week: week) : Result.error(StateError('illisible'));
}

void main() {
  // Écrit avant la salle seule : les lieux rallumés, comme en 1.19.0 (E05-REQ-28).
  setUp(() => placesEnabled = true);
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

  HomeViewModel open({PlaceAdaptationRepository? adaptations, ExplanationRepository? explanations}) {
    final vm = HomeViewModel(
      programRepository: ProgramRepository(db, catalogue),
      settingsRepository: SettingsRepository(db),
      workoutRepository: WorkoutRepository(db, catalogue, now: clock.now),
      weekRepository: WeekRepository(db, catalogue, now: clock.now),
      blockRepository: BlockRepository(db, catalogue, now: clock.now),
      blockReviewRepository: reviewRepository(db, catalogue, now: clock.now),
      explanationRepository: explanations ?? ExplanationRepository(db, now: clock.now),
      placesRepository: PlacesRepository(db, now: clock.now),
      adaptationRepository: adaptations ?? placeAdaptations(db, catalogue, clock.now),
      sessionPlanRepository: sessionPlans(db, catalogue, clock.now, adaptations: adaptations),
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
      [
        for (final w in await db.select(db.plannedWeeks).get())
          (w.weekStart, w.plannedSessions, w.fluideGoal, w.isComplete),
      ],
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
    expect(lateSummaryOf(vm.lateMuscles), (label: 'Legs behind', detail: 'Quads 0 / 6 · Hamstrings 0 / 6'));
    expect((vm.isDoneToday, vm.isWeekFinished, vm.canChange), (false, false, true));
  });

  test(
    'E02-REQ-52.2 a launch keeps the proposal: Today never flashes « No workout » while the workout starts',
    () async {
      await seedWeek(db);
      final vm = open();
      await pumpEventQueue();
      final before = vm.proposedTemplate?.name;
      expect(before, isNotNull);
      final proposed = <String?>{};
      vm.addListener(() => proposed.add(vm.proposedTemplate?.name));
      await vm.launch.execute(vm.proposedTemplate!.id);
      await pumpEventQueue();
      expect(vm.launch.completed, isTrue);
      expect(vm.activeWorkout, isNotNull);
      expect(proposed, {before}, reason: 'la séance en cours passe par la redirection du routeur');
    },
  );

  test('E05 the adaptation can\'t be computed: Start and the changes screen launch nothing and say so; « As planned » '
      'launches, at the place of the day', () async {
    await seedWeek(db);
    await describePlace(db, streetPark, chosen: true);
    final places = PlacesRepository(db, now: clock.now);
    final weeks = WeekRepository(db, catalogue, now: clock.now);
    final failing = _FailingAdaptations(db, catalogue, placesRepository: places, weekRepository: weeks);
    final vm = open(adaptations: failing);
    await pumpEventQueue();
    expect((vm.loading, vm.place, vm.adaptation), (false, PlaceKind.street, null));
    await vm.start.execute(weekLegsId);
    expect((vm.start.error, vm.failedTemplateId, vm.message), (true, weekLegsId, null));

    final changes = SessionChangesViewModel(
      templateId: weekLegsId,
      sessionPlanRepository: sessionPlans(db, catalogue, clock.now, adaptations: failing),
      workoutRepository: WorkoutRepository(db, catalogue, now: clock.now),
      explanationRepository: ExplanationRepository(db),
      restAlarm: FakeRestAlarm(),
    );
    addTearDown(changes.dispose);
    await pumpEventQueue();
    expect((changes.busy, changes.plan, changes.failed), (false, null, true));
    expect(await db.select(db.sessions).get(), isEmpty);

    await changes.launch.execute();
    expect((changes.launch.completed, changes.message), (true, null));
    final session = await db.select(db.sessions).getSingle();
    final place = await (db.select(db.places)..where((p) => p.id.equals(session.placeId))).getSingle();
    expect(place.kind, PlaceKind.street, reason: 'le lieu où elle se fait vraiment');
  });

  test('E05-REQ-06.1 the first switch from Gym to another place never replaces Today with a loader', () async {
    await seedWeek(db);
    await describePlace(db, streetPark);
    final vm = open();
    await pumpEventQueue();
    expect((vm.loading, vm.place), (false, PlaceKind.gym));
    final loading = <bool>{};
    vm.addListener(() => loading.add(vm.loading));
    await vm.choosePlace.execute(PlaceKind.street);
    await pumpEventQueue();
    expect((vm.place, vm.adaptation?.place), (PlaceKind.street, PlaceKind.street));
    expect(loading, {false});
  });

  test('the running workout can\'t be read: Today still shows the proposal', () async {
    await seedWeek(db);
    // La ligne de la séance en cours reste, sa séance a disparu : la lecture échoue.
    okValue(await WorkoutRepository(db, catalogue, now: clock.now).launch(weekUpperId));
    await db.customStatement('PRAGMA foreign_keys = OFF');
    await db.customStatement('DELETE FROM session_entries');
    await db.customStatement('DELETE FROM sessions');
    expect(await WorkoutRepository(db, catalogue, now: clock.now).loadActive(), isA<Error<Object?>>());
    final vm = open();
    await pumpEventQueue();
    expect(vm.loading, isFalse);
    expect(vm.proposedTemplate, isNotNull);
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
      blockRepository: BlockRepository(db, catalogue, now: clock.now),
      blockReviewRepository: reviewRepository(db, catalogue, now: clock.now),
      explanationRepository: ExplanationRepository(db),
      placesRepository: PlacesRepository(db, now: clock.now),
      adaptationRepository: placeAdaptations(db, catalogue, clock.now),
      sessionPlanRepository: sessionPlans(db, catalogue, clock.now),
      restAlarm: FakeRestAlarm(),
      now: clock.now,
    );
    final refreshing = vm.refresh();
    vm.dispose();
    await refreshing;
  });

  group('E02-REQ-75.1, 47.2 the lateness on one line, its detail', () {
    MuscleGap gap(Muscle m, int target, [int done = 0]) => MuscleGap(muscle: m, target: target, done: done);

    test('one muscle: its name; done over target in the detail, never above the target', () {
      expect(lateSummaryOf([gap(Muscle.abs, 12, 4)]), (label: 'Abs behind', detail: 'Abs 4 / 12'));
      expect(lateSummaryOf([gap(Muscle.calves, 6)])!.label, 'Calves behind', reason: 'seul, un muscle des jambes');
    });

    test('only leg muscles: « Legs behind »; mixed: how many, most late first', () {
      expect(lateSummaryOf([gap(Muscle.quads, 12, 6), gap(Muscle.hamstrings, 6, 3)]), (
        label: 'Legs behind',
        detail: 'Quads 6 / 12 · Hamstrings 3 / 6',
      ));
      expect(lateSummaryOf([gap(Muscle.chest, 10, 2), gap(Muscle.shoulders, 8, 5)]), (
        label: '2 muscles behind',
        detail: 'Chest 2 / 10 · Shoulders 5 / 8',
      ));
      expect(lateSummaryOf(const []), isNull, reason: 'aucun retard, aucune raison inventée');
    });
  });

  test('E04-REQ-06.3 Sunday, session done: the week is finished, every template can still be chosen', () async {
    await seedWeek(db);
    clock.current = december(27, 20);
    await done(27, [bench, pullUp]);
    final vm = open();
    await pumpEventQueue();
    expect((vm.proposedTemplate, vm.isWeekFinished, vm.canChange), (null, true, true));
    expect(vm.otherTemplates, hasLength(3));
  });

  test('E02-REQ-76 Edit: off at first, toggled', () async {
    await seedWeek(db);
    final vm = open();
    await pumpEventQueue();
    expect(vm.editing, isFalse);
    vm.toggleEditing();
    expect(vm.editing, isTrue);
    vm.toggleEditing();
    expect(vm.editing, isFalse);
  });

  test('a target of zero is never late', () async {
    await seedWeek(db);
    await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(0)));
    final vm = open();
    await pumpEventQueue();
    expect(vm.lateMuscles, isEmpty);
    expect(vm.proposedTemplate!.name, 'Haut');
  });

  group('E04-REQ-17 the week can no longer be complete', () {
    /// Quadris à 40 séries : seul le squat les travaille. Haut fait lundi.
    Future<void> seedIncomplete() async {
      await seedWeek(db);
      await (db.update(
        db.muscleSettings,
      )..where((m) => m.muscle.equalsValue(Muscle.quads))).write(const MuscleSettingsCompanion(targetSets: Value(40)));
      await done(21, [bench, pullUp]);
    }

    Future<int> seenRows() async => (await db.select(db.seenExplanations).get()).length;

    test(
      '17.1, 17.2, 17.3 Friday: the notice, kept once shown; « Got it »: the gauge; Saturday: the gauge only',
      () async {
        await seedIncomplete();
        clock.current = december(25);
        final vm = open();
        await pumpEventQueue();
        expect((vm.weekAim!.donePercent, vm.weekAim!.aimPercent), (20, 72));
        expect((vm.showWeekNotice, vm.showWeekGauge, vm.doneSessions, vm.plannedSessions), (true, false, 1, 4));
        await vm.weekNoticeShown();
        expect(await seenRows(), 1);
        await vm.refresh();
        expect(vm.showWeekNotice, isTrue, reason: 'le même jour, le message ne disparaît pas sous les yeux');
        await vm.dismissWeekNotice();
        expect((vm.showWeekNotice, vm.showWeekGauge), (false, true));

        clock.current = december(26);
        final saturday = open();
        await pumpEventQueue();
        expect((saturday.showWeekNotice, saturday.showWeekGauge, saturday.weekAim!.aimPercent), (false, true, 58));
      },
    );

    test('17.3 shown, never dismissed: the next day, the gauge only', () async {
      await seedIncomplete();
      clock.current = december(25);
      final vm = open();
      await pumpEventQueue();
      await vm.weekNoticeShown();
      clock.current = december(26);
      await vm.refresh();
      expect((vm.showWeekNotice, vm.showWeekGauge), (false, true));
    });

    test('17.3 the marking fails: the notice again the next day', () async {
      await seedIncomplete();
      clock.current = december(25);
      final vm = open(explanations: _MarksFail(db, now: clock.now));
      await pumpEventQueue();
      await vm.weekNoticeShown();
      await vm.dismissWeekNotice();
      expect(vm.showWeekNotice, isFalse);
      clock.current = december(26);
      await vm.refresh();
      expect(vm.showWeekNotice, isTrue);
    });

    test('17.3 a new week: the notice may come once more', () async {
      await seedIncomplete();
      clock.current = december(25);
      final vm = open();
      await pumpEventQueue();
      await vm.weekNoticeShown();
      await vm.dismissWeekNotice();
      clock.current = december(28);
      await vm.refresh();
      expect((vm.weekAim!.isComplete, vm.showWeekNotice), (false, true));
    });

    test('unreadable seen state: no notice, the gauge', () async {
      await seedIncomplete();
      await db.customStatement('DROP TABLE seen_explanations');
      clock.current = december(25);
      final vm = open();
      await pumpEventQueue();
      expect((vm.showWeekNotice, vm.showWeekGauge), (false, true));
    });

    test('a week within reach: neither notice nor gauge', () async {
      await seedWeek(db);
      final monday = open();
      await pumpEventQueue();
      expect((monday.weekAim!.isComplete, monday.showWeekNotice, monday.showWeekGauge), (true, false, false));
    });

    test('every planned workout done: no aim, neither notice nor gauge', () async {
      await seedIncomplete();
      for (final day in [22, 23, 24]) {
        await done(day, [squat]);
      }
      clock.current = december(25);
      final over = open();
      await pumpEventQueue();
      expect((over.weekAim, over.showWeekNotice, over.showWeekGauge), (null, false, false));
    });

    test('the aimed percentage back to 100 when a target drops: the gauge leaves', () async {
      await seedIncomplete();
      clock.current = december(25);
      final vm = open();
      await pumpEventQueue();
      await vm.dismissWeekNotice();
      expect(vm.showWeekGauge, isTrue);
      await (db.update(
        db.muscleSettings,
      )..where((m) => m.muscle.equalsValue(Muscle.quads))).write(const MuscleSettingsCompanion(targetSets: Value(12)));
      await pumpEventQueue();
      expect((vm.weekAim!.aimPercent, vm.showWeekGauge), (100, false));
    });
  });
}

/// Le marquage « vu cette semaine » échoue ; la lecture, elle, marche.
class _MarksFail extends ExplanationRepository {
  _MarksFail(super.db, {super.now});

  @override
  Future<Result<void>> markSeenThisWeek(Explanation explanation) async => Result.error(StateError('écriture refusée'));
}
