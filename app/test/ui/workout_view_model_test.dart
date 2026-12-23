// ViewModel de séance : charge proposée et pas du matériel, bip programmé, ±15 s, Passer, enchaînement,
// double tap, correction, fin et abandon ; remplacer et favori (story 2.2) ; EMOM et Tabata (story 7.1) ;
// AMRAP et formats déjà menés (story 7.2).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/home/home_view_model.dart';
import 'package:fluide/ui/workout/workout_view_model.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/block_review_fixtures.dart';
import '../fixtures/fakes.dart';
import '../fixtures/place_fixtures.dart';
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

/// Dépôt dont l'enregistrement de la séance échoue.
class _FailingFinishRepository extends WorkoutRepository {
  _FailingFinishRepository(super.db, super.catalogue, {super.now});

  @override
  Future<Result<FinishedWorkout>> finish() async => Result.error(StateError('disque plein'));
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

/// Dépôt dont les écritures d'un AMRAP échouent tant que [failing] est vrai.
class _FailingAmrapRepository extends WorkoutRepository {
  _FailingAmrapRepository(super.db, super.catalogue, {super.now});
  bool failing = false;

  @override
  Future<Result<bool>> noteAmrapSet(String entryId, {required double weightKg, required int reps}) => failing
      ? Future.value(Result.error(StateError('disque plein')))
      : super.noteAmrapSet(entryId, weightKg: weightKg, reps: reps);

  @override
  Future<Result<void>> closeEndedAmrap() =>
      failing ? Future.value(Result.error(StateError('disque plein'))) : super.closeEndedAmrap();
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

