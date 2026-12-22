// ViewModel de la mise en route : bornes de Ta semaine, points exclusifs, cibles, refus sans écriture, validation.

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/l10n/fr.dart';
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
    now: () => DateTime(2026, 12, 23, 18),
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

  group('regenerate (E01-REQ-14)', () {
    Future<OnboardingViewModel> regenerating() async {
      final vm = viewModel(OnboardingMode.regenerate);
      addTearDown(vm.dispose);
      expect(vm.loading, isTrue);
      while (vm.load.running) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(vm.load.completed, isTrue);
      expect(vm.loading, isFalse);
      return vm;
    }

    setUp(() async {
      await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue, sessions: 3, minutes: 60));
    });

    test('E01-REQ-14.1 the flow starts from the settings in base', () async {
      final vm = await regenerating();
      expect((vm.sessionsPerWeek, vm.minutesPerSession), (3, 60));
      expect((vm.goal, vm.physique), (GlobalGoal.muscleGain, PhysiqueTarget.swimmer));
      expect(vm.strong, {Muscle.calves});
      expect(vm.weak, {Muscle.shoulders});
      expect(vm.muscles.values.map((m) => m.goal).toSet(), {TrainingGoal.hypertrophy});
    });

    test('E01-REQ-14.1, 14.2, 14.5 3 → 4 sessions: a proposal, then another split; nothing written', () async {
      final before = await snapshot(db);
      final vm = await regenerating();
      vm.addSession();
      final first = vm.propose();
      expect(first.sessions, hasLength(4));
      expect(
        first.split,
        generateProgram(
          ProgramInput(
            sessionsPerWeek: 4,
            minutesPerSession: 60,
            muscles: vm.muscles,
            exercises: catalogueOptions(catalogue),
          ),
        ).split,
        reason: 'la première proposition est celle de la story 1',
      );
      vm.refuse();
      final second = vm.proposal!;
      expect(second.sessions, hasLength(4));
      expect(second.split, isNot(first.split));
      expect(vm.noOtherOption, isFalse);
      vm.refuse();
      expect(vm.noOtherOption, isTrue, reason: '4 séances : Haut / Jambes, puis le full body, rien d\'autre');
      expect(vm.proposal, same(second), reason: 'la dernière proposition reste');
      expect(await snapshot(db), before);
    });

    test('E01-REQ-14.6 2 sessions: the first refusal says there is no other split', () async {
      final vm = await regenerating();
      vm.removeSession();
      final only = vm.propose();
      vm.refuse();
      expect(vm.noOtherOption, isTrue);
      expect(vm.proposal, same(only));
      // Retour en arrière puis « Voir mon programme » sans rien changer : l'avertissement ne répond qu'à un refus.
      expect(vm.propose(), same(only));
      expect(vm.noOtherOption, isFalse);
      vm.addSession();
      expect(vm.noOtherOption, isFalse);
      expect(vm.proposal, isNull, reason: 'un réglage changé repart de zéro');
    });

    test('E01-REQ-14.3 validating writes the new program; decision 2: unchanged targets are kept', () async {
      // Une cible en base hors de la règle (reprise de la PWA, par exemple) : 12 séries de Dos en Progresser.
      await (db.update(
        db.muscleSettings,
      )..where((m) => m.muscle.equalsValue(Muscle.back))).write(const MuscleSettingsCompanion(targetSets: Value(12)));
      await (db.update(
        db.muscleSettings,
      )..where((m) => m.muscle.equalsValue(Muscle.chest))).write(const MuscleSettingsCompanion(targetSets: Value(14)));
      final vm = await regenerating();
      expect(vm.muscles[Muscle.back]!.targetSets, 12, reason: 'statut et objectif global inchangés : cible gardée');
      vm.toggleWeak(Muscle.chest);
      expect(vm.muscles[Muscle.chest]!.targetSets, 22, reason: 'statut changé : la cible suit E01-REQ-07');
      vm.addSession();
      vm.propose();
      vm.refuse();
      final chosen = vm.proposal!;
      await vm.adopt.execute();
      expect(vm.adopt.completed, isTrue);
      final active = (await db.select(db.programs).get()).singleWhere((p) => p.isActive);
      expect(active.name, Fr.programName(chosen.split));
      expect(await (db.select(db.sessionTemplates)..where((t) => t.programId.equals(active.id))).get(), hasLength(4));
      final muscles = {for (final m in await db.select(db.muscleSettings).get()) m.muscle: m};
      expect((muscles[Muscle.back]!.targetSets, muscles[Muscle.chest]!.targetSets), (12, 22));
      expect((await db.select(db.weekSettings).getSingle()).sessionsPerWeek, 4);
      expect(await db.select(db.programs).get(), hasLength(2));
    });

    test('E03-REQ-19 every proposal carries the focus movements it lacks, within the session time; validated, they are in the program', () async {
      // Un mouvement d'épaules pas encore au programme, choisi à faire progresser, et un autre déjà au programme.
      final items = await db.select(db.templateItems).get();
      final inProgram = {for (final i in items) i.exerciseId};
      final missing = catalogue.exercises.firstWhere((e) => e.muscle == Muscle.shoulders && !inProgram.contains(e.id));
      final kept = items.firstWhere((i) => i.exerciseId != null).exerciseId!;
      for (final (id, at) in [(missing.id, 100), (kept, 200)]) {
        await db
            .into(db.exerciseSettings)
            .insert(ExerciseSettingsCompanion.insert(exerciseId: id, focusedAt: Value(at)));
      }
      final vm = await regenerating();
      vm.addSession();
      final generated = generateProgram(
        ProgramInput(
          sessionsPerWeek: 4,
          minutesPerSession: 60,
          muscles: vm.muscles,
          exercises: catalogueOptions(catalogue),
        ),
      );
      expect(
        generated.sessions.expand((s) => s.items).map((it) => it.exerciseId),
        isNot(contains(missing.id)),
        reason: 'la première proposition le reçoit bien en plus',
      );
      for (final proposal in [vm.propose(), (vm..refuse()).proposal!]) {
        final ids = [
          for (final s in proposal.sessions)
            for (final it in s.items) it.exerciseId,
        ];
        expect(ids.where((id) => id == missing.id), hasLength(1), reason: '${proposal.split}');
        // Absent de la génération, il y entre en tête (tests du moteur) ; un split qui le choisit déjà le garde.
        expect(proposal.planned, plannedVolume(proposal.sessions));
        for (final session in proposal.sessions) {
          expect(session.estimatedMinutes, lessThanOrEqualTo(60), reason: 'dans le temps de Ta semaine');
        }
      }
      expect(
        vm.proposedTemplates.expand((t) => t.items).where((i) => i.name == missing.name),
        isNotEmpty,
        reason: 'visible dans l\'aperçu avant de valider',
      );
      await vm.adopt.execute();
      final active = (await db.select(db.programs).get()).singleWhere((p) => p.isActive);
      final templates = await (db.select(db.sessionTemplates)..where((t) => t.programId.equals(active.id))).get();
      final written = await (db.select(
        db.templateItems,
      )..where((i) => i.templateId.isIn([for (final t in templates) t.id]))).get();
      expect(written.where((i) => i.exerciseId == missing.id), hasLength(1));
      final focus = await db.select(db.exerciseSettings).get();
      expect(
        {for (final f in focus) f.exerciseId: f.focusedAt},
        {missing.id: 100, kept: 200},
        reason: 'choix inchangés',
      );
    });

    test('a changed global goal recomputes every target (E01-REQ-07)', () async {
      await (db.update(
        db.muscleSettings,
      )..where((m) => m.muscle.equalsValue(Muscle.back))).write(const MuscleSettingsCompanion(targetSets: Value(12)));
      final vm = await regenerating();
      vm.selectGoal(GlobalGoal.weightLoss);
      expect(vm.muscles[Muscle.back]!.targetSets, 13);
    });

    test('settings out of bounds in base are brought back within 2-6 sessions and 30-90 min by 15', () async {
      await db
          .into(db.weekSettings)
          .insertOnConflictUpdate(
            WeekSettingsCompanion.insert(id: const Value(1), sessionsPerWeek: 7, minutesPerSession: 50),
          );
      final vm = await regenerating();
      expect((vm.sessionsPerWeek, vm.minutesPerSession), (6, 45));
    });

    test('a read failure is reported', () async {
      await db.customStatement('DROP TABLE profiles');
      final vm = viewModel(OnboardingMode.regenerate);
      addTearDown(vm.dispose);
      while (vm.load.running) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(vm.load.error, isTrue);
    });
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
