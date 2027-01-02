// « Ce qui change » (E04, story 2), avec les vraies polices : « Start » sur Aujourd'hui et sur « Change », la version
// proposée et la version prévue, le lancement de chacune, le retour, et le calcul impossible (maquettes 8.2 à 8.4, 8.7).

import 'dart:ui' show CheckedState;

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/app/routes.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/ui/core/tab_bar.dart';
import 'package:fluide/ui/home/change_screen.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/home/session_changes_screen.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/adapted_week_fixtures.dart';
import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/place_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  // Écrit avant la salle seule : les lieux rallumés, comme en 1.19.0 (E05-REQ-28).
  setUp(() => placesEnabled = true);
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    // Dimanche : la dernière séance de la semaine ; il manque 8 séries de Dos.
    clock = TestClock(december(27));
  });
  tearDown(() => db.close());

  /// Démonte l'app à la fin : les requêtes suivies (drift) se ferment sur un minuteur nul.
  void changesTest(String description, Future<void> Function(WidgetTester tester) body) {
    testWidgets(description, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    });
  }

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder display(String text) => find.text(text.toUpperCase());
  Finder within(String parent, Finder matching) => find.descendant(of: key(parent), matching: matching);

  Future<void> pumpApp(
    WidgetTester tester, {
    int minutes = 60,
    int backTarget = 14,
    Size size = const Size(390, 844),
    double text = 1,
    Future<void> Function()? seed,
  }) async {
    const padding = FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = size * 3
      ..padding = padding
      ..viewPadding = padding;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await seedWeekToCatchUp(db, minutes: minutes, backTarget: backTarget);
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
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<T> read<T>(WidgetTester tester, Future<T> Function() query) async => (await tester.runAsync(query)) as T;

  /// Séries prévues de la séance en cours, dans l'ordre.
  Future<List<(String?, int?)>> runningSets(WidgetTester tester) => read(tester, () async {
    final active = await db.select(db.activeWorkouts).getSingle();
    final entries = await (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(active.sessionId))).get()
      ..sort((a, b) => a.position.compareTo(b.position));
    return [for (final e in entries) (e.templateItemId, e.plannedSets)];
  });

  /// Aucune séance créée : celle de lundi seulement.
  Future<void> expectNothingCreated(WidgetTester tester) async {
    expect(await read(tester, () => db.select(db.sessions).get()), hasLength(1));
    expect(await read(tester, () => db.select(db.activeWorkouts).get()), isEmpty);
  }

  /// Coupe puis rétablit la lecture de la semaine.
  Future<void> breakWeek(WidgetTester tester) =>
      tester.runAsync(() => db.customStatement('ALTER TABLE muscle_settings RENAME TO hidden'));
  Future<void> repairWeek(WidgetTester tester) =>
      tester.runAsync(() => db.customStatement('ALTER TABLE hidden RENAME TO muscle_settings'));

  bool isSelected(WidgetTester tester, String version) =>
      tester.widget<Semantics>(within('version:$version', find.byType(Semantics)).first).properties.selected ?? false;

  changesTest('E04-REQ-13.1, 14.1 Start on an adapted workout: what changes, Suggested selected, and why', (
    tester,
  ) async {
    await pumpApp(tester);
    await tap(tester, key('start-today'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(find.byType(FluideTabBar), findsNothing);
    expect((isSelected(tester, 'suggested'), isSelected(tester, 'asPlanned')), (true, false));
    expect(display('Upper, last of the week'), findsOneWidget);

    // 9 › 14 séries, 3 › 4 exercices, 25 › 37 minutes.
    for (final (fact, before, after) in [
      ('change-sets', '9', '14'),
      ('change-exercises', '3', '4'),
      ('change-minutes', '25', '37'),
    ]) {
      expect(
        [for (final t in tester.widgetList<Text>(within(fact, find.byType(Text))).take(2)) t.data],
        [before, after],
        reason: fact,
      );
    }

    final row = 'change:$rowItem', cable = 'change:$cableRowItem';
    expect(within(row, find.text('Bent-over barbell row')), findsOneWidget);
    expect(within(row, display('+2 sets')), findsOneWidget);
    expect(within(row, find.text('5 × 8–12 reps · 40 kg · 3 sets planned')), findsOneWidget);
    final why = within(row, find.text('Back: 8 sets missing this week.'));
    expect(tester.widget<Text>(why).style?.color, FluideColors.pink);
    expect(within(cable, display('New')), findsOneWidget);
    expect(within(cable, find.text('3 × 10–12 reps · 80 lbs')), findsOneWidget);
    expect(within(cable, find.text('Back: 8 sets missing this week.')), findsOneWidget);
    expect(within(cable, find.text('From your Pull workout.')), findsOneWidget);
    expect(find.text('2 exercises don\'t change. Within your 60 min.'), findsOneWidget);
    expect(display(En.catchUpSection), findsNothing, reason: 'une seule section : pas de titre');
    await expectNothingCreated(tester);
  });

  changesTest('E04-REQ-13.2 As planned, on the same screen: the template as it is', (tester) async {
    await pumpApp(tester);
    await tap(tester, key('start-today'));
    await tap(tester, key('version:asPlanned'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(isSelected(tester, 'asPlanned'), isTrue);
    expect(display('Upper, as planned'), findsOneWidget);
    expect(tester.widgetList<Text>(within('change-sets', find.byType(Text))).map((t) => t.data), ['9', 'sets']);
    expect(find.text('3 × 8–12 reps · 40 kg · rest 1:30'), findsOneWidget);
    expect(find.text('Seated cable row'), findsNothing);
    await tap(tester, key('version:suggested'));
    expect(find.text('Seated cable row'), findsOneWidget);
  });

  changesTest('E04-REQ-13.1 not the last workout: « to catch up »', (tester) async {
    clock.current = december(26);
    await pumpApp(tester);
    await tap(tester, key('start-today'));
    expect(display('Upper, to catch up'), findsOneWidget);
    expect(display('+1 set'), findsOneWidget);
  });

  changesTest('E04-REQ-12.2, E07-REQ-33.1 short on time: a superset first, then the sets removed, and why', (
    tester,
  ) async {
    await pumpApp(tester, minutes: 30);
    await tap(tester, key('start-today'));
    // Comme la maquette 11.6 : la semaine, puis le temps, son superset et les séries retirées.
    final raise = 'change:$raiseItem';
    await tester.dragUntilVisible(key('change:$benchItem'), key('changes-list'), const Offset(0, -200));
    double top(Finder f) => tester.getTopLeft(f).dy;
    expect(top(display('To catch up')), lessThan(top(key('change:$rowItem'))));
    expect(top(key('change:$rowItem')), lessThan(top(display('To fit in 30 min'))));
    expect(top(display('To fit in 30 min')), lessThan(top(key('change:$benchItem'))));
    expect(within('change:$benchItem', find.text('5 rounds · rest 1:30')), findsOneWidget);
    await tester.dragUntilVisible(key(raise), key('changes-list'), const Offset(0, -200));
    expect(top(key('change:$benchItem')), lessThan(top(key(raise))));
    // Le superset du développé et du rowing fait gagner du temps : une seule série part, au lieu de deux.
    expect(within(raise, display('−1 set')), findsOneWidget);
    expect(within(raise, find.text('2 × 12–15 reps · 6 kg · 3 sets planned')), findsOneWidget);
    expect(
      within(raise, find.text('Your week no longer needs this shoulder set. Removed to fit your 30 min.')),
      findsOneWidget,
    );
    expect(find.textContaining('exercise doesn\'t change'), findsNothing, reason: 'tous changent');
    expect(find.textContaining('Within your'), findsNothing, reason: 'des séries sont retirées');
  });

  test('E04-REQ-12.2 the reason follows the muscle', () {
    expect(En.setsRemoved(Muscle.back, 1, 45), 'Your week no longer needs this back set. Removed to fit your 45 min.');
    expect(En.setsRemoved(Muscle.biceps, 3, 45), startsWith('Your week no longer needs these 3 biceps sets. '));
    expect([En.setsDelta(1), En.setsDelta(-1)], ['+1 set', '−1 set']);
    expect(En.setsMissing(Muscle.chest, 1), 'Chest: 1 set missing this week.');
  });

  changesTest('E04-REQ-15.1, INV-2 Start with Suggested: the copy is adapted, the templates are untouched', (
    tester,
  ) async {
    await pumpApp(tester);
    final before = await read(tester, () => templateRows(db));
    await tap(tester, key('start-today'));
    await tap(tester, key('start-version'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await runningSets(tester), [(benchItem, 3), (rowItem, 5), (raiseItem, 3), (cableRowItem, 3)]);
    expect(await read(tester, () => templateRows(db)), before);
  });

  changesTest('E04-REQ-16.1 Start with As planned: the workout as it is', (tester) async {
    await pumpApp(tester);
    await tap(tester, key('start-today'));
    await tap(tester, key('version:asPlanned'));
    await tap(tester, key('start-version'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await runningSets(tester), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
  });

  changesTest('E06-REQ-05, 09 in a deload, both versions show the sets the workout will have', (tester) async {
    await pumpApp(tester, backTarget: 24, seed: () => seedDeload(db));
    // Divisée, c'est Pull qui comble le plus de retard : Upper se lance depuis « Change ».
    await tap(tester, key('change'));
    await tap(tester, key('start:$upperTemplate'));
    List<String?> facts(String fact) => [
      for (final t in tester.widgetList<Text>(within(fact, find.byType(Text)))) t.data,
    ];
    expect(facts('change-sets'), ['6', '10', 'sets']);
    expect(within('change:$rowItem', display('+2 sets')), findsOneWidget);
    expect(within('change:$rowItem', find.text('4 × 8–12 reps · 40 kg · 2 sets planned')), findsOneWidget);
    expect(within('change:$cableRowItem', find.text('2 × 10–12 reps · 80 lbs')), findsOneWidget);
    await tap(tester, key('version:asPlanned'));
    expect(facts('change-sets'), ['6', 'sets']);
    expect(find.text('2 × 8–12 reps · 40 kg · rest 1:30'), findsOneWidget);
    await tap(tester, key('version:suggested'));
    await tap(tester, key('start-version'));
    expect(await runningSets(tester), [(benchItem, 2), (rowItem, 4), (raiseItem, 2), (cableRowItem, 2)]);
  });

  changesTest('E04-REQ-16.2 back: Today, no workout created', (tester) async {
    await pumpApp(tester);
    await tap(tester, key('start-today'));
    await tester.tap(find.byType(RoundButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SessionChangesScreen), findsNothing);
    await expectNothingCreated(tester);
  });

  changesTest('E04-REQ-13.1 nothing changes: the workout starts at once', (tester) async {
    await pumpApp(tester, backTarget: 6);
    await tap(tester, key('start-today'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await runningSets(tester), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
  });

  changesTest('E04-REQ-13.1 Start on Change: the same rule, and back leads to Today', (tester) async {
    await pumpApp(tester);
    await tap(tester, key('change'));
    await tap(tester, key('start:$pullTemplate'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(display('Pull, last of the week'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ChangeScreen), findsNothing);
    await expectNothingCreated(tester);
  });

  changesTest('back to the app in another week: the changes are worked out again', (tester) async {
    // Un deload jusqu'à dimanche : la copie entière préparée ne vaut plus rien lundi.
    await pumpApp(tester, backTarget: 24, seed: () => seedDeload(db));
    GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.sessionChanges(upperTemplate));
    await tester.pumpAndSettle();
    expect(display('Upper, last of the week'), findsOneWidget);
    clock.current = december(28);
    Future<void> leaveAndReturn() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    await leaveAndReturn();
    expect(display('Upper, to catch up'), findsOneWidget);
    // Lundi, 4 séances : 24 séries de Dos à faire, 6 par séance, 3 prévues.
    expect(within('change:$rowItem', find.text('5 × 8–12 reps · 40 kg · 3 sets planned')), findsOneWidget);

    // Relecture impossible : l'ancienne adaptation s'efface, « As planned » lance la séance telle quelle.
    await breakWeek(tester);
    await leaveAndReturn();
    expect(find.text(En.planError), findsOneWidget);
    expect(key('version:suggested'), findsNothing);
    await tap(tester, key('as-planned'));
    expect(await runningSets(tester), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
  });

  for (final version in ['suggested', 'asPlanned']) {
    changesTest('midnight with the screen on, out of a deload: Start on $version shows the new week first', (
      tester,
    ) async {
      await pumpApp(tester, backTarget: 24, seed: () => seedDeload(db));
      GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.sessionChanges(upperTemplate));
      await tester.pumpAndSettle();
      await tap(tester, key('version:$version'));
      clock.current = december(28, 0);
      await tap(tester, key('start-version'));
      expect(find.byType(SessionChangesScreen), findsOneWidget);
      expect(find.text(En.planChanged).hitTestable(), findsOneWidget);
      await expectNothingCreated(tester);

      await tap(tester, key('start-version'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(await runningSets(tester), switch (version) {
        'suggested' => [(benchItem, 3), (rowItem, 5), (raiseItem, 3), (cableRowItem, 1)],
        _ => [(benchItem, 3), (rowItem, 3), (raiseItem, 3)],
      });
    });
  }

  changesTest('the launch fails: a message above Start, no workout', (tester) async {
    await pumpApp(tester);
    await tap(tester, key('start-today'));
    await tester.runAsync(
      () =>
          db.customStatement("CREATE TRIGGER no_session BEFORE INSERT ON sessions BEGIN SELECT RAISE(ABORT, 'x'); END"),
    );
    await tap(tester, key('start-version'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(find.text(En.launchError).hitTestable(), findsOneWidget);
    expect(tester.getRect(key('launch-error')).bottom, lessThanOrEqualTo(tester.getRect(key('start-version')).top));
    await expectNothingCreated(tester);
  });

  group('E05 the week and the place together (8.5, 8.6)', () {
    Future<void> atHome() => describePlace(db, homeWith([6, 20], extras: [PlaceExtra.bench]), chosen: true);

    changesTest('E05-REQ-06.2 one screen: « To catch up », then « At Home », and a single Start', (tester) async {
      await pumpApp(tester, seed: atHome);
      final before = await read(tester, () => templateRows(db));
      await tap(tester, key('start-today'));
      expect(find.byType(SessionChangesScreen), findsOneWidget);
      expect(display('Upper at Home'), findsOneWidget);
      expect(isSelected(tester, 'suggested'), isTrue);
      expect(find.text(En.placeExplained), findsOneWidget);
      double top(Finder f) => tester.getTopLeft(f).dy;
      await tester.drag(key('changes-list'), const Offset(0, -240));
      await tester.pumpAndSettle();
      final row = 'change:$rowItem', cable = 'change:$cableRowItem', bench = 'change:$benchItem';
      expect(
        [top(display('To catch up')), top(key(row)), top(key(cable)), top(display('At Home')), top(key(bench))],
        [
          for (final y in [display('To catch up'), key(row), key(cable), display('At Home'), key(bench)].map(top)) y,
        ]..sort(),
        reason: 'la semaine, puis le lieu',
      );
      // Changé par les deux : une seule tuile, les deux étiquettes, les deux raisons.
      expect(within(row, display('+2 sets')), findsOneWidget);
      expect(within(row, display(En.tagSwapped)), findsOneWidget);
      expect(within(row, find.text('Back: 8 sets missing this week.')), findsOneWidget);
      expect(within(row, find.text('Instead of bent-over barbell row. No barbell at Home.')), findsOneWidget);
      expect(within(row, find.textContaining('3 sets planned')), findsOneWidget);
      expect(within(cable, display('New')), findsOneWidget);
      expect(within(cable, display(En.tagSwapped)), findsOneWidget);
      expect(within(bench, display(En.tagSwapped)), findsOneWidget);
      expect(within(bench, find.textContaining('same movement with dumbbells.')), findsOneWidget);
      expect(find.byType(PrimaryButton), findsOneWidget);
      await expectNothingCreated(tester);

      await tap(tester, key('start-version'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      // L'AMRAP de la maison (E07, story 5) prend les exercices à 3 séries, à la place du premier.
      expect(await runningSets(tester), [(benchItem, 3), (raiseItem, 3), (cableRowItem, 3), (rowItem, 5)]);
      expect(await read(tester, () => templateRows(db)), before, reason: 'INV-2');
    });

    changesTest('E05-REQ-06.2 As planned, but at home: the equipment is still missing', (tester) async {
      await pumpApp(tester, seed: atHome);
      await tap(tester, key('start-today'));
      await tap(tester, key('version:asPlanned'));
      expect(display('Upper at Home'), findsOneWidget);
      expect(display('To catch up'), findsNothing);
      expect(display('At Home'), findsOneWidget);
      expect(key('change:$cableRowItem'), findsNothing);
      final row = 'change:$rowItem';
      expect(within(row, display('+2 sets')), findsNothing);
      expect(within(row, find.textContaining('No barbell at Home: ')), findsOneWidget);
      await tester.drag(key('changes-list'), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('1 exercise doesn\'t change.'), findsOneWidget);
      await tap(tester, key('start-version'));
      expect(await runningSets(tester), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
      final swapped = await read(
        tester,
        () => (db.select(db.sessionEntries)..where((e) => e.swapReason.equalsValue(SwapReason.place))).get(),
      );
      expect({for (final e in swapped) e.templateItemId}, {benchItem, rowItem});
    });

    changesTest('nothing to catch up at home: the home format suggested, the place alone as planned', (tester) async {
      await pumpApp(tester, backTarget: 6, seed: atHome);
      await tap(tester, key('start-today'));
      // Le format de la maison en Suggested (E07, story 5) ; As planned, le lieu seul, sous son titre.
      expect(display('Upper at Home'), findsOneWidget);
      expect(display('To catch up'), findsNothing);
      await tap(tester, key('version:asPlanned'));
      expect(display('Upper at Home'), findsOneWidget);
      expect(display('At Home'), findsOneWidget);
      expect(display(En.homeFormatSection), findsNothing);
      expect(find.byKey(ValueKey('change:$benchItem')), findsOneWidget);
    });

    changesTest('the place is described again before Start: the new workout shows, nothing is created', (tester) async {
      await pumpApp(tester, seed: atHome);
      await tap(tester, key('start-today'));
      await tester.runAsync(() => describePlace(db, homeWith([6, 18]), chosen: true));
      await tap(tester, key('start-version'));
      expect(find.byType(SessionChangesScreen), findsOneWidget);
      expect(find.text(En.planChanged).hitTestable(), findsOneWidget);
      await expectNothingCreated(tester);
      await tap(tester, key('start-version'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
    });

    changesTest('320 px, text × 1.6: nothing overflows, Start stays in reach', (tester) async {
      await pumpApp(tester, size: const Size(320, 568), text: 1.6, seed: atHome);
      await tap(tester, key('start-today'));
      for (var i = 0; i < 8; i++) {
        await tester.drag(key('changes-list'), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(key('start-version').hitTestable(), findsOneWidget);
    });
  });

  group('E05-REQ-19.1, 21.1 slow tempo (12.1)', () {
    // Élévations latérales prévues à 6 kg, haltères de 4 kg à la maison : 67 %, en tempo lent.
    Future<void> atHome() => describePlace(db, homeWith([4]), chosen: true);

    changesTest('the line « Slow tempo » in orange, 15–20 reps at 4 kg and why, then the note; Start launches it', (
      tester,
    ) async {
      await pumpApp(tester, backTarget: 6, seed: atHome);
      final before = await read(tester, () => templateRows(db));
      await tap(tester, key('start-today'));
      expect(find.byType(SessionChangesScreen), findsOneWidget);
      final raise = 'change:$raiseItem';
      await tester.dragUntilVisible(key(raise), key('changes-list'), const Offset(0, -200));
      await tester.pumpAndSettle();
      final tag = tester.widget<DisplayText>(
        within(raise, find.byWidgetPredicate((w) => w is DisplayText && w.text == En.tagSlowTempo)),
      );
      expect(tag.color, FluideColors.orange);
      expect(within(raise, find.text('3 × 15–20 reps · 4 kg')), findsOneWidget);
      expect(
        within(
          raise,
          find.text('Planned at 6 kg, and Home stops at 4 kg. Lower the weight for 3 s on every rep to keep it hard.'),
        ),
        findsOneWidget,
      );
      final note = key('slow-tempo-note');
      await tester.ensureVisible(note);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: note,
          matching: find.text('Slow tempo sets count for your week. Your 6 kg stays your reference for next time.'),
        ),
        findsOneWidget,
      );
      final tiles = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('change:'),
      );
      for (final tile in tiles.evaluate()) {
        expect(tester.getRect(note).top, greaterThan(tester.getRect(find.byWidget(tile.widget)).bottom));
      }
      final material = tester.widget<Material>(find.descendant(of: note, matching: find.byType(Material)).first);
      expect(material.color, FluideColors.orangeSoft);

      await tap(tester, key('start-version'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      final entry = await read(
        tester,
        () => (db.select(db.sessionEntries)..where((e) => e.templateItemId.equals(raiseItem))).getSingle(),
      );
      expect(
        (entry.isTempo, entry.plannedWeightKg, entry.repsMin, entry.repsMax, entry.plannedReps, entry.plannedSets),
        (true, 4, 15, 20, 15, 3),
      );
      expect(await read(tester, () => templateRows(db)), before, reason: 'INV-2');
    });

    changesTest('390 px, text × 1.6: the slow tempo line and its note, nothing overflows', (tester) async {
      await pumpApp(tester, backTarget: 6, text: 1.6, seed: atHome);
      await tap(tester, key('start-today'));
      for (var i = 0; i < 8; i++) {
        await tester.drag(key('changes-list'), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(key('slow-tempo-note'), findsOneWidget);
      expect(key('start-version').hitTestable(), findsOneWidget);
    });
  });

  group('8.7 the adaptation can\'t be worked out', () {
    changesTest('on Today: the error in view, As planned and Try again instead of Start', (tester) async {
      await pumpApp(tester, size: const Size(375, 667));
      await tester.drag(key('today-list'), const Offset(0, -400));
      await tester.pumpAndSettle();
      await breakWeek(tester);
      await tester.tap(key('start-today'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text(En.planError).hitTestable(), findsOneWidget, reason: 'la liste est revenue en haut');
      expect(tester.getRect(key('plan-error')).top, greaterThan(tester.getRect(key('late-line')).top));
      expect(tester.getRect(key('plan-error')).bottom, lessThan(tester.getRect(key('place:gym')).top));
      expect(key('start-today'), findsNothing);
      expect(tester.getSize(key('as-planned')).height, 64);
      expect(tester.getSize(key('try-again')).height, 64);
      await expectNothingCreated(tester);

      // Un nouvel essai raté garde l'erreur ; la lecture revenue, il mène à « ce qui change ».
      await tap(tester, key('try-again'));
      expect(find.text(En.planError), findsOneWidget);
      await repairWeek(tester);
      await tap(tester, key('try-again'));
      expect(find.byType(SessionChangesScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(En.planError), findsNothing);
      expect(key('start-today'), findsOneWidget);
    });

    changesTest('on Today, As planned starts the workout as it is', (tester) async {
      await pumpApp(tester);
      await breakWeek(tester);
      await tap(tester, key('start-today'));
      await tap(tester, key('as-planned'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(await runningSets(tester), [(benchItem, 3), (rowItem, 3), (raiseItem, 3)]);
    });

    changesTest('on Change: the workout is named, the same actions', (tester) async {
      await pumpApp(tester);
      await tap(tester, key('change'));
      await breakWeek(tester);
      await tap(tester, key('start:$pullTemplate'));
      expect(find.byType(ChangeScreen), findsOneWidget);
      expect(find.text(En.planError).hitTestable(), findsOneWidget);
      await tap(tester, key('as-planned'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(await runningSets(tester), [(cableRowItem, 3), ('a-pull-up', 3)]);
    });

    changesTest('on « what changes »: Try again shows both versions', (tester) async {
      await pumpApp(tester);
      await breakWeek(tester);
      GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.sessionChanges(upperTemplate));
      await tester.pumpAndSettle();
      expect(find.text(En.planError), findsOneWidget);
      expect(key('start-version'), findsNothing);
      await repairWeek(tester);
      await tap(tester, key('try-again'));
      expect(find.text(En.planError), findsNothing);
      expect(key('version:suggested'), findsOneWidget);
    });
  });

  changesTest('no adaptation any more: no Suggested / As planned, the workout as it is', (tester) async {
    await pumpApp(tester, backTarget: 6);
    GoRouter.of(tester.element(find.byType(HomeScreen))).push(Routes.sessionChanges(upperTemplate));
    await tester.pumpAndSettle();
    expect(key('version:suggested'), findsNothing);
    expect(display('Upper, as planned'), findsOneWidget);
    expect(key('start-version'), findsOneWidget);
  });

  changesTest('320 px, text × 1.6: every version and the errors stay readable, nothing overflows', (tester) async {
    await pumpApp(
      tester,
      minutes: 30,
      size: const Size(320, 568),
      text: 1.6,
      seed: () => (db.update(
        db.sessionTemplates,
      )..where((t) => t.id.equals(upperTemplate))).write(const SessionTemplatesCompanion(name: Value('Upper and abs'))),
    );
    Future<void> scrollThrough(String list) async {
      for (var i = 0; i < 6; i++) {
        await tester.drag(key(list), const Offset(0, -240));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.drag(key(list), const Offset(0, 4000));
      await tester.pumpAndSettle();
    }

    await breakWeek(tester);
    await tester.tap(key('start-today'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(key('as-planned').hitTestable(), findsOneWidget);
    expect(
      tester.getRect(key('plan-error')).bottom,
      lessThanOrEqualTo(tester.getRect(key('try-again')).top),
      reason: 'la liste descend jusqu\'à l\'erreur',
    );
    await scrollThrough('today-list');
    await tap(tester, key('change'));
    await tester.scrollUntilVisible(
      key('start:$pullTemplate'),
      100,
      scrollable: find.descendant(of: key('change-list'), matching: find.byType(Scrollable)).first,
    );
    await tap(tester, key('start:$pullTemplate'));
    expect(tester.takeException(), isNull);
    expect(key('as-planned').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await repairWeek(tester);
    await tester.tap(key('try-again'));
    await tester.pumpAndSettle();
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await scrollThrough('changes-list');
    await tap(tester, key('version:asPlanned'));
    await scrollThrough('changes-list');
    expect(key('start-version').hitTestable(), findsOneWidget);
  });

  // ——— Le format proposé au lancement (E07, story 4, maquettes 11.1 à 11.5)

  /// Une séance faite le 1er décembre : plus de deux semaines d'historique, sans aucun format.
  Future<void> oldHistory() =>
      insertDone(db, december(1), [(exercise: bench, circuit: null, format: ExerciseFormat.series, sets: 3)]);

  /// Les lignes de la séance en cours : leur élément de séance type, leur format et leur groupe.
  Future<List<(String?, ExerciseFormat, String?)>> runningFormats(WidgetTester tester) => read(tester, () async {
    final active = await db.select(db.activeWorkouts).getSingle();
    final entries = await (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(active.sessionId))).get()
      ..sort((a, b) => a.position.compareTo(b.position));
    return [for (final e in entries) (e.templateItemId, e.format, e.groupKey)];
  });

  changesTest('E07-REQ-22.1, 23.1, 23.2, 26.1 short on time alone: a superset, before and after, and why', (
    tester,
  ) async {
    await pumpApp(tester, minutes: 20, backTarget: 6);
    final before = await read(tester, () => templateRows(db));
    await tap(tester, key('start-today'));
    expect(display('Upper in supersets'), findsOneWidget);
    expect(within('change-minutes', find.text('21')), findsOneWidget);
    expect(
      within(
        'format-note',
        find.text('Planned at 25 min, and your week allows 20. Supersets save 4 min, with the same sets.'),
      ),
      findsOneWidget,
    );
    final group = 'change:$benchItem';
    expect(within(group, display('Superset')), findsOneWidget);
    expect(within(group, find.text('3 rounds · rest 1:30')), findsOneWidget);
    expect(within('member:$benchItem', find.text('Barbell bench press')), findsOneWidget);
    expect(within('member:$benchItem', find.text('3 × 6–10 · 40 kg')), findsOneWidget);
    expect(within('member:$rowItem', find.text('Bent-over barbell row')), findsOneWidget);
    expect(find.text('1 exercise doesn\'t change.'), findsOneWidget, reason: 'la tuile dit le temps');
    expect(find.text('Keep this superset in Upper'), findsOneWidget);

    await tap(tester, key('start-version'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    final running = await runningFormats(tester);
    expect([for (final r in running) r.$1], [benchItem, rowItem, raiseItem]);
    expect(running[0].$3, isNotNull);
    expect(running[1].$3, running[0].$3, reason: 'le développé et le rowing en superset');
    expect(running[2].$3, isNull);
    expect(await read(tester, () => templateRows(db)), before, reason: 'sans « Keep », la séance type reste (INV-2)');
  });

  changesTest('E07-REQ-24.1, 26.1 no EMOM for 2 weeks: the raise in EMOM, what it replaces and what it counts', (
    tester,
  ) async {
    await pumpApp(tester, backTarget: 6, seed: oldHistory);
    await tap(tester, key('start-today'));
    expect(display('Upper with an EMOM'), findsOneWidget);
    expect(within('change-sets', find.text('9')), findsOneWidget, reason: 'les mêmes séries (E07-REQ-25.1)');
    expect(
      within('format-note', find.text('No EMOM for 2 weeks: a change of pace for your shoulders, with the same sets.')),
      findsOneWidget,
    );
    final raise = 'change:$raiseItem';
    final tag = within(raise, display('EMOM'));
    expect(tester.widget<Text>(tag).style?.color, FluideColors.orange);
    expect(within(raise, find.text('EMOM · 9 min · 6 reps every minute · 6 kg')), findsOneWidget);
    expect(
      within(raise, find.text('Instead of 3 × 12–15 reps. 9 rounds count as 3 sets for your shoulders.')),
      findsOneWidget,
    );
    expect(find.text('2 exercises don\'t change.'), findsOneWidget);
    await tap(tester, key('start-version'));
    expect((await runningFormats(tester))[2], (raiseItem, ExerciseFormat.emom, null));
  });

  changesTest('E07-REQ-23.1 As planned, over the time: how much, and nothing to keep', (tester) async {
    await pumpApp(tester, minutes: 20, backTarget: 6);
    await tap(tester, key('start-today'));
    await tap(tester, key('version:asPlanned'));
    expect(display('Upper, as planned'), findsOneWidget);
    expect(within('format-note', find.text('About 25 min: 5 min over the 20 min of your week.')), findsOneWidget);
    expect(key('keep-format'), findsNothing, reason: 'sur Suggested seulement (E07-REQ-31.2)');
    await tap(tester, key('start-version'));
    expect(await runningFormats(tester), [
      (benchItem, ExerciseFormat.series, null),
      (rowItem, ExerciseFormat.series, null),
      (raiseItem, ExerciseFormat.series, null),
    ]);
  });

  changesTest('E07-REQ-28.1 Keep checked: what it changes is said, and Upper opens with the superset from now on', (
    tester,
  ) async {
    await pumpApp(tester, minutes: 20, backTarget: 6);
    await tap(tester, key('start-today'));
    expect(
      tester.getSemantics(key('keep-format')).flagsCollection.isChecked,
      CheckedState.isFalse,
      reason: 'décochée à l\'ouverture',
    );
    await tap(tester, key('keep-format'));
    expect(
      within(
        'format-note',
        find.text('Upper will open with this superset from now on. You can change it in your program.'),
      ),
      findsOneWidget,
    );
    // « As planned » ne garde rien : la case revient cochée sur Suggested.
    await tap(tester, key('version:asPlanned'));
    expect(key('keep-format'), findsNothing);
    await tap(tester, key('version:suggested'));
    expect(tester.getSemantics(key('keep-format')).flagsCollection.isChecked, CheckedState.isTrue);
    await tap(tester, key('start-version'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    final rows = {for (final r in await read(tester, () => templateRows(db))) r.id: r};
    expect(rows[benchItem]!.groupKey, isNotNull);
    expect(rows[rowItem]!.groupKey, rows[benchItem]!.groupKey);
    expect([rows[benchItem]!.sets, rows[rowItem]!.sets, rows[raiseItem]!.sets], [3, 3, 3]);
  });

  changesTest('E07-REQ-22.2, 32.1 the week and the format together: one screen, the week first, then the format', (
    tester,
  ) async {
    await pumpApp(tester, seed: oldHistory);
    await tap(tester, key('start-today'));
    expect(display('Upper, last of the week'), findsOneWidget, reason: 'le titre de la semaine');
    expect(display('To catch up'), findsOneWidget);
    expect(key('format-note'), findsNothing, reason: 'sa section suffit');
    await tester.dragUntilVisible(key('change:$raiseItem'), key('changes-list'), const Offset(0, -200));
    expect(display('Change of pace'), findsOneWidget);
    expect(tester.getTopLeft(display('To catch up')).dy, lessThan(tester.getTopLeft(display('Change of pace')).dy));
    expect(find.text('Keep this EMOM in Upper'), findsOneWidget);
  });

  changesTest('E07-REQ-32.1, 34.5 the week, the place and the home format: three sections, in this order', (
    tester,
  ) async {
    // Un écran très haut : toute la liste est construite, les titres se comparent sans défiler.
    await pumpApp(
      tester,
      size: const Size(390, 3200),
      seed: () async {
        await oldHistory();
        await describePlace(db, homeWith([6, 20]), chosen: true);
      },
    );
    await tap(tester, key('start-today'));
    final tops = [
      for (final title in [En.catchUpSection, En.atPlace(PlaceKind.home), En.homeFormatSection])
        tester.getTopLeft(display(title)).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(display(En.changeOfPace), findsNothing, reason: 'une seule proposition (E07-REQ-22.2)');
    expect(key('keep-format'), findsNothing, reason: 'INV-1');
  });

  changesTest('E07 320 px, text × 1.6: the EMOM, its reason and Keep stay readable, nothing overflows', (tester) async {
    await pumpApp(tester, backTarget: 6, seed: oldHistory, size: const Size(320, 568), text: 1.6);
    await tap(tester, key('start-today'));
    expect(tester.takeException(), isNull);
    await tap(tester, key('keep-format'));
    for (var i = 0; i < 6; i++) {
      await tester.drag(key('changes-list'), const Offset(0, -240));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(key('start-version').hitTestable(), findsOneWidget);
    await tester.drag(key('changes-list'), const Offset(0, 4000));
    await tester.pumpAndSettle();
    await tap(tester, key('version:asPlanned'));
    expect(tester.takeException(), isNull);
  });
  group('E07, story 5 the home format (11.7, 11.10)', () {
    Future<void> endurance(List<Muscle> muscles) async {
      for (final m in muscles) {
        await (db.update(db.muscleSettings)..where((s) => s.muscle.equalsValue(m))).write(
          const MuscleSettingsCompanion(goal: Value(TrainingGoal.endurance)),
        );
      }
    }

    Future<void> upperTabata() async {
      await endurance([Muscle.chest, Muscle.back]);
      await describePlace(db, homeWith([5]), chosen: true);
    }

    String textOf(WidgetTester tester, Finder finder) => tester.widget<Text>(finder).data!;

    changesTest('11.7 Upper at home, chest and back in endurance: the Tabata card, what it counts, and no Keep', (
      tester,
    ) async {
      await pumpApp(tester, backTarget: 6, seed: upperTabata);
      final before = await read(tester, () => templateRows(db));
      await tap(tester, key('start-today'));
      expect(find.byType(SessionChangesScreen), findsOneWidget);
      expect(display('Upper at Home'), findsOneWidget);
      final note = textOf(tester, find.descendant(of: key('format-note'), matching: find.byType(Text)).last);
      expect(note, startsWith('At home: a Tabata of push-up and '));
      expect(note, endsWith(', 20 s on, 10 s off, with the same sets.'));
      final card = 'change:format:$benchItem';
      await tester.dragUntilVisible(key(card), key('changes-list'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(within(card, display('Tabata')), findsOneWidget);
      expect(within(card, find.text('24 rounds · 3 blocks')), findsOneWidget);
      expect(within('member:$benchItem', find.text('Push-up')), findsOneWidget);
      expect(within('member:$benchItem', find.text('12 rounds · bodyweight')), findsOneWidget);
      expect(
        within(
          card,
          find.textContaining(
            'Rounds alternate, with 1:00 of rest every 8. 12 rounds count as 3 sets for '
            'your chest, and 3 for your back.',
          ),
        ),
        findsOneWidget,
      );
      expect(key('keep-format'), findsNothing, reason: 'INV-1');
      await tap(tester, key('start-version'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(await read(tester, () => templateRows(db)), before, reason: 'INV-2');
    });

    changesTest('11.10 hypertrophy at home: the AMRAP card, its minutes and its rounds to aim for', (tester) async {
      await pumpApp(tester, backTarget: 6, seed: () => describePlace(db, homeWith([6, 20]), chosen: true));
      await tap(tester, key('start-today'));
      final note = textOf(tester, find.descendant(of: key('format-note'), matching: find.byType(Text)).last);
      expect(note, startsWith('At home: an AMRAP of '));
      final card = 'change:format:$benchItem';
      await tester.dragUntilVisible(key(card), key('changes-list'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(within(card, display('AMRAP')), findsOneWidget);
      expect(within(card, find.text('12 min · aim for 3 rounds')), findsOneWidget);
      expect(within('member:$raiseItem', find.text('12–15 reps · 6 kg')), findsOneWidget);
      expect(within(card, find.textContaining('Each round counts as 1 set for each exercise.')), findsOneWidget);
      expect(key('keep-format'), findsNothing);
    });

    changesTest('E07-REQ-36.4 Legs at home, quads in endurance: burpees instead of the squat, said on the card', (
      tester,
    ) async {
      await pumpApp(
        tester,
        backTarget: 6,
        seed: () async {
          await db
              .into(db.muscleSettings)
              .insert(
                MuscleSettingsCompanion.insert(
                  muscle: Muscle.quads,
                  status: MuscleStatus.progress,
                  targetSets: 3,
                  goal: TrainingGoal.endurance,
                ),
              );
          await describePlace(db, homeWith([6, 20]), chosen: true);
        },
      );
      await tap(tester, key('change'));
      await tester.scrollUntilVisible(
        key('start:$legsTemplate'),
        100,
        scrollable: find.descendant(of: key('change-list'), matching: find.byType(Scrollable)).first,
      );
      await tap(tester, key('start:$legsTemplate'));
      final card = 'change:format:a-squat';
      await tester.dragUntilVisible(key(card), key('changes-list'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(within('member:a-squat', find.text('Burpee')), findsOneWidget);
      // En milieu de phrase, le nom de l'exercice remplacé commence par une minuscule.
      expect(within(card, find.textContaining(RegExp(r'Burpees instead of [a-z]'))), findsOneWidget);
      expect(within(card, find.textContaining('count as 3 sets for your quads.')), findsOneWidget);
      // Ce que montre la maquette 11.10.
      expect(within('member:a-squat', find.text('12 rounds · bodyweight')), findsOneWidget);
      expect(within(card, find.text('12 rounds · 2 blocks')), findsOneWidget);
    });

    changesTest('two quads exercises turned into burpees: one name, one count for the quads', (tester) async {
      await pumpApp(
        tester,
        backTarget: 6,
        seed: () async {
          await db
              .into(db.muscleSettings)
              .insert(
                MuscleSettingsCompanion.insert(
                  muscle: Muscle.quads,
                  status: MuscleStatus.progress,
                  targetSets: 3,
                  goal: TrainingGoal.endurance,
                ),
              );
          await db
              .into(db.templateItems)
              .insert(
                TemplateItemsCompanion.insert(
                  id: 'a-lunge',
                  templateId: legsTemplate,
                  position: 1,
                  exerciseId: const Value('fentes-avec-halteres'),
                  format: ExerciseFormat.series,
                  sets: const Value(3),
                  repsMin: const Value(10),
                  repsMax: const Value(12),
                  restSeconds: const Value(90),
                  referenceWeightKg: const Value(6),
                ),
              );
          await describePlace(db, homeWith([6, 20]), chosen: true);
        },
      );
      await tap(tester, key('change'));
      await tester.scrollUntilVisible(
        key('start:$legsTemplate'),
        100,
        scrollable: find.descendant(of: key('change-list'), matching: find.byType(Scrollable)).first,
      );
      await tap(tester, key('start:$legsTemplate'));
      final note = textOf(tester, find.descendant(of: key('format-note'), matching: find.byType(Text)).last);
      expect(note, 'At home: a Tabata of burpee, 20 s on, 10 s off, with the same sets.');
      final card = 'change:format:a-squat';
      await tester.dragUntilVisible(key(card), key('changes-list'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(within(card, find.textContaining('24 rounds count as 6 sets for your quads.')), findsOneWidget);
      expect(within(card, find.textContaining('for your quads, and')), findsNothing);
      await tap(tester, key('start-version'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      Finder named(String text) =>
          find.byWidgetPredicate((w) => w is Text && (w.data ?? '').toLowerCase().contains(text));
      expect(named('burpee'), findsWidgets, reason: 'le Tabata en séance');
      expect(named('burpee + burpee'), findsNothing);
    });

    changesTest('320 px, text × 1.6: the home format stays readable, nothing overflows', (tester) async {
      await pumpApp(tester, size: const Size(320, 568), text: 1.6, seed: upperTabata);
      await tap(tester, key('start-today'));
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 8; i++) {
        await tester.drag(key('changes-list'), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(key('start-version').hitTestable(), findsOneWidget);
    });
  });

  group('E07, story 6 the street formats (11.11, 11.13, 11.14)', () {
    Future<void> goal(Muscle muscle, TrainingGoal goal) => (db.update(
      db.muscleSettings,
    )..where((m) => m.muscle.equalsValue(muscle))).write(MuscleSettingsCompanion(goal: Value(goal)));

    /// Upper déjà au poids du corps, que le street laisse tel quel : bar dip, pull-up 3 × 5–8, pike push-up.
    Future<void> bodyweightUpper({String row = 'traction', int repsMin = 5, int repsMax = 8}) async {
      for (final (item, exercise, lo, hi) in [
        (benchItem, 'dips-a-la-barre', 8, 12),
        (rowItem, row, repsMin, repsMax),
        (raiseItem, 'pompes-en-position-pike', 8, 12),
      ]) {
        await (db.update(db.templateItems)..where((i) => i.id.equals(item))).write(
          TemplateItemsCompanion(
            exerciseId: Value(exercise),
            repsMin: Value(lo),
            repsMax: Value(hi),
            referenceWeightKg: const Value(null),
          ),
        );
      }
      await describePlace(db, streetPark, chosen: true);
    }

    String textOf(WidgetTester tester, Finder finder) => tester.widget<Text>(finder).data!;
    Future<void> reveal(WidgetTester tester, String card) async {
      await tester.dragUntilVisible(key(card), key('changes-list'), const Offset(0, -200));
      await tester.pumpAndSettle();
    }

    changesTest('11.11 Upper at the street, back in strength: the tile, a superset and an EMOM card, no Keep, the '
        'template untouched', (tester) async {
      await pumpApp(
        tester,
        backTarget: 6,
        seed: () async {
          await goal(Muscle.back, TrainingGoal.strength);
          await bodyweightUpper();
        },
      );
      final before = await read(tester, () => templateRows(db));
      await tap(tester, key('start-today'));
      expect(find.byType(SessionChangesScreen), findsOneWidget);
      expect(display('Upper at Street'), findsOneWidget);
      final note = textOf(tester, find.descendant(of: key('format-note'), matching: find.byType(Text)).last);
      expect(note, 'At the street: a superset of bar dip and pike push-up, an EMOM of pull-up, with the same sets.');
      final superset = 'change:format:$benchItem';
      await reveal(tester, superset);
      expect(within(superset, display('Superset')), findsOneWidget);
      expect(within('member:$benchItem', find.text('3 × 8–12 · bodyweight')), findsOneWidget);
      expect(
        within(superset, find.text('No pull exercise to pair with today: two pushes, one after the other. Same sets.')),
        findsOneWidget,
      );
      final emom = 'change:format:$rowItem';
      await reveal(tester, emom);
      expect(within(emom, display('EMOM')), findsOneWidget);
      expect(within(emom, find.text('9 min · 2 reps a minute')), findsOneWidget);
      expect(within('member:$rowItem', find.text('Pull-up')), findsOneWidget);
      expect(within('member:$rowItem', find.text('2 reps a minute · bodyweight')), findsOneWidget);
      expect(within(emom, find.text('Instead of 3 × 5–8. 9 rounds count as 3 sets for your back.')), findsOneWidget);
      expect(key('keep-format'), findsNothing, reason: 'E07-REQ-37.6, INV-1');
      await tap(tester, key('start-version'));
      expect(find.byType(WorkoutScreen), findsOneWidget);
      expect(await read(tester, () => templateRows(db)), before, reason: 'INV-2');
    });

    changesTest('11.11 the Verify case, Full body at the street: an EMOM of pull-ups, a superset of bar dips and pike '
        'push-ups, an AMRAP of squats and lunges, in that order, no Keep', (tester) async {
      await pumpApp(
        tester,
        backTarget: 6,
        seed: () async {
          await goal(Muscle.back, TrainingGoal.strength);
          await db
              .into(db.muscleSettings)
              .insert(
                MuscleSettingsCompanion.insert(
                  muscle: Muscle.quads,
                  status: MuscleStatus.progress,
                  targetSets: 6,
                  goal: TrainingGoal.endurance,
                ),
              );
          await bodyweightUpper();
          // Les tractions d'abord, puis les dips, le pike push-up, les squats et les fentes.
          await (db.update(
            db.templateItems,
          )..where((i) => i.id.equals(rowItem))).write(const TemplateItemsCompanion(position: Value(-1)));
          for (final (n, (id, exercise)) in const [('a-squat-bw', 'squat'), ('a-lunge', 'fentes')].indexed) {
            await db
                .into(db.templateItems)
                .insert(
                  TemplateItemsCompanion.insert(
                    id: id,
                    templateId: upperTemplate,
                    position: 3 + n,
                    exerciseId: Value(exercise),
                    format: ExerciseFormat.series,
                    sets: const Value(3),
                    repsMin: const Value(10),
                    repsMax: const Value(15),
                    restSeconds: const Value(90),
                  ),
                );
          }
        },
      );
      await tap(tester, key('start-today'));
      expect(display('Upper at Street'), findsOneWidget);
      final note = textOf(tester, find.descendant(of: key('format-note'), matching: find.byType(Text)).last);
      expect(
        note,
        'At the street: an EMOM of pull-up, a superset of bar dip and pike push-up, an AMRAP of bodyweight squat and '
        'lunge, with the same sets.',
      );
      // Les trois cartes, de haut en bas : EMOM, superset, AMRAP.
      final cards = {
        'change:format:$rowItem': [
          'EMOM',
          '9 min · 2 reps a minute',
          'Pull-up',
          '2 reps a minute · bodyweight',
          'Instead of 3 × 5–8. 9 rounds count as 3 sets for your back.',
        ],
        'change:format:$benchItem': [
          'SUPERSET',
          '3 rounds · rest 1:30',
          'Bar dip',
          '3 × 8–12 · bodyweight',
          'Pike push-up',
          '3 × 8–12 · bodyweight',
          'No pull exercise to pair with today: two pushes, one after the other. Same sets.',
        ],
        'change:format:a-squat-bw': [
          'AMRAP',
          '8 min · aim for 3 rounds',
          'Bodyweight squat',
          '10–15 reps · bodyweight',
          'Lunge',
          '10–15 reps · bodyweight',
          'Instead of 3 × 10–15 reps each. Each round counts as 1 set for each exercise.',
        ],
      };
      String? previous;
      for (final MapEntry(key: card, value: texts) in cards.entries) {
        await reveal(tester, card);
        expect([for (final t in tester.widgetList<Text>(within(card, find.byType(Text)))) t.data], texts);
        final above = previous == null ? null : find.byKey(ValueKey(previous), skipOffstage: false);
        if (above != null && above.evaluate().isNotEmpty) {
          expect(tester.getTopLeft(key(card)).dy, greaterThan(tester.getTopLeft(above).dy), reason: card);
        }
        previous = card;
      }
      expect(key('keep-format'), findsNothing, reason: 'E07-REQ-37.6');
    });

    changesTest('11.13 some exercises stay in sets: the priority pull-up, the pike push-up without a partner', (
      tester,
    ) async {
      await pumpApp(
        tester,
        backTarget: 6,
        seed: () async {
          await bodyweightUpper(row: 'rowing-inverse', repsMin: 8, repsMax: 12);
          await db
              .into(db.templateItems)
              .insert(
                TemplateItemsCompanion.insert(
                  id: 'a-street-pull-up',
                  templateId: upperTemplate,
                  position: 3,
                  exerciseId: const Value('traction'),
                  format: ExerciseFormat.series,
                  sets: const Value(3),
                  repsMin: const Value(5),
                  repsMax: const Value(8),
                  restSeconds: const Value(90),
                ),
              );
          await db
              .into(db.exerciseSettings)
              .insert(ExerciseSettingsCompanion.insert(exerciseId: 'traction', focusedAt: const Value(1)));
        },
      );
      await tap(tester, key('start-today'));
      final note = textOf(tester, find.descendant(of: key('format-note'), matching: find.byType(Text)).last);
      expect(note, 'At the street: a superset of inverted row and bar dip, with the same sets.');
      final superset = 'change:format:$rowItem';
      await reveal(tester, superset);
      expect(within(superset, find.text('A pull, then a push. Each keeps its 3 sets.')), findsOneWidget);
      final footer = find.textContaining(
        'Pull-up is your priority movement. Pike push-up has no exercise left to '
        'pair with.',
      );
      await tester.dragUntilVisible(footer, key('changes-list'), const Offset(0, -200));
      expect(footer, findsOneWidget);
      expect(find.textContaining('exercises don\'t change.'), findsOneWidget);
      expect(key('keep-format'), findsNothing);
    });

    changesTest('11.14 the week, the place, then the format: the catch-up EMOM, « Done in … below », no tile', (
      tester,
    ) async {
      await pumpApp(
        tester,
        seed: () async {
          await goal(Muscle.back, TrainingGoal.strength);
          await describePlace(db, streetPark, chosen: true);
        },
      );
      await tap(tester, key('start-today'));
      expect(display('Upper at Street'), findsOneWidget);
      expect(key('format-note'), findsNothing, reason: 'la semaine et le lieu changent aussi la séance');
      expect(display(En.catchUpSection), findsOneWidget);
      await reveal(tester, 'change:$rowItem');
      expect(within('change:$rowItem', find.text('Done in the EMOM below.')), findsOneWidget);
      // La ligne du lieu : les pompes à la place du développé couché, menées dans le superset.
      await reveal(tester, 'change:$benchItem');
      final placeLine = tester.widgetList<Text>(within('change:$benchItem', find.byType(Text))).last.data;
      expect(placeLine, 'Done in the superset below.');
      final section = display('Calisthenics at the street');
      await tester.dragUntilVisible(section, key('changes-list'), const Offset(0, -200));
      expect(section, findsOneWidget);
      final emom = 'change:format:$rowItem';
      await reveal(tester, emom);
      expect(
        within(emom, find.textContaining('catch-up sets included. 15 rounds count as 5 sets for your back.')),
        findsOneWidget,
      );
      expect(within(emom, find.text('15 min · 4 reps a minute')), findsOneWidget);
      expect(key('keep-format'), findsNothing);
    });

    changesTest('320 px, text × 1.6: the street formats stay readable, nothing overflows', (tester) async {
      await pumpApp(
        tester,
        size: const Size(320, 568),
        text: 1.6,
        seed: () async {
          await goal(Muscle.back, TrainingGoal.strength);
          await describePlace(db, streetPark, chosen: true);
        },
      );
      await tap(tester, key('start-today'));
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 8; i++) {
        await tester.drag(key('changes-list'), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(key('start-version').hitTestable(), findsOneWidget);
    });
  });
}
