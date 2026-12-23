// Écriture de l'import en une transaction (E01-REQ-18.3, AD-1, AD-6).

import 'dart:convert';

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/imported_data.dart';
import 'package:fluide/data/models/program_adoption.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart' show plannedWeekKey;
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late ImportRepository repository;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ImportRepository(db, catalogue);
  });
  tearDown(() => db.close());

  ImportedData translate(String json) => translatePwaExport(json, catalogue).data;

  test('empty app has no user data', () async {
    expect(await repository.hasUserData(), isA<Ok<bool>>().having((r) => r.value, 'value', false));
  });

  test('replaceAll writes every table', () async {
    final data = translate(sampleExport());
    expect(await repository.replaceAll(data), isA<Ok<void>>());
    expect(await db.hasUserData(), isTrue);
    expect(await db.select(db.muscleSettings).get(), hasLength(1));
    expect(await db.select(db.weekSettings).get(), hasLength(1));
    expect(await db.select(db.places).get(), hasLength(3));
    expect(await db.select(db.exerciseSettings).get(), hasLength(2));
    expect(await db.select(db.programs).get(), hasLength(1));
    expect(await db.select(db.programWeekDays).get(), hasLength(1));
    expect(await db.select(db.sessionTemplates).get(), hasLength(1));
    expect(await db.select(db.templateItems).get(), hasLength(2));
    expect(await db.select(db.sessions).get(), hasLength(1));
    expect(await db.select(db.sessionEntries).get(), hasLength(2));
    expect(await db.select(db.workoutSets).get(), hasLength(2));
  });

  group('E01-REQ-26 the original targets of the PWA', () {
    String withTarget(int target) => pwaExport(
      matrix: {
        'Épaules': {'status': 'faible', 'target': target},
      },
    );
    Future<Map<String, int>> targetsOf(String table) async => {
      for (final row in await db.customSelect('SELECT muscle, target_sets FROM $table').get())
        row.read<String>('muscle'): row.read<int>('target_sets'),
    };

    test('E01-REQ-26.1, 26.2 kept at the import, and unchanged by a new program', () async {
      expect(await repository.replaceAll(translate(withTarget(14))), isA<Ok<void>>());
      expect(await targetsOf('muscle_settings'), {'shoulders': 14});
      expect(await targetsOf('original_muscle_targets'), {'shoulders': 14});

      final adoption = adoptionFor(catalogue);
      final adopted = adoption.muscles[Muscle.shoulders]!;
      final muscles = {
        ...adoption.muscles,
        Muscle.shoulders: MuscleTarget(status: adopted.status, targetSets: 16, goal: adopted.goal),
      };
      expect(
        await ProgramRepository(db, catalogue).adoptProgram(
          ProgramAdoption(
            sessionsPerWeek: adoption.sessionsPerWeek,
            minutesPerSession: adoption.minutesPerSession,
            muscles: muscles,
            goal: adoption.goal,
            physique: adoption.physique,
            programName: adoption.programName,
            templateNames: adoption.templateNames,
            program: adoption.program,
            now: adoption.now,
          ),
        ),
        isA<Ok<void>>(),
      );
      expect((await targetsOf('muscle_settings'))['shoulders'], 16);
      expect(await targetsOf('original_muscle_targets'), {'shoulders': 14});
    });

    test('a new import replaces them', () async {
      await repository.replaceAll(translate(withTarget(14)));
      await repository.replaceAll(translate(withTarget(18)));
      expect(await targetsOf('original_muscle_targets'), {'shoulders': 18});
    });
  });

  test('E04-REQ-19.2 the import measures the past weeks at once, marked as assumed', () async {
    await repository.replaceAll(translate(sampleExport()));
    final session = await db.select(db.sessions).getSingle();
    final perWeek = (await db.select(db.weekSettings).getSingle()).sessionsPerWeek;
    final week = await db.select(db.plannedWeeks).getSingle();
    expect(week.weekStart, plannedWeekKey(DateTime.fromMillisecondsSinceEpoch(session.startedAt)));
    expect((week.plannedSessions, week.isComplete, week.isAssumed), (perWeek, perWeek == 1, true));
    expect(week.fluideGoal, isNotNull);
  });

  test('E06-REQ-51.2, 57.1 each imported session gets its program and the equipment of its exercises', () async {
    // Le développé couché réglé aux haltères dans la PWA ; une séance faite à la machine, notée sur la séance.
    final json = sampleExport().replaceFirst('"equip":"barre"', '"equip":"halteres"');
    final root = jsonDecode(json) as Map<String, dynamic>;
    ((root['sessions'] as List).single['entries'] as List)[1]['equip'] = 'machine';
    await repository.replaceAll(translate(jsonEncode(root)));
    final session = await db.select(db.sessions).getSingle();
    final template = await db.select(db.sessionTemplates).getSingle();
    expect(session.programId, template.programId);
    expect(
      {for (final e in await db.select(db.sessionEntries).get()) e.exerciseId: e.equipment},
      {'developpe-couche-avec-barre': Equipment.dumbbell, 'rowing-assis-a-la-poulie': Equipment.machine},
    );
  });

  test('AD-6: displayed load and pulley ratio stored, no real load column', () async {
    await repository.replaceAll(translate(sampleExport()));
    final sets = await db.select(db.workoutSets).get();
    final pulley = sets.firstWhere((s) => s.pulleyRatio != null);
    expect(pulley.weightKg, 20);
    expect(pulley.pulleyRatio, 0.5);
    final columns = await db.customSelect('PRAGMA table_info(sets)').get();
    expect(columns.map((c) => c.read<String>('name')), [
      'id',
      'entry_id',
      'position',
      'weight_kg',
      'pulley_ratio',
      'reps',
      'rpe',
    ]);
  });

  test('enum values are stored as English keys', () async {
    await repository.replaceAll(translate(sampleExport()));
    final row = await db.customSelect('SELECT muscle, status, goal FROM muscle_settings').getSingle();
    expect(
      [row.read<String>('muscle'), row.read<String>('status'), row.read<String>('goal')],
      ['shoulders', 'weak_point', 'hypertrophy'],
    );
    final pref = await db
        .customSelect("SELECT preference FROM exercise_settings WHERE pulley_ratio IS NULL")
        .getSingle();
    expect(pref.read<String>('preference'), Preference.favorite.key);
  });

  test('a second import replaces everything', () async {
    await repository.replaceAll(translate(sampleExport(load: 60, templateName: 'Ancienne')));
    await repository.replaceAll(translate(sampleExport(load: 80, templateName: 'Nouvelle')));
    final templates = await db.select(db.sessionTemplates).get();
    expect(templates.map((t) => t.name), ['Nouvelle']);
    expect(await db.select(db.sessions).get(), hasLength(1));
    final loads = (await db.select(db.templateItems).get()).map((i) => i.referenceWeightKg);
    expect(loads, contains(80.0));
  });

  test('E06-REQ-32.7 a new import shows Your history is in again, the other explanations stay read', () async {
    await repository.replaceAll(translate(sampleExport()));
    for (final key in ['history_in', 'session_proposal']) {
      await db.into(db.seenExplanations).insert(SeenExplanationsCompanion.insert(key: key, seenAt: 0));
    }
    await repository.replaceAll(translate(sampleExport()));
    final seen = [for (final e in await db.select(db.seenExplanations).get()) e.key];
    expect(seen, ['session_proposal']);
  });

  test('E01-REQ-18.3 a failed write leaves the previous data intact', () async {
    await repository.replaceAll(translate(sampleExport(templateName: 'Avant')));
    final good = translate(sampleExport(templateName: 'Après'));
    // Deux séries avec le même id : la dernière écriture échoue, au milieu de la transaction.
    final broken = ImportedData(
      muscleSettings: good.muscleSettings,
      weekSetting: good.weekSetting,
      places: good.places,
      exerciseSettings: good.exerciseSettings,
      circuits: good.circuits,
      programs: good.programs,
      programWeekDays: good.programWeekDays,
      sessionTemplates: good.sessionTemplates,
      templateItems: good.templateItems,
      sessions: good.sessions,
      sessionEntries: good.sessionEntries,
      sets: [...good.sets, good.sets.first],
    );
    expect(await repository.replaceAll(broken), isA<Error<void>>());
    expect((await db.select(db.sessionTemplates).get()).map((t) => t.name), ['Avant']);
    expect(await db.select(db.workoutSets).get(), hasLength(2));
    expect(await db.select(db.places).get(), hasLength(3));
  });

  test('ProgramRepository reads the active templates with their loads', () async {
    await repository.replaceAll(translate(sampleExport(load: 62.5)));
    final result = await ProgramRepository(db, catalogue).loadActiveProgram();
    final program = (result as Ok).value!;
    expect(program.name, 'Haut / Bas');
    final template = program.templates.single;
    expect(template.weekdays, [0]);
    expect(template.items.map((i) => i.name), ['Barbell bench press', 'Seated cable row']);
    expect(template.items.first.referenceWeightKg, 62.5);
    expect(template.items.last.equipment, Equipment.cable);
    expect(template.items.last.pulleyRatio, 0.5);
  });

  test('ProgramRepository shows a load in the equipment chosen in the PWA', () async {
    final json = pwaExport(
      exercises: [pwaExercise('b', 'Développé couché avec barre', equip: 'halteres')],
      programs: [
        {'id': 'p', 'name': 'Haut', 'templates': [], 'week': null},
      ],
      programId: 'p',
      templates: [
        {
          'id': 'ta',
          'name': 'Haut A',
          'items': [
            pwaItem('b', extra: {'weight': 24}),
          ],
        },
      ],
    );
    await repository.replaceAll(translate(json));
    final program = ((await ProgramRepository(db, catalogue).loadActiveProgram()) as Ok).value!;
    expect(program.templates.single.items.single.equipment, Equipment.dumbbell);
  });

  test('ProgramRepository: empty app has no active program', () async {
    final result = await ProgramRepository(db, catalogue).loadActiveProgram();
    expect((result as Ok).value, isNull);
  });
}
