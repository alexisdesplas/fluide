// Sauvegarde et restauration par le dépôt : aller-retour sur toutes les tables, schéma antérieur, fichiers refusés.

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fluide/data/backup/backup_format.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/focus_repository.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

/// Les semaines prévues telles que les écrivaient les schémas 5 à 7 : sans leur mesure ni leur origine (E04).
void withoutWeekMeasure(Map<String, dynamic> root) {
  for (final row in (root['tables'] as Map<String, dynamic>)['planned_weeks'] as List) {
    (row as Map)
      ..remove('fluide_goal')
      ..remove('is_complete')
      ..remove('is_assumed');
  }
}

/// Une sauvegarde d'un schéma antérieur au 9 : les cibles d'origine n'y étaient pas (E01-REQ-26).
void withoutOriginalTargets(Map<String, dynamic> root) =>
    (root['tables'] as Map<String, dynamic>).remove('original_muscle_targets');

/// Une sauvegarde d'un schéma antérieur au 10 : ni bloc, ni séance de deload (E06). Le bloc y revient à la restauration.
void withoutBlocks(Map<String, dynamic> root) {
  final tables = withoutBlockReviews(root)..remove('blocks');
  for (final row in tables['sessions'] as List) {
    (row as Map).remove('is_deload');
  }
}

