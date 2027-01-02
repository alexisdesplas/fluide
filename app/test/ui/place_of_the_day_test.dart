// Le lieu du jour à l'écran (E05-REQ-06, 07, 13, 15, 17, 18, 24), avec les vraies polices : pastilles, ce que le lieu
// change, l'écran d'avant « Start », et les états 7.5 à 7.7 des maquettes.

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_components.dart';
import 'package:fluide/ui/core/template_list.dart';
import 'package:fluide/ui/home/change_screen.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/home/place_picker.dart';
import 'package:fluide/ui/home/session_changes_screen.dart';
import 'package:fluide/ui/places/place_screen.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/place_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

/// Démonte l'app à la fin : les requêtes suivies (drift) se ferment sur un minuteur nul.
void placeTest(String description, Future<void> Function(WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}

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
    clock = TestClock(december(23));
  });
  tearDown(() => db.close());

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
  }

  /// Aujourd'hui avec « Jambes » en retard (squat à la barre, leg curl), et [seed] en plus.
  Future<void> pumpToday(
    WidgetTester tester, {
    Future<void> Function()? seed,
    Size size = const Size(390, 844),
    double text = 1,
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
      await seedWeek(db);
      await insertDone(db, december(21), [
        for (final e in [bench, pullUp]) (exercise: e, circuit: null, format: ExerciseFormat.series, sets: 6),
      ]);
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
    await openApp(tester);
  }

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder display(String text) => find.text(text.toUpperCase());

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  PlaceKind? selected(WidgetTester tester) => tester.widget<PlacePicker>(find.byType(PlacePicker)).selected;

  /// Les séances lancées depuis l'app ; celles de [insertDone] n'ont pas de séance type.
  Future<List<Session>> running(WidgetTester tester) async =>
      (await tester.runAsync(() => (db.select(db.sessions)..where((s) => s.templateId.isNotNull())).get()))!;

  /// Le lieu de [session], sans lire son matériel, qui peut être illisible.
  Future<PlaceKind> placeOf(WidgetTester tester, Session session) async => (await tester.runAsync(
    () =>
        (db.selectOnly(db.places)
              ..addColumns([db.places.kind])
              ..where(db.places.id.equals(session.placeId)))
            .map((row) => row.readWithConverter(db.places.kind))
            .getSingle(),
  ))!;

  Future<void> atStreet() => describePlace(db, streetPark, chosen: true);

  /// Rien ne se fait au street dans « Jambes ».
  Future<void> legsImpossible() async {
    await atStreet();
    await forbidReplacements(db, catalogue, Muscle.quads);
    await forbidReplacements(db, catalogue, Muscle.hamstrings);
  }

  // ——— Le lieu (E05-REQ-06.1, 07.1)

  placeTest('E05-REQ-06.1, 07.1 Gym, Home, Street; the last place chosen comes back after a restart', (tester) async {
    await pumpToday(tester, seed: () => describePlace(db, homeWith([10]), chosen: true));
    expect(selected(tester), PlaceKind.home);
    expect([for (final k in PlaceKind.values) tester.getSize(key('place:${k.key}')).height], [48, 48, 48]);
    expect(find.text(En.placeChanges(2, PlaceKind.home)), findsOneWidget);
    expect(
      find.descendant(of: key('fact-sets'), matching: find.text('12')),
      findsOneWidget,
      reason: 'comme prévu',
    );

    await tap(tester, key('place:gym'));
    expect(selected(tester), PlaceKind.gym);
    expect(key('place-changes'), findsNothing);
    await openApp(tester);
    expect(selected(tester), PlaceKind.gym);
  });

  placeTest('E05-REQ-06.3, 07.1 at the gym, Start launches with no screen in between', (tester) async {
    await pumpToday(tester);
    await tap(tester, key('start-today'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await placeOf(tester, (await running(tester)).single), PlaceKind.gym);
  });

  placeTest('E05-REQ-06.3 a place where everything can be done: same, and the place is recorded', (tester) async {
    await pumpToday(
      tester,
      seed: () async {
        await atStreet();
        await (db.update(
          db.templateItems,
        )..where((i) => i.id.equals('$weekLegsId-1'))).write(const TemplateItemsCompanion(exerciseId: Value('fentes')));
        await (db.delete(db.templateItems)..where((i) => i.id.equals('$weekLegsId-0'))).go();
      },
    );
    expect(key('place-changes'), findsNothing);
    await tap(tester, key('start-today'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await placeOf(tester, (await running(tester)).single), PlaceKind.street);
  });

  placeTest('Today shows the workout as Start launches it at the chosen place; Edit shows the template', (
    tester,
  ) async {
    await pumpToday(
      tester,
      seed: () async {
        await atStreet();
        await forbidReplacements(db, catalogue, Muscle.hamstrings);
      },
    );
    Finder inList(String text) => find.descendant(of: find.byType(ExerciseList), matching: find.text(text));
    String sets() =>
        tester.widget<Text>(find.descendant(of: key('fact-sets'), matching: find.byType(Text)).first).data!;
    expect(selected(tester), PlaceKind.street);
    expect(sets(), '6', reason: 'les ischios retirés, comme sur « ce qui change »');
    expect(inList('Barbell squat'), findsNothing);

    await tap(tester, key('edit'));
    expect(inList('Barbell squat'), findsOneWidget, reason: 'Edit change la séance type');
    await tap(tester, key('edit'));

    await tap(tester, key('place:gym'));
    expect(sets(), '12');
    expect(inList('Barbell squat'), findsOneWidget);
  });

  // ——— Ce qui change (E05-REQ-06.2, 15, 17, 18, 24)

  placeTest('E05-REQ-06.2, 15.1, 18.1 Start shows what changes; back creates nothing; Start launches the adapted '
      'workout', (tester) async {
    await pumpToday(
      tester,
      seed: () async {
        await atStreet();
        await forbidReplacements(db, catalogue, Muscle.hamstrings);
      },
    );
    await tap(tester, key('start-today'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(display('Jambes at Street'), findsOneWidget);
    expect(find.text(En.today), findsOneWidget);
    expect(await running(tester), isEmpty);
    expect(find.descendant(of: key('change:muscle:hamstrings'), matching: find.text('Hamstrings')), findsOneWidget);
    expect(
      tester.getTopLeft(key('change:muscle:hamstrings')).dy,
      lessThan(tester.getTopLeft(key('change:$weekLegsId-0')).dy),
      reason: 'le muscle retiré d\'abord',
    );
    expect(
      find.text('Nothing at Street trains them. Their 6 sets stay in your missing sets this week.'),
      findsOneWidget,
    );
    expect(find.descendant(of: key('change:$weekLegsId-0'), matching: display(En.tagSwapped)), findsOneWidget);
    expect(find.textContaining('Instead of barbell squat.'), findsOneWidget);
    final sets = find.descendant(of: key('change-sets'), matching: find.byType(Text));
    expect([for (final t in tester.widgetList<Text>(sets)) t.data], ['12', '6', 'sets']);

    await back(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(await running(tester), isEmpty);

    await tap(tester, key('start-today'));
    await tap(tester, key('start-version'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    final session = (await running(tester)).single;
    expect(await placeOf(tester, session), PlaceKind.street);
    final entries = (await tester.runAsync(
      () => (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(session.id))).get(),
    ))!;
    expect([for (final e in entries) (e.templateItemId, e.swapReason)], [('$weekLegsId-0', SwapReason.place)]);
  });

  placeTest('E05-REQ-06.2 the launch fails: a message, nothing written', (tester) async {
    await pumpToday(tester, seed: atStreet);
    await tap(tester, key('start-today'));
    await tester.runAsync(
      () =>
          db.customStatement("CREATE TRIGGER no_session BEFORE INSERT ON sessions BEGIN SELECT RAISE(ABORT, 'x'); END"),
    );
    await tap(tester, key('start-version'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(find.text(En.launchError).hitTestable(), findsOneWidget);
    expect(await running(tester), isEmpty);
  });

  placeTest('E05-REQ-24.1 the sentence on places: on the first changes screen only', (tester) async {
    await pumpToday(tester, seed: atStreet);
    await tap(tester, key('start-today'));
    expect(find.text(En.placeExplained), findsOneWidget);
    await back(tester);
    await tap(tester, key('start-today'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(find.text(En.placeExplained), findsNothing);
  });

  placeTest('E05-REQ-24.1 whether it was seen can\'t be read: no sentence', (tester) async {
    await pumpToday(tester, seed: atStreet);
    await tester.runAsync(() => db.customStatement('DROP TABLE seen_explanations'));
    await tap(tester, key('start-today'));
    expect(find.byType(SessionChangesScreen), findsOneWidget);
    expect(find.text(En.placeExplained), findsNothing);
  });

  placeTest('« Change » follows the place: its Start shows what changes too, and back leads to Today', (tester) async {
    await pumpToday(tester, seed: atStreet);
    await tap(tester, key('change'));
    await tap(tester, key('start:$weekUpperId'));
    expect(display('Haut at Street'), findsOneWidget);
    // La traction se fait au street, dans un superset avec les pompes (E07, story 6).
    expect(display(En.streetFormatSection), findsOneWidget);
    expect(find.text('A pull, then a push. Each keeps its 6 sets.'), findsOneWidget);
    await back(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tap(tester, key('change'));
    await tap(tester, key('start:$weekUpperId'));
    await tap(tester, key('start-version'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect((await running(tester)).single.templateId, weekUpperId);
  });

  // ——— Rien de faisable (7.5)

  placeTest('E05-REQ-13.1 nothing can be done there: an alert, « Choose another workout » instead of Start', (
    tester,
  ) async {
    await pumpToday(tester, seed: legsImpossible);
    expect(find.text(En.nothingFeasible('Jambes', PlaceKind.street)), findsOneWidget);
    expect(key('start-today'), findsNothing);
    await tap(tester, key('choose-another'));
    expect(find.byType(ChangeScreen), findsOneWidget);
    await back(tester);
    await tap(tester, key('place:gym'));
    expect(key('nothing-feasible'), findsNothing);
    expect(key('start-today').hitTestable(), findsOneWidget);
  });

  placeTest('E05-REQ-13.1 same on « Change »: the message, nothing launched', (tester) async {
    await pumpToday(
      tester,
      seed: () async {
        await atStreet();
        await forbidReplacements(db, catalogue, Muscle.chest);
        await (db.delete(db.templateItems)..where((i) => i.id.equals('$weekUpperId-1'))).go();
      },
    );
    await tap(tester, key('change'));
    await tap(tester, key('start:$weekUpperId'));
    expect(find.text(En.nothingFeasible('Haut', PlaceKind.street)).hitTestable(), findsOneWidget);
    expect(find.byType(ChangeScreen), findsOneWidget);
    expect(await running(tester), isEmpty);
  });

  // ——— Lieu jamais décrit (7.6)

  placeTest('E05-REQ-06.1 a place never described: the sheet; staying or coming back without saving keeps the place '
      'before, saving picks it', (tester) async {
    await pumpToday(tester);
    await tap(tester, key('place:home'));
    expect(display(En.setUpPlaceFirst(PlaceKind.home)), findsOneWidget);
    await tap(tester, key('stay-at-place'));
    expect(find.byType(FluideSheet), findsNothing);
    expect(selected(tester), PlaceKind.gym);

    await tap(tester, key('place:home'));
    await tap(tester, key('set-up-place'));
    expect(find.byType(PlaceScreen), findsOneWidget);
    await back(tester);
    expect(selected(tester), PlaceKind.gym);

    await tap(tester, key('place:home'));
    await tap(tester, key('set-up-place'));
    await tap(tester, find.text(En.save));
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(selected(tester), PlaceKind.home);
  });

  // ——— Lieux illisibles (7.7)

  placeTest('E05-REQ-06.1 places that can\'t be read: no chips, a red tile, Start launches as at the gym', (
    tester,
  ) async {
    await pumpToday(
      tester,
      seed: () async {
        await atStreet();
        await db.customStatement("UPDATE places SET equipment_families = 'x'");
      },
    );
    expect(find.byType(PlacePicker), findsNothing);
    expect(find.text(En.placesUnreadable('Jambes')), findsOneWidget);
    await tap(tester, key('start-today'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await placeOf(tester, (await running(tester)).single), PlaceKind.gym);
  });

  placeTest('the choice can\'t be saved: a message, the place before stays', (tester) async {
    await pumpToday(tester, seed: () => describePlace(db, streetPark));
    await tester.runAsync(
      () => db.customStatement("CREATE TRIGGER no_place BEFORE UPDATE ON places BEGIN SELECT RAISE(ABORT, 'x'); END"),
    );
    await tap(tester, key('place:street'));
    expect(selected(tester), PlaceKind.gym);
    expect(find.text(En.placeChooseError).hitTestable(), findsOneWidget);
  });

  placeTest('week finished: the place is still picked before « Choose a workout anyway »', (tester) async {
    clock.current = december(27, 20);
    await pumpToday(
      tester,
      seed: () async {
        await atStreet();
        await insertDone(db, december(27), [(exercise: squat, circuit: null, format: ExerciseFormat.series, sets: 6)]);
      },
    );
    expect(display(En.restDay), findsOneWidget);
    expect(selected(tester), PlaceKind.street);
    expect(key('choose-anyway').hitTestable(), findsOneWidget);
  });

  // ——— Lecteur d'écran et texte agrandi

  placeTest('the place chosen and the figures that change are said aloud', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpToday(
      tester,
      seed: () async {
        await atStreet();
        await forbidReplacements(db, catalogue, Muscle.hamstrings);
      },
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Street')),
      isSemantics(isSelected: true, isButton: true, isInMutuallyExclusiveGroup: true),
    );
    await tap(tester, key('start-today'));
    expect(find.bySemanticsLabel(En.factChange(12, 6, 'sets')), findsOneWidget);
    semantics.dispose();
  });

  for (final (label, seed, action) in [
    ('what changes', () => atStreet(), 'start-today'),
    ('nothing feasible', () => legsImpossible(), 'choose-another'),
    ('nothing described', () async {}, 'place:home'),
  ]) {
    placeTest('320 px, text × 1.6, $label: nothing overflows, the action stays in reach', (tester) async {
      await pumpToday(tester, seed: seed, size: const Size(320, 568), text: 1.6);
      expect(tester.takeException(), isNull);
      final list = find.descendant(of: key('today-list'), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(key('place:home'), 100, scrollable: list);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(key(action).hitTestable(), findsOneWidget);
      await tap(tester, key(action));
      expect(tester.takeException(), isNull);
      if (action == 'start-today') {
        expect(key('start-version').hitTestable(), findsOneWidget);
        await tester.drag(key('changes-list'), const Offset(0, -2000));
        await tester.pumpAndSettle();
      }
      if (action == 'place:home') expect(key('set-up-place').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
