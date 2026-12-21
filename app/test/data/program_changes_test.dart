// Changer un exercice d'une séance type et regénérer le programme, côté base (E01-REQ-13.4, 14.3, 14.4, INV-1).

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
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

  Future<Program> active() async => (await db.select(db.programs).get()).singleWhere((p) => p.isActive);

  group('E01-REQ-13.4 replaceTemplateExercise', () {
    test('the replacement keeps sets, reps, rest and format, without a reference load', () async {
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
        (replacement.id, 4, 10, 10, 90, ExerciseFormat.series, null),
      );
      expect((row.templateId, row.position), (item.templateId, item.position));
      final others = after['template_items']!.where((r) => r['id'] != item.id).toList();
      expect(others, before['template_items']!.where((r) => r['id'] != item.id).toList());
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

  group('E01-REQ-14.3, 14.4 adoptProgram over an active program', () {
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
          expect(it.referenceWeightKg, it.exerciseId == common ? 60 : isNull, reason: it.exerciseId);
        }
        expect(newItems.where((it) => it.exerciseId == common), isNotEmpty);
        final programsRows = await db.select(db.programs).get();
        expect([for (final p in programsRows) (p.id, p.isActive)], unorderedEquals([(old.id, false), (now.id, true)]));
        expect(await itemsOf(old.id), oldItems, reason: 'l\'ancien programme reste tel quel');
        expect((await db.select(db.weekSettings).getSingle()).sessionsPerWeek, 4);
      },
    );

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
  });
}