/// Une sauvegarde d'un schéma antérieur au 12 : ni bilan de bloc, ni ajustement décidé (E06, story 3).
Map<String, dynamic> withoutBlockReviews(Map<String, dynamic> root) => root['tables'] as Map<String, dynamic>
  ..remove('block_reviews')
  ..remove('block_adjustments');

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late ImportRepository repository;
  final exportedAt = DateTime.utc(2026, 12, 21, 8);

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = ImportRepository(db, catalogue, now: () => exportedAt);
  });
  tearDown(() => db.close());

  /// Toutes les lignes de la base, table par table, dans l'ordre de leur clé primaire.
  Future<Map<String, List<Map<String, Object?>>>> dump(
    AppDatabase database,
  ) async => {
    for (final table in database.allTables)
      table.actualTableName: [
        for (final row
            in await database
                .customSelect(
                  'SELECT * FROM "${table.actualTableName}" '
                  'ORDER BY ${table.$primaryKey.map((c) => '"${c.name}"').join(', ')}',
                )
                .get())
          row.data,
      ],
  };

  Future<String> exportOf(ImportRepository repo) async =>
      ((await repo.exportBackup()) as Ok<String>).value;

  ImportFile read(ImportRepository repo, String content) =>
      ((repo.readFile(content)) as Ok<ImportFile>).value;

  BackupFailure? refusal(String content) =>
      switch (repository.readFile(content)) {
        Error(error: final BackupException e) => e.failure,
        _ => null,
      };

  Future<void> importPwa(String json) async => expect(
    await repository.replaceAll(translatePwaExport(json, catalogue).data),
    isA<Ok<void>>(),
  );

  /// Lance une séance sur la première séance type qui a des exercices : remplit la séance en cours (E02) et les
  /// colonnes copiées au lancement (prescription, reps prévues…).
  Future<void> launchWorkout() async {
    final templateId =
        (await db.select(db.templateItems).get()).first.templateId;
    expect(
      await WorkoutRepository(db, catalogue, now: () => exportedAt).launch(templateId),
      isA<Ok<String>>(),
    );
  }

  /// Colonnes ajoutées après le schéma 1 (migrations 2 à 7 de la base) : absentes d'une sauvegarde du schéma 1.
  const addedAfterSchema1 = {
    'session_entries': [
      'planned_sets',
      'reps_min',
      'reps_max',
      'rest_seconds',
      'planned_weight_kg',
      'group_key',
      'rounds',
      'every_seconds',
      'off_seconds',
      'time_seconds',
      'template_item_id',
      'swap_reason',
      'is_kept_in_template',
      'planned_reps',
    ],
    'template_items': ['reference_rpe', 'reference_reps'],
    'exercise_settings': ['focused_at'],
  };

  test('E01-REQ-20.2 the export has the format, the database schema and one key per table of the database', () async {
    await importPwa(fullExport());
    final root = jsonDecode(await exportOf(repository)) as Map<String, Object?>;
    expect(root['format'], 'fluide-backup');
    expect(root['schema'], db.schemaVersion);
    expect(root['exported_at'], exportedAt.millisecondsSinceEpoch);
    // Une table ajoutée à la base sans entrer dans l'export (userTablesLeavesFirst) fait échouer ce test.
    expect((root['tables'] as Map).keys.toSet(), {
      for (final t in db.allTables) t.actualTableName,
    });
  });

  test('E01-REQ-20.1, 21.1 round trip: every table, row by row, identical; re-export identical but exported_at', () async {
    await importPwa(fullExport());
    await launchWorkout();
    // Profil, séances prévues (E08) et explications vues (E04) : l'import PWA ne les remplit pas.
    final settings = SettingsRepository(db);
    final at = DateTime(2026, 12, 21, 9);
    expect(
      await settings.saveProfile(
        goal: GlobalGoal.muscleGain,
        physique: PhysiqueTarget.gymnast,
        now: at,
      ),
      isA<Ok<void>>(),
    );
    expect(await settings.recordPlannedWeeks(at), isA<Ok<void>>());
    expect(await ExplanationRepository(db).markSeen(Explanation.sessionProposal), isA<Ok<void>>());
    // Un bilan de bloc ouvert et un ajustement décidé, qui attend son lundi (E06, story 3).
    await db.into(db.blockReviews).insert(BlockReviewsCompanion.insert(startWeek: '2026-11-23', openedAt: 1));
    final item = (await db.select(db.templateItems).get()).firstWhere((i) => i.exerciseId != null);
    await db
        .into(db.blockAdjustments)
        .insert(
          BlockAdjustmentsCompanion.insert(
            startWeek: '2026-11-23',
            templateItemId: item.id,
            exerciseId: item.exerciseId!,
            muscle: Muscle.shoulders,
            setsFrom: 3,
            setsTo: 5,
            isAccepted: true,
            appliesOn: '2026-12-28',
          ),
        );
    final before = await dump(db);
    expect(
      before['active_workouts'],
      hasLength(1),
      reason: 'la séance en cours part aussi dans la sauvegarde',
    );
    for (final MapEntry(key: table, value: rows) in before.entries) {
      expect(rows, isNotEmpty, reason: 'l\'export de test doit remplir $table');
    }
    final backup = await exportOf(repository);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(
      other,
      catalogue,
      now: () => exportedAt.add(const Duration(days: 3)),
    );
    final file = read(restoring, backup);
    expect(file, isA<BackupImportFile>());
    expect(file.issues, isEmpty);
    expect(file.summary.programs, 2);
    expect(file.summary.templates, 2);
    expect(file.summary.circuits, 1);
    expect(file.summary.week!.sessionsPerWeek, 4);
    expect(await restoring.replaceWith(file), isA<Ok<void>>());

    expect(await dump(other), before);
    final again = jsonDecode(await exportOf(restoring)) as Map<String, Object?>;
    final first = jsonDecode(backup) as Map<String, Object?>;
    expect(again['exported_at'], isNot(first['exported_at']));
    expect(
      {...again}..remove('exported_at'),
      {...first}..remove('exported_at'),
    );
  });

  test('E05 places described in Mes lieux leave with the backup and come back on restore', () async {
    final places = PlacesRepository(db);
    final home = PlaceDescription(
      kind: PlaceKind.home,
      families: const [EquipmentFamily.dumbbell, EquipmentFamily.bodyweight],
      dumbbellsKg: const [8, 12],
      extras: const [PlaceExtra.bench],
    );
    final street = PlaceDescription(
      kind: PlaceKind.street,
      families: const [EquipmentFamily.bodyweight],
      extras: const [PlaceExtra.pullup, PlaceExtra.rings],
    );
    expect(await places.save(home), isA<Ok<void>>());
    expect(await places.save(street), isA<Ok<void>>());
    final backup = await exportOf(repository);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(
      await restoring.replaceWith(read(restoring, backup)),
      isA<Ok<void>>(),
    );

    final restored = await PlacesRepository(other).loadAll();
    expect(restored, isA<Ok<Map<PlaceKind, PlaceDescription?>>>());
    final value = (restored as Ok<Map<PlaceKind, PlaceDescription?>>).value;
    expect(value[PlaceKind.home], home);
    expect(value[PlaceKind.street], street);
    expect(value[PlaceKind.gym], PlaceDescription.gym);
  });

  test('E03 story 3.3: the movements to progress and the order of their choice survive a backup', () async {
    await importPwa(fullExport());
    final ids = <String>{for (final i in await db.select(db.templateItems).get()) ?i.exerciseId}.take(2).toList();
    var clock = DateTime.utc(2026, 12, 20);
    final focus = FocusRepository(db, catalogue, now: () => clock = clock.add(const Duration(minutes: 1)));
    for (final id in ids) {
      expect(await focus.choose(id), isA<Ok<String?>>());
    }
    final backup = await exportOf(repository);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(await restoring.replaceWith(read(restoring, backup)), isA<Ok<void>>());
    final restored = await FocusRepository(other, catalogue).loadFocus();
    expect([for (final m in (restored as Ok).value.movements) m.exerciseId], ids);
  });

  test('a backup replaces existing data in one transaction', () async {
    await importPwa(fullExport());
    final backup = await exportOf(repository);
    await importPwa(sampleExport(templateName: 'Autre'));
    expect(
      await repository.replaceWith(read(repository, backup)),
      isA<Ok<void>>(),
    );
    final names = [
      for (final t in await db.select(db.sessionTemplates).get()) t.name,
    ];
    expect(names, unorderedEquals(['Haut A', 'Full body']));
  });

  test('a failed restore leaves the previous data intact', () async {
    await importPwa(sampleExport(templateName: 'Avant'));
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    // Une séance qui cite un lieu absent : la clé étrangère fait échouer l'écriture, en fin de transaction.
    (root['tables']['sessions'] as List).first['place_id'] = 'nulle-part';
    expect(
      await repository.replaceWith(read(repository, jsonEncode(root))),
      isA<Error<void>>(),
    );
    expect(
      [for (final t in await db.select(db.sessionTemplates).get()) t.name],
      ['Avant'],
    );
  });

  test(
    'E01-REQ-22.1 a schema 1 backup is migrated, then restored without loss',
    () async {
      final json = File('test/fixtures/backup_schema_1.json')
          .readAsStringSync();
      // Schéma 2 fictif : la colonne reference_load_kg du schéma 1 s'appelle reference_weight_kg.
      BackupTables renameLoad(BackupTables tables) => {
        ...tables,
        'template_items': [
          for (final row
              in tables['template_items'] ?? const <Map<String, Object?>>[])
            {
              for (final MapEntry(:key, :value) in row.entries)
                if (key == 'reference_load_kg')
                  'reference_weight_kg': value
                else
                  key: value,
            },
        ],
      };
      final migrating = ImportRepository(
        db,
        catalogue,
        backupSchema: 2,
        backupMigrations: {1: renameLoad},
        now: () => exportedAt,
      );
      final file = read(migrating, json);
      expect(await migrating.replaceWith(file), isA<Ok<void>>());

      // Toute la base, table par table et ligne à ligne, égale au fichier migré ; table absente du fichier : vide.
      final fixture = renameLoad({
        for (final MapEntry(:key, :value)
            in ((jsonDecode(json) as Map)['tables'] as Map<String, Object?>)
                .entries)
          key: [
            for (final row in value as List)
              Map<String, Object?>.from(row as Map),
          ],
      });
      expect(fixture['template_items']!.map((r) => r['reference_weight_kg']), [
        62.5,
        45.4,
      ]);
      expect(
        fixture.containsKey('circuits'),
        isFalse,
        reason: 'le fixture laisse une table absente',
      );
      final restored = await dump(db);
      // Aucun bloc dans le fichier : il commence la semaine de la restauration (E06-REQ-02).
      expect(restored.remove('blocks'), [
        {'start_week': '2026-12-21', 'deload_week': null},
      ]);
      expect(restored.keys.toSet(), containsAll(fixture.keys));
      for (final MapEntry(key: table, value: rows) in restored.entries) {
        // Colonnes du fichier : égales ; colonnes ajoutées depuis (vraies migrations de la base) : comparées ailleurs.
        final columns =
            fixture[table]?.firstOrNull?.keys.toSet() ?? const <String>{};
        final projected = [
          for (final row in rows) {for (final c in columns) c: row[c]},
        ];
        expect(
          projected,
          unorderedEquals(fixture[table] ?? const []),
          reason: table,
        );
      }

      // Sans la migration, l'ancienne colonne n'existe plus : le fichier serait refusé. Le test prouve bien la migration.
      final unmigrated = ImportRepository(
        db,
        catalogue,
        backupSchema: 2,
        backupMigrations: const {},
      );
      expect(
        unmigrated.readFile(json),
        isA<Error<ImportFile>>().having(
          (e) => (e.error as BackupException).failure,
          'failure',
          BackupFailure.unreadable,
        ),
      );
    },
  );

  test('E01-REQ-22.1 a real schema 1 backup (before E02) is read by the current app without loss', () async {
    expect(db.schemaVersion, greaterThan(1));
    await importPwa(fullExport());
    final before = await dump(db);
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    // Sauvegarde telle que l'écrivait l'app au schéma 1 : sans la séance en cours ni les colonnes ajoutées depuis.
    root['schema'] = 1;
    final tables = root['tables'] as Map<String, dynamic>
      ..remove('active_workouts');
    withoutOriginalTargets(root);
    withoutBlocks(root);
    for (final MapEntry(key: table, value: columns)
        in addedAfterSchema1.entries) {
      for (final row in tables[table] as List) {
        (row as Map).removeWhere((key, _) => columns.contains(key));
      }
    }

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(
      await restoring.replaceWith(read(restoring, jsonEncode(root))),
      isA<Ok<void>>(),
    );
    // Colonnes ajoutées : null ou leur défaut, comme après la migration de la base. Rien d'autre ne change.
    expect(await dump(other), before);
  });

  test('a real schema 5 backup (E08, before story 3.3) keeps its profile and planned weeks, nothing chosen', () async {
    expect(db.schemaVersion, 12);
    await importPwa(fullExport());
    await launchWorkout();
    // Au schéma 5, l'import ne mesurait pas encore les semaines de la PWA.
    await db.delete(db.plannedWeeks).go();
    final settings = SettingsRepository(db);
    final at = DateTime(2026, 12, 21, 9);
    expect(
      await settings.saveProfile(goal: GlobalGoal.muscleGain, physique: PhysiqueTarget.gymnast, now: at),
      isA<Ok<void>>(),
    );
    expect(await settings.recordPlannedWeeks(at), isA<Ok<void>>());
    final before = await dump(db);
    expect(before['profiles'], hasLength(1));
    expect(before['planned_weeks'], isNotEmpty);
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    // Sauvegarde telle que l'écrivait main au schéma 5 (E08) : sans la colonne des mouvements à faire progresser.
    root['schema'] = 5;
    for (final row in (root['tables'] as Map<String, dynamic>)['exercise_settings'] as List) {
      (row as Map).remove('focused_at');
    }
    withoutWeekMeasure(root);
    withoutOriginalTargets(root);
    withoutBlocks(root);
    for (final row in (root['tables'] as Map<String, dynamic>)['active_workouts'] as List) {
      (row as Map)
        ..remove('clock_entry_id')
        ..remove('clock_ends_at')
        ..remove('clock_weight_kg')
        ..remove('clock_reps');
    }

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(await restoring.replaceWith(read(restoring, jsonEncode(root))), isA<Ok<void>>());
    // Profil, semaines prévues et séance en cours reviennent ; aucun mouvement choisi (focused_at null).
    expect(await dump(other), before);
  });

  test('a schema 6 backup (story 3.3, before E07) restores its running Séance, without a clock', () async {
    expect(db.schemaVersion, 12);
    await importPwa(fullExport());
    await launchWorkout();
    final workouts = WorkoutRepository(db, catalogue);
    expect(await workouts.startRest(90), isA<Ok<DateTime>>());
    final before = await dump(db);
    expect(before['active_workouts'], hasLength(1));
    expect(before['active_workouts']!.single['clock_ends_at'], isNull);
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    // Sauvegarde telle que l'écrivait main au schéma 6 : sans les colonnes du chrono des formats (E07).
    root['schema'] = 6;
    withoutOriginalTargets(root);
    withoutBlocks(root);
    for (final row in (root['tables'] as Map<String, dynamic>)['active_workouts'] as List) {
      (row as Map)
        ..remove('clock_entry_id')
        ..remove('clock_ends_at')
        ..remove('clock_weight_kg')
        ..remove('clock_reps');
    }

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(await restoring.replaceWith(read(restoring, jsonEncode(root))), isA<Ok<void>>());
    // La séance en cours et son repos reviennent ; pas de chrono (colonnes nulles).
    expect(await dump(other), before);
  });

  test('a schema 7 backup (E07, before E04) keeps its planned weeks, not measured yet', () async {
    await importPwa(fullExport());
    // Au schéma 7, l'import ne mesurait pas encore les semaines de la PWA.
    await db.delete(db.plannedWeeks).go();
    await db
        .into(db.plannedWeeks)
        .insert(PlannedWeeksCompanion.insert(weekStart: '2026-12-21', plannedSessions: 4));
    final before = await dump(db);
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    root['schema'] = 7;
    withoutWeekMeasure(root);
    withoutOriginalTargets(root);
    withoutBlocks(root);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(await restoring.replaceWith(read(restoring, jsonEncode(root))), isA<Ok<void>>());
    expect(await dump(other), before);
  });

  test('E04-REQ-19.1 a backup carries the measured weeks', () async {
    await importPwa(fullExport());
    await db.delete(db.plannedWeeks).go();
    await db
        .into(db.plannedWeeks)
        .insert(
          PlannedWeeksCompanion.insert(
            weekStart: '2026-12-14',
            plannedSessions: 4,
            fluideGoal: const Value(0.8125),
            isComplete: const Value(true),
            isAssumed: const Value(true),
          ),
        );
    final json = await exportOf(repository);
    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(await restoring.replaceWith(read(restoring, json)), isA<Ok<void>>());
    final week = await other.select(other.plannedWeeks).getSingle();
    expect([week.plannedSessions, week.fluideGoal, week.isComplete, week.isAssumed], [4, 0.8125, true, true]);
  });

  test('E04-REQ-20.1 a backup carries the explanations already seen; an import never brings them back', () async {
    await importPwa(fullExport());
    final explanations = ExplanationRepository(db);
    expect(await explanations.markSeen(Explanation.sessionProposal), isA<Ok<void>>());
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    Future<bool> seen() async => switch (await ExplanationRepository(other).isSeen(Explanation.sessionProposal)) {
      Ok(:final value) => value,
      Error(:final error) => throw error,
    };
    expect(await restoring.replaceWith(read(restoring, jsonEncode(root))), isA<Ok<void>>());
    expect(await seen(), isTrue);
    root['schema'] = 7;
    (root['tables'] as Map).remove('seen_explanations');
    withoutWeekMeasure(root);
    withoutOriginalTargets(root);
    withoutBlocks(root);
    expect(await restoring.replaceWith(read(restoring, jsonEncode(root))), isA<Ok<void>>());
    expect(await seen(), isTrue, reason: 'sauvegarde sans la table');
    expect(await restoring.replaceAll(translatePwaExport(fullExport(), catalogue).data), isA<Ok<void>>());
    expect(await seen(), isTrue, reason: 'import de la PWA');
  });

  test('E01-REQ-26.3, 26.4 a schema 8 backup follows the same rule after a real regeneration', () async {
    Future<List<Map<String, Object?>>> restoredFromSchema8() async {
      final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
      root['schema'] = 8;
      withoutOriginalTargets(root);
      withoutBlocks(root);
      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
      expect(await restoring.replaceWith(read(restoring, jsonEncode(root))), isA<Ok<void>>());
      return (await dump(other))['original_muscle_targets']!;
    }

    await importPwa(fullExport());
    // Le profil demandé après l'import n'est pas une regénération.
    expect(
      await SettingsRepository(db)
          .saveProfile(goal: GlobalGoal.muscleGain, physique: PhysiqueTarget.gymnast, now: DateTime(2026, 12, 21, 9)),
      isA<Ok<void>>(),
    );
    expect(await restoredFromSchema8(), [
      {'muscle': 'back', 'target_sets': 10},
      {'muscle': 'shoulders', 'target_sets': 18},
    ]);

    expect(await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue)), isA<Ok<void>>());
    expect(await restoredFromSchema8(), isEmpty, reason: 'cibles d\'origine déjà remplacées par la regénération');
  });

  test('E01-REQ-26.4 a schema 9 backup made after a regeneration brings the original targets back', () async {
    await importPwa(fullExport());
    expect(await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue)), isA<Ok<void>>());
    final before = await dump(db);
    expect(before['original_muscle_targets'], [
      {'muscle': 'back', 'target_sets': 10},
      {'muscle': 'shoulders', 'target_sets': 18},
    ]);
    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(await restoring.replaceWith(read(restoring, await exportOf(repository))), isA<Ok<void>>());
    expect(await dump(other), before);
  });

  test('a backup made while a clock runs carries it: entry, end time, load and reps (E07)', () async {
    await importPwa(fullExport());
    await launchWorkout();
    final row = await db.select(db.activeWorkouts).getSingle();
    final entry = await (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(row.sessionId))).get();
    await db
        .update(db.activeWorkouts)
        .write(
          ActiveWorkoutsCompanion(
            clockEntryId: Value(entry.first.id),
            clockEndsAt: const Value(9000),
            clockWeightKg: const Value(22.5),
            clockReps: const Value(6),
          ),
        );
    final before = await dump(db);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => exportedAt);
    expect(await restoring.replaceWith(read(restoring, await exportOf(repository))), isA<Ok<void>>());
    expect(await dump(other), before);
    expect((await other.select(other.activeWorkouts).getSingle()).clockReps, 6);
  });

  test('INV-1 a schema 9 backup with an active program starts its block the week of the restore', () async {
    await importPwa(fullExport());
    final before = await dump(db);
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    root['schema'] = 9;
    withoutBlocks(root);

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => DateTime(2027, 1, 13, 18));
    expect(await restoring.replaceWith(read(restoring, jsonEncode(root))), isA<Ok<void>>());
    expect(await dump(other), {
      ...before,
      'blocks': [
        {'start_week': '2027-01-11', 'deload_week': null},
      ],
    });
  });

  test('AD-12 a schema 10 backup brings back the same block and its advanced deload, even weeks later', () async {
    await importPwa(fullExport());
    expect(await BlockRepository(db, catalogue, now: () => exportedAt).advanceDeload(), isA<Ok<void>>());
    await launchWorkout();
    final before = await dump(db);
    expect(before['blocks'], [
      {'start_week': '2026-12-21', 'deload_week': '2026-12-21'},
    ]);
    expect(before['sessions']!.where((s) => s['is_deload'] == 1), hasLength(1));

    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final restoring = ImportRepository(other, catalogue, now: () => DateTime(2027, 2, 10));
    expect(await restoring.replaceWith(read(restoring, await exportOf(repository))), isA<Ok<void>>());
    expect(await dump(other), before);
  });

  test('a PWA export is still read', () {
    final file = read(repository, sampleExport());
    expect(file, isA<PwaImportFile>());
    expect(file.summary.templates, 1);
  });

  group('refused files: reason given, nothing written', () {
    late String valid;
    late Map<String, List<Map<String, Object?>>> before;

    setUp(() async {
      await importPwa(sampleExport(templateName: 'Avant'));
      valid = await exportOf(repository);
      before = await dump(db);
    });

    tearDown(
      () async => expect(await dump(db), before, reason: 'base inchangée'),
    );

    String edited(void Function(Map<String, dynamic> root) edit) {
      final root = jsonDecode(valid) as Map<String, dynamic>;
      edit(root);
      return jsonEncode(root);
    }

    test('E01-REQ-23.1 a photo', () {
      final photo = utf8.decode([
        0xFF,
        0xD8,
        0xFF,
        0xE0,
        0x00,
        0x10,
        0x4A,
        0x46,
        0x49,
        0x46,
      ], allowMalformed: true);
      expect(refusal(photo), BackupFailure.notFluideFile);
    });

    test('E01-REQ-23.1 JSON that is neither a backup nor a PWA export', () {
      expect(
        refusal('{"name": "Liste de courses", "items": []}'),
        BackupFailure.notFluideFile,
      );
      expect(refusal('[1, 2, 3]'), BackupFailure.notFluideFile);
      expect(refusal('"texte"'), BackupFailure.notFluideFile);
    });

    test('E01-REQ-23.2 a newer schema', () {
      expect(
        refusal(edited((r) => r['schema'] = db.schemaVersion + 1)),
        BackupFailure.newerSchema,
      );
    });

    test('E01-REQ-23.4 a cut backup', () {
      expect(
        refusal(valid.substring(0, valid.length ~/ 2)),
        BackupFailure.unreadable,
      );
    });

    test('E01-REQ-23.4 an unknown table', () {
      expect(
        refusal(edited((r) => r['tables']['habits'] = [])),
        BackupFailure.unreadable,
      );
    });

    test('E01-REQ-23.4 an unknown enum value', () {
      expect(
        refusal(
          edited(
            (r) => (r['tables']['muscle_settings'] as List).first['status'] =
                'maintien',
          ),
        ),
        BackupFailure.unreadable,
      );
    });

    test('E01-REQ-23.4 a required column missing', () {
      expect(
        refusal(
          edited((r) => (r['tables']['sets'] as List).first.remove('reps')),
        ),
        BackupFailure.unreadable,
      );
    });

    test('E01-REQ-23.4 a column the table does not have', () {
      expect(
        refusal(
          edited((r) => (r['tables']['sets'] as List).first['load_kg'] = 20),
        ),
        BackupFailure.unreadable,
      );
    });

    test('E01-REQ-26.4 damaged original targets, in a schema 9 backup or in the settings they come from', () {
      for (final damage in <void Function(Map<String, dynamic> row)>[
        (row) => row.remove('target_sets'),
        (row) => row['target_sets'] = 14.5,
        (row) => row['muscle'] = 'épaules',
      ]) {
        expect(
          refusal(edited((r) => damage((r['tables']['original_muscle_targets'] as List).first))),
          BackupFailure.unreadable,
        );
        expect(
          refusal(
            edited((r) {
              r['schema'] = 8;
              withoutOriginalTargets(r);
              damage((r['tables']['muscle_settings'] as List).first);
            }),
          ),
          BackupFailure.unreadable,
        );
      }
    });

    test('E01-REQ-23.4 a value of the wrong type', () {
      expect(
        refusal(
          edited((r) => (r['tables']['sets'] as List).first['reps'] = 8.5),
        ),
        BackupFailure.unreadable,
      );
      expect(
        refusal(
          edited(
            (r) => (r['tables']['places'] as List).first['equipment_families'] =
                'pas du JSON',
          ),
        ),
        BackupFailure.unreadable,
      );
    });
  });
}
