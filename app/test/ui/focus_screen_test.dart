// Écrans Réglages › À faire progresser › Choisir un mouvement (story 3.3) : depuis l'accueil, choisir un mouvement
// absent du programme (ajouté sans question, message qui nomme la séance type), la carte, Retirer, et à trois
// « Choisir un mouvement » toujours là avec le nom de celui qui partira.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/focus_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/settings/focus_pick_screen.dart';
import 'package:fluide/ui/settings/focus_screen.dart';
import 'package:fluide/ui/settings/settings_screen.dart';
import 'package:fluide_engine/fluide_engine.dart' show GlobalGoal, PhysiqueTarget;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/workout_fixtures.dart';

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
  late TestClock clock;

  setUpAll(() {
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester, {List<String> chosen = const []}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await seedProgram(db);
      // Profil renseigné (E08) : sans lui, l'accueil demanderait l'objectif et le physique visé.
      await db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: const Value(1),
              globalGoal: GlobalGoal.muscleGain,
              physiqueTarget: PhysiqueTarget.gymnast,
              updatedAt: 0,
            ),
          );
      final focus = FocusRepository(db, catalogue, now: clock.now);
      for (final id in chosen) {
        okValue(await focus.choose(id));
      }
    });
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> openFocus(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('tab-settings')));
    await settle(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.text(En.focusSettingsRow));
    await settle(tester);
    expect(find.byType(FocusScreen), findsOneWidget);
  }

  appTest('from home: Réglages, 0 sur 3, the help text and the empty state', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('tab-settings')));
    await settle(tester);
    expect(find.text(En.focusCount(0, 3).toUpperCase()), findsOneWidget);
    await tester.tap(find.text(En.focusSettingsRow));
    await settle(tester);
    expect(find.text(En.focusHelp(3)), findsOneWidget);
    expect(find.text(En.focusEmpty), findsOneWidget);
    expect(find.text(En.focusPick), findsOneWidget);
  });

  appTest('E03-REQ-19.2 a movement outside the program: added without a question, the template named', (tester) async {
    await pumpApp(tester);
    await openFocus(tester);
    await tester.tap(find.text(En.focusPick));
    await settle(tester);
    expect(find.byType(FocusPickScreen), findsOneWidget);
    expect(find.text(En.focusPickSubtitle), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'military PRESS');
    await settle(tester);
    expect(find.text('Military press'), findsOneWidget);
    expect(find.text('Barbell bench press'), findsNothing);
    await tester.tap(find.text('Military press'));
    await settle(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(FocusScreen), findsOneWidget);
    expect(find.text('Military press added at the top of Haut'), findsOneWidget);
    expect(find.text('Shoulders · Barbell · in Haut'), findsOneWidget);
    expect(find.text('Next: 30 kg × 12'), findsOneWidget);
    final added = await tester.runAsync(
      () => (db.select(db.templateItems)..where((i) => i.exerciseId.equals('developpe-militaire'))).getSingle(),
    );
    expect((added!.templateId, added.position), (upperId, 0));
  });

  appTest('pick list notes: « déjà choisi », « au programme »', (tester) async {
    await pumpApp(tester, chosen: [bench]);
    await openFocus(tester);
    await tester.tap(find.text(En.focusPick));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'barbell bench press');
    await settle(tester);
    expect(find.text('Barbell · ${En.alreadyChosen} · ${En.inProgram}'), findsOneWidget);
  });

  appTest('a movement already in the program: « à faire progresser », the card shows its template', (tester) async {
    await pumpApp(tester);
    await openFocus(tester);
    await tester.tap(find.text(En.focusPick));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'pullup');
    await settle(tester);
    await tester.tap(find.text('Pull-up'));
    await settle(tester);
    expect(find.text(En.focusChosen('Pull-up')), findsOneWidget);
    expect(find.text('Back · Bodyweight · in Haut'), findsOneWidget);
    expect(find.text('Next: bodyweight × 10'), findsOneWidget);
  });

  appTest('Retirer: the card leaves, with a message', (tester) async {
    await pumpApp(tester, chosen: [bench]);
    await openFocus(tester);
    expect(find.text('Barbell bench press'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(find.bySemanticsLabel(En.focusRemoveLabel('Barbell bench press')), findsOneWidget);
    semantics.dispose();
    await tester.tap(find.text(En.focusRemove));
    await settle(tester);
    expect(find.text(En.focusRemoved('Barbell bench press')), findsOneWidget);
    expect(find.text(En.focusEmpty), findsOneWidget);
  });

  appTest('E03-REQ-16.1 three chosen: « Choisir un mouvement » stays, and says which one will leave', (tester) async {
    await pumpApp(tester, chosen: [pullUp, bench, cableCrunch]);
    await tester.tap(find.byKey(const ValueKey('tab-settings')));
    await settle(tester);
    expect(find.text(En.focusCount(3, 3).toUpperCase()), findsOneWidget);
    await tester.tap(find.text(En.focusSettingsRow));
    await settle(tester);
    expect(find.text('Abs · Cable · in Haut'), findsOneWidget);
    expect(find.text('Next: 75 lbs · ½ pulley × 15'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(En.focusWillLeave('Pull-up')), 200);
    expect(find.text(En.focusPick), findsOneWidget);
    expect(find.text(En.focusWillLeave('Pull-up')), findsOneWidget);
    await tester.tap(find.text(En.focusPick));
    await settle(tester);
    expect(find.byType(FocusPickScreen), findsOneWidget);
  });
}
