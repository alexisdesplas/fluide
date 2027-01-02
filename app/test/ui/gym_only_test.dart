// La salle seule (E05 story 4, E05-REQ-25 à 30) : lieux éteints, Today ne propose pas le lieu, la séance se lance et
// s'enregistre à la salle quel que soit le dernier lieu en base, Réglages n'a pas « My places » et les badges n'ont
// pas Variety. Les autres tests, écrits avant, rallument l'interrupteur (E05-REQ-28).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/template_list.dart';
import 'package:fluide/ui/home/place_picker.dart';
import 'package:fluide/ui/home/session_changes_screen.dart';
import 'package:fluide/ui/progress/badge_widgets.dart';
import 'package:fluide/ui/workout/workout_screen.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/place_fixtures.dart';
import '../fixtures/pwa_export.dart';
import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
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
    // L'app telle qu'elle part : lieux éteints.
    placesEnabled = false;
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(23));
  });
  tearDown(() => db.close());

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  /// L'app ouverte sur Today avec « Jambes » en retard (squat à la barre, leg curl), et [seed] en plus.
  Future<void> pumpApp(WidgetTester tester, {Future<void> Function()? seed}) async {
    const padding = FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(390, 844) * 3
      ..padding = padding
      ..viewPadding = padding;
    addTearDown(tester.view.reset);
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
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
  }

  /// Les séances lancées depuis l'app ; celles de [insertDone] n'ont pas de séance type.
  Future<List<Session>> running(WidgetTester tester) async =>
      (await tester.runAsync(() => (db.select(db.sessions)..where((s) => s.templateId.isNotNull())).get()))!;

  Future<PlaceKind> placeOf(WidgetTester tester, Session session) async => (await tester.runAsync(
    () =>
        (db.selectOnly(db.places)
              ..addColumns([db.places.kind])
              ..where(db.places.id.equals(session.placeId)))
            .map((row) => row.readWithConverter(db.places.kind))
            .getSingle(),
  ))!;

  Future<int?> lastChosenAt(WidgetTester tester, PlaceKind kind) async => (await tester.runAsync<int?>(
    () => (db.select(db.places)..where((p) => p.kind.equalsValue(kind))).map((p) => p.lastChosenAt).getSingle(),
  ));

  String sets(WidgetTester tester) =>
      tester.widget<Text>(find.descendant(of: key('fact-sets'), matching: find.byType(Text)).first).data!;

  testWidgets('E05-REQ-25, 26, 27 street chosen last: Today has no place choice, the gym workout, Start at the gym', (
    tester,
  ) async {
    await pumpApp(
      tester,
      seed: () async {
        await describePlace(db, streetPark, chosen: true);
        // Au street, les ischios seraient retirés et la séance passerait par « ce qui change ».
        await forbidReplacements(db, catalogue, Muscle.hamstrings);
      },
    );
    expect(find.byType(PlacePicker), findsNothing);
    for (final kind in PlaceKind.values) {
      expect(key('place:${kind.key}'), findsNothing);
    }
    expect(key('place-changes'), findsNothing);
    expect(key('nothing-feasible'), findsNothing);
    expect(sets(tester), '12', reason: 'la séance de la salle, comme prévue');
    expect(find.descendant(of: find.byType(ExerciseList), matching: find.text('Barbell squat')), findsOneWidget);
    final before = await lastChosenAt(tester, PlaceKind.street);

    await tap(tester, key('start-today'));
    expect(find.byType(SessionChangesScreen), findsNothing, reason: 'ni calisthénie ni ligne due au lieu');
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await placeOf(tester, (await running(tester)).single), PlaceKind.gym);
    expect(await lastChosenAt(tester, PlaceKind.street), before, reason: 'la ligne du street reste telle quelle');
    await unmount(tester);
  });

  testWidgets('E05-REQ-29 home chosen last: the workout is recorded at the gym', (tester) async {
    await pumpApp(tester, seed: () => describePlace(db, homeWith([10]), chosen: true));
    expect(find.byType(PlacePicker), findsNothing);
    expect(find.text(En.placeChanges(2, PlaceKind.home)), findsNothing);
    await tap(tester, key('start-today'));
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await placeOf(tester, (await running(tester)).single), PlaceKind.gym);
    await unmount(tester);
  });

  testWidgets('E05-REQ-26 Settings: no My places, My data alone under Data', (tester) async {
    await pumpApp(tester, seed: () => describePlace(db, homeWith([10])));
    await tap(tester, key('tab-settings'));
    expect(key('settings-places'), findsNothing);
    expect(find.text(En.myPlaces), findsNothing);
    expect(find.text(En.settingsEquipmentAndData), findsNothing);
    expect(find.text(En.settingsData.toUpperCase()), findsOneWidget);
    expect(key('settings-data'), findsOneWidget);
    // Les lieux repris restent en base (INV-6).
    expect((await tester.runAsync(() => db.select(db.places).get()))!, isNotEmpty);
    await unmount(tester);
  });

  testWidgets('E05-REQ-26 week finished, street chosen last: Today shows no place choice', (tester) async {
    clock.current = december(27, 20);
    await pumpApp(
      tester,
      seed: () async {
        await describePlace(db, streetPark, chosen: true);
        await insertDone(db, december(27), [(exercise: squat, circuit: null, format: ExerciseFormat.series, sets: 6)]);
      },
    );
    expect(find.text(En.restDay.toUpperCase()), findsOneWidget);
    expect(key('choose-anyway'), findsOneWidget);
    expect(find.byType(PlacePicker), findsNothing);
    await unmount(tester);
  });

  testWidgets('INV-6 import preview of an export with places: no places count shown', (tester) async {
    tester.view.physicalSize = const Size(1170, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final picker = FakeJsonFilePicker(
      pwaExport(
        profile: {
          'days': 4,
          'minutes': 60,
          'places': {
            'home': {
              'gear': ['halteres', 'pdc'],
              'dumbbells': [5],
              'kettlebells': [],
              'barbellMax': null,
              'extras': ['chair'],
            },
          },
        },
        exercises: [pwaExercise('b', 'Développé couché avec barre')],
        templates: [
          {
            'id': 'ta',
            'name': 'Haut A',
            'items': [
              pwaItem('b', extra: {'weight': 60}),
            ],
          },
        ],
      ),
    );
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, filePicker: picker, now: clock.now));
    await tester.pumpAndSettle();
    await tap(tester, find.text(En.importMyData));
    expect(find.text(En.previewTitle), findsOneWidget);
    expect(find.text(En.countTemplates(1)), findsOneWidget);
    for (final n in [0, 1, 2, 3]) {
      expect(find.text(En.countPlaces(n)), findsNothing);
    }
    await unmount(tester);
  });

  testWidgets('E05-REQ-30 badges: 8 families without Variety, See all 8', (tester) async {
    await pumpApp(
      tester,
      seed: () async {
        await db
            .into(db.badgeSettings)
            .insert(BadgeSettingsCompanion.insert(id: const Value(1), sinceWeek: '2026-12-21'));
        await insertLifts(db, december(22, 7), [
          DoneLift(bench, const [(40, 8)]),
        ]);
      },
    );
    await tap(tester, key('tab-progress'));
    final list = find.descendant(of: key('progress-list'), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(key('all-badges'), 300, scrollable: list);
    expect(find.text(En.seeAllBadges(8)), findsOneWidget);
    expect(key('badge-variety'), findsNothing);

    await tap(tester, key('all-badges'));
    expect(find.byType(BadgeTile), findsNWidgets(8));
    expect(key('badge-variety'), findsNothing);
    await unmount(tester);
  });

  test(
    'E05-REQ-27 the place of the day is the gym, without reading the places; switched back on, the last one',
    () async {
      final repository = PlacesRepository(db);
      await describePlace(db, streetPark, chosen: true);
      expect(await repository.loadChosen(), isA<Ok<PlaceKind>>().having((r) => r.value, 'value', PlaceKind.gym));
      placesEnabled = true;
      expect(await repository.loadChosen(), isA<Ok<PlaceKind>>().having((r) => r.value, 'value', PlaceKind.street));
    },
  );
}
