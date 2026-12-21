// ViewModel de « Mes données » : l'export ouvre la feuille de partage avec la sauvegarde ; un échec est signalé ;
// aucun appel réseau, à l'export comme à l'import (INV-5, INV-6).

import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/ui/data/data_view_model.dart';
import 'package:fluide/ui/data_import/pwa_import_view_model.dart';
import 'package:fluide/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/fakes.dart';
import '../fixtures/pwa_export.dart';

/// Dépôt dont l'export échoue toujours.
class _FailingExportRepository extends ImportRepository {
  _FailingExportRepository(super.db, super.catalogue);

  @override
  Future<Result<String>> exportBackup() async => Result.error(StateError('base illisible'));
}

class _NoNetwork extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('Aucun appel réseau à l\'export ni à l\'import (INV-5)');
  }
}

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late FakeFileSharer sharer;
  late DataViewModel vm;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    sharer = FakeFileSharer();
    vm = DataViewModel(
      importRepository: ImportRepository(db, catalogue),
      fileSharer: sharer,
      workoutRepository: WorkoutRepository(db, catalogue),
      now: () => DateTime(2026, 12, 21, 22, 30),
    );
    await ImportRepository(db, catalogue).replaceAll(translatePwaExport(fullExport(), catalogue).data);
  });
  tearDown(() async {
    vm.dispose();
    await db.close();
  });

  test('E01-REQ-20.3 export opens the share sheet with the dated backup file', () async {
    const button = Rect.fromLTWH(16, 120, 358, 40);
    await vm.exportData.execute(button);
    expect(vm.exportFailed, isFalse);
    // iPad : la feuille part de la zone du bouton.
    expect(sharer.origins.single, button);
    final (fileName, content) = sharer.shared.single;
    expect(fileName, 'fluide-sauvegarde-2026-12-21.json');
    final root = jsonDecode(content) as Map<String, Object?>;
    expect(root['format'], 'fluide-backup');
    expect((root['tables'] as Map)['sessions'], hasLength(2));
  });

  test('E01-REQ-20.3 a failed export shares nothing and says so', () async {
    final failing = DataViewModel(
      importRepository: _FailingExportRepository(db, catalogue),
      fileSharer: sharer,
      workoutRepository: WorkoutRepository(db, catalogue),
    );
    addTearDown(failing.dispose);
    await failing.exportData.execute(null);
    expect(failing.exportFailed, isTrue);
    expect(sharer.shared, isEmpty);
  });

  test('E01-REQ-20.3 a share sheet that cannot open is reported', () async {
    sharer.failure = StateError('feuille indisponible');
    await vm.exportData.execute(null);
    expect(vm.exportFailed, isTrue);
  });

  test('no import from Mes données while a workout runs; export still possible', () async {
    await pumpEventQueue();
    expect(vm.importBlocked, isFalse);
    final items = await db.select(db.templateItems).get();
    final workouts = WorkoutRepository(db, catalogue);
    expect(await workouts.launch(items.first.templateId), isA<Ok<String>>());
    await pumpEventQueue();
    expect(vm.importBlocked, isTrue);

    await vm.exportData.execute(null);
    expect(vm.exportFailed, isFalse);
    expect(sharer.shared, hasLength(1));

    expect(await workouts.abandon(), isA<Ok<void>>());
    await pumpEventQueue();
    expect(vm.importBlocked, isFalse);
  });

  test('INV-5 export, then import of the backup on another phone: no network call', () async {
    final noNetwork = _NoNetwork();
    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final picker = FakeJsonFilePicker();
    final importVm = PwaImportViewModel(
      importRepository: ImportRepository(other, catalogue),
      programRepository: ProgramRepository(other, catalogue),
      filePicker: picker,
    );
    addTearDown(importVm.dispose);
    await HttpOverrides.runZoned(() async {
      await vm.exportData.execute(null);
      picker.content = sharer.shared.single.$2;
      await importVm.pickFile.execute();
      await importVm.confirmImport.execute();
    }, createHttpClient: noNetwork.createHttpClient);
    expect(noNetwork.attempts, 0);
    expect(importVm.imported, isTrue);
    expect(await other.select(other.workoutSets).get(), hasLength(7));
  });
}
