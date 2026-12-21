// ViewModel de l'import : aperçu sans écriture, confirmation, fichier tronqué, aucun appel réseau (INV-5).

import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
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
}
