// Aujourd'hui (E04, story 1) : la séance du jour en tête avec sa raison, une phrase qui explique le choix, les autres
// séances types toujours à lancer.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/template_list.dart';
import 'package:fluide/ui/home/late_reasons.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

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
    clock = TestClock(december(23));
  });
  tearDown(() => db.close());

  Future<void> done(int day, List<String> exercises) => insertDone(db, december(day), [
    for (final e in exercises) (exercise: e, circuit: null, format: ExerciseFormat.series, sets: 6),
  ]);

  Future<void> pumpHome(WidgetTester tester, {Future<void> Function()? seed, double width = 390, double text = 1}) async {
    tester.view.physicalSize = Size(width * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await seedWeek(db);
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
      await seed?.call();
    });
    await tester.pumpWidget(
      FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now),
    );
    await tester.pumpAndSettle();
  }

  TemplateCard cardAt(WidgetTester tester, int i) => tester.widgetList<TemplateCard>(find.byType(TemplateCard)).elementAt(i);

  testWidgets('E04-REQ-06.1, 07.1, 20.1 Jambes first, its reason, one sentence on the choice', (tester) async {
    await pumpHome(tester, seed: () => done(21, [bench, pullUp]));
    expect(find.text(En.todaySession), findsOneWidget);
    expect(cardAt(tester, 0).template.name, 'Jambes');
    expect(find.text('Legs: 12 sets missing this week'), findsOneWidget);
    expect(find.text('Quads 6 · Hamstrings 6'), findsOneWidget);
    expect(find.text(En.proposalExplained), findsOneWidget);
    expect(find.text(En.otherSessions), findsOneWidget);
    expect([for (var i = 1; i < 3; i++) cardAt(tester, i).template.name], ['Haut', 'Vide']);
  });

  testWidgets('E04-REQ-20.1 the app opened again: the sentence is gone, the reason stays', (tester) async {
    await pumpHome(tester, seed: () => done(21, [bench, pullUp]));
    expect(find.text(En.proposalExplained), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now),
    );
    await tester.pumpAndSettle();
    expect(find.text('Legs: 12 sets missing this week'), findsOneWidget);
    expect(find.text(En.proposalExplained), findsNothing);
  });

  testWidgets('E04-REQ-20.1 a reason that appears under another screen is not marked as seen', (tester) async {
    Future<int> seen() async => (await tester.runAsync(() => db.select(db.seenExplanations).get()))!.length;
    await pumpHome(tester, seed: () => done(22, [bench, pullUp, squat, legCurl]));
    await tester.tap(find.byTooltip(En.settingsTitle));
    await tester.pumpAndSettle();
    await tester.runAsync(() => db.delete(db.workoutSets).go());
    await tester.pumpAndSettle();
    expect(await seen(), 0);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(En.proposalExplained), findsOneWidget);
    expect(await seen(), 1);
  });

  testWidgets('E04-REQ-06.3 Sunday, session done: nothing proposed, the list still launches', (tester) async {
    clock.current = december(27, 20);
    await pumpHome(tester, seed: () => done(27, [bench, pullUp]));
    expect(find.text(En.todaySession), findsNothing);
    expect(find.text(En.nextSession), findsNothing);
    expect(find.byType(LateReasons), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text('Jambes'), matching: find.byType(TemplateCard)),
        matching: find.text(En.launch),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutScreen), findsOneWidget);
  });

  testWidgets('another template still launches, and no proposal shows during the session', (tester) async {
    await pumpHome(tester, seed: () => done(21, [bench, pullUp]));
    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text('Haut'), matching: find.byType(TemplateCard)),
        matching: find.text(En.launch),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutScreen), findsOneWidget);
    // La séance n'a pas de sortie vers l'accueil (E02-REQ-46.1) : l'app rouverte propose de la reprendre.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now),
    );
    await tester.pumpAndSettle();
    expect(find.text(En.workoutInProgress), findsOneWidget);
    expect(find.text(En.todaySession), findsNothing);
    expect(find.byType(LateReasons), findsNothing);
  });

  testWidgets('a session done today: the proposal is the next one', (tester) async {
    await pumpHome(tester, seed: () => done(23, [bench, pullUp]));
    expect(find.text(En.nextSession), findsOneWidget);
    expect(find.text(En.todaySession), findsNothing);
  });

  testWidgets('every target reached: no reason made up', (tester) async {
    await pumpHome(tester, seed: () => done(22, [bench, pullUp, squat, legCurl]));
    expect(find.text(En.nothingToCatchUp), findsOneWidget);
    expect(find.text(En.proposalExplained), findsNothing);
  });

  testWidgets('back to the foreground the next day: the title follows the date', (tester) async {
    await pumpHome(tester, seed: () => done(23, [bench, pullUp]));
    clock.current = december(24);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text(En.todaySession), findsOneWidget);
  });

  testWidgets('narrow screen with large text: nothing overflows', (tester) async {
    await pumpHome(tester, width: 320, text: 1.3);
    expect(tester.takeException(), isNull);
  });
}
