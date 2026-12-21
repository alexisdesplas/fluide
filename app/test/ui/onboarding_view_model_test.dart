// ViewModel de la mise en route : bornes de Ta semaine, points exclusifs, cibles, refus sans écriture, validation.

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/ui/onboarding/onboarding_view_model.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  OnboardingViewModel viewModel([OnboardingMode mode = OnboardingMode.full]) => OnboardingViewModel(
    mode: mode,
    catalogue: catalogue,
    settingsRepository: SettingsRepository(db),
    programRepository: ProgramRepository(db, catalogue),
    clock: () => DateTime(2026, 12, 23, 18),
  );

  test('E01-REQ-01.2, 01.3 Ta semaine stays within 2-6 sessions and 30-90 min, by steps of 15', () {
    final vm = viewModel();
    expect((vm.sessionsPerWeek, vm.minutesPerSession), (3, 60));
    for (var i = 0; i < 5; i++) {
      vm.removeSession();
      vm.removeTime();
    }
    expect((vm.sessionsPerWeek, vm.minutesPerSession), (2, 30));
    expect((vm.canRemoveSession, vm.canRemoveTime), (false, false));
    for (var i = 0; i < 10; i++) {
      vm.addSession();
      vm.addTime();
    }
    expect((vm.sessionsPerWeek, vm.minutesPerSession), (6, 90));
    expect((vm.canAddSession, vm.canAddTime), (false, false));
    vm.removeTime();
    expect(vm.minutesPerSession, 75);
  });

  test('E01-REQ-04 a strong muscle cannot be weak; statuses and targets follow', () {
    final vm = viewModel()..selectGoal(GlobalGoal.muscleGain);
    vm.toggleStrong(Muscle.calves);
    vm.toggleWeak(Muscle.calves);
    vm.toggleWeak(Muscle.shoulders);
    expect(vm.weak, {Muscle.shoulders});
    expect(vm.canBeWeak(Muscle.calves), isFalse);
    expect(vm.canBeStrong(Muscle.shoulders), isFalse);
    final muscles = vm.muscles;
    expect((muscles[Muscle.calves]!.status, muscles[Muscle.calves]!.targetSets), (MuscleStatus.maintain, 8));
    expect((muscles[Muscle.shoulders]!.status, muscles[Muscle.shoulders]!.targetSets), (MuscleStatus.weakPoint, 22));
    expect((muscles[Muscle.back]!.status, muscles[Muscle.back]!.targetSets), (MuscleStatus.progress, 16));
    vm.selectGoal(GlobalGoal.weightLoss);
    expect(
      [
        for (final m in [Muscle.calves, Muscle.back, Muscle.shoulders]) vm.muscles[m]!.targetSets,
      ],
      [6, 13, 19],
    );
    vm.toggleStrong(Muscle.calves);
    expect(vm.canBeWeak(Muscle.calves), isTrue, reason: 'retiré des points forts, il redevient libre');
  });

  test('E01-REQ-05 hypertrophy by default; quads in endurance give 15-20 reps, 45 s', () {
    final vm = viewModel()
      ..selectGoal(GlobalGoal.muscleGain)
      ..addSession()
      ..addSession()
      ..addSession();
    for (var i = 0; i < 2; i++) {
      vm.addTime();
    }
    expect(vm.muscles.values.map((m) => m.goal).toSet(), {TrainingGoal.hypertrophy});
    vm.selectMuscleGoal(Muscle.quads, TrainingGoal.endurance);
    final quads = [for (final s in vm.propose().sessions) ...s.items.where((it) => it.muscle == Muscle.quads)];
    expect(quads, isNotEmpty);
    expect(quads.map((it) => (it.repsMin, it.repsMax, it.restSeconds)).toSet(), {(15, 20, 45)});
  });

  test('E01-REQ-11 refusing writes nothing and keeps the settings; then validating writes everything', () async {
    final vm = viewModel()
      ..selectGoal(GlobalGoal.muscleGain)
      ..selectPhysique(PhysiqueTarget.gymnast)
      ..toggleStrong(Muscle.calves)
      ..toggleWeak(Muscle.shoulders);
    final first = vm.propose();
    expect(vm.proposedTemplates, hasLength(3));
    expect(vm.proposedTemplates.first.items.first.sets, first.sessions.first.items.first.sets);
    vm.refuse();
    expect(vm.proposal, isNull);
    expect(await db.hasUserData(), isFalse);
    expect((vm.sessionsPerWeek, vm.goal, vm.physique), (3, GlobalGoal.muscleGain, PhysiqueTarget.gymnast));
    expect(vm.strong, {Muscle.calves});
    expect(vm.weak, {Muscle.shoulders});

    vm.propose();
    await vm.adopt.execute();
    expect(vm.adopt.completed, isTrue);
    expect(await db.select(db.sessionTemplates).get(), hasLength(3));
    expect((await db.select(db.profiles).getSingle()).physiqueTarget, PhysiqueTarget.gymnast);
    expect([for (final w in await db.select(db.plannedWeeks).get()) w.weekStart], ['2026-12-21']);
  });

  test('changing a setting drops the proposal', () {
    final vm = viewModel()..selectGoal(GlobalGoal.muscleGain);
    vm.propose();
    vm.addSession();
    expect(vm.proposal, isNull);
    expect(vm.propose().sessions, hasLength(4));
  });

  test('E01-REQ-03.2 profileOnly: only the profile is written, the imported program unchanged', () async {
    await ImportRepository(db, catalogue).replaceAll(translatePwaExport(sampleExport(), catalogue).data);
    final before = await snapshot(db);
    final vm = viewModel(OnboardingMode.profileOnly)
      ..selectGoal(GlobalGoal.weightLoss)
      ..selectPhysique(PhysiqueTarget.rugbyPlayer);
    await vm.saveProfile.execute();
    expect(vm.saveProfile.completed, isTrue);
    final after = await snapshot(db);
    for (final table in before.keys.where((t) => t != 'profiles')) {
      expect(after[table], before[table], reason: table);
    }
    expect(after['profiles'], hasLength(1));
  });

  test('profile save failure: the command reports the error', () async {
    await db.customStatement(
      "CREATE TRIGGER fail_profile BEFORE INSERT ON profiles BEGIN SELECT RAISE(ABORT, 'disque plein'); END",
    );
    final vm = viewModel(OnboardingMode.profileOnly)
      ..selectGoal(GlobalGoal.weightLoss)
      ..selectPhysique(PhysiqueTarget.rugbyPlayer);
    await vm.saveProfile.execute();
    expect(vm.saveProfile.error, isTrue);
    expect(await db.select(db.profiles).get(), isEmpty);
  });
}
