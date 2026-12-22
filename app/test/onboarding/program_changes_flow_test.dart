// Après la mise en route, à l'écran : changer un exercice (annuler, puis confirmer) et regénérer le programme
// (3 → 4 séances, autre proposition, plus d'autre, Annuler ; puis Valider) (E01-REQ-13, 14, INV-1).

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/l10n/fr.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;

  setUpAll(() {
    catalogue = loadTestCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// L'app après une mise en route 3 × 60 min (prise de volume, mollets forts, épaules faibles), sur l'accueil.
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.runAsync(() => ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue)));
    tester.view.physicalSize = const Size(1170, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      FluideApp(
        database: db,
        catalogue: catalogue,
        filePicker: FakeJsonFilePicker(),
        now: () => DateTime(2026, 12, 23, 18),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  Future<Map<String, List<Map<String, Object?>>>> dbSnapshot(WidgetTester tester) async =>
      (await tester.runAsync(() => snapshot(db)))!;

  Future<TemplateItem> firstItem(WidgetTester tester) async => (await tester.runAsync(() async {
    final first = await (db.select(db.sessionTemplates)..where((t) => t.position.equals(0))).getSingle();
    return (db.select(
      db.templateItems,
    )..where((i) => i.templateId.equals(first.id) & i.position.equals(0))).getSingle();
  }))!;

  testWidgets('E01-REQ-13 change an exercise: Annuler changes nothing, Confirmer keeps its sets and reps', (
    tester,
  ) async {
    await pumpApp(tester);
    final item = await firstItem(tester);
    final current = catalogue.byId(item.exerciseId!)!;
    final replacement = catalogue.exercises
        .where((e) => e.muscle == current.muscle && e.id != current.id)
        .reduce((a, b) => a.rank < b.rank || (a.rank == b.rank && a.name.compareTo(b.name) <= 0) ? a : b);
    expect(find.text(Fr.tapExerciseHint), findsOneWidget);
    // Le remplaçant peut déjà figurer dans une autre séance type.
    final shown = find.text(replacement.name).evaluate().length;

    // E01-REQ-13.1 : écran dédié, exercices du même muscle, sans l'actuel.
    await tapText(tester, current.name);
    expect(find.text(Fr.changeExerciseTitle), findsOneWidget);
    expect(find.text(Fr.replaceExerciseIntro(current.name, current.muscle)), findsOneWidget);
    expect(find.text(current.name), findsNothing);
    expect(find.text(replacement.name), findsOneWidget);

    // E01-REQ-13.2, 13.3 : feuille de confirmation ; Annuler ne change rien.
    final before = await dbSnapshot(tester);
    await tapText(tester, replacement.name);
    expect(find.text(Fr.replaceConfirmTitle), findsOneWidget);
    // E01-REQ-13.7 : la charge de départ est annoncée pour un exercice qui se charge.
    final startingLoad = find.textContaining('une charge de départ à ajuster');
    expect(replacement.equipment, isNot(Equipment.bodyweight));
    expect(startingLoad, findsOneWidget);
    await tapText(tester, Fr.cancel);
    expect(find.text(Fr.replaceConfirmTitle), findsNothing);
    expect(find.text(Fr.changeExerciseTitle), findsOneWidget);
    expect(await dbSnapshot(tester), before);

    // Recherche dans tout le catalogue.
    await tester.enterText(find.byType(TextField), 'squat');
    await tester.pumpAndSettle();
    expect(find.text(replacement.name), findsNothing);
    expect(find.textContaining('quat'), findsWidgets);

    // Au poids du corps, la feuille n'annonce pas de charge (E01-REQ-13.7).
    final bodyweight = catalogue.exercises.firstWhere((e) => e.equipment == Equipment.bodyweight && e.id != current.id);
    await tester.enterText(find.byType(TextField), bodyweight.name.substring(0, bodyweight.name.length - 1));
    await tester.pumpAndSettle();
    await tapText(tester, bodyweight.name);
    expect(find.text(Fr.replaceConfirmTitle), findsOneWidget);
    expect(startingLoad, findsNothing);
    await tapText(tester, Fr.cancel);
    expect(await dbSnapshot(tester), before);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    // E01-REQ-13.4, 13.7 : Confirmer remplace, séries et reps gardées, charge de départ ; retour à l'accueil.
    await tapText(tester, replacement.name);
    await tapText(tester, Fr.confirm);
    expect(find.text(Fr.homeTitle), findsOneWidget);
    expect(find.text(replacement.name), findsNWidgets(shown + 1));
    expect(find.text(current.name), findsNothing);
    final row = await firstItem(tester);
    expect(
      (row.id, row.exerciseId, row.sets, row.repsMin, row.repsMax, row.restSeconds, row.referenceWeightKg),
      (
        item.id,
        replacement.id,
        item.sets,
        item.repsMin,
        item.repsMax,
        item.restSeconds,
        typicalLoad(replacement.equipment, replacement.muscle, replacement.name),
      ),
    );
  });

  testWidgets('E01-REQ-14.1, 14.2, 14.5, 14.6, 14.7 3 → 4 sessions, another proposal, no other, Annuler: '
      'nothing changed', (tester) async {
    await pumpApp(tester);
    final before = await dbSnapshot(tester);
    await tapText(tester, Fr.editProgram);

    // Prérempli avec les réglages en base.
    expect(find.text(Fr.weekTitle), findsOneWidget);
    expect(find.text(Fr.regenerateWeekIntro), findsOneWidget);
    expect(find.text(Fr.sessionsValue(3)), findsOneWidget);
    await tester.tap(find.byTooltip(Fr.moreSessions));
    await tester.pump();
    await tapText(tester, Fr.continueButton);
    expect(find.text(Fr.globalGoalTitle), findsOneWidget);
    await tapText(tester, Fr.continueButton);
    expect(find.text(Fr.physiqueTitle), findsOneWidget);
    await tapText(tester, Fr.continueButton);
    expect(find.text(Fr.pointsTitle), findsOneWidget);
    final calves = find.descendant(
      of: find.byKey(const ValueKey('strong')),
      matching: find.widgetWithText(FilterChip, Fr.muscleName(Muscle.calves)),
    );
    expect(tester.widget<FilterChip>(calves).selected, isTrue);
    await tapText(tester, Fr.continueButton);
    await tapText(tester, Fr.seeProgram);

    // E01-REQ-14.1, 14.2 : une proposition à 4 séances ; la base et l'accueil gardent l'ancien programme.
    expect(find.text(Fr.regenerateProposedTitle), findsOneWidget);
    expect(find.text(Fr.programName(SplitKind.upperLower)), findsOneWidget);
    expect(find.text('Haut A'), findsOneWidget);
    expect(find.text('Full body A', skipOffstage: false), findsOneWidget, reason: 'l\'accueil, dessous');
    expect(await dbSnapshot(tester), before);

    // E01-REQ-14.5 : une autre répartition, toujours à 4 séances.
    await tapText(tester, Fr.otherProposal);
    expect(find.text(Fr.programName(SplitKind.fullBody)), findsOneWidget);
    await scrollTo(tester, find.text('Full body D'));
    expect(await dbSnapshot(tester), before);

    // E01-REQ-14.6 : plus d'autre répartition, la dernière reste.
    await tapText(tester, Fr.otherProposal);
    expect(find.text(Fr.noOtherProposal), findsOneWidget);
    expect(find.text('Full body D'), findsOneWidget, reason: 'la même proposition, au même endroit');
    expect(await dbSnapshot(tester), before);

    // E01-REQ-14.7 : Annuler ramène à l'accueil, rien n'a changé.
    await tapText(tester, Fr.cancel);
    expect(find.text(Fr.homeTitle), findsOneWidget);
    await scrollTo(tester, find.text('Full body C'));
    expect(find.text('Full body D', skipOffstage: false), findsNothing);
    expect(await dbSnapshot(tester), before);

    // Une nouvelle regénération repart des réglages en base : 3 séances.
    await tester.scrollUntilVisible(find.text(Fr.editProgram), -300, scrollable: find.byType(Scrollable).first);
    await tapText(tester, Fr.editProgram);
    expect(find.text(Fr.sessionsValue(3)), findsOneWidget);
  });

  for (final (name, withFormats) in [
    ('a program with a superset and an EMOM: both named above the session templates, before « Valider »', true),
    ('a program all in sets: no message', false),
  ]) {
    testWidgets('E01-REQ-14.15 $name', (tester) async {
      await pumpApp(tester);
      if (withFormats) {
        await tester.runAsync(() async {
          final first = await (db.select(db.sessionTemplates)..where((t) => t.position.equals(0))).getSingle();
          await (db.update(db.templateItems)..where((i) => i.templateId.equals(first.id) & i.position.isIn([0, 1])))
              .write(const TemplateItemsCompanion(groupKey: Value('g')));
          await (db.update(db.templateItems)..where((i) => i.templateId.equals(first.id) & i.position.equals(2))).write(
            const TemplateItemsCompanion(format: Value(ExerciseFormat.emom)),
          );
        });
        await tester.pumpAndSettle();
      }
      final before = await dbSnapshot(tester);
      await tapText(tester, Fr.editProgram);
      for (var i = 0; i < 4; i++) {
        await tapText(tester, Fr.continueButton);
      }
      await tapText(tester, Fr.seeProgram);

      expect(find.text(Fr.validateProgram), findsOneWidget);
      final warning = find.textContaining('tout en séries');
      if (withFormats) {
        expect(
          find.text('Ton nouveau programme sera tout en séries. Retirés de l\'actuel : superset et EMOM.'),
          findsOneWidget,
        );
        expect(tester.getTopLeft(warning).dy, lessThan(tester.getTopLeft(find.text('Full body A')).dy));
        // Une autre proposition retire les mêmes formats.
        await tapText(tester, Fr.otherProposal);
        expect(warning, findsOneWidget);
      } else {
        expect(warning, findsNothing);
      }
      expect(await dbSnapshot(tester), before, reason: 'INV-1');
    });
  }

  testWidgets('E01-REQ-14.17 calves below their range with exercises in pain: the preview names that cause too', (
    tester,
  ) async {
    await pumpApp(tester);
    Future<void> openPreview() async {
      await tapText(tester, Fr.editProgram);
      for (var i = 0; i < 4; i++) {
        await tapText(tester, Fr.continueButton);
      }
      await tapText(tester, Fr.seeProgram);
    }

    await openPreview();
    expect(find.textContaining('Autre cause'), findsNothing);
    await tapText(tester, Fr.cancel);

    await tester.runAsync(() async {
      for (final e in catalogue.exercises.where((e) => e.muscle == Muscle.calves)) {
        await db
            .into(db.exerciseSettings)
            .insert(ExerciseSettingsCompanion.insert(exerciseId: e.id, preference: const Value(Preference.pain)));
      }
    });
    await openPreview();
    expect(
      find.textContaining('Autre cause, des exercices en douleur ou absents de ta salle : Mollets.'),
      findsOneWidget,
    );
  });

  testWidgets('E01-REQ-14.3, 14.4 validate: 4 session templates, a common exercise keeps its load, the old program '
      'kept inactive', (tester) async {
    await pumpApp(tester);
    final oldItems = (await tester.runAsync(() async {
      await db.update(db.templateItems).write(const TemplateItemsCompanion(referenceWeightKg: Value(60)));
      return db.select(db.templateItems).get();
    }))!;
    final oldExercises = {for (final i in oldItems) i.exerciseId};

    await tapText(tester, Fr.editProgram);
    await tester.tap(find.byTooltip(Fr.moreSessions));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tapText(tester, Fr.continueButton);
    }
    await tapText(tester, Fr.seeProgram);
    await tapText(tester, Fr.validateProgram);

    expect(find.text(Fr.homeTitle), findsOneWidget);
    expect(find.text(Fr.programName(SplitKind.upperLower)), findsOneWidget);
    expect(find.text(Fr.otherPrograms(1)), findsOneWidget);
    expect(find.text('Haut A'), findsOneWidget);
    final (programs, items) = (await tester.runAsync(() async {
      final programs = await db.select(db.programs).get();
      final active = programs.singleWhere((p) => p.isActive);
      final templates = await (db.select(db.sessionTemplates)..where((t) => t.programId.equals(active.id))).get();
      final items = await (db.select(
        db.templateItems,
      )..where((i) => i.templateId.isIn([for (final t in templates) t.id]))).get();
      expect(templates, hasLength(4));
      return (programs, items);
    }))!;
    expect(programs, hasLength(2));
    final common = items.where((i) => oldExercises.contains(i.exerciseId)).toList();
    expect(common, isNotEmpty, reason: 'des exercices reviennent d\'un programme à l\'autre');
    expect(common.map((i) => i.referenceWeightKg).toSet(), {60});
    // E08-REQ-02.2 : un exercice nouveau part de la charge courante de son matériel, sans charge au poids du corps.
    for (final i in items.where((i) => !oldExercises.contains(i.exerciseId))) {
      final e = catalogue.byId(i.exerciseId!)!;
      expect(
        i.referenceWeightKg,
        e.equipment == Equipment.bodyweight ? isNull : typicalLoad(e.equipment, e.muscle, e.name),
        reason: e.id,
      );
    }
  });
}
