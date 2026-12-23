// Parcours à l'écran : Mes données (export, import), sélecteur, rejets avant « Importer », confirmation, Annuler,
// résultat, fichiers refusés avec leur raison.

import 'dart:convert';
import 'dart:ui' show CheckedState;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/services/json_file_picker.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/data_import/import_completion_views.dart';
import 'package:fluide/ui/home/home_screen.dart';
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

/// Un test d'écran qui démonte l'app à la fin : les requêtes suivies des Réglages (drift) se ferment sur un minuteur
/// nul, qu'il faut laisser passer avant la fin du test.
void appTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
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

  /// Réglages : la tuile « My program » nomme les séances types du programme actif (en capitales).
  Future<void> expectProgram(WidgetTester tester, String template) async {
    await tester.tap(find.byKey(const ValueKey('tab-settings')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('settings-program')),
        matching: find.textContaining(template.toUpperCase()),
      ),
      findsOneWidget,
    );
  }

  /// Réglages › Mes données (E02-REQ-52.3).
  Future<void> openMyData(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('tab-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-data')));
    await tester.pumpAndSettle();
  }

  /// Réglages › Mes données › Importer un fichier.
  Future<void> openImportFromDataScreen(WidgetTester tester) async {
    await openMyData(tester);
    await tester.tap(find.text(En.importFile));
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

  appTest('E01-REQ-16.1 tapping « Importer mes données » opens the file picker', (tester) async {
    await pumpApp(tester);
    expect(find.text(En.welcomeTitle), findsOneWidget, reason: 'app vide : l\'écran de bienvenue propose l\'import');
    await tester.tap(find.text(En.importMyData));
    await tester.pumpAndSettle();
    expect(picker.calls, 1);
    // Sélecteur fermé : l'écran d'import propose de choisir un fichier.
    expect(find.text(En.chooseFile), findsOneWidget);
  });

  appTest('E01-REQ-17.4 issues are listed before the import button, then the result shows the loads', (tester) async {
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
    await tester.tap(find.text(En.importMyData));
    await tester.pumpAndSettle();

    final import = find.widgetWithText(FilledButton, En.importButton);
    expect(import, findsOneWidget);
    final issues = [
      find.textContaining('Développé licorne'),
      find.textContaining('unreadable weight'),
      find.textContaining('Daily steps'),
    ];
    for (final issue in issues) {
      expect(issue, findsOneWidget);
      expect(tester.getTopLeft(issue).dy, lessThan(tester.getTopLeft(import).dy));
    }

    await tester.tap(import);
    await tester.pumpAndSettle();
    expect(find.text(En.replaceTitle), findsNothing, reason: 'app vide : pas de confirmation');
    expect(find.text(En.resultTitle), findsOneWidget);
    expect(find.text('Haut A'), findsOneWidget);
    expect(find.text('62.5 kg'), findsOneWidget);
    expect(find.text('100 lbs · ½ pulley'), findsOneWidget);
    expect(await templateNames(tester), ['Haut A']);

    await tester.tap(find.text(En.done));
    await tester.pumpAndSettle();
    // Après un import, objectif global et physique visé sont demandés avant l'accueil (E01-REQ-03.2).
    expect(find.text(En.globalGoalTitle), findsOneWidget);
    await tester.tap(find.text(En.globalGoalName(GlobalGoal.weightLoss)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(En.continueButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(En.physiqueName(PhysiqueTarget.climber)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(En.saveProfile));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await expectProgram(tester, 'Haut A');
  });

  appTest('E01-REQ-18.1, 18.2 existing data: confirmation sheet; Annuler changes nothing', (tester) async {
    await seed(tester, 'Avant');
    picker.content = sampleExport(templateName: 'Après');
    await pumpApp(tester);
    await expectProgram(tester, 'Avant');

    await openImportFromDataScreen(tester);
    // Le même fichier, déjà importé : rien à compléter, le remplacement reste possible (maquette 23.5, E06-REQ-73.9).
    expect(find.text(En.alreadyCompleteTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, En.replaceInsteadButton));
    await tester.pumpAndSettle();
    // Le remplacement montre d'abord ce qu'il ne reprendra pas, puis son bouton (INV-4, E01-REQ-17.4).
    expect(find.text(En.issuesTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, En.replaceEverythingButton));
    await tester.pumpAndSettle();
    expect(find.text(En.replaceTitle), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, En.cancel));
    await tester.pumpAndSettle();
    expect(find.text(En.replaceTitle), findsNothing);
    expect(find.text(En.resultTitle), findsNothing);
    expect(await templateNames(tester), ['Avant']);

    await tester.tap(find.widgetWithText(FilledButton, En.replaceEverythingButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, En.replace));
    await tester.pumpAndSettle();
    expect(find.text(En.resultTitle), findsOneWidget);
    expect(await templateNames(tester), ['Après']);
  });

  appTest('E01-REQ-18.3 truncated file: « Fichier illisible », data unchanged', (tester) async {
    await seed(tester, 'Avant');
    final json = sampleExport(templateName: 'Après');
    picker.content = json.substring(0, json.length ~/ 3);
    await pumpApp(tester);
    await openImportFromDataScreen(tester);
    expect(find.text(En.unreadableFileTitle), findsOneWidget);
    expect(find.widgetWithText(FilledButton, En.importButton), findsNothing);
    expect(await templateNames(tester), ['Avant']);
  });

  appTest('E01-REQ-20.3 Mes données › Exporter mes données opens the share sheet with the backup', (tester) async {
    await seed(tester, 'Avant');
    await pumpApp(tester);
    await openMyData(tester);
    expect(find.text(En.myData), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text(En.exportData));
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
    expect(origin, tester.getRect(find.widgetWithText(FilledButton, En.exportData)));
    expect(fileName, startsWith('fluide-backup-'));
    expect((jsonDecode(content) as Map)['format'], 'fluide-backup');
    expect(find.text(En.exportError), findsNothing);
  });

  appTest('E01-REQ-20.3 a failed share shows the error, nothing sent', (tester) async {
    sharer.failure = StateError('feuille indisponible');
    await seed(tester, 'Avant');
    await pumpApp(tester);
    await openMyData(tester);
    await tester.runAsync(() async {
      await tester.tap(find.text(En.exportData));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text(En.exportError), findsOneWidget);
    expect(sharer.shared, isEmpty);
  });

  appTest('E01-REQ-21.1, INV-1 a backup is restored after « Remplacer mes données ? »; Annuler changes nothing', (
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
    expect(find.text(En.countTemplates(2)), findsOneWidget);
    expect(find.text(En.noIssues), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, En.importButton));
    await tester.pumpAndSettle();
    expect(find.text(En.replaceTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, En.cancel));
    await tester.pumpAndSettle();
    expect(await templateNames(tester), ['Avant']);

    await tester.tap(find.widgetWithText(FilledButton, En.importButton));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, En.replace));
    await tester.pumpAndSettle();
    expect(find.text(En.resultTitle), findsOneWidget);
    expect(find.text('Haut / Bas'), findsOneWidget);
    expect(find.text('62.5 kg'), findsOneWidget);
    expect(await templateNames(tester), unorderedEquals(['Haut A', 'Full body']));
  });

  for (final (name, content, title, body) in [
    (
      'E01-REQ-23.1 a photo',
      utf8.decode([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46], allowMalformed: true),
      En.notFluideFileTitle,
      En.notFluideFileBody,
    ),
    (
      'E01-REQ-23.2 a newer backup',
      jsonEncode({'format': 'fluide-backup', 'schema': 99, 'exported_at': 0, 'tables': {}}),
      En.newerBackupTitle,
      En.newerBackupBody,
    ),
  ]) {
    appTest('E01-REQ-23.3, 23.4 $name: the reason comes before any other action, data unchanged', (tester) async {
      await seed(tester, 'Avant');
      picker.content = content;
      await pumpApp(tester);
      await openImportFromDataScreen(tester);
      expect(find.text(title), findsOneWidget);
      final reason = find.text(body);
      expect(reason, findsOneWidget);
      final choose = find.widgetWithText(FilledButton, En.chooseFile);
      expect(tester.getTopLeft(reason).dy, lessThan(tester.getTopLeft(choose).dy));
      expect(find.widgetWithText(FilledButton, En.importButton), findsNothing);
      expect(await templateNames(tester), ['Avant']);
    });
  }

  group('E06-REQ-73 complete an app that already has the PWA workouts (maquettes 23.1 to 23.5)', () {
    // L'app telle que l'a laissée l'import d'avant la story 6.5 : ni deload, ni bloc de la PWA.
    Future<void> seedBefore65(WidgetTester tester) => tester.runAsync(() async {
      await ImportRepository(
        db,
        catalogue,
      ).replaceAll(asImportedBefore65(translatePwaExport(alexisLikeExport(), catalogue).data));
      await SettingsRepository(db)
          .saveProfile(goal: GlobalGoal.muscleGain, physique: PhysiqueTarget.swimmer, now: DateTime(2026, 12, 21));
    });

    bool isChecked(WidgetTester tester, String option) =>
        tester
            .getSemantics(find.ancestor(of: find.text(option), matching: find.byType(ChoiceCard)))
            .flagsCollection
            .isChecked ==
        CheckedState.isTrue;

    appTest('E06-REQ-73.8, 73.6, 73.7 « Complete what\'s missing » chosen by default, then the summary', (
      tester,
    ) async {
      await seedBefore65(tester);
      picker
        ..content = alexisLikeExport()
        ..name = 'fluide-2026-12-21.json';
      await pumpApp(tester);
      final sessions = await tester.runAsync(() => db.select(db.sessions).get());
      await openImportFromDataScreen(tester);

      expect(find.text('fluide-2026-12-21.json'), findsOneWidget);
      expect(find.text(En.alreadyHasWorkouts(6, 6)), findsOneWidget);
      expect(isChecked(tester, En.completeOption), isTrue);
      expect(isChecked(tester, En.replaceOption), isFalse);
      expect(find.text(En.deloadWeekAdded(DateTime(2026, 12, 7))), findsOneWidget);
      expect(find.text(En.pastBlockAdded(DateTime(2026, 10, 26), DateTime(2026, 12, 13))), findsOneWidget);
      expect(find.text(En.pastBlockAddedBody(6)), findsOneWidget);
      expect(find.text(En.weekOutsideBlock(DateTime(2026, 12, 14))), findsOneWidget);
      expect(find.textContaining('Blocks ('), findsNothing, reason: 'E06-REQ-73.7');
      expect(find.textContaining('Focus lifts ('), findsNothing, reason: 'E06-REQ-73.7');

      await tester.tap(find.widgetWithText(FilledButton, En.completeButton));
      await tester.pumpAndSettle();
      expect(find.text(En.dataCompletedTitle), findsOneWidget);
      expect(find.text(En.completedFrom('fluide-2026-12-21.json')), findsOneWidget);
      expect(find.text(En.foundOf(6)), findsOneWidget);
      expect(find.text(En.notFound(const [])), findsOneWidget);
      expect(find.text(En.whatWasAdded), findsOneWidget);
      expect(find.widgetWithText(FilledButton, En.seeProgress), findsOneWidget);
      expect(await tester.runAsync(() => db.select(db.sessions).get()), hasLength(sessions!.length));

      // E06-REQ-73.10 : le même fichier, rejoué, n'a plus rien à ajouter (maquette 23.5).
      await tester.tap(find.widgetWithText(OutlinedButton, En.done));
      await tester.pumpAndSettle();
      await openImportFromDataScreen(tester);
      expect(find.text(En.alreadyCompleteTitle), findsOneWidget);
      expect(find.widgetWithText(FilledButton, En.completeButton), findsNothing);
    });

    appTest('E06-REQ-73.9 « Replace everything » leads to the existing confirmation', (tester) async {
      await seedBefore65(tester);
      picker.content = alexisLikeExport();
      await pumpApp(tester);
      await openImportFromDataScreen(tester);
      await tester.tap(find.text(En.replaceOption));
      await tester.pumpAndSettle();
      expect(isChecked(tester, En.replaceOption), isTrue);
      expect(find.text(En.replaceConfirmNote), findsOneWidget);
      expect(find.text(En.whatWillBeAdded), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, En.replaceEverythingButton));
      await tester.pumpAndSettle();
      expect(find.text(En.replaceTitle), findsOneWidget);
    });

    appTest('23.6 a file none of whose workouts are in Fluide: « Complete » unavailable', (tester) async {
      await seed(tester, 'Avant');
      picker.content = alexisLikeExport();
      await pumpApp(tester);
      await openImportFromDataScreen(tester);
      expect(find.text(En.noneInFluideTitle), findsOneWidget);
      expect(find.text(En.unavailable), findsOneWidget);
      expect(isChecked(tester, En.replaceOption), isTrue);
      await tester.tap(find.text(En.completeOption));
      await tester.pumpAndSettle();
      expect(isChecked(tester, En.completeOption), isFalse);
    });
  });
}
