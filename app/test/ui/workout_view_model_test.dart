// ViewModel de séance : charge proposée et pas du matériel, bip programmé, ±15 s, Passer, enchaînement,
// double tap, correction, fin et abandon ; remplacer et favori (story 2.2) ; EMOM et Tabata (story 7.1).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/fr.dart';
import 'package:fluide/ui/home/home_view_model.dart';
import 'package:fluide/ui/workout/workout_view_model.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/fakes.dart';
import '../fixtures/workout_fixtures.dart';

/// Dépôt dont l'écriture des séries échoue.
class _FailingNoteRepository extends WorkoutRepository {
  _FailingNoteRepository(super.db, super.catalogue, {super.now});

  @override
  Future<Result<NoteOutcome>> noteSet({
    required String entryId,
    required double weightKg,
    required int reps,
    double? pulleyRatio,
    double? rpe,
  }) async => Result.error(StateError('disque plein'));
}

/// Dépôt dont l'écriture des rounds échoue tant que [failing] est vrai.
class _FailingRoundsRepository extends WorkoutRepository {
  _FailingRoundsRepository(super.db, super.catalogue, {super.now});
  bool failing = false;

  @override
  Future<Result<int>> noteRounds(String entryId, {required int upTo, required double weightKg, required int reps}) =>
      failing
      ? Future.value(Result.error(StateError('disque plein')))
      : super.noteRounds(entryId, upTo: upTo, weightKg: weightKg, reps: reps);
}

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;
  late FakeRestAlarm alarm;
  late WorkoutRepository repository;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
    alarm = FakeRestAlarm();
    repository = WorkoutRepository(db, catalogue, now: clock.now);
    await seedProgram(db);
  });
  tearDown(() => db.close());

  Future<WorkoutViewModel> open({String template = upperId, WorkoutRepository? repo}) async {
    okValue(await repository.launch(template));
    final vm = WorkoutViewModel(workoutRepository: repo ?? repository, restAlarm: alarm, now: clock.now);
    addTearDown(vm.dispose);
    await pumpEventQueue();
    return vm;
  }

  /// Note une série, laisse passer le verrou de 700 ms et la relecture de la base.
  Future<void> note(WorkoutViewModel vm) async {
    await vm.noteSet.execute();
    await pumpEventQueue();
    clock.advance(const Duration(seconds: 1));
  }

  Future<void> skip(WorkoutViewModel vm) async {
    await vm.skipRest.execute();
    await pumpEventQueue();
    clock.advance(const Duration(seconds: 1));
  }

  test('E02-REQ-03.1 the set to do: set 1 / 3, planned load on the equipment, top of the rep range', () async {
    final vm = await open();
    expect(vm.mode, WorkoutMode.toDo);
    expect(vm.entry!.exerciseId, bench);
    expect(vm.setNumber, 1);
    expect(vm.entry!.targetSets, 3);
    expect(vm.draft!.weightKg, 60);
    expect(vm.draft!.reps, 10);
    expect(vm.draft!.rpe, isNull);
    expect(vm.entry!.photoAssets, hasLength(2));
  });

  test('E02-REQ-04.1 a set stack: + and − follow it (75 → 80 → 95 lbs)', () async {
    final vm = await open();
    await vm.goToEntry.execute(1);
    await pumpEventQueue();
    expect(vm.entry!.exerciseId, cableCrunch);
    expect(kgToLbs(vm.draft!.weightKg), 75);
    vm.heavier();
    expect(kgToLbs(vm.draft!.weightKg), 80);
    vm.heavier();
    expect(kgToLbs(vm.draft!.weightKg), 95);
    vm.lighter();
    expect(kgToLbs(vm.draft!.weightKg), 80);
  });

  test('RPE: a tap picks it, a second tap removes it', () async {
    final vm = await open();
    vm.toggleRpe(8);
    expect(vm.draft!.rpe, 8);
    vm.toggleRpe(9);
    expect(vm.draft!.rpe, 9);
    vm.toggleRpe(9);
    expect(vm.draft!.rpe, isNull);
  });

  test('E02-REQ-05, 06 the set is written with the pulley ratio; the next one is proposed from it', () async {
    final vm = await open();
    await vm.goToEntry.execute(1);
    await pumpEventQueue();
    clock.advance(const Duration(seconds: 1));
    vm.heavier();
    vm.toggleRpe(8);
    await note(vm);
    final set = await db.select(db.workoutSets).getSingle();
    expect((kgToLbs(set.weightKg), set.pulleyRatio, set.reps, set.rpe), (80, 0.5, 15, 8));
    await skip(vm);
    expect(vm.setNumber, 2);
    expect(kgToLbs(vm.draft!.weightKg), 80);
    expect(vm.draft!.rpe, isNull);
  });

  test('a failed note keeps the set on screen with a message', () async {
    final failing = _FailingNoteRepository(db, catalogue, now: clock.now);
    final vm = await open(repo: failing);
    vm.heavier();
    await vm.noteSet.execute();
    await pumpEventQueue();
    expect(vm.message, Fr.noteError);
    expect(vm.mode, WorkoutMode.toDo);
    expect(vm.draft!.weightKg, 62.5);
    expect(alarm.scheduled, isEmpty);
  });

  group('E02-REQ-10 to 12 rest and beep (AD-10)', () {
    test('a noted set starts the planned rest and schedules the beep at its end', () async {
      final vm = await open();
      final t0 = clock.current;
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.rest);
      expect(alarm.scheduled, [t0.add(const Duration(seconds: 90))]);
      expect(vm.restRemaining, 90);
      clock.advance(const Duration(seconds: 30));
      expect(vm.restRemaining, 60);
      expect(vm.restProgress, closeTo(60 / 90, 1e-9));
    });

    test('+15 s and −15 s move the end and the beep; Passer cancels the beep', () async {
      final vm = await open();
      final t0 = clock.current;
      await note(vm);
      await vm.adjustRest.execute(15);
      await pumpEventQueue();
      expect(alarm.pending, t0.add(const Duration(seconds: 105)));
      await vm.adjustRest.execute(-15);
      await vm.adjustRest.execute(-15);
      await pumpEventQueue();
      expect(alarm.pending, t0.add(const Duration(seconds: 75)));
      expect(vm.restRemaining, 74, reason: '1 s went by after the note');
      await vm.skipRest.execute();
      await pumpEventQueue();
      expect(alarm.pending, isNull);
      expect(alarm.cancels, 1);
      expect(vm.mode, WorkoutMode.toDo);
    });

    test('shortened to now: the beep is cancelled, the set to do shows with « À toi »', () async {
      final vm = await open();
      await note(vm);
      for (var i = 0; i < 7; i++) {
        await vm.adjustRest.execute(-15);
      }
      await pumpEventQueue();
      expect(vm.restRemaining, 0);
      expect(alarm.pending, isNull);
      expect(vm.mode, WorkoutMode.toDo);
      expect(vm.restOver, isTrue);
      expect(vm.setNumber, 2);
    });

    test('a rest that runs out on screen gives way to the set to do', () async {
      final vm = await open();
      await note(vm);
      expect(vm.mode, WorkoutMode.rest);
      expect(vm.restOver, isFalse);
      clock.advance(const Duration(seconds: 90));
      expect(vm.mode, WorkoutMode.toDo);
      expect(vm.restOver, isTrue);
      await note(vm);
      expect(vm.mode, WorkoutMode.rest, reason: 'the next note starts a new rest');
      expect(vm.restOver, isFalse);
    });

    test('E02-REQ-07 Passer and ±15 s are ignored for 700 ms after a note', () async {
      final vm = await open();
      final t0 = clock.current;
      await vm.noteSet.execute();
      await pumpEventQueue();
      await vm.adjustRest.execute(-15);
      await vm.adjustRest.execute(15);
      await vm.skipRest.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.rest);
      expect(alarm.scheduled, [t0.add(const Duration(seconds: 90))]);
      expect(alarm.cancels, 0);
      expect(vm.workout!.restEndsAt, t0.add(const Duration(seconds: 90)));
      clock.advance(const Duration(milliseconds: 701));
      await vm.adjustRest.execute(15);
      await pumpEventQueue();
      expect(alarm.pending, t0.add(const Duration(seconds: 105)));
    });

    test('notifications refused: the rest shows anyway', () async {
      alarm.failing = true;
      final vm = await open();
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.rest);
      expect(vm.restRemaining, 90);
      expect(await db.select(db.workoutSets).get(), hasLength(1));
    });

    test('« Lancer la série » is ignored for 700 ms after a note', () async {
      final vm = await open();
      await vm.noteSet.execute();
      await pumpEventQueue();
      await vm.startSet.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.rest);
      clock.advance(const Duration(milliseconds: 701));
      await vm.startSet.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.toDo);
      expect(alarm.pending, isNull);
    });
  });

  test('E02-REQ-07.1 two taps under 700 ms note one set', () async {
    final vm = await open();
    // Deux taps pendant l'écriture : la commande ignore le second.
    final first = vm.noteSet.execute();
    final second = vm.noteSet.execute();
    await Future.wait([first, second]);
    await pumpEventQueue();
    // Un troisième tap juste après, sur le bouton qui a changé de sens : ignoré par le verrou.
    clock.advance(const Duration(milliseconds: 300));
    await vm.skipRest.execute();
    await pumpEventQueue();
    expect(vm.mode, WorkoutMode.rest);
    await vm.noteSet.execute();
    await pumpEventQueue();
    expect(await db.select(db.workoutSets).get(), hasLength(1));
    clock.advance(const Duration(milliseconds: 800));
    await vm.noteSet.execute();
    await pumpEventQueue();
    expect(await db.select(db.workoutSets).get(), hasLength(2));
  });

  test('E02-REQ-09.1 after the last planned set the next exercise comes, then « Toutes les séries faites »', () async {
    final vm = await open();
    for (var i = 0; i < 3; i++) {
      await note(vm);
      if (i < 2) await skip(vm);
    }
    expect(vm.mode, WorkoutMode.rest);
    expect(vm.entry!.exerciseId, cableCrunch, reason: 'the rest announces the next exercise');
    expect(vm.restedEntry!.exerciseId, bench);
    await skip(vm);
    expect(vm.mode, WorkoutMode.toDo);
    expect(vm.setNumber, 1);
    for (var i = 0; i < 2; i++) {
      await note(vm);
      await skip(vm);
    }
    expect(vm.entry!.exerciseId, pullUp);
    for (var i = 0; i < 4; i++) {
      await note(vm);
      if (vm.mode == WorkoutMode.rest) await skip(vm);
    }
    expect(vm.mode, WorkoutMode.allDone);
    expect(alarm.scheduled, hasLength(8), reason: 'no rest after the last set');
  });

  test('a Tabata comes after the sets; « Passer ce format » passes it', () async {
    final vm = await open(template: fullBodyId);
    for (var i = 0; i < 3; i++) {
      await note(vm);
      await skip(vm);
    }
    expect(vm.mode, WorkoutMode.interval);
    expect(vm.intervalStage, IntervalStage.before);
    expect(vm.entry!.format, ExerciseFormat.tabata);
    await vm.passTimed.execute();
    await pumpEventQueue();
    expect(vm.mode, WorkoutMode.allDone);
  });

  test('E02-REQ-08.1, 08.2 a noted set is corrected, then removed', () async {
    final vm = await open();
    await note(vm);
    final setId = vm.restedEntry!.sets.single.id;
    vm.startCorrection(setId);
    expect(vm.mode, WorkoutMode.correct);
    vm.heavier();
    vm.fewerReps();
    vm.toggleRpe(9);
    await vm.saveCorrection.execute();
    await pumpEventQueue();
    expect(vm.mode, WorkoutMode.rest);
    final set = await db.select(db.workoutSets).getSingle();
    expect((set.weightKg, set.reps, set.rpe), (62.5, 9, 9));

    vm.startCorrection(setId);
    await vm.removeCorrectedSet.execute();
    await pumpEventQueue();
    expect(await db.select(db.workoutSets).get(), isEmpty);
    expect(vm.mode, WorkoutMode.rest);
  });

  test('E02-REQ-21, 23 finish: the summary lists the sets; the beep is cancelled', () async {
    final vm = await open();
    vm.toggleRpe(8);
    await note(vm);
    await vm.finish.execute();
    await pumpEventQueue();
    expect(vm.mode, WorkoutMode.summary);
    expect(vm.summary!.entries.single.sets.single.rpe, 8);
    expect(alarm.pending, isNull);
    expect(okValue(await repository.loadActive()), isNull);
  });

  test('E03-REQ-15.1 finish: the summary gives the next load and reps of each exercise done in sets', () async {
    final vm = await open();
    final bench = vm.entry!;
    for (var i = 0; i < 3; i++) {
      okValue(await repository.noteSet(entryId: bench.id, weightKg: 60, reps: 10));
    }
    await pumpEventQueue();
    await vm.finish.execute();
    await pumpEventQueue();
    expect(vm.mode, WorkoutMode.summary);
    final next = vm.summary!.nextLoads[bench.id]!;
    expect((next.weightKg, next.reps), (62.5, 6), reason: '3 × 10 at the top of 6-10: one step, back to 6');
  });

  test('E03-REQ-02.1 the next Séance proposes the load and reps of the template, then the last set', () async {
    final first = await open();
    for (var i = 0; i < 3; i++) {
      okValue(await repository.noteSet(entryId: first.entry!.id, weightKg: 60, reps: 10));
    }
    await pumpEventQueue();
    await first.finish.execute();
    await pumpEventQueue();
    clock.advance(const Duration(days: 2));

    final vm = await open();
    expect(vm.entry!.exerciseId, bench);
    expect((vm.draft!.weightKg, vm.draft!.reps), (62.5, 6));
    vm.moreReps();
    await note(vm);
    expect((vm.draft!.weightKg, vm.draft!.reps), (62.5, 7), reason: 'set 2 starts from set 1');
  });

  test('E02-REQ-24 abandon: nothing left, the screen hands back to home', () async {
    final vm = await open();
    await note(vm);
    await vm.abandon.execute();
    await pumpEventQueue();
    expect(vm.mode, WorkoutMode.gone);
    expect(alarm.pending, isNull);
    expect(await db.select(db.sessions).get(), isEmpty);
  });

  test('E02-REQ-25 a reopened screen resumes on the set to do', () async {
    final vm = await open();
    await note(vm);
    await skip(vm);
    await note(vm);
    // L'app se ferme ; elle est rouverte plus tard, le repos écoulé : un nouvel écran relit la base.
    clock.advance(const Duration(minutes: 3));
    final reopened = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
    addTearDown(reopened.dispose);
    await pumpEventQueue();
    expect(reopened.mode, WorkoutMode.toDo);
    expect(reopened.restOver, isTrue);
    expect(reopened.entry!.exerciseId, bench);
    expect(reopened.setNumber, 3);
  });

  group('story 2.2 replace and favorite', () {
    const dumbbellBench = 'developpe-couche-avec-halteres';
    ReplaceChoice choice(String id, String name, SwapReason reason) =>
        ReplaceChoice(exerciseId: id, name: name, reason: reason, originName: 'Développé couché avec barre');

    test('Remplacer shows on the set to do of an unfinished exercise in sets, not during the rest', () async {
      final vm = await open(template: fullBodyId);
      expect(vm.canReplace, isTrue);
      await note(vm);
      expect(vm.mode, WorkoutMode.rest);
      expect(vm.canReplace, isFalse);
      await skip(vm);
      expect(vm.canReplace, isTrue);
      await vm.goToEntry.execute(1);
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.interval);
      expect(vm.canReplace, isFalse);
    });

    test('the sheet loads the choices of the exercise to do', () async {
      final vm = await open();
      await vm.loadReplacements.execute();
      final choices = (vm.loadReplacements.result! as Ok<ReplacementChoices?>).value!;
      expect(choices.entryId, vm.entry!.id);
      expect(choices.sameMovement.first.exerciseId, dumbbellBench);
      expect(choices.templateName, 'Haut');
    });

    test('E02-REQ-07 Remplacer and the star are ignored for 700 ms after « Lancer la série »', () async {
      final vm = await open();
      await note(vm);
      await vm.startSet.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.toDo);
      await vm.loadReplacements.execute();
      expect((vm.loadReplacements.result! as Ok<ReplacementChoices?>).value, isNull);
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.entry!.isFavorite, isFalse);
      expect(vm.confirmation, isNull);
      clock.advance(const Duration(seconds: 1));
      await vm.loadReplacements.execute();
      expect((vm.loadReplacements.result! as Ok<ReplacementChoices?>).value, isNotNull);
    });

    test('machine taken: the replacement is the exercise to do, with its own draft and a confirmation', () async {
      final vm = await open();
      vm.heavier();
      await vm.replace.execute(choice(dumbbellBench, 'Développé couché avec haltères', SwapReason.machineTaken));
      await pumpEventQueue();
      expect(vm.confirmation, Fr.replacedForSession('Développé couché avec haltères'));
      expect(vm.entry!.exerciseId, dumbbellBench);
      expect(vm.draft!.weightKg, 30, reason: 'never done: 60 kg at the bar, half per dumbbell');
      expect(vm.draft!.reps, 10);
      expect(vm.setNumber, 1);
      vm.clearConfirmation();
      expect(vm.confirmation, isNull);
      expect(vm.message, isNull);
    });

    test('« je préfère », then back to the original: the confirmations say so', () async {
      final vm = await open();
      await vm.replace.execute(choice(dumbbellBench, 'Développé couché avec haltères', SwapReason.preferred));
      await pumpEventQueue();
      expect(
        vm.confirmation,
        Fr.replacedInTemplate('Développé couché avec haltères', 'Développé couché avec barre', 'Haut'),
      );
      expect(vm.entry!.isKeptInTemplate, isTrue);
      clock.advance(const Duration(seconds: 1));
      await vm.replace.execute(choice(bench, 'Développé couché avec barre', SwapReason.machineTaken));
      await pumpEventQueue();
      expect(vm.confirmation, Fr.replacedBack('Développé couché avec barre'));
      expect(vm.entry!.exerciseId, bench);
      expect(vm.draft!.weightKg, 60);
    });

    test('sets already noted: the replacement comes next with the sets left', () async {
      final vm = await open();
      await note(vm);
      await skip(vm);
      await vm.replace.execute(choice(dumbbellBench, 'Développé couché avec haltères', SwapReason.machineTaken));
      await pumpEventQueue();
      expect(vm.entry!.exerciseId, dumbbellBench);
      expect(vm.entry!.targetSets, 2);
      expect(vm.setNumber, 1);
      expect(vm.workout!.entries.first.sets, hasLength(1));
    });

    test('a cut write keeps the original exercise, with a message', () async {
      final vm = await open();
      repository.beforeCommit = (op) async {
        if (op == 'replaceExercise') throw StateError('disque plein');
      };
      await vm.replace.execute(choice(dumbbellBench, 'Développé couché avec haltères', SwapReason.preferred));
      await pumpEventQueue();
      expect(vm.replace.error, isTrue);
      expect(vm.message, Fr.replaceError);
      expect(vm.confirmation, isNull);
      expect(vm.entry!.exerciseId, bench);
    });

    test('the star: favorite on a program exercise, kept on a replacement, and taken back', () async {
      final vm = await open();
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, Fr.favoriteOn('Développé couché avec barre'));
      expect((vm.entry!.isFavorite, vm.entry!.isKeptInTemplate), (true, false));
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, Fr.favoriteOff('Développé couché avec barre'));
      expect(vm.entry!.isFavorite, isFalse);

      await vm.replace.execute(choice(dumbbellBench, 'Développé couché avec haltères', SwapReason.machineTaken));
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, Fr.favoriteKept('Développé couché avec haltères', 'Haut'));
      expect((vm.entry!.isFavorite, vm.entry!.isKeptInTemplate), (true, true));
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, Fr.favoriteOffNotKept('Développé couché avec haltères', 'Haut'));
      expect((vm.entry!.isFavorite, vm.entry!.isKeptInTemplate), (false, false));
    });
  });

  group('home', () {
    test('launching asks for notifications and shows the running Séance', () async {
      final home = HomeViewModel(
        programRepository: ProgramRepository(db, catalogue),
        settingsRepository: SettingsRepository(db),
        workoutRepository: repository,
        weekRepository: WeekRepository(db, catalogue, now: clock.now),
        explanationRepository: ExplanationRepository(db),
        restAlarm: alarm,
      );
      addTearDown(home.dispose);
      await pumpEventQueue();
      expect(home.activeWorkout, isNull);
      await home.launch.execute(upperId);
      await pumpEventQueue();
      expect(home.launch.completed, isTrue);
      expect(alarm.permissionRequests, 1);
      expect(home.activeWorkout!.name, 'Haut');
    });

    test('an empty template is refused with its message', () async {
      final home = HomeViewModel(
        programRepository: ProgramRepository(db, catalogue),
        settingsRepository: SettingsRepository(db),
        workoutRepository: repository,
        weekRepository: WeekRepository(db, catalogue, now: clock.now),
        explanationRepository: ExplanationRepository(db),
        restAlarm: alarm,
      );
      addTearDown(home.dispose);
      await home.launch.execute(emptyId);
      expect(home.launch.error, isTrue);
      expect(home.message, Fr.launchEmptyTemplate);
      expect(alarm.permissionRequests, 0);
    });
  });

  group('story 7.1 EMOM and Tabata (E07)', () {
    setUp(() => seedFormats(db));

    /// Une seconde du ticker, et la relecture de la base qui suit.
    Future<void> tick(WorkoutViewModel vm, [Duration by = const Duration(seconds: 1)]) async {
      clock.advance(by);
      await vm.tickNow();
      await pumpEventQueue();
    }

    test('before the clock: interval mode, the planned load and the reps per round', () async {
      final vm = await open(template: formatsId);
      expect(vm.mode, WorkoutMode.interval);
      expect(vm.intervalStage, IntervalStage.before);
      expect((vm.draft!.weightKg, vm.draft!.reps), (20, 5));
      expect(vm.intervalState, isNull);
    });

    test(
      'E07-REQ-06.1, 07.1 Tabata 8 × 20/10: anchored clock, a beep at each end of effort and rest and at the end',
      () async {
        final vm = await open(template: fullBodyId);
        await vm.goToEntry.execute(1);
        await pumpEventQueue();
        clock.advance(const Duration(seconds: 1));
        expect(vm.entry!.format, ExerciseFormat.tabata);
        final start = clock.current;
        await vm.startClock.execute();
        await pumpEventQueue();
        expect(vm.intervalStage, IntervalStage.running);
        expect(alarm.pendingBeeps, hasLength(15));
        expect(alarm.pendingBeeps.first.at, start.add(const Duration(seconds: 20)));
        expect(alarm.pendingBeeps.first.title, Fr.restPhase);
        expect(alarm.pendingBeeps[1].title, Fr.effortPhase);
        expect(
          (alarm.pendingBeeps.last.at, alarm.pendingBeeps.last.title),
          (start.add(const Duration(seconds: 230)), Fr.clockOverTitle),
        );
        clock.current = start.add(const Duration(seconds: 47));
        final st = vm.intervalState!;
        expect((st.round, st.phase, st.secondsLeft), (2, IntervalPhase.effort, 3));
      },
    );

    test('E07-REQ-07.1 notifications refused: the clock shows anyway', () async {
      alarm.failing = true;
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      expect(vm.startClock.completed, isTrue);
      expect(vm.intervalStage, IntervalStage.running);
      expect(vm.intervalState!.round, 1);
      expect(vm.message, isNull);
    });

    test(
      'E07-REQ-08.1, 09.1 EMOM 10 × 5 reps at 20 kg: rounds noted alone; round 3 corrected to 4 leaves the rest',
      () async {
        final vm = await open(template: formatsId);
        await vm.startClock.execute();
        await pumpEventQueue();
        final start = clock.current;
        await tick(vm, const Duration(seconds: 59));
        expect(vm.entry!.sets, isEmpty);
        await tick(vm);
        expect(vm.entry!.sets, hasLength(1));
        clock.current = start.add(const Duration(seconds: 185));
        await tick(vm, Duration.zero);
        expect(vm.entry!.sets.map((s) => (s.weightKg, s.reps)), [(20.0, 5), (20.0, 5), (20.0, 5)]);

        vm.startCorrection(vm.entry!.sets[2].id);
        expect(vm.mode, WorkoutMode.correct);
        expect(vm.canRemoveCorrectedSet, isFalse, reason: 'it would be noted again at the next second');
        vm.fewerReps();
        await vm.saveCorrection.execute();
        await pumpEventQueue();
        expect(vm.mode, WorkoutMode.interval);
        expect(vm.draft!.reps, 5, reason: 'the draft does not follow the corrected round');

        clock.current = start.add(const Duration(seconds: 600));
        await tick(vm, Duration.zero);
        expect(vm.entry!.sets.map((s) => s.reps), [5, 5, 4, 5, 5, 5, 5, 5, 5, 5]);
        expect(vm.workout!.clockEndsAt, isNull);
        expect(vm.intervalStage, IntervalStage.after);
      },
    );

    test('the reps set during the clock go to the next rounds', () async {
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      await tick(vm, const Duration(seconds: 60));
      vm.moreReps();
      vm.heavier();
      await tick(vm, const Duration(seconds: 60));
      expect(vm.entry!.sets.map((s) => (s.weightKg, s.reps)), [(20.0, 5), (22.5, 6)]);
    });

    test('E07-REQ-08.1 a failed round write: message, written at the next tick', () async {
      final failing = _FailingRoundsRepository(db, catalogue, now: clock.now);
      final vm = await open(template: formatsId, repo: failing);
      await vm.startClock.execute();
      await pumpEventQueue();
      failing.failing = true;
      await tick(vm, const Duration(seconds: 61));
      expect(vm.message, Fr.roundsError);
      expect(vm.entry!.sets, isEmpty);
      failing.failing = false;
      await tick(vm);
      expect(vm.entry!.sets, hasLength(1));
      expect(vm.message, isNull);
    });

    test('INV-3 the finished rounds cannot be written: neither stop nor finish drops them', () async {
      final failing = _FailingRoundsRepository(db, catalogue, now: clock.now);
      final vm = await open(template: formatsId, repo: failing);
      await vm.startClock.execute();
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 130));
      failing.failing = true;
      await vm.stopClock.execute();
      expect((vm.stopClock.error, vm.message), (true, Fr.roundsError));
      await vm.finish.execute();
      await pumpEventQueue();
      expect((vm.finish.error, vm.message, vm.summary), (true, Fr.roundsError, null));
      expect((vm.intervalStage, vm.workout!.clockEntryId), (IntervalStage.running, vm.entry!.id));
      failing.failing = false;
      await vm.stopClock.execute();
      await pumpEventQueue();
      expect((vm.entry!.sets.length, vm.intervalStage), (2, IntervalStage.after));
    });

    test('last set noted while a Tabata still runs: the screen goes to the clock, then to the end', () async {
      // Superset (1 tour) puis Tabata, sans rien après.
      await seedSuperset(db, sets: {bench: 1, row: 1});
      await (db.update(db.templateItems)..where((i) => i.id.equals('s2'))).write(
        const TemplateItemsCompanion(format: Value(ExerciseFormat.tabata), rounds: Value(8)),
      );
      final vm = await open(template: supersetId);
      await vm.openEntry.execute(vm.workout!.entries[2].id);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await vm.startClock.execute();
      await pumpEventQueue();
      await tick(vm, const Duration(seconds: 25));
      await vm.openEntry.execute(vm.workout!.entries[0].id);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await note(vm);
      await note(vm);
      expect((vm.mode, vm.intervalStage), (WorkoutMode.interval, IntervalStage.running));
      await tick(vm, const Duration(seconds: 230));
      expect(vm.workout!.entries[2].sets, hasLength(8));
      expect(vm.mode, WorkoutMode.allDone);
    });

    test('a real clock with microseconds: the beeps are scheduled once', () async {
      clock.current = DateTime(2026, 12, 21, 18, 30, 0, 123, 456);
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      await tick(vm, const Duration(seconds: 61));
      vm.moreReps();
      await pumpEventQueue();
      expect(alarm.scheduledBeeps, hasLength(1));
    });

    test('E07-REQ-10.1 stop during round 6: 5 rounds kept, clock cleared, beeps cancelled; relaunch refused', () async {
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      final start = clock.current;
      await tick(vm, const Duration(seconds: 60));
      // App en arrière-plan : aucun tick entre la minute 1 et la minute 5.
      clock.current = start.add(const Duration(seconds: 330));
      expect(vm.intervalState!.round, 6);
      expect(alarm.pendingBeeps, isNotEmpty);
      await vm.stopClock.execute();
      await pumpEventQueue();
      expect(vm.entry!.sets, hasLength(5));
      expect((vm.workout!.clockEntryId, vm.workout!.clockEndsAt), (null, null));
      expect(alarm.pendingBeeps, isEmpty);
      expect(vm.intervalStage, IntervalStage.after);
      clock.advance(const Duration(seconds: 1));
      await vm.startClock.execute();
      expect(vm.message, Fr.saveError);
      expect(vm.workout!.clockEndsAt, isNull);
    });

    test('E07-REQ-29.1 app killed in round 4 (EMOM 60 s), reopened 50 s later: round 4 noted, round 5 shown, '
        'beeps rescheduled from now', () async {
      okValue(await repository.launch(formatsId));
      final first = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      await pumpEventQueue();
      await first.startClock.execute();
      await pumpEventQueue();
      final start = clock.current;
      await first.tickNow();
      clock.current = start.add(const Duration(seconds: 200));
      await first.tickNow();
      await pumpEventQueue();
      expect(first.entry!.sets, hasLength(3));
      first.dispose();

      clock.current = start.add(const Duration(seconds: 250));
      final vm = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      addTearDown(vm.dispose);
      await pumpEventQueue();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.interval);
      expect(vm.entry!.sets, hasLength(4));
      final st = vm.intervalState!;
      expect((st.round, st.secondsLeft), (5, 50));
      expect(alarm.pendingBeeps.map((b) => b.at), [for (var m = 5; m <= 10; m++) start.add(Duration(seconds: 60 * m))]);
    });

    test(
      'E07-REQ-08.1, 29.1 app killed before the first round: the rounds take the load and reps that were set',
      () async {
        okValue(await repository.launch(formatsId));
        final first = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
        await pumpEventQueue();
        first.heavier();
        await first.startClock.execute();
        await pumpEventQueue();
        first.moreReps();
        await pumpEventQueue();
        first.dispose();

        clock.advance(const Duration(seconds: 130));
        final vm = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
        addTearDown(vm.dispose);
        await pumpEventQueue();
        expect(vm.entry!.sets.map((s) => (s.weightKg, s.reps)), [(22.5, 6), (22.5, 6)]);
        expect((vm.draft!.weightKg, vm.draft!.reps), (22.5, 6));
      },
    );

    test('finishing the Séance while the clock runs keeps the rounds done so far', () async {
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      // App en arrière-plan : aucun tick depuis le lancement.
      clock.advance(const Duration(seconds: 200));
      await vm.finish.execute();
      expect(vm.summary!.entries.single.sets, hasLength(3));
      expect(alarm.pendingBeeps, isEmpty);
    });

    /// Remplace l'exercice qui suit le superset par un Tabata 8 × 20/10, suivi de tractions en séries.
    Future<WorkoutViewModel> openSupersetThenTabata() async {
      await seedSuperset(db, sets: {bench: 1, row: 1});
      await (db.update(db.templateItems)..where((i) => i.id.equals('s2'))).write(
        const TemplateItemsCompanion(format: Value(ExerciseFormat.tabata), rounds: Value(8)),
      );
      final last = await (db.select(db.templateItems)..where((i) => i.id.equals('u3'))).getSingle();
      await db.into(db.templateItems).insert(last.copyWith(id: 's3', templateId: supersetId, position: 3));
      return open(template: supersetId);
    }

    test('superset, then its rest, then the Tabata, then sets: each follows the other', () async {
      final vm = await openSupersetThenTabata();
      await note(vm);
      expect((vm.mode, vm.entry!.exerciseId), (WorkoutMode.toDo, row));
      final at = clock.current;
      await note(vm);
      // Le repos du superset se lance avant le Tabata.
      expect((vm.mode, vm.entry!.format), (WorkoutMode.rest, ExerciseFormat.tabata));
      expect(alarm.pending, at.add(const Duration(seconds: 90)));
      expect(vm.superset, isNull);
      expect(vm.roundTiles, isEmpty);
      await skip(vm);
      expect((vm.mode, vm.intervalStage), (WorkoutMode.interval, IntervalStage.before));
      await vm.startClock.execute();
      await pumpEventQueue();
      expect((alarm.pending, vm.workout!.restEndsAt), (null, null));
      await tick(vm, const Duration(seconds: 230));
      expect((vm.intervalStage, vm.entry!.sets.length), (IntervalStage.after, 8));
      await vm.passTimed.execute();
      await pumpEventQueue();
      expect((vm.mode, vm.entry!.exerciseId, vm.entry!.format), (WorkoutMode.toDo, pullUp, ExerciseFormat.series));
      clock.advance(const Duration(seconds: 1));
      await note(vm);
      expect(vm.mode, WorkoutMode.rest);
    });

    test('Tabata first, then the superset: Suivant goes back to it and its chaining is kept', () async {
      final vm = await openSupersetThenTabata();
      await vm.openEntry.execute(vm.workout!.entries[2].id);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await vm.startClock.execute();
      await pumpEventQueue();
      await tick(vm, const Duration(seconds: 230));
      await vm.openEntry.execute(vm.workout!.entries[0].id);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await note(vm);
      expect((vm.mode, vm.entry!.exerciseId), (WorkoutMode.toDo, row));
      expect(vm.superset!.next, isA<ExerciseNext>().having((n) => n.entry.format, 'format', ExerciseFormat.series));
      await note(vm);
      // Le Tabata déjà fait n'est pas reproposé.
      expect((vm.mode, vm.entry!.exerciseId, vm.entry!.format), (WorkoutMode.rest, pullUp, ExerciseFormat.series));
    });

    test('ending a rest does not cancel the beeps of a running clock', () async {
      final vm = await open(template: fullBodyId);
      await vm.goToEntry.execute(1);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await vm.startClock.execute();
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await vm.goToEntry.execute(-1);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await note(vm);
      expect(vm.mode, WorkoutMode.rest);
      await skip(vm);
      expect(alarm.pendingBeeps, isNotEmpty);
      expect(vm.workout!.clockEndsAt, isNotNull);
    });

    test('E07-REQ-11.1 Tabata épaules: the move of each round, then the next one', () async {
      final vm = await open(template: formatsId);
      await vm.goToEntry.execute(1);
      await pumpEventQueue();
      final tabata = vm.entry!;
      expect(tabata.moves, hasLength(10));
      expect(tabata.moveOf(1), shoulderMoves.first);
      expect(tabata.moveOf(2), shoulderMoves[1]);
      expect((vm.draft!.weightKg, vm.draft!.reps), (5, 12));
    });

    test('an AMRAP and a circuit in AMRAP keep « format à venir »', () async {
      final vm = await open(template: formatsId);
      await vm.goToEntry.execute(2);
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.timed);
      clock.advance(const Duration(seconds: 1));
      await vm.goToEntry.execute(1);
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.timed);
      expect(vm.entry!.format, ExerciseFormat.amrap);
    });

    test('the summary gives the reps per round of next time', () async {
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      await tick(vm, const Duration(seconds: 600));
      await vm.finish.execute();
      final entryId = vm.summary!.entries.single.id;
      expect(vm.summary!.nextRoundReps, {entryId: 6});
    });
  });

  group('E07 story 3 superset', () {
    Future<WorkoutViewModel> openSuperset({Map<String, int> sets = const {bench: 3, row: 3}}) async {
      await seedSuperset(db, sets: sets);
      return open(template: supersetId);
    }

    List<RoundTileState> states(WorkoutViewModel vm) => [for (final t in vm.roundTiles) t.state];

    test('15.1, 15.2 no rest and no bip between the two; one bip after the row', () async {
      final vm = await openSuperset();
      await note(vm);
      expect((vm.mode, vm.entry!.exerciseId), (WorkoutMode.toDo, row));
      expect(alarm.scheduled, isEmpty);
      final at = clock.current;
      await note(vm);
      expect((vm.mode, vm.entry!.exerciseId), (WorkoutMode.rest, bench));
      expect(alarm.scheduled, [at.add(const Duration(seconds: 90))]);
    });

    test('16.1 the band: now, done, upcoming with its load, finished', () async {
      final vm = await openSuperset(sets: {bench: 2, row: 1});
      expect(states(vm), [RoundTileState.now, RoundTileState.upcoming]);
      expect(vm.roundTiles.last.weightKg, closeTo(40, 2));
      vm.heavier();
      expect(vm.roundTiles.first.weightKg, vm.draft!.weightKg);
      await note(vm);
      expect(states(vm), [RoundTileState.done, RoundTileState.now]);
      expect(vm.roundTiles.first.weightKg, vm.workout!.entries.first.lastSet!.weightKg);
      await note(vm);
      expect(states(vm), [RoundTileState.upcoming, RoundTileState.finished]);
    });

    test('16.2 what follows: row, rest and next round, then the next exercise', () async {
      final vm = await openSuperset(sets: {bench: 2, row: 2});
      expect(vm.superset!.next, isA<ChainNext>().having((n) => n.entry.exerciseId, 'exercise', row));
      await note(vm);
      expect(vm.superset!.next, isA<RoundNext>().having((n) => (n.restSeconds, n.round), 'rest, round', (90, 2)));
      await note(vm);
      await skip(vm);
      await note(vm);
      expect(vm.superset!.isLastRound, isTrue);
      expect(
        vm.superset!.next,
        isA<ExerciseNext>().having((n) => (n.restSeconds, n.entry.exerciseId), 'rest, exercise', (90, pullUp)),
      );
      await note(vm);
      expect((vm.entry!.exerciseId, vm.superset), (pullUp, null));
    });

    test('E02-REQ-07 a second tap right after the last set of the round does not move the cursor', () async {
      final vm = await openSuperset();
      await note(vm);
      await vm.noteSet.execute();
      await pumpEventQueue();
      await vm.openEntry.execute(vm.roundTiles.last.entry.id);
      await pumpEventQueue();
      expect(vm.entry!.exerciseId, bench);
    });

    test('a tile opens its exercise', () async {
      final vm = await openSuperset();
      await vm.openEntry.execute(vm.roundTiles.last.entry.id);
      await pumpEventQueue();
      expect(vm.entry!.exerciseId, row);
    });
  });
}