  test('E02-REQ-44.2 preparing: ignored during the 700 ms lock, left without keeping changes nothing', () async {
    final vm = await open();
    await vm.noteSet.execute();
    await pumpEventQueue();
    vm.startPreparing();
    expect(vm.mode, WorkoutMode.rest, reason: 'the row falls under the finger right after « Set done »');
    clock.advance(const Duration(seconds: 1));
    vm.startPreparing();
    expect(vm.mode, WorkoutMode.prepare);
    vm.heavier();
    vm.moreReps();
    expect((vm.preparing!.weightKg, vm.preparing!.reps), (62.5, 11));
    expect((vm.draft!.weightKg, vm.draft!.reps), (60, 10));
    vm.cancelPreparing();
    expect(vm.mode, WorkoutMode.rest);
    expect((vm.draft!.weightKg, vm.draft!.reps), (60, 10));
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
    expect(vm.message, En.noteError);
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
      // La seconde qui change l'écran, puis son verrou.
      await vm.tickNow();
      clock.advance(const Duration(seconds: 1));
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

    test('E02-REQ-57.2 app relaunched during a rest: the alarm gets its end back, on the first read only', () async {
      final vm = await open();
      await vm.noteSet.execute();
      await pumpEventQueue();
      final endsAt = vm.workout!.restEndsAt!;
      clock.advance(const Duration(seconds: 87));
      final relaunched = FakeRestAlarm();
      final again = WorkoutViewModel(workoutRepository: repository, restAlarm: relaunched, now: clock.now);
      addTearDown(again.dispose);
      await pumpEventQueue();
      expect(relaunched.scheduled, [endsAt]);
      await again.goToEntry.execute(1);
      await pumpEventQueue();
      expect(relaunched.scheduled, hasLength(1));

      clock.advance(const Duration(seconds: 3));
      final late = FakeRestAlarm();
      final after = WorkoutViewModel(workoutRepository: repository, restAlarm: late, now: clock.now);
      addTearDown(after.dispose);
      await pumpEventQueue();
      expect(late.scheduled, isEmpty, reason: 'the rest is over');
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

  test('E08-REQ-04.2 rest over, last set noted: « Toutes les séries faites », without « À toi »', () async {
    await (db.delete(db.templateItems)..where((i) => i.id.isIn(['u2', 'u3']))).go();
    final vm = await open();
    await note(vm);
    clock.advance(const Duration(seconds: 120));
    await note(vm);
    clock.advance(const Duration(seconds: 120));
    expect(vm.restOver, isTrue);
    await note(vm);
    expect(vm.mode, WorkoutMode.allDone);
    expect(vm.restOver, isFalse);
  });

  test(
    'E08-REQ-04.2 rest over, then the last incomplete exercise is left: no « À toi » on a finished Séance',
    () async {
      await (db.delete(db.templateItems)..where((i) => i.id.isIn(['u2', 'u3']))).go();
      final vm = await open();
      for (var i = 0; i < 3; i++) {
        await note(vm);
        clock.advance(const Duration(seconds: 120));
      }
      // Un repos resté en base d'une version d'avant.
      okValue(await repository.startRest(90));
      clock.advance(const Duration(seconds: 91));
      await pumpEventQueue();
      expect((vm.mode, vm.restOver), (WorkoutMode.allDone, false));
    },
  );

  group('story 2.2 replace and favorite', () {
    const dumbbellBench = 'developpe-couche-avec-halteres';
    ReplaceChoice choice(String id, String name, SwapReason reason) =>
        ReplaceChoice(exerciseId: id, name: name, reason: reason, originName: 'Barbell bench press');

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
      await vm.replace.execute(choice(dumbbellBench, 'Dumbbell bench press', SwapReason.machineTaken));
      await pumpEventQueue();
      expect(vm.confirmation, En.replacedForSession('Dumbbell bench press'));
      expect(vm.entry!.exerciseId, dumbbellBench);
      expect(vm.draft!.weightKg, 30, reason: 'never done: 60 kg at the bar, half per dumbbell');
      expect(vm.draft!.reps, 10);
      expect(vm.setNumber, 1);
      vm.clearConfirmation();
      expect(vm.confirmation, isNull);
      expect(vm.message, isNull);
    });

    test('INV-1 an exercise added from another workout: the names are of the template it changes', () async {
      final program = okValue<ProgramOverview?>(await ProgramRepository(db, catalogue).loadActiveProgram())!;
      final upper = program.templates.firstWhere((t) => t.id == upperId);
      final full = program.templates.firstWhere((t) => t.id == fullBodyId);
      final added = full.items.first.withSets(2, isAdded: true);
      okValue(
        await repository.launch(
          upperId,
          adapted: TemplateOverview(id: upperId, name: upper.name, weekdays: const [], items: [added, upper.items[1]]),
        ),
      );
      final vm = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      addTearDown(vm.dispose);
      await pumpEventQueue();
      expect(vm.workout!.entries.map((e) => e.originTemplateName), ['Full body', null]);
      await vm.loadReplacements.execute();
      expect((vm.loadReplacements.result! as Ok<ReplacementChoices?>).value!.templateName, 'Full body');
      await vm.replace.execute(choice(dumbbellBench, 'Dumbbell bench press', SwapReason.preferred));
      await pumpEventQueue();
      expect(vm.confirmation, En.replacedInTemplate('Dumbbell bench press', 'Barbell bench press', 'Full body'));
      okValue(await repository.finish());
      final items = await db.select(db.templateItems).get();
      expect(
        (items.firstWhere((i) => i.id == added.id).exerciseId, items.firstWhere((i) => i.id == 'u1').exerciseId),
        (dumbbellBench, bench),
      );
    });

    test('« je préfère », then back to the original: the confirmations say so', () async {
      final vm = await open();
      await vm.replace.execute(choice(dumbbellBench, 'Dumbbell bench press', SwapReason.preferred));
      await pumpEventQueue();
      expect(vm.confirmation, En.replacedInTemplate('Dumbbell bench press', 'Barbell bench press', 'Haut'));
      expect(vm.entry!.isKeptInTemplate, isTrue);
      clock.advance(const Duration(seconds: 1));
      await vm.replace.execute(choice(bench, 'Barbell bench press', SwapReason.machineTaken));
      await pumpEventQueue();
      expect(vm.confirmation, En.replacedBack('Barbell bench press'));
      expect(vm.entry!.exerciseId, bench);
      expect(vm.draft!.weightKg, 60);
    });

    test(
      'E08-REQ-03.2 X preferred, Y machine taken, X again: « Retour à X »; the star taken back is not a no',
      () async {
        const smithBench = 'developpe-couche-a-la-smith-machine';
        const x = 'Dumbbell bench press', y = 'Développé couché à la Smith machine';
        final vm = await open();
        Future<void> replace(String id, String name, SwapReason reason) async {
          await vm.replace.execute(choice(id, name, reason));
          await pumpEventQueue();
          clock.advance(const Duration(seconds: 1));
        }

        await replace(dumbbellBench, x, SwapReason.preferred);
        await replace(smithBench, y, SwapReason.machineTaken);
        expect(vm.confirmation, En.replacedForSession(y));
        await vm.toggleFavorite.execute();
        await pumpEventQueue();
        expect(vm.confirmation, En.favoriteKept(vm.entry!.name, 'Haut'));
        await vm.toggleFavorite.execute();
        await pumpEventQueue();
        expect(vm.confirmation, En.favoriteOff(vm.entry!.name), reason: 'Haut ne garde pas son exercice : X l\'attend');
        await replace(dumbbellBench, x, SwapReason.machineTaken);
        expect(vm.confirmation, En.replacedBack(x));
        expect(vm.entry!.isKeptInTemplate, isTrue);
        await replace(bench, 'Barbell bench press', SwapReason.machineTaken);
        expect(vm.confirmation, En.replacedBack('Barbell bench press'));
        await vm.toggleFavorite.execute();
        await pumpEventQueue();
        expect(vm.confirmation, En.favoriteOn('Barbell bench press'));
      },
    );

    test('sets already noted: the replacement comes next with the sets left', () async {
      final vm = await open();
      await note(vm);
      await skip(vm);
      await vm.replace.execute(choice(dumbbellBench, 'Dumbbell bench press', SwapReason.machineTaken));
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
      await vm.replace.execute(choice(dumbbellBench, 'Dumbbell bench press', SwapReason.preferred));
      await pumpEventQueue();
      expect(vm.replace.error, isTrue);
      expect(vm.message, En.replaceError);
      expect(vm.confirmation, isNull);
      expect(vm.entry!.exerciseId, bench);
    });

    test('the star: favorite on a program exercise, kept on a replacement, and taken back', () async {
      final vm = await open();
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, En.favoriteOn('Barbell bench press'));
      expect((vm.entry!.isFavorite, vm.entry!.isKeptInTemplate), (true, false));
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, En.favoriteOff('Barbell bench press'));
      expect(vm.entry!.isFavorite, isFalse);

      await vm.replace.execute(choice(dumbbellBench, 'Dumbbell bench press', SwapReason.machineTaken));
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, En.favoriteKept('Dumbbell bench press', 'Haut'));
      expect((vm.entry!.isFavorite, vm.entry!.isKeptInTemplate), (true, true));
      await vm.toggleFavorite.execute();
      await pumpEventQueue();
      expect(vm.confirmation, En.favoriteOffNotKept('Dumbbell bench press', 'Haut'));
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
        blockRepository: BlockRepository(db, catalogue, now: clock.now),
        blockReviewRepository: reviewRepository(db, catalogue, now: clock.now),
        explanationRepository: ExplanationRepository(db),
        placesRepository: PlacesRepository(db, now: clock.now),
        adaptationRepository: placeAdaptations(db, catalogue, clock.now),
        sessionPlanRepository: sessionPlans(db, catalogue, clock.now),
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
        blockRepository: BlockRepository(db, catalogue, now: clock.now),
        blockReviewRepository: reviewRepository(db, catalogue, now: clock.now),
        explanationRepository: ExplanationRepository(db),
        placesRepository: PlacesRepository(db, now: clock.now),
        adaptationRepository: placeAdaptations(db, catalogue, clock.now),
        sessionPlanRepository: sessionPlans(db, catalogue, clock.now),
        restAlarm: alarm,
      );
      addTearDown(home.dispose);
      await pumpEventQueue();
      await home.launch.execute(emptyId);
      expect(home.launch.error, isTrue);
      expect(home.message, En.launchEmptyTemplate);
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
        expect(alarm.pendingBeeps.first.title, En.restPhase);
        expect(alarm.pendingBeeps[1].title, En.effortPhase);
        expect(
          (alarm.pendingBeeps.last.at, alarm.pendingBeeps.last.title),
          (start.add(const Duration(seconds: 230)), En.clockOverTitle),
        );
        expect(alarm.pendingBeeps.map((b) => b.isEnd), [...List.filled(14, false), true], reason: 'E02-REQ-56.1');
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
      expect(vm.message, En.roundsError);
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
      expect((vm.stopClock.error, vm.message), (true, En.roundsError));
      await vm.finish.execute();
      await pumpEventQueue();
      expect((vm.finish.error, vm.message, vm.summary), (true, En.roundsError, null));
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

    test('app relaunched during an EMOM: the last beep left is still the end', () async {
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 200));
      final relaunched = FakeRestAlarm();
      final again = WorkoutViewModel(workoutRepository: repository, restAlarm: relaunched, now: clock.now);
      addTearDown(again.dispose);
      await pumpEventQueue();
      expect(relaunched.pendingBeeps.where((b) => b.isEnd), [relaunched.pendingBeeps.last]);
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
      expect(vm.message, En.saveError);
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
      clock.advance(const Duration(seconds: 1));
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
      clock.advance(const Duration(seconds: 1));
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

  group('story 7.2 AMRAP (E07-REQ-12 to 14, 20, 30)', () {
    Future<WorkoutViewModel> openAmrap({WorkoutRepository? repo}) async {
      await seedAmrap(db);
      return open(template: amrapId, repo: repo);
    }

    Future<void> tick(WorkoutViewModel vm, [Duration by = const Duration(seconds: 1)]) async {
      clock.advance(by);
      await vm.tickNow();
      await pumpEventQueue();
    }

    Future<DateTime> start(WorkoutViewModel vm) async {
      await vm.startClock.execute();
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      return vm.workout!.clockEndsAt!;
    }

    String setCounts(WorkoutViewModel vm) => vm.workout!.entries.take(3).map((e) => e.sets.length).join(' ');

    test(
      'before the clock: 12 min for 9 sets, each exercise with its load, the arrows step over the circuit',
      () async {
        final vm = await openAmrap();
        expect((vm.mode, vm.intervalStage), (WorkoutMode.amrap, IntervalStage.before));
        expect((vm.amrapRemaining, vm.amrapProgress), (12 * 60, 1));
        expect(vm.amrapTiles.map((t) => (t.entry.exerciseId, t.weightKg, t.reps)), [
          for (final id in amrapCircuit) (id, 16.0, 10),
        ]);
        expect((vm.hasPrevious, vm.hasNext), (false, true));
        await vm.goToEntry.execute(1);
        await pumpEventQueue();
        expect((vm.mode, vm.entry!.exerciseId), (WorkoutMode.toDo, pullUp));
        clock.advance(const Duration(seconds: 1));
        await vm.goToEntry.execute(-1);
        await pumpEventQueue();
        expect(vm.entry!.exerciseId, kettlebellPress, reason: 'back to the first exercise of the circuit');
      },
    );

    test(
      'E07-REQ-12.1, 13.2 the clock: one beep at the end time, each exercise done leads to the next, no rest',
      () async {
        final vm = await openAmrap();
        final at = clock.current;
        final endsAt = await start(vm);
        expect(endsAt, at.add(const Duration(minutes: 12)));
        expect(alarm.pendingBeeps.map((b) => (b.at, b.title, b.isEnd)), [(endsAt, En.amrapOverTitle, true)]);
        expect((vm.intervalStage, vm.amrapRemaining), (IntervalStage.running, 719));
        final seen = <String?>[];
        for (var i = 0; i < 4; i++) {
          seen.add(vm.entry!.exerciseId);
          await note(vm);
          expect(vm.mode, WorkoutMode.amrap);
        }
        expect(seen, [...amrapCircuit, kettlebellPress]);
        expect(
          (vm.amrap!.roundsDone, vm.amrap!.current.exerciseId, vm.amrap!.next.exerciseId),
          (1, kettlebellRow, kettlebellLunge),
        );
        expect(vm.amrapTiles.map((t) => t.state), [RoundTileState.done, RoundTileState.now, RoundTileState.upcoming]);
        expect(alarm.scheduled, isEmpty, reason: 'no rest');
        expect(alarm.scheduledBeeps, hasLength(1));
      },
    );

    test('E02-REQ-07.1 a double tap notes one exercise', () async {
      final vm = await openAmrap();
      await start(vm);
      await vm.noteSet.execute();
      await pumpEventQueue();
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(setCounts(vm), '1 0 0');
    });

    test('the load of each exercise: set before the clock, changed during it, kept for its next rounds', () async {
      final vm = await openAmrap();
      vm.heavier();
      final press = vm.draft!.weightKg;
      await vm.openEntry.execute(vm.workout!.entries[1].id);
      await pumpEventQueue();
      vm.moreReps();
      clock.advance(const Duration(seconds: 1));
      await start(vm);
      expect(vm.entry!.exerciseId, kettlebellPress, reason: 'the circuit always starts on its first exercise');
      await note(vm);
      vm.moreReps();
      await note(vm);
      await note(vm);
      await note(vm);
      final entries = vm.workout!.entries;
      expect(press, greaterThan(16));
      expect(entries[0].sets.map((s) => (s.weightKg, s.reps)), [(press, 10), (press, 10)]);
      expect(entries[1].sets.map((s) => (s.weightKg, s.reps)), [(16.0, 12)]);
      expect(vm.draft!.reps, 12);
    });

    test('E07-REQ-13.1, 13.2 time over in the middle of the 6th round: 5 rounds kept, circuit stopped', () async {
      final vm = await openAmrap();
      final endsAt = await start(vm);
      for (var i = 0; i < 16; i++) {
        await note(vm);
      }
      expect(setCounts(vm), '6 5 5');
      clock.current = endsAt;
      await tick(vm, Duration.zero);
      expect(setCounts(vm), '5 5 5');
      expect((vm.intervalStage, vm.workout!.clockEndsAt), (IntervalStage.after, null));
      clock.advance(const Duration(seconds: 1));
      await vm.passTimed.execute();
      await pumpEventQueue();
      expect(vm.entry!.exerciseId, pullUp);
    });

    test('a failed write: message, the exercise stays; the end of time is retried at the next second', () async {
      final failing = _FailingAmrapRepository(db, catalogue, now: clock.now);
      final vm = await openAmrap(repo: failing);
      final endsAt = await start(vm);
      failing.failing = true;
      await note(vm);
      expect((vm.message, vm.entry!.exerciseId, setCounts(vm)), (En.noteError, kettlebellPress, '0 0 0'));
      failing.failing = false;
      await note(vm);
      expect((vm.message, setCounts(vm)), (null, '1 0 0'));
      failing.failing = true;
      clock.current = endsAt;
      await tick(vm, Duration.zero);
      expect((vm.message, vm.workout!.clockEntryId), (En.amrapEndError, vm.workout!.entries.first.id));
      failing.failing = false;
      await tick(vm);
      expect((vm.message, setCounts(vm), vm.workout!.clockEntryId), (null, '0 0 0', null));
    });

    test('INV-3 killed in the 3rd round, reopened: 2 rounds, same exercise, right time left, beep kept', () async {
      await seedAmrap(db);
      okValue(await repository.launch(amrapId));
      final first = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      await pumpEventQueue();
      final endsAt = await start(first);
      for (var i = 0; i < 7; i++) {
        await note(first);
      }
      first.dispose();
      clock.current = endsAt.subtract(const Duration(seconds: 200));
      final vm = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      addTearDown(vm.dispose);
      await pumpEventQueue();
      await pumpEventQueue();
      expect((vm.mode, vm.intervalStage), (WorkoutMode.amrap, IntervalStage.running));
      expect((vm.amrap!.roundsDone, vm.entry!.exerciseId, vm.amrapRemaining), (2, kettlebellRow, 200));
      expect(alarm.pendingBeeps.map((b) => b.at), [endsAt]);
    });

    test('INV-3 load and reps changed during the clock, killed before the exercise is noted: both kept', () async {
      await seedAmrap(db);
      okValue(await repository.launch(amrapId));
      final first = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      await pumpEventQueue();
      await start(first);
      for (var i = 0; i < 3; i++) {
        await note(first);
      }
      first.heavier();
      first.moreReps();
      final changed = (first.draft!.weightKg, first.draft!.reps);
      await pumpEventQueue();
      first.dispose();
      final vm = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      addTearDown(vm.dispose);
      await pumpEventQueue();
      expect(changed.$1, greaterThan(16));
      expect((vm.draft!.weightKg, vm.draft!.reps), changed);
      expect(vm.workout!.entries.first.sets.single.weightKg, 16, reason: 'the noted set does not move');
      expect((await db.select(db.templateItems).get()).singleWhere((i) => i.id == 'k0').referenceWeightKg, 16);
    });

    test('INV-3 the time ended while the app was closed: the circuit is stopped when it opens again', () async {
      await seedAmrap(db);
      okValue(await repository.launch(amrapId));
      final first = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      await pumpEventQueue();
      final endsAt = await start(first);
      for (var i = 0; i < 4; i++) {
        await note(first);
      }
      first.dispose();
      clock.current = endsAt.add(const Duration(minutes: 5));
      final vm = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      addTearDown(vm.dispose);
      await pumpEventQueue();
      await pumpEventQueue();
      expect((setCounts(vm), vm.intervalStage), ('1 1 1', IntervalStage.after));
    });

    test('stop keeps the finished rounds and cancels the beep', () async {
      final vm = await openAmrap();
      await start(vm);
      for (var i = 0; i < 5; i++) {
        await note(vm);
      }
      await vm.stopClock.execute();
      await pumpEventQueue();
      expect((setCounts(vm), vm.intervalStage), ('1 1 1', IntervalStage.after));
      expect(alarm.pendingBeeps, isEmpty);
    });

    test('correcting a set keeps the round; removing one removes the whole round', () async {
      final vm = await openAmrap();
      await start(vm);
      for (var i = 0; i < 6; i++) {
        await note(vm);
      }
      vm.startCorrection(vm.workout!.entries[1].sets.first.id);
      vm.fewerReps();
      await vm.saveCorrection.execute();
      await pumpEventQueue();
      expect(vm.workout!.entries[1].sets.map((s) => s.reps), [9, 10]);
      expect(vm.mode, WorkoutMode.amrap);
      vm.startCorrection(vm.workout!.entries[1].sets.first.id);
      expect(vm.canRemoveCorrectedSet, isTrue);
      await vm.removeCorrectedSet.execute();
      await pumpEventQueue();
      expect(setCounts(vm), '1 1 1');
      expect(vm.workout!.entries[1].sets.single.reps, 10);
    });

    test('E07-REQ-20.1 the summary aims for one more round', () async {
      final vm = await openAmrap();
      await start(vm);
      for (var i = 0; i < 16; i++) {
        await note(vm);
      }
      await vm.finish.execute();
      expect(vm.summary!.nextAmraps.values.map((n) => n.rounds), [6, 6, 6]);
      expect(vm.summary!.entries.map((e) => e.sets.length), [5, 5, 5]);
      expect(alarm.pendingBeeps, isEmpty);
    });

    test('while the AMRAP runs, another exercise can be opened and the clock keeps going', () async {
      await seedFormats(db);
      final vm = await open(template: formatsId);
      await vm.openEntry.execute(vm.workout!.entries[2].id);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await start(vm);
      await vm.goToEntry.execute(-1);
      await pumpEventQueue();
      expect((vm.mode, vm.otherClockEntry?.exerciseId), (WorkoutMode.interval, pullUp));
      clock.advance(const Duration(seconds: 1));
      await vm.goToEntry.execute(1);
      await pumpEventQueue();
      expect((vm.intervalStage, vm.otherClockEntry), (IntervalStage.running, null));
    });

    test('E07-REQ-30.2, 30.3 the sentence before the first time of each format only', () async {
      await seedFormats(db);
      var vm = await open(template: formatsId);
      Future<List<bool>> explained() async {
        final seen = <bool>[];
        for (final i in [0, 1, 2]) {
          await vm.openEntry.execute(vm.workout!.entries[i].id);
          await pumpEventQueue();
          clock.advance(const Duration(seconds: 1));
          seen.add(vm.explainsFormat);
        }
        return seen;
      }

      expect(await explained(), [true, true, true]);
      // Un round d'EMOM noté : l'EMOM est connu, pas les deux autres.
      await vm.openEntry.execute(vm.workout!.entries.first.id);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await start(vm);
      await tick(vm, const Duration(seconds: 60));
      await vm.finish.execute();
      vm = await open(template: formatsId);
      expect(await explained(), [false, true, true]);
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

  group('E02-REQ-07 a screen that changes under the finger: 700 ms before its new actions answer', () {
    Future<void> tick(WorkoutViewModel vm, [Duration by = const Duration(seconds: 1)]) async {
      clock.advance(by);
      await vm.tickNow();
      await pumpEventQueue();
    }

    /// [action] ne fait rien tout de suite, puis passe une fois le verrou levé.
    Future<void> expectLockedThenDone(Future<void> Function() action, bool Function() isDone) async {
      await action();
      await pumpEventQueue();
      expect(isDone(), isFalse, reason: 'locked');
      clock.advance(const Duration(milliseconds: 700));
      await action();
      await pumpEventQueue();
      expect(isDone(), isTrue, reason: 'after the lock');
    }

    Future<WorkoutViewModel> openAllDone() async {
      await seedSuperset(db, sets: {bench: 1, row: 1}, followed: false);
      final vm = await open(template: supersetId);
      await note(vm);
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.allDone);
      return vm;
    }

    test('the last set noted by a double tap does not save the Séance', () async {
      final vm = await openAllDone();
      await expectLockedThenDone(() async => vm.saveAllDone(), () => vm.mode == WorkoutMode.summary);
    });

    test('« Save workout » in the Finish sheet is never locked', () async {
      final vm = await openAllDone();
      await vm.finish.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.summary);
    });

    test('a double tap on « Keep for set 2 » does not start it', () async {
      final vm = await open();
      await note(vm);
      vm
        ..startPreparing()
        ..heavier()
        ..keepPrepared();
      expect(vm.mode, WorkoutMode.rest);
      await expectLockedThenDone(vm.startSet.execute, () => vm.mode == WorkoutMode.toDo);
      expect(vm.draft!.weightKg, 62.5);
    });

    test('a double tap on « Save » does not start the next set, nor save the Séance', () async {
      final vm = await open();
      await note(vm);
      vm.startCorrection(vm.workout!.entries.first.sets.single.id);
      await vm.saveCorrection.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.rest);
      await expectLockedThenDone(vm.startSet.execute, () => vm.mode == WorkoutMode.toDo);
    });

    test('a double tap on « Save » from the end does not save the Séance', () async {
      final vm = await openAllDone();
      clock.advance(const Duration(seconds: 1));
      vm.startCorrection(vm.workout!.entries.first.sets.single.id);
      await vm.saveCorrection.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.allDone);
      await expectLockedThenDone(() async => vm.saveAllDone(), () => vm.mode == WorkoutMode.summary);
    });

    test('the rest ends by itself: a late « Start set 2 » logs nothing, a late +15 does not change exercise', () async {
      final vm = await open();
      await note(vm);
      await tick(vm, const Duration(seconds: 89));
      expect(vm.mode, WorkoutMode.toDo);
      await vm.goToEntry.execute(1);
      await pumpEventQueue();
      expect(vm.entry!.exerciseId, bench);
      await expectLockedThenDone(vm.noteSet.execute, () => vm.workout!.entries.first.sets.length == 2);
    });

    test('the rest ends with −15: a second tap does not go to the previous exercise', () async {
      final vm = await open();
      await vm.goToEntry.execute(1);
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await note(vm);
      await tick(vm, const Duration(seconds: 49));
      expect((vm.mode, vm.restRemaining), (WorkoutMode.rest, 10));
      await vm.adjustRest.execute(-15);
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.toDo);
      await expectLockedThenDone(() => vm.goToEntry.execute(-1), () => vm.entry!.exerciseId == bench);
    });

    test('the rest ended while the app was closed or away: the set to do answers at once', () async {
      final vm = await open();
      await note(vm);
      // Au second plan : aucun redessin avant le retour.
      await tick(vm, const Duration(minutes: 5));
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(vm.workout!.entries.first.sets, hasLength(2));

      clock.advance(const Duration(minutes: 5));
      final again = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
      addTearDown(again.dispose);
      await pumpEventQueue();
      expect(again.mode, WorkoutMode.toDo);
      await again.noteSet.execute();
      await pumpEventQueue();
      expect(again.workout!.entries.first.sets, hasLength(3));
    });

    test('the AMRAP ends by itself: a late « Exercise done » does not skip its results', () async {
      await seedAmrap(db);
      final vm = await open(template: amrapId);
      await vm.startClock.execute();
      await pumpEventQueue();
      for (var i = 0; i < 3; i++) {
        clock.advance(const Duration(seconds: 1));
        await vm.noteSet.execute();
        await pumpEventQueue();
      }
      clock.advance(const Duration(seconds: 1));
      await vm.tickNow();
      await tick(vm, Duration(seconds: vm.amrapRemaining));
      expect((vm.mode, vm.intervalStage), (WorkoutMode.amrap, IntervalStage.after));
      await expectLockedThenDone(vm.passTimed.execute, () => vm.entry!.exerciseId == pullUp);
    });

    test('› twice in a row: two exercises further', () async {
      final vm = await open();
      for (var i = 0; i < 2; i++) {
        await vm.goToEntry.execute(1);
        await pumpEventQueue();
      }
      expect(vm.entry!.exerciseId, pullUp);
    });

    test('the timer ends while its next rounds are prepared: back to the timer, nothing kept', () async {
      await seedFormats(db);
      final vm = await open(template: formatsId);
      await vm.startClock.execute();
      await pumpEventQueue();
      await tick(vm, const Duration(minutes: 9, seconds: 30));
      vm
        ..startPreparing()
        ..moreReps();
      expect(vm.mode, WorkoutMode.prepare);
      await tick(vm, const Duration(seconds: 30));
      expect((vm.mode, vm.intervalStage), (WorkoutMode.interval, IntervalStage.after));
      vm.keepPrepared();
      expect(vm.draft!.reps, 5);
      expect(vm.workout!.entries.first.sets.map((s) => s.reps), List.filled(10, 5));
      await expectLockedThenDone(vm.passTimed.execute, () => vm.entry!.format == ExerciseFormat.tabata);
    });

    test('the AMRAP ends while its 2nd exercise is prepared: no exercise takes the values', () async {
      await seedAmrap(db);
      final vm = await open(template: amrapId);
      await vm.startClock.execute();
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await note(vm);
      expect(vm.entry!.exerciseId, kettlebellRow);
      vm
        ..startPreparing()
        ..moreReps()
        ..heavier();
      clock.current = vm.workout!.clockEndsAt!;
      await tick(vm, Duration.zero);
      expect(vm.mode, WorkoutMode.amrap);
      vm.keepPrepared();
      expect(vm.amrapTiles.map((t) => (t.weightKg, t.reps)), everyElement((16, 10)));
    });
  });

  test('a timer stopped, then started again and run to its end, is not « stopped »', () async {
    await seedFormats(db);
    final vm = await open(template: formatsId);
    Future<void> start() async {
      await vm.startClock.execute();
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
    }

    await start();
    await vm.stopClock.execute();
    await pumpEventQueue();
    clock.advance(const Duration(seconds: 1));
    expect((vm.intervalStage, vm.clockWasStopped), (IntervalStage.before, true));
    await start();
    clock.advance(const Duration(minutes: 10));
    await vm.tickNow();
    await pumpEventQueue();
    expect((vm.intervalStage, vm.clockWasStopped), (IntervalStage.after, false));
  });

  test('app reopened during the rest after the last set of an exercise: its sets are still there', () async {
    final vm = await open();
    for (var i = 0; i < 3; i++) {
      await note(vm);
      if (i < 2) await skip(vm);
    }
    final again = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, now: clock.now);
    addTearDown(again.dispose);
    await pumpEventQueue();
    expect((again.mode, again.entry!.exerciseId), (WorkoutMode.rest, cableCrunch));
    expect(again.restedEntry!.exerciseId, bench);
    expect(again.restedEntry!.sets, hasLength(3));
  });

