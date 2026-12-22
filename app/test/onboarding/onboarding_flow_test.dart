// Parcours complet à l'écran : bienvenue → Ta semaine → objectif → physique → points → objectifs → programme proposé
// → Refuser (rien d'écrit, réglages gardés) → Valider → accueil (E01-REQ-01 à 12, INV-1).

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/template_list.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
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

  Future<void> pumpApp(WidgetTester tester, {String? pwaExport}) async {
    tester.view.physicalSize = const Size(1170, 4200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      FluideApp(
        database: db,
        catalogue: catalogue,
        filePicker: FakeJsonFilePicker(pwaExport),
        now: () => DateTime(2026, 12, 23, 18),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// Fait défiler l'écran jusqu'au texte.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  /// Ouvre les alertes repliées du programme proposé.
  Future<void> openAlerts(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const ValueKey('program-alerts')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('program-alerts')),
        matching: find.byIcon(Icons.warning_amber_rounded),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String label) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)),
      )
      .enabled;

  bool iconEnabled(WidgetTester tester, String tooltip) =>
      tester
          .widget<IconButton>(find.ancestor(of: find.byTooltip(tooltip), matching: find.byType(IconButton)))
          .onPressed !=
      null;

  appTest('E01-REQ-01.1, 01.4 first launch: welcome, create a program or import from the PWA', (tester) async {
    await pumpApp(tester);
    expect(find.text(En.welcomeTitle), findsOneWidget);
    expect(find.text(En.createProgram), findsOneWidget);
    expect(find.text(En.importMyData), findsOneWidget);
  });

  appTest('E01-REQ-01.2, 01.3 steppers stop at 2-6 sessions and 30-90 min', (tester) async {
    await pumpApp(tester);
    await tapText(tester, En.createProgram);
    expect(find.text(En.sessionsValue(3)), findsOneWidget);
    expect(find.text(En.minutesValue(60)), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip(En.fewerSessions));
      await tester.tap(find.byTooltip(En.lessTime));
      await tester.pump();
    }
    expect(find.text(En.sessionsValue(2)), findsOneWidget);
    expect(find.text(En.minutesValue(30)), findsOneWidget, reason: 'pas de 15 min');
    expect(iconEnabled(tester, En.fewerSessions), isFalse);
    expect(iconEnabled(tester, En.lessTime), isFalse);
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byTooltip(En.moreSessions));
      await tester.tap(find.byTooltip(En.moreTime));
      await tester.pump();
    }
    expect(find.text(En.sessionsValue(6)), findsOneWidget);
    expect(find.text(En.minutesValue(90)), findsOneWidget, reason: 'pas de 100 min');
    expect(iconEnabled(tester, En.moreSessions), isFalse);
    expect(iconEnabled(tester, En.moreTime), isFalse);
  });

  appTest('full flow, 3 × 60 min, muscle gain, strong calves, weak shoulders: refuse, then validate', (tester) async {
    await pumpApp(tester);
    await tapText(tester, En.createProgram);
    expect(find.text(En.weekTitle), findsOneWidget);
    await tapText(tester, En.continueButton);

    // Objectif global : « Continuer » attend un choix.
    expect(find.text(En.globalGoalTitle), findsOneWidget);
    expect(enabled(tester, En.continueButton), isFalse);
    await tapText(tester, En.globalGoalName(GlobalGoal.muscleGain));
    expect(enabled(tester, En.continueButton), isTrue);
    await tapText(tester, En.continueButton);

    // E01-REQ-03.1 : les huit physiques, aucun autre.
    expect(find.text(En.physiqueTitle), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is RadioListTile<PhysiqueTarget>), findsNWidgets(8));
    for (final p in PhysiqueTarget.values) {
      expect(find.text(En.physiqueName(p)), findsOneWidget);
    }
    expect(enabled(tester, En.continueButton), isFalse);
    await tapText(tester, En.physiqueName(PhysiqueTarget.swimmer));
    await tapText(tester, En.continueButton);

    // E01-REQ-04 : Mollets point fort ne peut plus être point faible.
    expect(find.text(En.pointsTitle), findsOneWidget);
    Finder chip(String group, Muscle m) =>
        find.descendant(of: find.byKey(ValueKey(group)), matching: find.widgetWithText(FilterChip, En.muscleName(m)));
    await tester.tap(chip('strong', Muscle.calves));
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chip('weak', Muscle.calves)).onSelected, isNull);
    await tester.tap(chip('weak', Muscle.shoulders));
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chip('strong', Muscle.shoulders)).onSelected, isNull);
    await tapText(tester, En.continueButton);

    // E01-REQ-05 : hypertrophie partout, statut et cible rappelés.
    expect(find.text(En.muscleGoalsTitle), findsOneWidget);
    expect(
      find.text(En.muscleSetting(MuscleStatus.maintain, 8, TrainingGoal.hypertrophy), skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text(En.muscleSetting(MuscleStatus.weakPoint, 22, TrainingGoal.hypertrophy), skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text(En.muscleSetting(MuscleStatus.progress, 16, TrainingGoal.hypertrophy), skipOffstage: false),
      findsNWidgets(8),
    );
    await tapText(tester, En.muscleName(Muscle.quads));
    await tapText(tester, En.trainingGoalName(TrainingGoal.endurance));
    expect(find.text(En.muscleSetting(MuscleStatus.progress, 16, TrainingGoal.endurance)), findsOneWidget);
    await tapText(tester, En.seeProgram);

    // E01-REQ-09.1, 08.4, 12.1, 12.2 : séances, temps court nommé, « Valider » reste possible. Le type recommandé suit
    // le mélange de formats (E08-REQ-05.15) : le full body est choisi pour la suite du parcours.
    expect(find.text(En.proposedTitle), findsOneWidget);
    await tapText(tester, En.programName(SplitKind.fullBody));
    // E02-REQ-82.1, 82.2 : le programme se lit d'abord ; ses alertes suivent, repliées, et s'ouvrent d'un toucher.
    final alerts = find.byKey(const ValueKey('program-alerts'));
    expect(find.descendant(of: alerts, matching: find.text(En.programAlerts(2))), findsOneWidget);
    expect(find.textContaining('Below '), findsNothing, reason: 'alertes repliées');
    expect(tester.getTopLeft(find.text('Full body A')).dy, lessThan(tester.getTopLeft(alerts).dy));
    await openAlerts(tester);
    expect(find.textContaining('Below '), findsOneWidget);
    // E02-REQ-83.1, 84.1 : « Accept » à 64 pt ; « Decline » en lien, à 24 pt au moins sous lui.
    final accept = find.widgetWithText(FilledButton, En.validateProgram);
    final decline = find.widgetWithText(TextButton, En.refuseProgram);
    expect(tester.getSize(accept).height, 64);
    expect(decline, findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, En.refuseProgram), findsNothing);
    expect(tester.getTopLeft(decline).dy - tester.getBottomLeft(accept).dy, greaterThanOrEqualTo(24));
    for (final name in ['Full body A', 'Barbell squat', 'Full body B', 'Full body C', En.plannedVolumeTitle]) {
      await scrollTo(tester, find.text(name));
    }
    // E08-REQ-05.3 : quadriceps en endurance, en EMOM dans le mélange de Fluide présélectionné.
    expect(find.textContaining('EMOM', skipOffstage: false), findsWidgets, reason: 'Quadris en endurance');
    expect(enabled(tester, En.validateProgram), isTrue);

    // E01-REQ-11 : Refuser revient à Ta semaine, rien d'écrit, réglages gardés.
    await tapText(tester, En.refuseProgram);
    expect(find.text(En.weekTitle), findsOneWidget);
    expect(await tester.runAsync(db.hasUserData), isFalse);
    expect(find.text(En.sessionsValue(3)), findsOneWidget);
    await tapText(tester, En.continueButton);
    expect(enabled(tester, En.continueButton), isTrue, reason: 'objectif gardé');
    await tapText(tester, En.continueButton);
    await tapText(tester, En.continueButton);
    expect(tester.widget<FilterChip>(chip('strong', Muscle.calves)).selected, isTrue, reason: 'points gardés');
    await tapText(tester, En.continueButton);
    expect(find.text(En.muscleSetting(MuscleStatus.progress, 16, TrainingGoal.endurance)), findsOneWidget);
    await tapText(tester, En.seeProgram);

    // E01-REQ-10.1 : Valider enregistre tout, l'accueil montre le programme.
    await tapText(tester, En.validateProgram);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(En.todaySession.toUpperCase()), findsOneWidget);
    final templates = await tester.runAsync(() => db.select(db.sessionTemplates).get());
    expect(templates!.map((t) => t.name), ['Full body A', 'Full body B', 'Full body C']);
    final weeks = await tester.runAsync(() => db.select(db.plannedWeeks).get());
    expect([for (final w in weeks!) (w.weekStart, w.plannedSessions)], [('2026-12-21', 3)]);
    final profile = await tester.runAsync(() => db.select(db.profiles).getSingle());
    expect((profile!.globalGoal, profile.physiqueTarget), (GlobalGoal.muscleGain, PhysiqueTarget.swimmer));
  });

  appTest('E02-REQ-81.1, 84.1 onboarding on a 393 × 852 iPhone: settings low, under the thumb, 64 pt buttons', (
    tester,
  ) async {
    // Les vraies polices : la police des tests, bien plus large, fausserait la mise en page.
    await tester.runAsync(loadAppFonts);
    await pumpApp(tester);
    tester.view.physicalSize = const Size(1179, 2556);
    await tester.pumpAndSettle();
    final settings = find.byKey(const ValueKey('onboarding-settings'));
    Finder primary(String label) => find.widgetWithText(FilledButton, label);
    const half = 852 / 2;

    /// Intro en haut, réglages posés sur le bouton principal ; [lowerHalf] : ils tiennent dans la moitié basse.
    void expectLow(String label, String intro, {bool lowerHalf = true}) {
      expect(tester.getSize(primary(label)).height, 64, reason: label);
      expect(tester.getTopLeft(find.text(intro)).dy, lessThan(120), reason: 'intro en haut');
      // Plus longs que l'écran, ils défilent comme avant ; sinon ils sont posés sur le bouton.
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      if (scroll.maxScrollExtent == 0) {
        final gap = tester.getTopLeft(primary(label)).dy - tester.getBottomLeft(settings).dy;
        expect(gap, inInclusiveRange(0, 32), reason: 'réglages contre le bouton');
      }
      if (lowerHalf) expect(tester.getTopLeft(settings).dy, greaterThanOrEqualTo(half), reason: 'moitié basse');
    }

    expect(tester.getSize(primary(En.createProgram)).height, 64);
    await tapText(tester, En.createProgram);
    expectLow(En.continueButton, En.weekIntro);
    await tapText(tester, En.continueButton);
    expectLow(En.continueButton, En.globalGoalIntro);
    await tapText(tester, En.globalGoalName(GlobalGoal.muscleGain));
    await tapText(tester, En.continueButton);
    // Huit physiques, puis vingt puces de muscles : plus que la moitié de l'écran, au plus bas.
    expectLow(En.continueButton, En.physiqueIntro, lowerHalf: false);
    await tapText(tester, En.physiqueName(PhysiqueTarget.swimmer));
    await tapText(tester, En.continueButton);
    expectLow(En.continueButton, En.pointsIntro, lowerHalf: false);
    // Dix muscles avec leur réglage : la liste dépasse l'écran et défile, comme avant.
    await tapText(tester, En.continueButton);
    expect(tester.getSize(primary(En.seeProgram)).height, 64);

    // E02-REQ-82.1 : sur l'iPhone, la première séance du programme proposé se lit sans défiler.
    await tapText(tester, En.seeProgram);
    final accept = primary(En.validateProgram);
    expect(tester.getSize(accept).height, 64);
    expect(tester.getTopLeft(find.byType(TemplateCard).first).dy, lessThan(tester.getTopLeft(accept).dy - 48));
  });

  appTest('E01-REQ-12.1 on an iPhone SE, the alerts are announced above « Accept » without scrolling', (tester) async {
    await tester.runAsync(loadAppFonts);
    await pumpApp(tester);
    tester.view.physicalSize = const Size(750, 1334);
    tester.view.devicePixelRatio = 2;
    await tester.pumpAndSettle();
    await tapText(tester, En.createProgram);
    // 2 × 45 min : trop court, des muscles passent sous leur fourchette.
    await tester.tap(find.byTooltip(En.fewerSessions));
    await tester.tap(find.byTooltip(En.lessTime));
    await tester.pumpAndSettle();
    await tapText(tester, En.continueButton);
    await tapText(tester, En.globalGoalName(GlobalGoal.weightLoss));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.physiqueName(PhysiqueTarget.sprinter));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.continueButton);
    await tapText(tester, En.seeProgram);

    final notice = find.byKey(const ValueKey('program-alerts-notice'));
    final accept = find.widgetWithText(FilledButton, En.validateProgram);
    final alerts = find.byKey(const ValueKey('program-alerts'));
    expect(find.descendant(of: notice, matching: find.text(En.programAlerts(1))), findsOneWidget);
    expect(tester.getSize(notice).height, greaterThanOrEqualTo(48));
    expect(tester.getTopLeft(accept).dy - tester.getBottomLeft(notice).dy, inInclusiveRange(8, 16));
    expect(tester.getTopLeft(alerts).dy, greaterThan(667), reason: 'le détail est sous les séances, hors écran');
    expect(find.textContaining('Below '), findsNothing);
    // Le programme reste en premier : la première séance se voit au-dessus de la ligne.
    expect(tester.getTopLeft(find.byType(TemplateCard).first).dy, lessThan(tester.getTopLeft(notice).dy));

    // Un toucher ouvre les alertes et y mène ; un second les laisse ouvertes.
    for (var i = 0; i < 2; i++) {
      await tester.tap(notice);
      await tester.pumpAndSettle();
      final detail = find.textContaining('Below ');
      expect(detail, findsOneWidget);
      expect(tester.getBottomLeft(detail).dy, lessThan(tester.getTopLeft(notice).dy), reason: 'détail lisible');
      expect(tester.getTopLeft(alerts).dy, greaterThanOrEqualTo(56), reason: 'sous le titre');
    }

    // Accepter reste possible.
    await tapText(tester, En.validateProgram);
    expect(await tester.runAsync(db.hasUserData), isTrue);
  });

  appTest('no alert, no line above « Accept »', (tester) async {
    await pumpApp(tester);
    await tapText(tester, En.createProgram);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip(En.moreSessions));
      await tester.tap(find.byTooltip(En.moreTime));
      await tester.pump();
    }
    await tapText(tester, En.continueButton);
    await tapText(tester, En.globalGoalName(GlobalGoal.weightLoss));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.physiqueName(PhysiqueTarget.sprinter));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.continueButton);
    await tapText(tester, En.seeProgram);
    expect(find.text(En.validateProgram), findsOneWidget);
    expect(find.byKey(const ValueKey('program-alerts')), findsNothing);
    expect(find.byKey(const ValueKey('program-alerts-notice')), findsNothing);
  });

  appTest('E01-REQ-11.1 after « Refuser », Ta semaine keeps its settings and leads back to the welcome screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapText(tester, En.createProgram);
    await tester.tap(find.byTooltip(En.moreSessions));
    await tester.pump();
    await tapText(tester, En.continueButton);
    await tapText(tester, En.globalGoalName(GlobalGoal.weightLoss));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.physiqueName(PhysiqueTarget.boxer));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.continueButton);
    await tapText(tester, En.seeProgram);
    expect(find.text(En.proposedTitle), findsOneWidget);

    await tapText(tester, En.refuseProgram);
    expect(find.text(En.weekTitle), findsOneWidget);
    expect(find.text(En.sessionsValue(4)), findsOneWidget, reason: 'réglages gardés');
    expect(await tester.runAsync(db.hasUserData), isFalse);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(En.welcomeTitle), findsOneWidget);
    expect(find.text(En.importMyData), findsOneWidget);
  });

  appTest('E01-REQ-08 first onboarding: another program type chosen before « Valider » is the one saved', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapText(tester, En.createProgram);
    await tapText(tester, En.continueButton);
    await tapText(tester, En.globalGoalName(GlobalGoal.muscleGain));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.physiqueName(PhysiqueTarget.swimmer));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.continueButton);
    await tapText(tester, En.seeProgram);

    // 3 séances : le choix de Fluide présélectionné (full body ou Push / Pull / Legs), Haut / Jambes au choix.
    expect(find.text(En.recommendedSplit), findsOneWidget);
    for (final split in [SplitKind.fullBody, SplitKind.upperLower, SplitKind.pushPullLegs]) {
      expect(find.widgetWithText(ChoiceChip, En.programName(split)), findsOneWidget);
    }
    await tapText(tester, En.programName(SplitKind.upperLower));
    expect(find.textContaining('Your choice. Fluide recommends'), findsOneWidget);
    expect(find.text('Upper A'), findsOneWidget);
    expect(await tester.runAsync(db.hasUserData), isFalse, reason: 'INV-1 : rien avant « Valider »');

    await tapText(tester, En.validateProgram);
    expect(find.byType(HomeScreen), findsOneWidget);
    final templates = await tester.runAsync(() => db.select(db.sessionTemplates).get());
    expect(templates!.map((t) => t.name), ['Upper A', 'Legs', 'Upper B']);
  });

  appTest('E08-REQ-05.10 to 05.13, 05.16 formats: the mix preselected, sets only on a tap, the mix saved', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapText(tester, En.createProgram);
    await tapText(tester, En.continueButton);
    await tapText(tester, En.globalGoalName(GlobalGoal.weightLoss));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.physiqueName(PhysiqueTarget.swimmer));
    await tapText(tester, En.continueButton);
    await tapText(tester, En.continueButton);
    await scrollTo(tester, find.text(En.muscleName(Muscle.abs)));
    await tapText(tester, En.muscleName(Muscle.abs));
    await tapText(tester, En.trainingGoalName(TrainingGoal.endurance));
    await tapText(tester, En.seeProgram);

    bool selected(String label) => tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;
    expect(find.text(En.formatsTitle), findsOneWidget);
    for (final f in FormatStyle.values) {
      expect(find.widgetWithText(ChoiceChip, En.formatStyleName(f)), findsOneWidget);
    }
    expect(selected(En.formatStyleName(FormatStyle.mix)), isTrue);
    expect(find.text(En.recommendedFormats(FormatStyle.mix)), findsOneWidget);
    expect(find.textContaining('Tabata', skipOffstage: false), findsWidgets, reason: 'abdos en endurance');

    await tapText(tester, En.formatStyleName(FormatStyle.sets));
    expect(selected(En.formatStyleName(FormatStyle.sets)), isTrue);
    expect(find.text(En.otherThanRecommendedFormats(FormatStyle.mix)), findsOneWidget);
    expect(find.textContaining('Tabata', skipOffstage: false), findsNothing);
    expect(await tester.runAsync(db.hasUserData), isFalse, reason: 'INV-1 : rien avant « Valider »');

    await tapText(tester, En.formatStyleName(FormatStyle.mix));
    await tapText(tester, En.validateProgram);
    final rows = await tester.runAsync(() => db.select(db.templateItems).get());
    expect(rows!.where((r) => r.format == ExerciseFormat.tabata), isNotEmpty);
    expect(rows.where((r) => r.groupKey != null), isNotEmpty);
  });

  appTest('INV-1, E01-REQ-03.2 import from the welcome screen, go back, « Créer mon programme »: profile asked, '
      'imported program unchanged', (tester) async {
    await pumpApp(tester, pwaExport: sampleExport());
    await tapText(tester, En.importMyData);
    await tapText(tester, En.importButton);
    expect(find.text(En.resultTitle), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(En.welcomeTitle), findsOneWidget);

    await tapText(tester, En.createProgram);
    expect(find.text(En.weekTitle), findsNothing, reason: 'pas de mise en route complète après un import');
    expect(find.text(En.globalGoalTitle), findsOneWidget);
    expect(find.text(En.profileAfterImport), findsOneWidget);
    final templates = await tester.runAsync(() => db.select(db.sessionTemplates).get());
    expect(templates!.map((t) => t.name), ['Haut A']);
    final programs = await tester.runAsync(() => db.select(db.programs).get());
    expect([for (final p in programs!) (p.name, p.isActive)], [('Haut / Bas', true)]);
  });

  appTest('E01-REQ-01.4, 24.1 a Fluide backup restored from the welcome screen brings back the profile and '
      'the planned weeks', (tester) async {
    final backup = (await tester.runAsync(() async {
      final other = AppDatabase(NativeDatabase.memory());
      await ProgramRepository(other, catalogue).adoptProgram(adoptionFor(catalogue, sessions: 4));
      final exported = await ImportRepository(other, catalogue).exportBackup();
      await other.close();
      return (exported as Ok<String>).value;
    }))!;
    await pumpApp(tester, pwaExport: backup);
    expect(find.text(En.welcomeTitle), findsOneWidget);
    await tapText(tester, En.importMyData);
    await tapText(tester, En.importButton);
    expect(find.text(En.resultTitle), findsOneWidget);

    final profile = await tester.runAsync(() => db.select(db.profiles).getSingle());
    expect(profile!.globalGoal, GlobalGoal.muscleGain);
    final weeks = await tester.runAsync(() => db.select(db.plannedWeeks).get());
    expect([for (final w in weeks!) (w.weekStart, w.plannedSessions)], [('2026-12-21', 4)]);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapText(tester, En.createProgram);
    expect(find.text(En.weekTitle), findsNothing, reason: 'données restaurées : pas de mise en route');
    expect(find.text(En.globalGoalTitle), findsNothing, reason: 'profil restauré : rien à redemander');
  });
}
