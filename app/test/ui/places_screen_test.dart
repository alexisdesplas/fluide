// Réglages › Mes lieux à l'écran : la liste, l'écran d'un lieu, Enregistrer ou retour, ensurePlaceDescribed.

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/ui/home/home_screen.dart';
import 'package:fluide/ui/places/ensure_place_described.dart';
import 'package:fluide/ui/places/place_screen.dart';
import 'package:fluide/ui/places/places_screen.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

/// Un test d'écran qui démonte l'app à la fin : la requête suivie de Mes lieux (drift) se ferme sur un minuteur nul,
/// qu'il faut laisser passer avant la fin du test.
void placesTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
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

  /// L'app prête, comme après l'onboarding (E08) : un programme en cours et un profil. Sans eux, l'accueil
  /// mène à la bienvenue ou au profil, sans Réglages. Rien ne touche aux lieux.
  Future<void> makeReady(WidgetTester tester) => tester.runAsync(() async {
    final now = DateTime(2026, 12, 23, 18);
    switch (await SettingsRepository(db).startState()) {
      case Ok(value: StartState.empty):
        await ProgramRepository(
          db,
          catalogue,
        ).adoptProgram(adoptionFor(catalogue, now: now));
      case Ok(value: StartState.needsProfile):
        await SettingsRepository(db).saveProfile(
          goal: GlobalGoal.muscleGain,
          physique: PhysiqueTarget.swimmer,
          now: now,
        );
      case _:
        break;
    }
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await makeReady(tester);
    tester.view.physicalSize = const Size(1170, 6000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      FluideApp(
        database: db,
        catalogue: catalogue,
        filePicker: FakeJsonFilePicker(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openPlaces(WidgetTester tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('tab-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(En.myPlaces));
    await tester.pumpAndSettle();
    expect(find.byType(PlacesScreen), findsOneWidget);
  }

  Finder tile(PlaceKind kind) => find.byKey(ValueKey('place-${kind.key}'));
  Finder chip(String label) => find.widgetWithText(FilterChip, label);
  Finder saveButton() => find.widgetWithText(FilledButton, En.save);

  Future<PlaceDescription?> stored(WidgetTester tester, PlaceKind kind) async =>
      ((await tester.runAsync(() => PlacesRepository(db).load(kind)))!
              as Ok<PlaceDescription?>)
          .value;

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  placesTest(
    'E05-REQ-01.1, 02.1 empty app: Salle « Tout le matériel », Chez moi and Street « À décrire »',
    (tester) async {
      await openPlaces(tester);
      expect(
        find.descendant(
          of: tile(PlaceKind.gym),
          matching: find.text(En.placeAllEquipment),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile(PlaceKind.home),
          matching: find.text(En.placeToDescribe),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile(PlaceKind.street),
          matching: find.text(En.placeToDescribe),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile(PlaceKind.gym),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: tile(PlaceKind.home),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsOneWidget,
      );

      // La salle ne s'ouvre pas.
      await tester.tap(tile(PlaceKind.gym));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceScreen), findsNothing);
      expect(find.byType(PlacesScreen), findsOneWidget);
    },
  );

  placesTest(
    'E05-REQ-03.1–03.3 describing home: dumbbells 5 and 10 kg, a bench, Enregistrer',
    (tester) async {
      await openPlaces(tester);
      await tapAndSettle(tester, tile(PlaceKind.home));
      expect(find.byType(PlaceScreen), findsOneWidget);
      // E02-REQ-84.1 : « Save », bouton principal, fait 64 pt de haut.
      expect(tester.getSize(saveButton()).height, 64);
      expect(
        tester
            .widget<FilterChip>(chip(En.familyName(EquipmentFamily.bodyweight)))
            .selected,
        isTrue,
      );
      expect(
        find.text(En.placeDumbbells),
        findsNothing,
        reason: 'haltères pas encore cochés',
      );

      await tapAndSettle(tester, chip(En.familyName(EquipmentFamily.dumbbell)));
      expect(find.text(En.placeDumbbells), findsOneWidget);
      await tapAndSettle(tester, chip('5'));
      await tapAndSettle(tester, chip('10'));
      await tapAndSettle(tester, chip(En.extraName(PlaceExtra.bench)));
      await tapAndSettle(tester, saveButton());

      expect(
        find.byType(PlacesScreen),
        findsOneWidget,
        reason: 'Enregistrer revient à Mes lieux',
      );
      expect(
        find.descendant(
          of: tile(PlaceKind.home),
          matching: find.text(
            '5 and 10 kg dumbbells, bodyweight, flat bench',
          ),
        ),
        findsOneWidget,
      );
      final home = (await stored(tester, PlaceKind.home))!;
      expect(home.families, [
        EquipmentFamily.dumbbell,
        EquipmentFamily.bodyweight,
      ]);
      expect(home.dumbbellsKg, [5.0, 10.0]);
      expect(home.extras, [PlaceExtra.bench]);
    },
  );

  placesTest(
    'E05-REQ-03.2 dumbbells without a load: message, nothing saved, draft kept',
    (tester) async {
      await openPlaces(tester);
      await tapAndSettle(tester, tile(PlaceKind.home));
      await tapAndSettle(tester, chip(En.familyName(EquipmentFamily.dumbbell)));
      await tapAndSettle(tester, saveButton());
      expect(
        find.text('Select at least one dumbbell weight'),
        findsOneWidget,
      );
      expect(find.byType(PlaceScreen), findsOneWidget);
      expect(
        tester
            .widget<FilterChip>(chip(En.familyName(EquipmentFamily.dumbbell)))
            .selected,
        isTrue,
      );
      expect(await stored(tester, PlaceKind.home), isNull);
    },
  );

  placesTest('E05-REQ-03.1 the last family cannot be unchecked', (
    tester,
  ) async {
    await openPlaces(tester);
    await tapAndSettle(tester, tile(PlaceKind.street));
    await tapAndSettle(tester, chip(En.familyName(EquipmentFamily.bodyweight)));
    expect(find.text('Keep at least one type of equipment'), findsOneWidget);
    expect(
      tester
          .widget<FilterChip>(chip(En.familyName(EquipmentFamily.bodyweight)))
          .selected,
      isTrue,
    );
  });

  placesTest(
    'E05-REQ-03.1 leaving the place screen without Enregistrer keeps the stored place',
    (tester) async {
      final before = PlaceDescription(
        kind: PlaceKind.street,
        families: [EquipmentFamily.bodyweight],
        extras: [PlaceExtra.pullup],
      );
      await tester.runAsync(() => PlacesRepository(db).save(before));
      await openPlaces(tester);
      expect(
        find.descendant(
          of: tile(PlaceKind.street),
          matching: find.text('Bodyweight, pull-up bar'),
        ),
        findsOneWidget,
      );
      await tapAndSettle(tester, tile(PlaceKind.street));
      expect(
        tester
            .widget<FilterChip>(chip(En.extraName(PlaceExtra.pullup)))
            .selected,
        isTrue,
      );
      await tapAndSettle(tester, chip(En.extraName(PlaceExtra.incline)));
      await tapAndSettle(tester, chip(En.familyName(EquipmentFamily.band)));

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(PlacesScreen), findsOneWidget);
      expect(await stored(tester, PlaceKind.street), before);
      expect(
        find.descendant(
          of: tile(PlaceKind.street),
          matching: find.text('Bodyweight, pull-up bar'),
        ),
        findsOneWidget,
      );
    },
  );

  placesTest('a barbell takes its maximum load', (tester) async {
    await openPlaces(tester);
    await tapAndSettle(tester, tile(PlaceKind.home));
    await tapAndSettle(tester, chip(En.familyName(EquipmentFamily.barbell)));
    expect(find.text(En.noLimit), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tapAndSettle(tester, find.byTooltip(En.heavier));
    }
    expect(find.text('60 kg'), findsOneWidget);
    await tapAndSettle(tester, saveButton());
    expect(find.textContaining('Barbell up to 60 kg'), findsOneWidget);
    expect((await stored(tester, PlaceKind.home))!.barbellMaxKg, 60);
  });

  placesTest(
    'E05-REQ-05.1 after a PWA import, Mes lieux shows the imported places without asking',
    (tester) async {
      final json = pwaExport(
        profile: {
          'places': {
            'home': {
              'gear': ['halteres', 'pdc'],
              'dumbbells': [8],
              'kettlebells': [],
              'barbellMax': null,
              'extras': ['bench'],
            },
            'street': {
              'gear': ['pdc'],
              'dumbbells': [],
              'kettlebells': [],
              'barbellMax': null,
              'extras': ['rings', 'pullup'],
            },
          },
        },
      );
      await tester.runAsync(
        () => ImportRepository(
          db,
          catalogue,
        ).replaceAll(translatePwaExport(json, catalogue).data),
      );
      await openPlaces(tester);
      expect(
        find.descendant(
          of: tile(PlaceKind.gym),
          matching: find.text(En.placeAllEquipment),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile(PlaceKind.home),
          matching: find.text('2 × 8 kg dumbbells, bodyweight, flat bench'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: tile(PlaceKind.street),
          matching: find.text(
            'Bodyweight, pull-up bar, rings or straps',
          ),
        ),
        findsOneWidget,
      );

      // Et l'écran du lieu s'ouvre avec ces valeurs.
      await tapAndSettle(tester, tile(PlaceKind.home));
      expect(tester.widget<FilterChip>(chip('8')).selected, isTrue);
      expect(
        tester
            .widget<FilterChip>(chip(En.extraName(PlaceExtra.bench)))
            .selected,
        isTrue,
      );
    },
  );

  group('E05-REQ-04.1 ensurePlaceDescribed', () {
    /// Lance ensurePlaceDescribed depuis l'accueil, sans l'attendre : l'écran du lieu reste peut-être ouvert.
    /// (Un record : une `async` qui renvoie un Future l'attendrait.)
    Future<({Future<bool> result})> ensure(
      WidgetTester tester,
      PlaceKind kind,
    ) async {
      await pumpApp(tester);
      final context = tester.element(find.byType(HomeScreen));
      final result = ensurePlaceDescribed(context, kind);
      await tester.pumpAndSettle();
      return (result: result);
    }

    placesTest(
      'a never described place opens its screen; true after Enregistrer',
      (tester) async {
        final (:result) = await ensure(tester, PlaceKind.home);
        expect(find.byType(PlaceScreen), findsOneWidget);
        expect(find.text(En.placeName(PlaceKind.home)), findsOneWidget);
        await tapAndSettle(tester, saveButton());
        expect(
          find.byType(HomeScreen),
          findsOneWidget,
          reason: 'retour là où on était',
        );
        expect(await result, isTrue);
        expect(await stored(tester, PlaceKind.home), isNotNull);
      },
    );

    placesTest('a never described place: false after going back', (
      tester,
    ) async {
      final (:result) = await ensure(tester, PlaceKind.street);
      expect(find.byType(PlaceScreen), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(await result, isFalse);
      expect(await stored(tester, PlaceKind.street), isNull);
    });

    placesTest('a described place: no screen, true', (tester) async {
      await tester.runAsync(
        () => PlacesRepository(db).save(
          PlaceDescription(
            kind: PlaceKind.home,
            families: [EquipmentFamily.bodyweight],
          ),
        ),
      );
      final (:result) = await ensure(tester, PlaceKind.home);
      expect(find.byType(PlaceScreen), findsNothing);
      expect(await result, isTrue);
    });

    placesTest('the gym: no screen, true', (tester) async {
      final (:result) = await ensure(tester, PlaceKind.gym);
      expect(find.byType(PlaceScreen), findsNothing);
      expect(await result, isTrue);
    });
  });
}
