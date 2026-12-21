// Parcours à l'écran : Mes données (export, import), sélecteur, rejets avant « Importer », confirmation, Annuler,
// résultat, fichiers refusés avec leur raison.

import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/services/json_file_picker.dart';
import 'package:fluide/l10n/fr.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:fluide/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/pwa_export.dart';

/// Plateforme de sélection simulée : garde les filtres demandés.
class _RecordingFilePickerPlatform extends FilePickerPlatform {
  FileType? type;
  List<String>? allowedExtensions;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.type = type;
    this.allowedExtensions = allowedExtensions;
    return null;
  }
}

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late FakeJsonFilePicker picker;
  late FakeFileSharer sharer;

  setUpAll(() {
    catalogue = loadTestCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, filePicker: picker, fileSharer: sharer));
    await tester.pumpAndSettle();
  }

  // Données déjà là : un import passé, profil compris (sinon l'accueil demande d'abord le profil, E01-REQ-03.2).
  Future<void> seed(WidgetTester tester, String templateName) => tester.runAsync(() async {
    await ImportRepository(
      db,
      catalogue,
    ).replaceAll(translatePwaExport(sampleExport(templateName: templateName), catalogue).data);
    await SettingsRepository(db)
        .saveProfile(goal: GlobalGoal.muscleGain, physique: PhysiqueTarget.swimmer, now: DateTime(2026, 12, 21));
  });

  Future<List<String>> templateNames(WidgetTester tester) async =>
      (await tester.runAsync(() => db.select(db.sessionTemplates).get()))!.map((t) => t.name).toList();

  /// Accueil › Mes données › Importer un fichier.
  Future<void> openImportFromDataScreen(WidgetTester tester) async {
    await tester.tap(find.byTooltip(Fr.myData));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Fr.importFile));
    await tester.pumpAndSettle();
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    picker = FakeJsonFilePicker();
    sharer = FakeFileSharer();
  });
  tearDown(() => db.close());

  test('E01-REQ-16.1 the phone file picker is filtered on JSON', () async {
    final platform = _RecordingFilePickerPlatform();
    FilePickerPlatform.instance = platform;
    await const PlatformJsonFilePicker().pickJson();
    expect(platform.type, FileType.custom);
    expect(platform.allowedExtensions, ['json']);
  });

  testWidgets('E01-REQ-16.1 tapping « Importer mes données » opens the file picker', (tester) async {
    await pumpApp(tester);
    expect(find.text(Fr.welcomeTitle), findsOneWidget, reason: 'app vide : l\'écran de bienvenue propose l\'import');
    await tester.tap(find.text(Fr.importMyData));
    await tester.pumpAndSettle();
    expect(picker.calls, 1);
    // Sélecteur fermé : l'écran d'import propose de choisir un fichier.
    expect(find.text(Fr.chooseFile), findsOneWidget);
  });

  testWidgets('E01-REQ-17.4 issues are listed before the import button, then the result shows the loads', (
    tester,
  ) async {
    picker.content = pwaExport(
      exercises: [
        pwaExercise('b', 'Développé couché avec barre'),
        pwaExercise('r', 'Rowing assis à la poulie', muscle: 'Dos', equip: 'poulie', extra: {'ratio': 0.5}),
        pwaExercise('x', 'Développé licorne'),
      ],
      templates: [
        {
          'id': 'ta',
          'name': 'Haut A',
          'items': [
            pwaItem('b', extra: {'weight': 62.5}),
            pwaItem('r', extra: {'weight': 45.4}),
            pwaItem('x'),
          ],
        },
      ],
      sessions: [
        pwaSession('s', 1793984400000, [
          pwaEntry('b', [
            {'weight': 'abc', 'reps': 8},
            {'weight': 60, 'reps': 8},
          ]),
        ]),
      ],
      extra: {
        'habits': {
          '2026-11-03': {'steps': 9000},
        },
      },
    );
    await pumpApp(tester);
    await tester.tap(find.text(Fr.importMyData));
    await tester.pumpAndSettle();

    final import = find.widgetWithText(FilledButton, Fr.importButton);
    expect(import, findsOneWidget);
    final issues = [
      find.textContaining('Développé licorne'),
      find.textContaining('charge illisible'),
      find.textContaining('Pas du jour'),
    ];
    for (final issue in issues) {
      expect(issue, findsOneWidget);
      expect(tester.getTopLeft(issue).dy, lessThan(tester.getTopLeft(import).dy));
    }

    await tester.tap(import);
    await tester.pumpAndSettle();
    expect(find.text(Fr.replaceTitle), findsNothing, reason: 'app vide : pas de confirmation');
    expect(find.text(Fr.resultTitle), findsOneWidget);
    expect(find.text('Haut A'), findsOneWidget);
    expect(find.text('62,5 kg'), findsOneWidget);
    expect(find.text('100 lbs · poulie ½'), findsOneWidget);
    expect(await templateNames(tester), ['Haut A']);

    await tester.tap(find.text(Fr.done));
    await tester.pumpAndSettle();
    // Après un import, objectif global et physique visé sont demandés avant l'accueil (E01-REQ-03.2).
    expect(find.text(Fr.globalGoalTitle), findsOneWidget);
    await tester.tap(find.text(Fr.globalGoalName(GlobalGoal.weightLoss)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Fr.continueButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Fr.physiqueName(PhysiqueTarget.climber)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Fr.saveProfile));
    await tester.pumpAndSettle();
    expect(find.text('Haut A'), findsOneWidget, reason: 'l\'accueil montre les séances types importées');
  });

  testWidgets('E01-REQ-18.1, 18.2 existing data: confirmation sheet; Annuler changes nothing', (tester) async {
    await seed(tester, 'Avant');
    picker.content = sampleExport(templateName: 'Après');
    await pumpApp(tester);
    expect(find.text('Avant'), findsOneWidget);

    await openImportFromDataScreen(tester);
    await tester.tap(find.widgetWithText(FilledButton, Fr.importButton));
    await tester.pumpAndSettle();
    expect(find.text(Fr.replaceTitle), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, Fr.cancel));
    await tester.pumpAndSettle();
    expect(find.text(Fr.replaceTitle), findsNothing);
    expect(find.text(Fr.resultTitle), findsNothing);
    expect(await templateNames(tester), ['Avant']);

    await tester.tap(find.widgetWithText(FilledButton, Fr.importButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Fr.replace));
    await tester.pumpAndSettle();
    expect(find.text(Fr.resultTitle), findsOneWidget);
    expect(await templateNames(tester), ['Après']);
  });

  testWidgets('E01-REQ-18.3 truncated file: « Fichier illisible », data unchanged', (tester) async {
    await seed(tester, 'Avant');
    final json = sampleExport(templateName: 'Après');
    picker.content = json.substring(0, json.length ~/ 3);
    await pumpApp(tester);
    await openImportFromDataScreen(tester);
    expect(find.text(Fr.unreadableFileTitle), findsOneWidget);
    expect(find.widgetWithText(FilledButton, Fr.importButton), findsNothing);
    expect(await templateNames(tester), ['Avant']);
  });

  testWidgets('E01-REQ-20.3 Mes données › Exporter mes données opens the share sheet with the backup', (tester) async {
    await seed(tester, 'Avant');
    await pumpApp(tester);
    await tester.tap(find.byTooltip(Fr.myData));
    await tester.pumpAndSettle();
    expect(find.text(Fr.myData), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text(Fr.exportData));
      // L'export lit la base hors de l'horloge simulée des tests.
      for (var i = 0; i < 50 && sharer.shared.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();
    final (fileName, content) = sharer.shared.single;
    // iPad : la feuille part de la zone du bouton.
    final origin = sharer.origins.single;
    expect(origin, isNotNull);
    expect(origin!.isEmpty, isFalse);
    expect(origin, tester.getRect(find.widgetWithText(FilledButton, Fr.exportData)));
    expect(fileName, startsWith('fluide-sauvegarde-'));
    expect((jsonDecode(content) as Map)['format'], 'fluide-backup');
    expect(find.text(Fr.exportError), findsNothing);
  });

  testWidgets('E01-REQ-20.3 a failed share shows the error, nothing sent', (tester) async {
    sharer.failure = StateError('feuille indisponible');
    await seed(tester, 'Avant');
    await pumpApp(tester);
    await tester.tap(find.byTooltip(Fr.myData));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text(Fr.exportData));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text(Fr.exportError), findsOneWidget);
    expect(sharer.shared, isEmpty);
  });

  testWidgets('E01-REQ-21.1, INV-1 a backup is restored after « Remplacer mes données ? »; Annuler changes nothing', (
    tester,
  ) async {
    final backup = (await tester.runAsync(() async {
      final other = AppDatabase(NativeDatabase.memory());
      final repo = ImportRepository(other, catalogue);
      await repo.replaceAll(translatePwaExport(fullExport(), catalogue).data);
      final exported = await repo.exportBackup();
      await other.close();
      return (exported as Ok<String>).value;
    }))!;
    await seed(tester, 'Avant');
    picker.content = backup;
    await pumpApp(tester);
    await openImportFromDataScreen(tester);
    expect(find.text(Fr.countTemplates(2)), findsOneWidget);
    expect(find.text(Fr.noIssues), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, Fr.importButton));
    await tester.pumpAndSettle();
    expect(find.text(Fr.replaceTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, Fr.cancel));
    await tester.pumpAndSettle();
    expect(await templateNames(tester), ['Avant']);

    await tester.tap(find.widgetWithText(FilledButton, Fr.importButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Fr.replace));
    await tester.pumpAndSettle();
    expect(find.text(Fr.resultTitle), findsOneWidget);
    expect(find.text('Haut / Bas'), findsOneWidget);
    expect(find.text('62,5 kg'), findsOneWidget);
    expect(await templateNames(tester), unorderedEquals(['Haut A', 'Full body']));
  });

  for (final (name, content, title, body) in [
    (
      'E01-REQ-23.1 a photo',
      utf8.decode([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46], allowMalformed: true),
      Fr.notFluideFileTitle,
      Fr.notFluideFileBody,
    ),
    (
      'E01-REQ-23.2 a newer backup',
      jsonEncode({'format': 'fluide-backup', 'schema': 99, 'exported_at': 0, 'tables': {}}),
      Fr.newerBackupTitle,
      Fr.newerBackupBody,
    ),
  ]) {
    testWidgets('E01-REQ-23.3, 23.4 $name: the reason comes before any other action, data unchanged', (tester) async {
      await seed(tester, 'Avant');
      picker.content = content;
      await pumpApp(tester);
      await openImportFromDataScreen(tester);
      expect(find.text(title), findsOneWidget);
      final reason = find.text(body);
      expect(reason, findsOneWidget);
      final choose = find.widgetWithText(FilledButton, Fr.chooseFile);
      expect(tester.getTopLeft(reason).dy, lessThan(tester.getTopLeft(choose).dy));
      expect(find.widgetWithText(FilledButton, Fr.importButton), findsNothing);
      expect(await templateNames(tester), ['Avant']);
    });
  }
}
