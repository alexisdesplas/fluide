// Migration de la base v1 → v2 (E08) : profil et séances prévues ajoutés, données gardées.

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late Directory dir;

  setUpAll(() {
    catalogue = loadTestCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() => dir = Directory.systemTemp.createTempSync('fluide_migration'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('schema version is 2', () {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(db.schemaVersion, 2);
  });

  test('a v1 database opens in v2: data kept, profiles and planned_weeks created', () async {
    final file = File('${dir.path}/fluide.sqlite');
    // Base v1 : la v2 sans ses deux nouvelles tables (rien d'autre n'a changé entre les deux versions).
    var db = AppDatabase(NativeDatabase(file));
    await ImportRepository(db, catalogue).replaceAll(translatePwaExport(sampleExport(), catalogue).data);
    await db.customStatement('DROP TABLE profiles');
    await db.customStatement('DROP TABLE planned_weeks');
    await db.customStatement('PRAGMA user_version = 1');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 2);
    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await db.select(db.plannedWeeks).get(), isEmpty);
    expect((await db.select(db.sessionTemplates).get()).map((t) => t.name), ['Haut A']);
    expect(await db.select(db.workoutSets).get(), hasLength(2));
  });
}