  group('story 2.8 the screen stays on and the phone vibrates (E02-REQ-60, 61)', () {
    late FakeHaptics haptics;
    late FakeScreenWake wake;
    setUp(() {
      haptics = FakeHaptics();
      wake = FakeScreenWake();
    });

    /// Un écran de séance avec les vibrations et le garde-écran simulés ; [launch] lance d'abord la séance type.
    Future<WorkoutViewModel> watch({
      String template = upperId,
      WorkoutRepository? repo,
      bool launch = true,
      bool disposeAtEnd = true,
      FakeHaptics? withHaptics,
      FakeScreenWake? withWake,
    }) async {
      if (launch) okValue(await repository.launch(template));
      final vm = WorkoutViewModel(
        workoutRepository: repo ?? repository,
        restAlarm: alarm,
        haptics: withHaptics ?? haptics,
        screenWake: withWake ?? wake,
        now: clock.now,
      );
      if (disposeAtEnd) addTearDown(vm.dispose);
      await pumpEventQueue();
      return vm;
    }

    test('60.1, 60.2 kept on from the read to the summary, through sets and rest; « Save » gives it back', () async {
      okValue(await repository.launch(upperId));
      final vm = WorkoutViewModel(
        workoutRepository: repository,
        restAlarm: alarm,
        haptics: haptics,
        screenWake: wake,
        now: clock.now,
      );
      addTearDown(vm.dispose);
      expect((vm.mode, wake.isOn), (WorkoutMode.loading, true), reason: 'on while the Séance is read');
      await pumpEventQueue();
      expect((vm.mode, wake.isOn), (WorkoutMode.toDo, true));
      await note(vm);
      expect((vm.mode, wake.isOn), (WorkoutMode.rest, true));
      vm.startCorrection(vm.restedEntry!.sets.single.id);
      expect((vm.mode, wake.isOn), (WorkoutMode.correct, true));
      vm.cancelCorrection();
      expect((wake.keepOns, wake.releases), (1, 0), reason: 'asked once, not at each redraw');
      await vm.finish.execute();
      await pumpEventQueue();
      expect((vm.mode, wake.isOn), (WorkoutMode.summary, false), reason: 'the summary sleeps as usual');
      expect(wake.releases, 1);
    });

    test('60.1 relaunched on a running Séance: on again; back to the foreground: applied again', () async {
      final first = await watch(disposeAtEnd: false);
      await note(first);
      first.dispose();
      expect(wake.isOn, isFalse);
      final again = FakeScreenWake();
      final vm = await watch(launch: false, withWake: again);
      expect((vm.mode, again.isOn, again.keepOns), (WorkoutMode.rest, true, 1));
      vm.refresh();
      expect((again.isOn, again.keepOns), (true, 2), reason: 'the phone may have dropped it while away');
    });

    test('60.2 a failed save keeps it on', () async {
      final vm = await watch(repo: _FailingFinishRepository(db, catalogue, now: clock.now));
      await vm.finish.execute();
      await pumpEventQueue();
      expect((vm.message, wake.isOn, wake.releases), (En.finishError, true, 0));
    });

    test('60.2 abandon, or no Séance at all: given back', () async {
      final vm = await watch();
      await note(vm);
      await vm.abandon.execute();
      await pumpEventQueue();
      expect((vm.mode, wake.isOn), (WorkoutMode.gone, false));

      final none = FakeScreenWake();
      final empty = await watch(launch: false, withWake: none);
      expect((empty.mode, none.isOn, none.releases), (WorkoutMode.gone, false, 1));
    });

    test('60.2 the route left: given back once', () async {
      final vm = await watch(disposeAtEnd: false);
      vm.dispose();
      expect((wake.isOn, wake.keepOns, wake.releases), (false, 1, 1));
    });

    test('61.1 ± that changes a value: a light vibration; ± without effect: nothing', () async {
      final vm = await watch();
      vm.heavier();
      vm.lighter();
      vm.moreReps();
      vm.fewerReps();
      expect(haptics.calls, List.filled(4, 'light'));
      haptics.calls.clear();
      for (var i = 0; i < 200; i++) {
        vm.lighter();
        vm.fewerReps();
      }
      expect((vm.draft!.weightKg, vm.draft!.reps), (0, 0));
      haptics.calls.clear();
      vm.lighter();
      vm.fewerReps();
      expect(haptics.calls, isEmpty, reason: 'lightest load and 0 reps: nothing changes, nothing vibrates');
    });

    test('61.1 ± also vibrates in a correction and while preparing the next set', () async {
      final vm = await watch();
      await note(vm);
      haptics.calls.clear();
      vm.startCorrection(vm.restedEntry!.sets.single.id);
      vm.heavier();
      vm.cancelCorrection();
      clock.advance(const Duration(seconds: 1));
      vm.startPreparing();
      expect(vm.mode, WorkoutMode.prepare);
      vm.moreReps();
      expect(haptics.calls, ['light', 'light']);
    });

    test('61.2 « Set done »: one medium vibration; a double tap: still one', () async {
      final vm = await watch();
      final first = vm.noteSet.execute();
      final second = vm.noteSet.execute();
      await Future.wait([first, second]);
      await pumpEventQueue();
      clock.advance(const Duration(milliseconds: 300));
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(await db.select(db.workoutSets).get(), hasLength(1));
      expect(haptics.calls, ['medium']);
    });

    test('61.2 an AMRAP exercise done: one medium vibration', () async {
      await seedAmrap(db);
      final vm = await watch(template: amrapId);
      await vm.startClock.execute();
      await pumpEventQueue();
      clock.advance(const Duration(seconds: 1));
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(haptics.calls, ['medium']);
    });

    test('61.2 a failed write: no vibration', () async {
      final vm = await watch(repo: _FailingNoteRepository(db, catalogue, now: clock.now));
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect(vm.message, En.noteError);
      expect(haptics.calls, isEmpty);
    });

    test('61.3 the view model never vibrates the end of a rest: the alarm does, with its sound', () async {
      final vm = await watch();
      await note(vm);
      clock.advance(const Duration(minutes: 5));
      await vm.tickNow();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.toDo);
      expect(haptics.calls, ['medium']);
    });

    test('INV-5 a phone without vibrator nor screen lock: sets, rest and save go on', () async {
      final failingWake = FakeScreenWake(failing: true);
      final vm = await watch(withHaptics: FakeHaptics(failing: true), withWake: failingWake);
      vm.heavier();
      await note(vm);
      expect(vm.mode, WorkoutMode.rest);
      await vm.finish.execute();
      await pumpEventQueue();
      expect(vm.mode, WorkoutMode.summary);
      expect((failingWake.keepOns, failingWake.releases), (1, 1));
    });
  });

