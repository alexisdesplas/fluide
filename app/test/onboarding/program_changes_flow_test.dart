// Après la mise en route, à l'écran : changer un exercice (annuler, puis confirmer) et regénérer le programme
// (3 → 4 séances, autre proposition, plus d'autre, Annuler ; puis Valider) (E01-REQ-13, 14, INV-1).

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/home/home_view_model.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../fixtures/fakes.dart';
import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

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

  /// Le type de programme sélectionné dans l'aperçu (les puces des formats sont à part).
  String selectedChip(WidgetTester tester) {
    final splitNames = {for (final s in SplitKind.values) En.programName(s)};
    return [
      for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)))
        if (chip.selected && splitNames.contains((chip.label as Text).data)) (chip.label as Text).data!,
    ].single;
  }

  /// Ouvre les alertes repliées du programme proposé, s'il en a (E02-REQ-82.2).
  Future<void> openAlerts(WidgetTester tester) async {
    final alerts = find.byKey(const ValueKey('program-alerts'));
    if (alerts.evaluate().isEmpty) return;
    await tester.ensureVisible(alerts);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: alerts, matching: find.byIcon(Icons.warning_amber_rounded)));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  Future<Map<String, List<Map<String, Object?>>>> dbSnapshot(WidgetTester tester) async =>
      (await tester.runAsync(() => snapshot(db)))!;

  /// Le premier exercice de la séance du jour, celle qu'Aujourd'hui montre.
  Future<TemplateItem> firstItem(WidgetTester tester) async {
    final today = tester.element(find.byType(HomeScreen)).read<HomeViewModel>().proposedTemplate!.id;
    return (await tester.runAsync(
      () => (db.select(db.templateItems)..where((i) => i.templateId.equals(today) & i.position.equals(0))).getSingle(),
    ))!;
  }

  Finder key(String value) => find.byKey(ValueKey(value));

  /// Réglages, puis la tuile « My program » : la regénération (E02-REQ-52.3).
  Future<void> editProgram(WidgetTester tester) async {
    await tester.tap(key('tab-settings'));
    await tester.pumpAndSettle();
    await tester.tap(key('settings-program'));
    await tester.pumpAndSettle();
  }

  /// Dans la tuile « My program » des Réglages (les séances types du programme actif, en capitales).
  Finder programTile(String text, {bool skipOffstage = true}) => find.descendant(
    of: find.byKey(const ValueKey('settings-program'), skipOffstage: skipOffstage),
    matching: find.textContaining(text, skipOffstage: skipOffstage),
    skipOffstage: skipOffstage,
  );

  appTest('E01-REQ-13 change an exercise: Annuler changes nothing, Confirmer keeps its sets and reps', (tester) async {
    await pumpApp(tester);
    final item = await firstItem(tester);
    final current = catalogue.byId(item.exerciseId!)!;
    final replacement = catalogue.exercises
        .where((e) => e.muscle == current.muscle && e.id != current.id)
        .reduce((a, b) => a.rank < b.rank || (a.rank == b.rank && a.name.compareTo(b.name) <= 0) ? a : b);
    expect(find.text(En.tapExerciseHint), findsNothing);
    await tester.tap(key('edit'));
    await tester.pumpAndSettle();
    expect(find.text(En.tapExerciseHint), findsOneWidget);
    // Le remplaçant peut déjà figurer dans une autre séance type.
    final shown = find.text(replacement.name).evaluate().length;

    // E01-REQ-13.1 : écran dédié, exercices du même muscle, sans l'actuel.
    await tapText(tester, current.name);
    expect(find.text(En.changeExerciseTitle), findsOneWidget);
    expect(find.text(En.replaceExerciseIntro(current.name, current.muscle)), findsOneWidget);
    expect(find.text(current.name), findsNothing);
    expect(find.text(replacement.name), findsOneWidget);

    // E01-REQ-13.2, 13.3 : feuille de confirmation ; Annuler ne change rien.
    final before = await dbSnapshot(tester);
    await tapText(tester, replacement.name);
    expect(find.text(En.replaceConfirmTitle), findsOneWidget);
    // E01-REQ-13.7 : la charge de départ est annoncée pour un exercice qui se charge.
    final startingLoad = find.textContaining('a starting weight to adjust');
    expect(replacement.equipment, isNot(Equipment.bodyweight));
    expect(startingLoad, findsOneWidget);
    await tapText(tester, En.cancel);
    expect(find.text(En.replaceConfirmTitle), findsNothing);
    expect(find.text(En.changeExerciseTitle), findsOneWidget);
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
    expect(find.text(En.replaceConfirmTitle), findsOneWidget);
    expect(startingLoad, findsNothing);
    await tapText(tester, En.cancel);
    expect(await dbSnapshot(tester), before);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    // E01-REQ-13.4, 13.7 : Confirmer remplace, séries et reps gardées, charge de départ ; retour à l'accueil.
    await tapText(tester, replacement.name);
    await tapText(tester, En.confirm);
    expect(find.byType(HomeScreen), findsOneWidget);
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
        typicalLoad(replacement.equipment, replacement.muscle, replacement.pwaName),
      ),
    );
  });

  appTest('E01-REQ-14.1, 14.2, 14.5, 14.6, 14.7 3 → 4 sessions, another proposal, no other, Annuler: '
      'nothing changed', (tester) async {
    await pumpApp(tester);
    final before = await dbSnapshot(tester);
    await editProgram(tester);

    // Prérempli avec les réglages en base.
    expect(find.text(En.weekTitle), findsOneWidget);
    expect(find.text(En.regenerateWeekIntro), findsOneWidget);
    expect(find.text(En.sessionsValue(3)), findsOneWidget);
    await tester.tap(find.byTooltip(En.moreSessions));
    await tester.pump();
    await tapText(tester, En.continueButton);
    expect(find.text(En.globalGoalTitle), findsOneWidget);
    await tapText(tester, En.continueButton);
    expect(find.text(En.physiqueTitle), findsOneWidget);
    await tapText(tester, En.continueButton);
    expect(find.text(En.pointsTitle), findsOneWidget);
    final calves = find.descendant(
      of: find.byKey(const ValueKey('strong')),
      matching: find.widgetWithText(FilterChip, En.muscleName(Muscle.calves)),
    );
    expect(tester.widget<FilterChip>(calves).selected, isTrue);
    await tapText(tester, En.continueButton);
    await tapText(tester, En.seeProgram);

    // E01-REQ-14.1, 14.2 : une proposition à 4 séances ; la base et l'accueil gardent l'ancien programme.
    expect(find.text(En.regenerateProposedTitle), findsOneWidget);
    expect(find.text(En.programName(SplitKind.upperLower)), findsOneWidget);
    expect(find.text('Upper A'), findsOneWidget);
    expect(programTile('FULL BODY A', skipOffstage: false), findsOneWidget, reason: 'les Réglages, dessous');
    expect(await dbSnapshot(tester), before);

    // E01-REQ-08, 14.5 : le type de Fluide présélectionné, un autre au choix, toujours à 4 séances.
    expect(find.text(En.recommendedSplit), findsOneWidget);
    for (final split in [SplitKind.fullBody, SplitKind.upperLower, SplitKind.pushPullLegs]) {
      expect(find.widgetWithText(ChoiceChip, En.programName(split)), findsOneWidget);
    }
    expect(selectedChip(tester), En.programName(SplitKind.upperLower));
    await tapText(tester, En.programName(SplitKind.fullBody));
    expect(selectedChip(tester), En.programName(SplitKind.fullBody));
    expect(find.text(En.otherThanRecommended(SplitKind.upperLower)), findsOneWidget);
    await scrollTo(tester, find.text('Full body D'));
    expect(await dbSnapshot(tester), before);

    // E01-REQ-14.7 : Annuler ramène à l'accueil, rien n'a changé.
    await tapText(tester, En.cancel);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(key('tab-settings'));
    await tester.pumpAndSettle();
    expect(programTile('FULL BODY A / FULL BODY B / FULL BODY C'), findsOneWidget);
    expect(programTile('FULL BODY D'), findsNothing);
    expect(await dbSnapshot(tester), before);

    // Une nouvelle regénération repart des réglages en base : 3 séances.
    await tester.tap(key('settings-program'));
    await tester.pumpAndSettle();
    expect(find.text(En.sessionsValue(3)), findsOneWidget);
  });

  for (final (name, withFormats) in [
    (
      'a program with a superset and an EMOM: both named in the alerts under the session templates, before « Valider »',
      true,
    ),
    ('a program all in sets: no message', false),
  ]) {
    appTest('E01-REQ-14.15 $name', (tester) async {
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
      await editProgram(tester);
      for (var i = 0; i < 4; i++) {
        await tapText(tester, En.continueButton);
      }
      await tapText(tester, En.seeProgram);

      expect(find.text(En.validateProgram), findsOneWidget);
      final warning = find.textContaining('Removed from the current one');
      if (withFormats) {
        // Full body en séries seules : le superset et l'EMOM partent.
        await tapText(tester, En.programName(SplitKind.fullBody));
        await tapText(tester, En.formatStyleName(FormatStyle.sets));
        await openAlerts(tester);
        expect(
          find.text(
            'Your new program doesn\'t have all your current formats. Removed from the current one: superset and EMOM.',
          ),
          findsOneWidget,
        );
        // Les puces des formats allongent l'aperçu : un écran plus haut garde l'avertissement et la séance construits.
        tester.view.physicalSize = const Size(1170, 6000);
        await tester.pumpAndSettle();
        // E02-REQ-82.1 : le programme d'abord, ses alertes après.
        expect(tester.getTopLeft(find.text('Full body A')).dy, lessThan(tester.getTopLeft(warning).dy));
        // Un autre type retire les mêmes formats. Les puces sont remontées : l'aperçu a défilé jusqu'aux alertes.
        await tester.ensureVisible(find.text(En.programName(SplitKind.upperLower)));
        await tapText(tester, En.programName(SplitKind.upperLower));
        expect(warning, findsOneWidget);
        // E08-REQ-05.17 : en supersets, seul l'EMOM part (E01-REQ-14.15 modifiée le 2026-12-22).
        await tester.ensureVisible(find.text(En.formatStyleName(FormatStyle.supersets)));
        await tapText(tester, En.formatStyleName(FormatStyle.supersets));
        expect(find.textContaining('Removed from the current one: EMOM.'), findsOneWidget);
      } else {
        await openAlerts(tester);
        expect(warning, findsNothing);
      }
      expect(await dbSnapshot(tester), before, reason: 'INV-1');
    });
  }

  appTest('E01-REQ-14.17 calves below their range with exercises in pain: the preview names that cause too', (
    tester,
  ) async {
    await pumpApp(tester);
    Future<void> openPreview() async {
      await editProgram(tester);
      for (var i = 0; i < 4; i++) {
        await tapText(tester, En.continueButton);
      }
      await tapText(tester, En.seeProgram);
    }

    await openPreview();
    await openAlerts(tester);
    expect(find.textContaining('Another cause'), findsNothing);
    await tapText(tester, En.cancel);

    await tester.runAsync(() async {
      for (final e in catalogue.exercises.where((e) => e.muscle == Muscle.calves)) {
        await db
            .into(db.exerciseSettings)
            .insert(ExerciseSettingsCompanion.insert(exerciseId: e.id, preference: const Value(Preference.pain)));
      }
    });
    await openPreview();
    await openAlerts(tester);
    expect(
      find.textContaining('Another cause, exercises marked as painful or missing from your gym: Calves.'),
      findsOneWidget,
    );
  });

  appTest('E01-REQ-14.3, 14.4 validate: 4 session templates, a common exercise keeps its load, the old program '
      'kept inactive', (tester) async {
    await pumpApp(tester);
    final oldItems = (await tester.runAsync(() async {
      await db.update(db.templateItems).write(const TemplateItemsCompanion(referenceWeightKg: Value(60)));
      return db.select(db.templateItems).get();
    }))!;
    final oldExercises = {for (final i in oldItems) i.exerciseId};

    await editProgram(tester);
    await tester.tap(find.byTooltip(En.moreSessions));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tapText(tester, En.continueButton);
    }
    await tapText(tester, En.seeProgram);
    await tapText(tester, En.validateProgram);

    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(key('tab-settings'));
    await tester.pumpAndSettle();
    expect(programTile('UPPER A'), findsOneWidget);
    expect(programTile(En.otherSaved(1)), findsOneWidget);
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
        e.equipment == Equipment.bodyweight ? isNull : typicalLoad(e.equipment, e.muscle, e.pwaName),
        reason: e.id,
      );
    }
  });
}
