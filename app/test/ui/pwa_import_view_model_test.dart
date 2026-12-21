// ViewModel de l'import : aperçu sans écriture, confirmation, fichier tronqué, sauvegarde v1, fichiers refusés,
// aucun appel réseau (INV-5).

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fluide/data/backup/backup_format.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/imported_data.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/pwa_import/import_issue.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/ui/data_import/pwa_import_view_model.dart';
import 'package:fluide/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/fakes.dart';
import '../fixtures/pwa_export.dart';

/// Dépôt dont l'écriture échoue toujours.
class _FailingImportRepository extends ImportRepository {
  _FailingImportRepository(super.db, super.catalogue);

  @override
  Future<Result<void>> replaceAll(ImportedData data) async => Result.error(StateError('disque plein'));
}

class _NoNetwork extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('Aucun appel réseau pendant l\'import (INV-5)');
  }
}

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late FakeJsonFilePicker picker;
  late PwaImportViewModel vm;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    picker = FakeJsonFilePicker();
    vm = PwaImportViewModel(
      importRepository: ImportRepository(db, catalogue),
      programRepository: ProgramRepository(db, catalogue),
      filePicker: picker,
    );
  });
  tearDown(() async {
    vm.dispose();
    await db.close();
  });

  Future<List<String>> templateNames() async => [for (final t in await db.select(db.sessionTemplates).get()) t.name];

  test('picking reads the whole file and shows a preview without writing anything', () async {
    picker.content = pwaExport(
      exercises: [pwaExercise('b', 'Développé couché avec barre'), pwaExercise('x', 'Développé licorne')],
      templates: [
        {
          'id': 'ta',
          'name': 'Haut A',
          'items': [pwaItem('b'), pwaItem('x')],
        },
      ],
    );
    await vm.pickFile.execute();
    expect(picker.calls, 1);
    expect(vm.preview, isNotNull);
    expect(vm.hasExistingData, isFalse);
    expect(vm.issues.single.kind, ImportIssueKind.unknownExercise);
    expect(vm.imported, isFalse);
    expect(await db.hasUserData(), isFalse);
  });

  test('confirming writes the data and reads back the templates with their loads', () async {
    picker.content = sampleExport(load: 62.5);
    await vm.pickFile.execute();
    await vm.confirmImport.execute();
    expect(vm.imported, isTrue);
    expect(vm.error, isNull);
    final template = vm.result!.templates.single;
    expect(template.name, 'Haut A');
    expect(template.items.first.referenceWeightKg, 62.5);
    expect(await templateNames(), ['Haut A']);
  });

  test('existing data is detected before the import', () async {
    await ImportRepository(
      db,
      catalogue,
    ).replaceAll(translatePwaExport(sampleExport(templateName: 'Avant'), catalogue).data);
    picker.content = sampleExport(templateName: 'Après');
    await vm.pickFile.execute();
    expect(vm.hasExistingData, isTrue);
    expect(await templateNames(), ['Avant']);
  });

  test('E01-REQ-18.3 truncated file: « Fichier illisible », data unchanged', () async {
    await ImportRepository(
      db,
      catalogue,
    ).replaceAll(translatePwaExport(sampleExport(templateName: 'Avant'), catalogue).data);
    final json = sampleExport(templateName: 'Après');
    picker.content = json.substring(0, json.length - 40);
    await vm.pickFile.execute();
    expect(vm.error, PwaImportError.unreadableFile);
    expect(vm.preview, isNull);
    await vm.confirmImport.execute();
    expect(vm.imported, isFalse);
    expect(await templateNames(), ['Avant']);
  });

  test('closing the file picker changes nothing', () async {
    picker.content = null;
    await vm.pickFile.execute();
    expect(vm.preview, isNull);
    expect(vm.error, isNull);
    expect(await db.hasUserData(), isFalse);
  });

  test('E01-REQ-18.3 failed write: error shown, preview kept, data unchanged', () async {
    await ImportRepository(
      db,
      catalogue,
    ).replaceAll(translatePwaExport(sampleExport(templateName: 'Avant'), catalogue).data);
    final failing = PwaImportViewModel(
      importRepository: _FailingImportRepository(db, catalogue),
      programRepository: ProgramRepository(db, catalogue),
      filePicker: FakeJsonFilePicker(sampleExport(templateName: 'Après')),
    );
    addTearDown(failing.dispose);
    await failing.pickFile.execute();
    await failing.confirmImport.execute();
    expect(failing.error, PwaImportError.writeFailed);
    expect(failing.confirmImport.error, isTrue);
    expect(failing.imported, isFalse);
    expect(failing.preview, isNotNull);
    expect(await templateNames(), ['Avant']);
  });

  test('a picker failure keeps a valid preview', () async {
    picker.content = sampleExport();
    await vm.pickFile.execute();
    final preview = vm.preview;
    expect(preview, isNotNull);
    picker.failure = StateError('sélecteur indisponible');
    await vm.pickFile.execute();
    expect(vm.error, PwaImportError.pickerFailed);
    expect(vm.preview, same(preview));
  });

  test('the result follows the database after the import', () async {
    picker.content = sampleExport(templateName: 'Haut A');
    await vm.pickFile.execute();
    await vm.confirmImport.execute();
    expect(vm.result!.templates.single.name, 'Haut A');
    await (db.update(db.sessionTemplates)).write(const SessionTemplatesCompanion(name: Value('Haut A bis')));
    await pumpEventQueue();
    expect(vm.result!.templates.single.name, 'Haut A bis');
  });

  test('INV-5 the whole import makes no network call', () async {
    final noNetwork = _NoNetwork();
    await HttpOverrides.runZoned(() async {
      picker.content = sampleExport();
      await vm.pickFile.execute();
      await vm.confirmImport.execute();
    }, createHttpClient: noNetwork.createHttpClient);
    expect(noNetwork.attempts, 0);
    expect(vm.imported, isTrue);
  });

  group('backup v1', () {
    Future<String> backupOf(String pwaJson) async {
      final other = AppDatabase(NativeDatabase.memory());
      addTearDown(other.close);
      final repo = ImportRepository(other, catalogue);
      await repo.replaceAll(translatePwaExport(pwaJson, catalogue).data);
      return ((await repo.exportBackup()) as Ok<String>).value;
    }

    Future<void> seed(String templateName) => ImportRepository(
      db,
      catalogue,
    ).replaceAll(translatePwaExport(sampleExport(templateName: templateName), catalogue).data);

    test('E01-REQ-21.1 a backup is previewed, then restored after confirmation', () async {
      await seed('Avant');
      picker.content = await backupOf(fullExport());
      await vm.pickFile.execute();
      expect(vm.error, isNull);
      expect(vm.preview, isA<BackupImportFile>());
      expect(vm.summary!.templates, 2);
      expect(vm.summary!.sessions, 2);
      expect(vm.issues, isEmpty);
      expect(vm.hasExistingData, isTrue, reason: 'INV-1 : confirmation avant de remplacer');
      expect(await templateNames(), ['Avant']);

      await vm.confirmImport.execute();
      expect(vm.imported, isTrue);
      expect(await templateNames(), unorderedEquals(['Haut A', 'Full body']));
      expect(vm.result!.name, 'Haut / Bas');
      expect(vm.result!.templates.single.items.map((i) => i.referenceWeightKg), [5, 62.5, 45.4]);
    });

    for (final (name, content, expected) in <(String, String Function(String backup), PwaImportError)>[
      (
        'E01-REQ-23.1 a photo',
        (_) => utf8.decode([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46], allowMalformed: true),
        PwaImportError.notFluideFile,
      ),
      ('E01-REQ-23.1 JSON from elsewhere', (_) => '{"name": "Liste de courses"}', PwaImportError.notFluideFile),
      (
        'E01-REQ-23.2 a newer schema',
        (backup) => jsonEncode({...jsonDecode(backup) as Map<String, Object?>, 'schema': db.schemaVersion + 1}),
        PwaImportError.newerBackup,
      ),
      ('E01-REQ-23.4 a cut backup', (backup) => backup.substring(0, backup.length - 30), PwaImportError.unreadableFile),
      (
        'E01-REQ-23.4 an unknown table',
        (backup) {
          final root = jsonDecode(backup) as Map<String, dynamic>;
          root['tables']['habits'] = [];
          return jsonEncode(root);
        },
        PwaImportError.unreadableFile,
      ),
    ]) {
      test('$name is refused with its reason, data unchanged', () async {
        await seed('Avant');
        final valid = await backupOf(fullExport());
        // Un aperçu valide d'abord : le refus l'efface, rien ne peut être confirmé.
        picker.content = valid;
        await vm.pickFile.execute();
        expect(vm.preview, isNotNull);

        picker.content = content(valid);
        await vm.pickFile.execute();
        expect(vm.error, expected);
        expect(vm.pickFile.error, isTrue);
        expect(vm.preview, isNull);
        await vm.confirmImport.execute();
        expect(vm.imported, isFalse);
        expect(await templateNames(), ['Avant']);
      });
    }

    test('a backup written by the app reads back with the same format and schema', () async {
      final root = jsonDecode(await backupOf(sampleExport())) as Map<String, Object?>;
      expect(root['format'], backupFormat);
      expect(root['schema'], db.schemaVersion);
    });
  });
}