  group('story 11 the nearby loads (E02-REQ-70.1)', () {
    late FakeHaptics haptics;

    Future<WorkoutViewModel> openWithHaptics({String template = upperId, int nexts = 0}) async {
      okValue(await repository.launch(template));
      haptics = FakeHaptics();
      final vm = WorkoutViewModel(workoutRepository: repository, restAlarm: alarm, haptics: haptics, now: clock.now);
      addTearDown(vm.dispose);
      await pumpEventQueue();
      for (var i = 0; i < nexts; i++) {
        await vm.goToEntry.execute(1);
        await pumpEventQueue();
      }
      return vm;
    }

    test('a barbell at 40 kg: ten steps of 2.5 below, 40, ten above', () async {
      final vm = await openWithHaptics();
      vm.setWeight(40);
      expect(vm.nearbyWeights, [for (var i = -10; i <= 10; i++) 40 + 2.5 * i]);
    });

    test('dumbbells: their own scale, by 1 up to 10, then by 2', () async {
      await seedLayout(db);
      final vm = await openWithHaptics(template: layoutId, nexts: 3);
      expect((vm.entry!.exerciseId, vm.entry!.equipment), (longestName, Equipment.dumbbell));
      expect(vm.draft!.weightKg, 24);
      expect(vm.nearbyWeights, [7, 8, 9, 10, for (var kg = 12; kg <= 44; kg += 2) kg]);
    });

    test('a machine with its stack: by 5 lbs up to 80, then by 15', () async {
      final vm = await openWithHaptics(nexts: 1);
      expect(vm.entry!.stack, const StackSetting(fromLbs: 80, stepLbs: 15));
      expect(
        [for (final kg in vm.nearbyWeights) kgToLbs(kg)],
        [for (var lbs = 25; lbs <= 80; lbs += 5) lbs, for (var lbs = 95; lbs <= 215; lbs += 15) lbs],
      );
      expect(vm.nearbyWeights, everyElement(isIn(weightScale(Equipment.cable, stack: vm.entry!.stack))));
    });

    test('at the bottom and the top of the scale: clipped, never an invented load', () async {
      final vm = await openWithHaptics();
      vm.setWeight(0);
      expect(vm.nearbyWeights, [for (var i = 0; i <= 10; i++) 2.5 * i]);
      vm.setWeight(300);
      expect(vm.nearbyWeights, [for (var i = -10; i <= 0; i++) 300 + 2.5 * i]);
    });

    test('setWeight snaps to the equipment and vibrates only when the load changes', () async {
      final vm = await openWithHaptics();
      vm.setWeight(41);
      expect(vm.draft!.weightKg, 40);
      expect(haptics.calls, ['light']);
      vm.setWeight(40);
      vm.setWeight(39.9);
      expect(vm.draft!.weightKg, 40);
      expect(haptics.calls, ['light'], reason: 'the same load: nothing vibrates');
      await vm.noteSet.execute();
      await pumpEventQueue();
      expect((await db.select(db.workoutSets).getSingle()).weightKg, 40);
    });

    test('in a correction: the corrected set, not the set to do', () async {
      final vm = await openWithHaptics();
      await note(vm);
      vm.startCorrection(vm.restedEntry!.sets.single.id);
      vm.setWeight(70);
      expect((vm.correction!.weightKg, vm.draft!.weightKg), (70, 60));
      expect(vm.nearbyWeights.first, 45);
    });
  });
}
