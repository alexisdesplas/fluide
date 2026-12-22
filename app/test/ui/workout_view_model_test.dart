// ViewModel de séance : charge proposée et pas du matériel, bip programmé, ±15 s, Passer, enchaînement,
// double tap, correction, fin et abandon ; remplacer et favori (story 2.2).

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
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

  test('a timed format shows « format à venir », Suivant passes it', () async {
    final vm = await open(template: fullBodyId);
    for (var i = 0; i < 3; i++) {
      await note(vm);
      await skip(vm);
    }
    expect(vm.mode, WorkoutMode.timed);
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
      expect(vm.mode, WorkoutMode.timed);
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
        restAlarm: alarm,
      );
      addTearDown(home.dispose);
      await home.launch.execute(emptyId);
      expect(home.launch.error, isTrue);
      expect(home.message, Fr.launchEmptyTemplate);
      expect(alarm.permissionRequests, 0);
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
