// ViewModel de la mise en route : bornes de Ta semaine, points exclusifs, cibles, refus sans écriture, validation.

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/l10n/en.dart';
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
    vm.propose();
    // En séries seules : le mélange de Fluide les passerait en EMOM (E08-REQ-05.3).
    vm.chooseFormats(FormatStyle.sets);
    final quads = [for (final s in vm.proposal!.sessions) ...s.items.where((it) => it.muscle == Muscle.quads)];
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

    test(
      'E01-REQ-08, 14.1, 14.2, 14.5 3 → 4 sessions: Fluide\'s pick first, another type chosen; nothing written',
      () async {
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
          reason: 'la proposition par défaut est celle de la story 1',
        );
        expect(vm.recommendedSplit, first.split);
        expect(vm.splitChoices, [SplitKind.fullBody, SplitKind.upperLower, SplitKind.pushPullLegs]);
        vm.chooseSplit(SplitKind.pushPullLegs);
        final second = vm.proposal!;
        expect(second.split, SplitKind.pushPullLegs);
        expect(second.sessions, hasLength(4));
        expect(vm.recommendedSplit, first.split, reason: 'la recommandation ne bouge pas');
        expect(vm.propose(), same(second), reason: 'un nouvel affichage garde le choix');
        expect(await snapshot(db), before);
      },
    );

    test('E08-REQ-06.8 an adopted program with scattered sets stays as it is; only the new proposal groups them', () async {
      // Le programme en cours, tel que l'ancien générateur l'écrivait : le premier exercice coupé en deux fois 1 série.
      final item = (await (db.select(db.templateItems)..orderBy([(i) => OrderingTerm(expression: i.position)])).get())
          .firstWhere((i) => i.format == ExerciseFormat.series);
      final used = {for (final i in await db.select(db.templateItems).get()) i.exerciseId};
      final muscle = catalogue.exercises.firstWhere((e) => e.id == item.exerciseId).muscle;
      final other = catalogue.exercises.firstWhere((e) => e.muscle == muscle && !used.contains(e.id));
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals(item.id))).write(const TemplateItemsCompanion(sets: Value(1)));
      await db
          .into(db.templateItems)
          .insert(
            item
                .toCompanion(true)
                .copyWith(
                  id: const Value('scattered'),
                  exerciseId: Value(other.id),
                  sets: const Value(1),
                  position: const Value(99),
                ),
          );
      final before = await snapshot(db);
      final vm = await regenerating();
      vm.propose();
      for (final formats in vm.formatStyles) {
        vm.chooseFormats(formats);
        for (final s in vm.proposal!.sessions) {
          expect(s.items.length, lessThan(20), reason: '${formats.key} : plus de séance à 20 exercices');
        }
      }
      vm.refuse();
      expect(await snapshot(db), before);
    });

    test('E01-REQ-08 the chosen type is kept when a setting changes, if the week allows it', () async {
      final vm = await regenerating();
      vm.propose();
      vm.chooseSplit(SplitKind.upperLower);
      vm.addTime();
      expect(vm.proposal, isNull, reason: 'un réglage changé repart de zéro');
      expect(vm.propose().split, SplitKind.upperLower);
      // 2 séances : Push / Pull / Legs n'y est pas proposé, la recommandation le remplace ; à 3, il revient.
      vm.chooseSplit(SplitKind.pushPullLegs);
      vm.removeSession();
      expect(vm.splitChoices, isEmpty, reason: 'rien avant propose()');
      final two = vm.propose();
      expect(vm.splitChoices, [SplitKind.fullBody, SplitKind.upperLower]);
      expect(two.split, vm.recommendedSplit);
      vm.addSession();
      expect(vm.propose().split, SplitKind.pushPullLegs);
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
      vm.chooseSplit(SplitKind.fullBody);
      final chosen = vm.proposal!;
      expect(chosen.split, isNot(vm.recommendedSplit), reason: 'un type choisi, pas la recommandation');
      await vm.adopt.execute();
      expect(vm.adopt.completed, isTrue);
      final active = (await db.select(db.programs).get()).singleWhere((p) => p.isActive);
      expect(active.name, En.programName(chosen.split));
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
      vm.propose();
      for (final proposal in [for (final split in vm.splitChoices) (vm..chooseSplit(split)).proposal!]) {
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

    Future<void> setting(String exerciseId, {Preference preference = Preference.neutral, bool absent = false}) => db
        .into(db.exerciseSettings)
        .insert(
          ExerciseSettingsCompanion.insert(
            exerciseId: exerciseId,
            preference: Value(preference),
            isAbsentAtGym: Value(absent),
          ),
        );

    Set<String> idsOf(GeneratedProgram p) => {
      for (final s in p.sessions)
        for (final it in s.items) it.exerciseId,
    };

    /// La proposition de chaque type au choix.
    List<GeneratedProgram> everyProposal(OnboardingViewModel vm) {
      vm.propose();
      return [for (final split in vm.splitChoices) (vm..chooseSplit(split)).proposal!];
    }

    test('E01-REQ-14.13 an exercise in pain and one absent from the gym: in no proposal, whatever the type', () async {
      final usual = idsOf((await regenerating()).propose()).toList();
      await setting(usual[0], preference: Preference.pain);
      await setting(usual[1], absent: true);
      final vm = await regenerating();
      final proposals = everyProposal(vm);
      expect(proposals.length, greaterThan(1));
      for (final p in proposals) {
        expect(idsOf(p).intersection({usual[0], usual[1]}), isEmpty, reason: '${p.split}');
      }
    });

    test('E01-REQ-14.13 every exercise of a muscle discarded: a proposal, the muscle below its range', () async {
      final calves = catalogue.exercises.where((e) => e.muscle == Muscle.calves).toList();
      for (final (i, e) in calves.indexed) {
        await setting(e.id, preference: i.isEven ? Preference.pain : Preference.neutral, absent: i.isOdd);
      }
      final vm = await regenerating();
      final proposal = vm.propose();
      expect(proposal.planned[Muscle.calves], 0);
      expect(proposal.belowRange, contains(Muscle.calves));
    });

    test('E01-REQ-14.16 a favourite isolation opens the session without the heavy sets', () async {
      final chest = catalogue.exercises.where((e) => e.muscle == Muscle.chest);
      final fly = chest.firstWhere((e) => isIsolationName(e.pwaName));
      await setting(fly.id, preference: Preference.favorite);
      final first = (await regenerating()).propose().sessions.first.items.first;
      final usual = prescription(Muscle.chest, TrainingGoal.hypertrophy, heavy: false);
      expect((first.exerciseId, first.repsMin, first.repsMax), (fly.id, usual.repsMin, usual.repsMax));
    });

    test('E01-REQ-14.17 a muscle below its range with a discarded exercise, in pain or absent: the cause is named; '
        'without one, the text does not change', () async {
      final before = await regenerating();
      final below = before.propose().belowRange;
      expect(below.length, greaterThan(2), reason: 'semaine trop courte pour plusieurs muscles');
      expect(before.belowRangeWithDiscarded, isEmpty);

      String idOf(Muscle m) => catalogue.exercises.lastWhere((e) => e.muscle == m).id;
      await setting(idOf(below[0]), preference: Preference.pain);
      await setting(idOf(below[1]), absent: true);
      final vm = await regenerating();
      expect(vm.propose().belowRange, containsAll([below[0], below[1]]));
      expect(vm.belowRangeWithDiscarded, [below[0], below[1]]);
    });

    test(
      'E01-REQ-14.17 a discarded exercise kept as a focus movement, or of a muscle in its range, is not a cause',
      () async {
        final below = (await regenerating()).propose().belowRange;
        final kept = catalogue.exercises.lastWhere((e) => e.muscle == below.first).id;
        final inRange = Muscle.tracked.firstWhere((m) => !below.contains(m));
        await setting(kept, preference: Preference.pain);
        await db.update(db.exerciseSettings).write(const ExerciseSettingsCompanion(focusedAt: Value(100)));
        await setting(catalogue.exercises.lastWhere((e) => e.muscle == inRange).id, preference: Preference.pain);
        final vm = await regenerating();
        expect(vm.propose().belowRange, isNot(contains(inRange)));
        expect(vm.belowRangeWithDiscarded, isEmpty);
      },
    );

    test('E01-REQ-14.17 the texts of the warning', () {
      const usual =
          'Below their range: Calves and Abs. Your week is too short for them. '
          'You can accept anyway, or make your week longer.';
      expect(En.belowRangeWarning([Muscle.calves, Muscle.abs]), usual);
      expect(
        En.belowRangeWarning([Muscle.calves, Muscle.abs], withDiscarded: [Muscle.calves]),
        'Below their range: Calves and Abs. Your week is too short for them. '
        'Another cause, exercises marked as painful or missing from your gym: Calves. '
        'You can accept anyway, or make your week longer.',
      );
    });

    test('E01-REQ-14.13 a focus movement in pain, or absent, stays in the proposal', () async {
      final chest = catalogue.exercises.where((e) => e.muscle == Muscle.chest).take(2).toList();
      await setting(chest[0].id, preference: Preference.pain);
      await setting(chest[1].id, absent: true);
      await db.update(db.exerciseSettings).write(const ExerciseSettingsCompanion(focusedAt: Value(100)));
      for (final p in everyProposal(await regenerating())) {
        expect(idsOf(p), containsAll([chest[0].id, chest[1].id]), reason: '${p.split}');
      }
    });

    test('E01-REQ-14.14 a favourite comes before the usual exercise, a disliked one leaves', () async {
      final first = (await regenerating()).propose().sessions.first.items.first;
      final favourite = catalogue.exercises.lastWhere((e) => e.muscle == first.muscle);
      await setting(favourite.id, preference: Preference.favorite);
      await setting(first.exerciseId, preference: Preference.dislike);
      final proposal = (await regenerating()).propose();
      expect(proposal.sessions.first.items.first.exerciseId, favourite.id);
      expect(idsOf(proposal), isNot(contains(first.exerciseId)));
    });

    /// Ajoute à la première séance type de l'ancien programme deux exercices liés, un EMOM, un AMRAP et un Tabata
    /// d'exercices variés.
    Future<void> addFormats() async {
      final template = (await (db.select(db.sessionTemplates)..where((t) => t.position.equals(0))).getSingle()).id;
      final ids = [for (final e in catalogue.exercises.take(4)) e.id];
      await db
          .into(db.circuits)
          .insert(
            CircuitsCompanion.insert(
              id: 'c',
              name: 'Tabata épaules',
              muscle: Muscle.shoulders,
              equipment: Equipment.dumbbell,
              moves: const ['Oiseau'],
            ),
          );
      for (final (i, (exerciseId, format, group)) in [
        (ids[0], ExerciseFormat.series, 'g'),
        (ids[1], ExerciseFormat.series, 'g'),
        (ids[2], ExerciseFormat.emom, null),
        (ids[3], ExerciseFormat.amrap, null),
        (null, ExerciseFormat.tabata, null),
      ].indexed) {
        await db
            .into(db.templateItems)
            .insert(
              TemplateItemsCompanion.insert(
                id: 'added-$i',
                templateId: template,
                position: 90 + i,
                exerciseId: Value(exerciseId),
                circuitId: Value(exerciseId == null ? 'c' : null),
                format: format,
                groupKey: Value(group),
              ),
            );
      }
    }

    test('E01-REQ-14.15 superset, EMOM, Tabata, AMRAP and circuit of the current program: the five named', () async {
      await addFormats();
      final vm = await regenerating();
      expect(vm.retiredFormats, RetiredFormat.values);
      expect(
        En.retiredFormatsWarning(vm.retiredFormats),
        'Your new program doesn\'t have all your current formats. '
        'Removed from the current one: superset, EMOM, Tabata, AMRAP and circuit.',
      );
    });

    test('E01-REQ-14.15 only what the program holds is named; a group of one is not a superset', () async {
      await addFormats();
      await (db.delete(db.templateItems)..where((i) => i.id.isIn(['added-1', 'added-2', 'added-3']))).go();
      final vm = await regenerating();
      expect(vm.retiredFormats, [RetiredFormat.tabata, RetiredFormat.circuit]);
      expect(En.retiredFormatsWarning([RetiredFormat.emom]), endsWith('Removed from the current one: EMOM.'));
    });

    test('E01-REQ-14.15 an AMRAP circuit of two linked exercises is not a superset', () async {
      await addFormats();
      await (db.delete(db.templateItems)..where((i) => i.id.isIn(['added-2', 'added-3', 'added-4']))).go();
      await (db.update(db.templateItems)..where((i) => i.id.isIn(['added-0', 'added-1']))).write(
        const TemplateItemsCompanion(format: Value(ExerciseFormat.amrap)),
      );
      expect((await regenerating()).retiredFormats, [RetiredFormat.amrap]);
    });

    test('E01-REQ-14.15 the proposal names only the formats it doesn\'t have (E08-REQ-05.17)', () async {
      await addFormats();
      final vm = await regenerating();
      vm.propose();
      vm.chooseFormats(FormatStyle.supersets);
      expect(vm.formats, FormatStyle.supersets, reason: 'les mêmes choix qu\'à l\'onboarding');
      expect(vm.proposedTemplates.any((t) => t.hasSuperset), isTrue);
      expect(vm.retiredFormats, [RetiredFormat.emom, RetiredFormat.tabata, RetiredFormat.amrap, RetiredFormat.circuit]);
      vm.chooseFormats(FormatStyle.sets);
      expect(vm.retiredFormats, RetiredFormat.values);
    });

    test('E01-REQ-14.15 everything in sets: nothing to name', () async {
      expect((await regenerating()).retiredFormats, isEmpty);
    });

    test('E01-REQ-14.15 the current program cannot be read: the error, no proposal without its warning', () async {
      await db.customStatement('DROP TABLE program_week_days');
      final vm = viewModel(OnboardingMode.regenerate);
      addTearDown(vm.dispose);
      while (vm.load.running) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(vm.load.error, isTrue);
      expect(vm.loading, isTrue);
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

  group('formats (E08-REQ-05)', () {
    OnboardingViewModel weightLossAbsEndurance() => viewModel()
      ..selectGoal(GlobalGoal.weightLoss)
      ..selectPhysique(PhysiqueTarget.swimmer)
      ..addSession()
      ..selectMuscleGoal(Muscle.abs, TrainingGoal.endurance);

    test('E08-REQ-05.10, 05.11 the mix is preselected; abs in Tabata, hypertrophy in supersets', () {
      final vm = weightLossAbsEndurance();
      final p = vm.propose();
      expect(vm.formatStyles, FormatStyle.values);
      expect((vm.formats, vm.recommendedFormats), (FormatStyle.mix, FormatStyle.mix));
      final items = p.sessions.expand((s) => s.items).toList();
      expect(items.where((it) => it.muscle == Muscle.abs).every((it) => it.format == ExerciseFormat.tabata), isTrue);
      expect(items.any((it) => it.groupKey != null), isTrue);
      final templates = vm.proposedTemplates.expand((t) => t.items);
      final tabata = templates.firstWhere((it) => it.format == ExerciseFormat.tabata);
      expect(tabata.rounds! % tabataRoundsPerSet, 0);
      expect((tabata.workSeconds, tabata.offSeconds, tabata.sets), (20, 10, null));
    });

    test(
      'E08-REQ-05.13, 05.14 another format changes the preview, is kept with another type, writes nothing',
      () async {
        final before = await snapshot(db);
        final vm = weightLossAbsEndurance();
        final mix = vm.propose();
        vm.chooseFormats(FormatStyle.sets);
        final sets = vm.proposal!;
        expect(sets.split, mix.split);
        expect(
          sets.sessions.expand((s) => s.items).every((it) => it.format == ExerciseFormat.series && it.groupKey == null),
          isTrue,
        );
        expect(vm.recommendedFormats, FormatStyle.mix, reason: 'la recommandation ne bouge pas');
        final other = vm.splitChoices.firstWhere((s) => s != mix.split);
        vm.chooseSplit(other);
        expect((vm.proposal!.split, vm.formats), (other, FormatStyle.sets));
        vm.addTime();
        expect(vm.propose().split, other);
        expect(vm.formats, FormatStyle.sets, reason: 'gardé quand un réglage change');
        expect(await snapshot(db), before, reason: 'INV-1');
      },
    );

    test('E08-REQ-05.11, 05.12 muscle gain, all in Maintain, time to spare: sets only recommended, no mix', () {
      final vm = viewModel()
        ..selectGoal(GlobalGoal.muscleGain)
        ..selectPhysique(PhysiqueTarget.swimmer);
      for (final m in Muscle.tracked) {
        vm.toggleStrong(m);
      }
      vm.addTime();
      vm.addTime();
      vm.propose();
      expect(vm.formatStyles, [FormatStyle.sets, FormatStyle.supersets]);
      expect((vm.formats, vm.recommendedFormats), (FormatStyle.sets, FormatStyle.sets));
      vm.chooseFormats(FormatStyle.mix);
      expect(vm.formats, FormatStyle.sets, reason: 'un format qui n\'est pas proposé ne se choisit pas');
    });

    test('E08-REQ-05.16 validating the mix saves each format with its settings and each superset', () async {
      final vm = weightLossAbsEndurance();
      final p = vm.propose();
      await vm.adopt.execute();
      expect(vm.adopt.completed, isTrue);
      final rows = await (db.select(db.templateItems)..orderBy([(t) => OrderingTerm(expression: t.position)])).get();
      final tabatas = rows.where((r) => r.format == ExerciseFormat.tabata).toList();
      expect(tabatas, isNotEmpty);
      for (final r in tabatas) {
        expect((r.workSeconds, r.offSeconds, r.repsMin, r.repsMax, r.sets), (20, 10, 10, 10, null));
        expect(r.rounds! % tabataRoundsPerSet, 0);
      }
      final groups = <String, int>{};
      for (final r in rows) {
        if (r.groupKey case final key?) groups['${r.templateId}/$key'] = (groups['${r.templateId}/$key'] ?? 0) + 1;
      }
      expect(groups, isNotEmpty);
      expect(groups.values.every((n) => n == 2), isTrue);
      expect(groups.length, p.sessions.fold(0, (a, s) => a + {for (final it in s.items) ?it.groupKey}.length));
    });
  });
}
