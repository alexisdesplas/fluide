// Sauvegarde et restauration par le dépôt : aller-retour sur toutes les tables, schéma antérieur, fichiers refusés.

import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:fluide/data/backup/backup_format.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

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
  Future<Map<String, List<Map<String, Object?>>>> dump(AppDatabase database) async => {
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

  Future<String> exportOf(ImportRepository repo) async => ((await repo.exportBackup()) as Ok<String>).value;

  ImportFile read(ImportRepository repo, String content) => ((repo.readFile(content)) as Ok<ImportFile>).value;

  BackupFailure? refusal(String content) => switch (repository.readFile(content)) {
    Error(error: final BackupException e) => e.failure,
    _ => null,
  };

  Future<void> importPwa(String json) async =>
      expect(await repository.replaceAll(translatePwaExport(json, catalogue).data), isA<Ok<void>>());

  test('E01-REQ-20.2 the export has the format, the database schema and one key per table of the database', () async {
    await importPwa(fullExport());
    final root = jsonDecode(await exportOf(repository)) as Map<String, Object?>;
    expect(root['format'], 'fluide-backup');
    expect(root['schema'], db.schemaVersion);
    expect(root['exported_at'], exportedAt.millisecondsSinceEpoch);
    // Une table ajoutée à la base sans entrer dans l'export (userTablesLeavesFirst) fait échouer ce test.
    expect((root['tables'] as Map).keys.toSet(), {for (final t in db.allTables) t.actualTableName});
  });

  test(
    'E01-REQ-20.1, 21.1 round trip: every table, row by row, identical; re-export identical but exported_at',
    () async {
      await importPwa(fullExport());
      final before = await dump(db);
      for (final MapEntry(key: table, value: rows) in before.entries) {
        expect(rows, isNotEmpty, reason: 'l\'export de test doit remplir $table');
      }
      final backup = await exportOf(repository);

      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final restoring = ImportRepository(other, catalogue, now: () => exportedAt.add(const Duration(days: 3)));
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
      expect({...again}..remove('exported_at'), {...first}..remove('exported_at'));
    },
  );

  test('a backup replaces existing data in one transaction', () async {
    await importPwa(fullExport());
    final backup = await exportOf(repository);
    await importPwa(sampleExport(templateName: 'Autre'));
    expect(await repository.replaceWith(read(repository, backup)), isA<Ok<void>>());
    final names = [for (final t in await db.select(db.sessionTemplates).get()) t.name];
    expect(names, unorderedEquals(['Haut A', 'Full body']));
  });

  test('a failed restore leaves the previous data intact', () async {
    await importPwa(sampleExport(templateName: 'Avant'));
    final root = jsonDecode(await exportOf(repository)) as Map<String, dynamic>;
    // Une séance qui cite un lieu absent : la clé étrangère fait échouer l'écriture, en fin de transaction.
    (root['tables']['sessions'] as List).first['place_id'] = 'nulle-part';
    expect(await repository.replaceWith(read(repository, jsonEncode(root))), isA<Error<void>>());
    expect([for (final t in await db.select(db.sessionTemplates).get()) t.name], ['Avant']);
  });

  test('E01-REQ-22.1 a schema 1 backup is migrated, then restored without loss', () async {
    final json = File('test/fixtures/backup_schema_1.json').readAsStringSync();
    // Schéma 2 fictif : la colonne reference_load_kg du schéma 1 s'appelle reference_weight_kg.
    BackupTables renameLoad(BackupTables tables) => {
      ...tables,
      'template_items': [
        for (final row in tables['template_items'] ?? const <Map<String, Object?>>[])
          {
            for (final MapEntry(:key, :value) in row.entries)
              if (key == 'reference_load_kg') 'reference_weight_kg': value else key: value,
          },
      ],
    };
    final migrating = ImportRepository(db, catalogue, backupSchema: 2, backupMigrations: {1: renameLoad});
    final file = read(migrating, json);
    expect(await migrating.replaceWith(file), isA<Ok<void>>());

    // Toute la base, table par table et ligne à ligne, égale au fichier migré ; table absente du fichier : vide.
    final fixture = renameLoad({
      for (final MapEntry(:key, :value) in ((jsonDecode(json) as Map)['tables'] as Map<String, Object?>).entries)
        key: [for (final row in value as List) Map<String, Object?>.from(row as Map)],
    });
    expect(fixture['template_items']!.map((r) => r['reference_weight_kg']), [62.5, 45.4]);
    expect(fixture.containsKey('circuits'), isFalse, reason: 'le fixture laisse une table absente');
    final restored = await dump(db);
    expect(restored.keys.toSet(), containsAll(fixture.keys));
    for (final MapEntry(key: table, value: rows) in restored.entries) {
      expect(rows, unorderedEquals(fixture[table] ?? const []), reason: table);
    }

    // Sans la migration, l'ancienne colonne n'existe plus : le fichier serait refusé. Le test prouve bien la migration.
    final unmigrated = ImportRepository(db, catalogue, backupSchema: 2, backupMigrations: const {});
    expect(
      unmigrated.readFile(json),
      isA<Error<ImportFile>>().having((e) => (e.error as BackupException).failure, 'failure', BackupFailure.unreadable),
    );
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

    tearDown(() async => expect(await dump(db), before, reason: 'base inchangée'));

    String edited(void Function(Map<String, dynamic> root) edit) {
      final root = jsonDecode(valid) as Map<String, dynamic>;
      edit(root);
      return jsonEncode(root);
    }

    test('E01-REQ-23.1 a photo', () {
      final photo = utf8.decode([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46], allowMalformed: true);
      expect(refusal(photo), BackupFailure.notFluideFile);
    });

    test('E01-REQ-23.1 JSON that is neither a backup nor a PWA export', () {
      expect(refusal('{"name": "Liste de courses", "items": []}'), BackupFailure.notFluideFile);
      expect(refusal('[1, 2, 3]'), BackupFailure.notFluideFile);
      expect(refusal('"texte"'), BackupFailure.notFluideFile);
    });

    test('E01-REQ-23.2 a newer schema', () {
      expect(refusal(edited((r) => r['schema'] = db.schemaVersion + 1)), BackupFailure.newerSchema);
    });

    test('E01-REQ-23.4 a cut backup', () {
      expect(refusal(valid.substring(0, valid.length ~/ 2)), BackupFailure.unreadable);
    });

    test('E01-REQ-23.4 an unknown table', () {
      expect(refusal(edited((r) => r['tables']['habits'] = [])), BackupFailure.unreadable);
    });

    test('E01-REQ-23.4 an unknown enum value', () {
      expect(
        refusal(edited((r) => (r['tables']['muscle_settings'] as List).first['status'] = 'maintien')),
        BackupFailure.unreadable,
      );
    });

    test('E01-REQ-23.4 a required column missing', () {
      expect(refusal(edited((r) => (r['tables']['sets'] as List).first.remove('reps'))), BackupFailure.unreadable);
    });

    test('E01-REQ-23.4 a column the table does not have', () {
      expect(refusal(edited((r) => (r['tables']['sets'] as List).first['load_kg'] = 20)), BackupFailure.unreadable);
    });

    test('E01-REQ-23.4 a value of the wrong type', () {
      expect(refusal(edited((r) => (r['tables']['sets'] as List).first['reps'] = 8.5)), BackupFailure.unreadable);
      expect(
        refusal(edited((r) => (r['tables']['places'] as List).first['equipment_families'] = 'pas du JSON')),
        BackupFailure.unreadable,
      );
    });
  });
}
