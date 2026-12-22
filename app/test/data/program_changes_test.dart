// Changer un exercice d'une séance type et regénérer le programme, côté base (E01-REQ-13.4, 13.7, 14.3, 14.4, 14.10 à
// 14.12, E08-REQ-02, INV-1, INV-3).

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_adoption.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late ProgramRepository programs;

  setUpAll(() {
    catalogue = loadTestCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    programs = ProgramRepository(db, catalogue);
    expect(await programs.adoptProgram(adoptionFor(catalogue, sessions: 3, minutes: 60)), isA<Ok<void>>());
  });
  tearDown(() => db.close());

  /// Lignes des séances types, dans l'ordre des séances puis des exercices.
  Future<List<TemplateItem>> itemsOf(String programId) async {
    final templates =
        await (db.select(db.sessionTemplates)
              ..where((t) => t.programId.equals(programId))
              ..orderBy([(t) => OrderingTerm(expression: t.position)]))
            .get();
    return [
      for (final t in templates)
        ...await (db.select(db.templateItems)
              ..where((i) => i.templateId.equals(t.id))
              ..orderBy([(i) => OrderingTerm(expression: i.position)]))
            .get(),
    ];
  }

  /// Charge de départ d'un exercice jamais fait ; null au poids du corps (E08-REQ-02.2).
  double? usualLoad(String exerciseId) {
    final e = catalogue.byId(exerciseId)!;
    return e.equipment == Equipment.bodyweight ? null : typicalLoad(e.equipment, e.muscle, e.pwaName);
  }

  /// Une séance terminée où [exerciseId] a été fait à [weights], en [format].
  Future<void> done(
    String exerciseId,
    List<double> weights, {
    ExerciseFormat format = ExerciseFormat.series,
    int at = 1000,
  }) async {
    final place = (await db.select(db.places).get()).firstOrNull?.id ?? 'gym';
    await db
        .into(db.places)
        .insert(
          PlacesCompanion.insert(id: place, kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []),
          mode: InsertMode.insertOrIgnore,
        );
    final id = 'done-$at';
    await db
        .into(db.sessions)
        .insert(
          SessionsCompanion.insert(id: id, name: 'Haut', placeId: place, startedAt: at, endedAt: Value(at + 100)),
        );
    await db
        .into(db.sessionEntries)
        .insert(
          SessionEntriesCompanion.insert(
            id: '$id-e',
            sessionId: id,
            position: 0,
            exerciseId: Value(exerciseId),
            format: format,
          ),
        );
    for (final (i, w) in weights.indexed) {
      await db
          .into(db.workoutSets)
          .insert(WorkoutSetsCompanion.insert(id: '$id-$i', entryId: '$id-e', position: i, weightKg: w, reps: 8));
    }
  }

  Future<Program> active() async => (await db.select(db.programs).get()).singleWhere((p) => p.isActive);

  group('E01-REQ-13.4 replaceTemplateExercise', () {
    test('E01-REQ-13.7 the replacement keeps sets, reps, rest and format, with a starting load', () async {
      final item = (await itemsOf((await active()).id)).first;
      await (db.update(db.templateItems)..where((i) => i.id.equals(item.id))).write(
        const TemplateItemsCompanion(
          sets: Value(4),
          repsMin: Value(10),
          repsMax: Value(10),
          restSeconds: Value(90),
          referenceWeightKg: Value(50),
        ),
      );
      final current = catalogue.byId(item.exerciseId!)!;
      final replacement = catalogue.exercises.firstWhere((e) => e.muscle == current.muscle && e.id != current.id);
      final before = await snapshot(db);

      expect(await programs.replaceTemplateExercise(item.id, replacement.id), isA<Ok<void>>());

      final after = await snapshot(db);
      for (final table in before.keys.where((t) => t != 'template_items')) {
        expect(after[table], before[table], reason: table);
      }
      final row = await (db.select(db.templateItems)..where((i) => i.id.equals(item.id))).getSingle();
      expect(
        (row.exerciseId, row.sets, row.repsMin, row.repsMax, row.restSeconds, row.format, row.referenceWeightKg),
        (
          replacement.id,
          4,
          10,
          10,
          90,
          ExerciseFormat.series,
          typicalLoad(replacement.equipment, replacement.muscle, replacement.pwaName),
        ),
      );
      expect((row.templateId, row.position), (item.templateId, item.position));
      final others = after['template_items']!.where((r) => r['id'] != item.id).toList();
      expect(others, before['template_items']!.where((r) => r['id'] != item.id).toList());
    });

    test('E01-REQ-13.7 7 reps at RPE 9: gone with the exercise; the load is the last one done in sets', () async {
      final item = (await itemsOf((await active()).id)).first;
      await (db.update(db.templateItems)..where((i) => i.id.equals(item.id))).write(
        const TemplateItemsCompanion(
          repsMin: Value(6),
          repsMax: Value(10),
          referenceWeightKg: Value(50),
          referenceReps: Value(7),
          referenceRpe: Value(9),
        ),
      );
      final current = catalogue.byId(item.exerciseId!)!;
      final replacement = catalogue.exercises.firstWhere(
        (e) => e.muscle == current.muscle && e.equipment == Equipment.barbell && e.id != current.id,
      );
      await done(replacement.id, [65, 70, 67.5]);

      expect(await programs.replaceTemplateExercise(item.id, replacement.id), isA<Ok<void>>());

      final row = await (db.select(db.templateItems)..where((i) => i.id.equals(item.id))).getSingle();
      expect((row.exerciseId, row.referenceReps, row.referenceRpe), (replacement.id, null, null));
      expect(row.referenceWeightKg, 70);
    });

    test('E01-REQ-13.7 replaced by a bodyweight exercise never done: no load', () async {
      final item = (await itemsOf((await active()).id)).first;
      final bodyweight = catalogue.exercises.firstWhere((e) => e.equipment == Equipment.bodyweight);
      expect(await programs.replaceTemplateExercise(item.id, bodyweight.id), isA<Ok<void>>());
      final row = await (db.select(db.templateItems)..where((i) => i.id.equals(item.id))).getSingle();
      expect((row.exerciseId, row.referenceWeightKg), (bodyweight.id, null));
    });

    test('unknown item, exercise outside the catalogue, or a circuit: an error, the database unchanged', () async {
      final item = (await itemsOf((await active()).id)).first;
      await db
          .into(db.circuits)
          .insert(
            CircuitsCompanion.insert(
              id: 'c',
              name: 'Tabata épaules',
              muscle: Muscle.shoulders,
              equipment: Equipment.dumbbell,
              moves: const ['Élévations latérales'],
            ),
          );
      await db
          .into(db.templateItems)
          .insert(
            TemplateItemsCompanion.insert(
              id: 'circuit-item',
              templateId: item.templateId,
              position: 99,
              circuitId: const Value('c'),
              format: ExerciseFormat.tabata,
            ),
          );
      final before = await snapshot(db);
      final other = catalogue.exercises.firstWhere((e) => e.id != item.exerciseId).id;
      expect(await programs.replaceTemplateExercise('nope', other), isA<Error<void>>());
      expect(await programs.replaceTemplateExercise(item.id, 'absent-du-catalogue'), isA<Error<void>>());
      expect(await programs.replaceTemplateExercise('circuit-item', other), isA<Error<void>>());
      expect(await snapshot(db), before);
    });

    test('write failure: an error, the database unchanged', () async {
      final item = (await itemsOf((await active()).id)).first;
      final before = await snapshot(db);
      await db.customStatement(
        "CREATE TRIGGER fail_item BEFORE UPDATE ON template_items BEGIN SELECT RAISE(ABORT, 'disque plein'); END",
      );
      final other = catalogue.exercises.firstWhere((e) => e.id != item.exerciseId).id;
      expect(await programs.replaceTemplateExercise(item.id, other), isA<Error<void>>());
      expect(await snapshot(db), before);
    });
  });

  group('replaceTemplateExercise moves the focus choice (decision of 2026-12-22)', () {
    Future<int?> focusedAt(String exerciseId) async => (await (db.select(
      db.exerciseSettings,
    )..where((s) => s.exerciseId.equals(exerciseId))).getSingleOrNull())?.focusedAt;
    Future<void> focus(String exerciseId, int at) => db
        .into(db.exerciseSettings)
        .insert(ExerciseSettingsCompanion.insert(exerciseId: exerciseId, focusedAt: Value(at)));

    late TemplateItem item;
    late String replacement;
    setUp(() async {
      item = (await itemsOf((await active()).id)).first;
      final current = catalogue.byId(item.exerciseId!)!;
      replacement = catalogue.exercises.firstWhere((e) => e.muscle == current.muscle && e.id != current.id).id;
    });

    test('a focus movement replaced: the replacement takes its choice and rank, the old one leaves the list', () async {
      await focus('a-other', 100);
      await focus(item.exerciseId!, 200);

      expect(await programs.replaceTemplateExercise(item.id, replacement), isA<Ok<void>>());

      expect(await focusedAt(replacement), 200);
      expect(await focusedAt(item.exerciseId!), isNull);
      expect(await focusedAt('a-other'), 100);
    });

    test('the replacement keeps its settings row (equipment) when it gets the choice', () async {
      await focus(item.exerciseId!, 200);
      await db
          .into(db.exerciseSettings)
          .insert(ExerciseSettingsCompanion.insert(exerciseId: replacement, equipment: const Value(Equipment.cable)));

      expect(await programs.replaceTemplateExercise(item.id, replacement), isA<Ok<void>>());

      final row = await (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(replacement))).getSingle();
      expect((row.focusedAt, row.equipment), (200, Equipment.cable));
    });

    test('replacement already chosen: it keeps its own choice, the old one leaves, never more than three', () async {
      await focus(item.exerciseId!, 200);
      await focus(replacement, 300);

      expect(await programs.replaceTemplateExercise(item.id, replacement), isA<Ok<void>>());

      expect(await focusedAt(replacement), 300);
      expect(await focusedAt(item.exerciseId!), isNull);
    });

    test('an exercise that is not a focus movement: the focus list does not change', () async {
      await focus('a-other', 100);
      final before = (await snapshot(db))['exercise_settings'];

      expect(await programs.replaceTemplateExercise(item.id, replacement), isA<Ok<void>>());

      expect((await snapshot(db))['exercise_settings'], before);
    });

    test('write failure on the focus choice: an error, the database unchanged', () async {
      await focus(item.exerciseId!, 200);
      final before = await snapshot(db);
      await db.customStatement(
        "CREATE TRIGGER fail_focus BEFORE UPDATE ON exercise_settings BEGIN SELECT RAISE(ABORT, 'disque plein'); END",
      );

      expect(await programs.replaceTemplateExercise(item.id, replacement), isA<Error<void>>());
      expect(await snapshot(db), before);
    });
  });

  group('E01-REQ-14.3, 14.4 adoptProgram over an active program', () {
    late String oldId;
    setUp(() async => oldId = (await active()).id);

    test(
      'the new program is active; a common exercise keeps its first non-null load; the old one stays, inactive',
      () async {
        final old = await active();
        final newAdoption = adoptionFor(catalogue, sessions: 4, minutes: 60);
        final common = newAdoption.program.sessions.first.items.first.exerciseId;
        // Dans l'ancien programme : sans charge sur la première séance, 60 kg sur la deuxième, 80 kg sur la troisième.
        final templates =
            await (db.select(db.sessionTemplates)
                  ..where((t) => t.programId.equals(old.id))
                  ..orderBy([(t) => OrderingTerm(expression: t.position)]))
                .get();
        for (final (t, load) in [(templates[0], null), (templates[1], 60.0), (templates[2], 80.0)]) {
          await (db.update(db.templateItems)..where((i) => i.templateId.equals(t.id) & i.position.equals(0))).write(
            TemplateItemsCompanion(exerciseId: Value(common), referenceWeightKg: Value(load)),
          );
        }
        final oldItems = await itemsOf(old.id);

        expect(await programs.adoptProgram(newAdoption), isA<Ok<void>>());

        final now = await active();
        expect(now.id, isNot(old.id));
        final newItems = await itemsOf(now.id);
        expect(
          (await db.select(db.sessionTemplates).get()).where((t) => t.programId == now.id).map((t) => t.name),
          newAdoption.templateNames,
        );
        expect(newAdoption.templateNames, hasLength(4));
        for (final it in newItems) {
          // E08-REQ-02.2 : un exercice sans référence part de la charge courante de son matériel.
          expect(it.referenceWeightKg, it.exerciseId == common ? 60 : usualLoad(it.exerciseId!), reason: it.exerciseId);
        }
        expect(newItems.where((it) => it.exerciseId == common), isNotEmpty);
        final programsRows = await db.select(db.programs).get();
        expect([for (final p in programsRows) (p.id, p.isActive)], unorderedEquals([(old.id, false), (now.id, true)]));
        expect(await itemsOf(old.id), oldItems, reason: 'l\'ancien programme reste tel quel');
        expect((await db.select(db.weekSettings).getSingle()).sessionsPerWeek, 4);
      },
    );

    /// Pose [exerciseId] et sa référence sur le premier élément de la séance type [template] de l'ancien programme.
    Future<void> oldItem(
      int template,
      String exerciseId, {
      double? weight,
      int? reps,
      double? rpe,
      ExerciseFormat format = ExerciseFormat.series,
    }) async {
      final templates =
          await (db.select(db.sessionTemplates)
                ..where((t) => t.programId.equals(oldId))
                ..orderBy([(t) => OrderingTerm(expression: t.position)]))
              .get();
      await (db.update(
        db.templateItems,
      )..where((i) => i.templateId.equals(templates[template].id) & i.position.equals(0))).write(
        TemplateItemsCompanion(
          exerciseId: Value(exerciseId),
          format: Value(format),
          referenceWeightKg: Value(weight),
          referenceReps: Value(reps),
          referenceRpe: Value(rpe),
        ),
      );
    }

    /// Le programme généré dont chaque exercice a la fourchette [min]-[max].
    ProgramAdoption withRange(int min, int max) {
      final a = adoptionFor(catalogue, sessions: 4, minutes: 60);
      final p = a.program;
      return ProgramAdoption(
        sessionsPerWeek: a.sessionsPerWeek,
        minutesPerSession: a.minutesPerSession,
        muscles: a.muscles,
        goal: a.goal,
        physique: a.physique,
        programName: a.programName,
        templateNames: a.templateNames,
        now: a.now,
        program: GeneratedProgram(
          split: p.split,
          targets: p.targets,
          planned: p.planned,
          lowered: p.lowered,
          belowRange: p.belowRange,
          score: p.score,
          sessions: [
            for (final s in p.sessions)
              GeneratedSession(
                kind: s.kind,
                letter: s.letter,
                weekday: s.weekday,
                items: [
                  for (final it in s.items)
                    GeneratedItem(
                      exerciseId: it.exerciseId,
                      muscle: it.muscle,
                      sets: it.sets,
                      repsMin: min,
                      repsMax: max,
                      restSeconds: it.restSeconds,
                    ),
                ],
              ),
          ],
        ),
      );
    }

    /// Charge, reps et RPE de référence de [exerciseId] dans le programme en cours.
    Future<Set<(double?, int?, double?)>> referencesOf(String exerciseId) async => {
      for (final i in await itemsOf((await active()).id))
        if (i.exerciseId == exerciseId) (i.referenceWeightKg, i.referenceReps, i.referenceRpe),
    };

    for (final (id, reps, min, max, expected) in [
      ('E01-REQ-14.10 same range: load, reps and RPE kept together', 6, 6, 10, 6),
      ('E01-REQ-14.11 reps under the new range: brought up to its bottom', 6, 8, 12, 8),
      ('E01-REQ-14.11 reps above the new range: brought down to its top', 15, 6, 10, 10),
    ]) {
      test(id, () async {
        final adoption = withRange(min, max);
        final common = adoption.program.sessions.first.items.first.exerciseId;
        await oldItem(0, common, weight: 82.5, reps: reps, rpe: 8);
        expect(await programs.adoptProgram(adoption), isA<Ok<void>>());
        expect(await referencesOf(common), {(82.5, expected, 8.0)});
      });
    }

    for (final format in [ExerciseFormat.emom, ExerciseFormat.tabata, ExerciseFormat.amrap]) {
      test(
        'E01-REQ-14.12 ${format.key} at 20 kg then sets at 60 kg: 60 kg; ${format.key} only: a starting load',
        () async {
          final adoption = withRange(6, 10);
          final barbells = {
            for (final s in adoption.program.sessions)
              for (final it in s.items)
                if (catalogue.byId(it.exerciseId)!.equipment == Equipment.barbell) it.exerciseId,
          }.toList();
          final both = barbells[0], timedOnly = barbells[1];
          // L'ancien programme ne fait ces deux exercices qu'ici.
          await (db.update(db.templateItems)..where((i) => i.exerciseId.isIn([both, timedOnly]))).write(
            const TemplateItemsCompanion(exerciseId: Value('x')),
          );
          await oldItem(0, both, weight: 20, reps: 12, format: format);
          await oldItem(1, both, weight: 60, reps: 7, rpe: 8);
          await oldItem(2, timedOnly, weight: 22.5, reps: 12, format: format);
          expect(await programs.adoptProgram(adoption), isA<Ok<void>>());
          expect(await referencesOf(both), {(60.0, 7, 8.0)});
          expect(await referencesOf(timedOnly), {(usualLoad(timedOnly), null, null)});
        },
      );
    }

    test('E08-REQ-02.1 3 → 4 → 3 sessions: an exercise that comes back takes its last load done in sets', () async {
      final four = adoptionFor(catalogue, sessions: 4), three = adoptionFor(catalogue, sessions: 3);
      Set<String> idsOf(ProgramAdoption a) => {
        for (final s in a.program.sessions)
          for (final it in s.items) it.exerciseId,
      };
      final back = idsOf(three)
          .difference(idsOf(four))
          .firstWhere((id) => catalogue.byId(id)!.equipment != Equipment.bodyweight);
      final equipment = catalogue.byId(back)!.equipment;
      final load = nearestWeight(equipment, 34);
      await done(back, [load, load]);
      await done(back, [nearestWeight(equipment, 5)], format: ExerciseFormat.tabata, at: 5000);
      expect(await programs.adoptProgram(four), isA<Ok<void>>());
      expect(await programs.adoptProgram(three), isA<Ok<void>>());
      expect(await referencesOf(back), {(load, null, null)});
    });

    test('E08-REQ-02.2 a new program: no loaded exercise at 0 kg, bodyweight without a load', () async {
      // 0 kg noté sur un exercice chargé (ancien défaut) n'est pas une charge de référence.
      final adoption = adoptionFor(catalogue, sessions: 4);
      final common = adoption.program.sessions.first.items.first.exerciseId;
      await oldItem(0, common, weight: 0, reps: 12);
      await done(common, [0, 0]);
      expect(await programs.adoptProgram(adoption), isA<Ok<void>>());
      final items = await itemsOf((await active()).id);
      for (final it in items) {
        expect(it.referenceWeightKg, usualLoad(it.exerciseId!), reason: it.exerciseId);
        expect(it.referenceWeightKg, isNot(0), reason: it.exerciseId);
      }
      expect(await referencesOf(common), {(usualLoad(common), null, null)});
    });

    test('E08-REQ-02 bodyweight kept at 0 kg with its reps', () async {
      final adoption = withRange(6, 10);
      final bodyweight = {
        for (final s in adoption.program.sessions)
          for (final it in s.items)
            if (catalogue.byId(it.exerciseId)!.equipment == Equipment.bodyweight) it.exerciseId,
      }.first;
      await oldItem(0, bodyweight, weight: 0, reps: 9, rpe: 8);
      expect(await programs.adoptProgram(adoption), isA<Ok<void>>());
      expect(await referencesOf(bodyweight), {(0.0, 9, 8.0)});
    });

    test('write failure while an old program is active: the database unchanged', () async {
      final item = (await itemsOf((await active()).id)).first;
      await (db.update(
        db.templateItems,
      )..where((i) => i.id.equals(item.id))).write(const TemplateItemsCompanion(referenceWeightKg: Value(42)));
      final before = await snapshot(db);
      await db.customStatement(
        "CREATE TRIGGER fail_week_day BEFORE INSERT ON program_week_days BEGIN SELECT RAISE(ABORT, 'disque plein'); END",
      );
      expect(await programs.adoptProgram(adoptionFor(catalogue, sessions: 4)), isA<Error<void>>());
      expect(await snapshot(db), before);
    });
  });

  test('currentSettings reads Ta semaine, the Réglages Fluide and the profile, without writing', () async {
    final before = await snapshot(db);
    final settings = switch (await SettingsRepository(db).currentSettings()) {
      Ok(:final value) => value,
      Error(:final error) => throw StateError('$error'),
    };
    expect((settings.sessionsPerWeek, settings.minutesPerSession), (3, 60));
    expect((settings.goal, settings.physique), (GlobalGoal.muscleGain, PhysiqueTarget.swimmer));
    expect(settings.muscles.keys.toSet(), Muscle.tracked.toSet());
    expect(
      (settings.muscles[Muscle.calves]!.status, settings.muscles[Muscle.calves]!.targetSets),
      (MuscleStatus.maintain, 8),
    );
    expect(settings.muscles[Muscle.shoulders]!.status, MuscleStatus.weakPoint);
    expect(await snapshot(db), before);
  });

  test('currentSettings reads the focus movements, oldest choice first', () async {
    for (final (id, at) in [('b', 300), ('a', 100), ('c', null), ('d', 200)]) {
      await db.into(db.exerciseSettings).insert(ExerciseSettingsCompanion.insert(exerciseId: id, focusedAt: Value(at)));
    }
    final settings = switch (await SettingsRepository(db).currentSettings()) {
      Ok(:final value) => value,
      Error(:final error) => throw StateError('$error'),
    };
    expect(settings.focusExerciseIds, ['a', 'd', 'b']);
  });

  test('E01-REQ-14.13, 14.14 currentSettings reads the tastes and the exercises absent from the gym', () async {
    for (final (id, preference, absent) in [
      ('a', Preference.pain, false),
      ('b', Preference.favorite, false),
      ('c', Preference.neutral, true),
      ('d', Preference.neutral, false),
    ]) {
      await db
          .into(db.exerciseSettings)
          .insert(
            ExerciseSettingsCompanion.insert(
              exerciseId: id,
              preference: Value(preference),
              isAbsentAtGym: Value(absent),
            ),
          );
    }
    final settings = switch (await SettingsRepository(db).currentSettings()) {
      Ok(:final value) => value,
      Error(:final error) => throw StateError('$error'),
    };
    expect(settings.preferences, {
      'a': Preference.pain,
      'b': Preference.favorite,
      'c': Preference.neutral,
      'd': Preference.neutral,
    });
    expect(settings.absentExerciseIds, {'c'});
    expect(settings.discardedExerciseIds, {'a', 'c'});
  });

  test('currentSettings on an empty app: nothing in base', () async {
    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    final settings = switch (await SettingsRepository(empty).currentSettings()) {
      Ok(:final value) => value,
      Error(:final error) => throw StateError('$error'),
    };
    expect(
      (settings.sessionsPerWeek, settings.minutesPerSession, settings.goal, settings.physique),
      (null, null, null, null),
    );
    expect(settings.muscles, isEmpty);
    expect(settings.focusExerciseIds, isEmpty);
  });
}
