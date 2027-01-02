// Lieux dans la table `places` d'E01 : app vide, enregistrement, import puis lecture (E05-REQ-01 à 05, INV-6).

import 'dart:async';

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

void main() {
  // Écrit avant la salle seule : les lieux rallumés, comme en 1.19.0 (E05-REQ-28).
  setUp(() => placesEnabled = true);
  late Catalogue catalogue;
  late AppDatabase db;
  late PlacesRepository repository;
  var ids = 0;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = PlacesRepository(db, newId: () => 'place-${++ids}');
  });
  tearDown(() => db.close());

  T ok<T>(Result<T> result) => (result as Ok<T>).value;

  final homeWithDumbbells = PlaceDescription(
    kind: PlaceKind.home,
    families: [EquipmentFamily.dumbbell, EquipmentFamily.bodyweight],
    dumbbellsKg: [5, 10],
    extras: [PlaceExtra.bench],
  );

  Future<void> importExport(String json) async {
    final written = await ImportRepository(db, catalogue).replaceAll(translatePwaExport(json, catalogue).data);
    expect(written, isA<Ok<void>>());
  }

  group('E05-REQ-01.1, 02.1 empty app', () {
    test('the gym is complete, home and street are not described', () async {
      final places = ok(await repository.loadAll());
      expect(places.keys, PlaceKind.values);
      expect(places[PlaceKind.gym], PlaceDescription.gym);
      expect(places[PlaceKind.home], isNull);
      expect(places[PlaceKind.street], isNull);
      expect(await db.select(db.places).get(), isEmpty, reason: 'lire ne crée aucune ligne');
    });

    test('isDescribed: the gym always, the others not yet', () async {
      expect(ok(await repository.isDescribed(PlaceKind.gym)), isTrue);
      expect(ok(await repository.isDescribed(PlaceKind.home)), isFalse);
      expect(ok(await repository.isDescribed(PlaceKind.street)), isFalse);
    });
  });

  test('E05-REQ-02.1 an incomplete imported gym row still reads as the complete gym', () async {
    await db
        .into(db.places)
        .insert(
          PlacesCompanion.insert(
            id: 'g',
            kind: PlaceKind.gym,
            equipmentFamilies: [Equipment.barbell, Equipment.bodyweight],
            extras: const [],
          ),
        );
    expect(ok(await repository.load(PlaceKind.gym)), PlaceDescription.gym);
  });

  group('E05-REQ-03 save', () {
    test('describing home writes its families, loads and extras', () async {
      expect(await repository.save(homeWithDumbbells), isA<Ok<void>>());
      final row = await db.select(db.places).getSingle();
      expect(row.kind, PlaceKind.home);
      expect(row.equipmentFamilies, [Equipment.dumbbell, Equipment.bodyweight]);
      expect(row.dumbbellsKg, [5.0, 10.0]);
      expect(row.kettlebellsKg, isNull);
      expect(row.barbellMaxKg, isNull);
      expect(row.extras, ['bench']);
      expect(ok(await repository.load(PlaceKind.home)), homeWithDumbbells);
      expect(ok(await repository.isDescribed(PlaceKind.home)), isTrue);
    });

    test('machines are stored as machines, cables and Smith, as the import does', () async {
      await repository.save(PlaceDescription(kind: PlaceKind.street, families: [EquipmentFamily.machines]));
      final row = await db.select(db.places).getSingle();
      expect(row.equipmentFamilies, [Equipment.machine, Equipment.cable, Equipment.smith]);
    });

    test('a second save updates the row in place and keeps its id (past sessions cite it)', () async {
      await repository.save(homeWithDumbbells);
      final id = (await db.select(db.places).getSingle()).id;
      await repository.save(PlaceDescription(kind: PlaceKind.home, families: [EquipmentFamily.bodyweight]));
      final rows = await db.select(db.places).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, id);
      expect(rows.single.equipmentFamilies, [Equipment.bodyweight]);
      expect(rows.single.dumbbellsKg, isNull, reason: 'famille décochée : ses charges sont effacées');
    });

    test('a new place gets a new id', () async {
      await repository.save(homeWithDumbbells);
      await repository.save(PlaceDescription(kind: PlaceKind.street, families: [EquipmentFamily.bodyweight]));
      final rows = await db.select(db.places).get();
      expect(rows.map((r) => r.id).toSet(), hasLength(2));
    });

    test('the place keeps a row cited by a past session', () async {
      await importExport(
        pwaExport(
          exercises: [pwaExercise('b', 'Développé couché avec barre')],
          sessions: [
            pwaSession(
              's',
              1793984400000,
              [
                pwaEntry('b', [
                  {'weight': 20, 'reps': 8},
                ]),
              ],
              extra: {'place': 'home'},
            ),
          ],
        ),
      );
      expect(await repository.save(homeWithDumbbells), isA<Ok<void>>());
      final session = await db.select(db.sessions).getSingle();
      final home = await (db.select(db.places)..where((p) => p.id.equals(session.placeId))).getSingle();
      expect(home.kind, PlaceKind.home);
      expect(home.dumbbellsKg, [5.0, 10.0]);
    });

    test('E05-REQ-03.2 an incomplete place is not written', () async {
      final noLoad = PlaceDescription(
        kind: PlaceKind.home,
        families: [EquipmentFamily.dumbbell],
        dumbbellsKg: const [],
      );
      expect(await repository.save(noLoad), isA<Error<void>>());
      expect(await repository.save(PlaceDescription(kind: PlaceKind.home, families: const [])), isA<Error<void>>());
      expect(await db.select(db.places).get(), isEmpty);
    });

    test('the gym is not written', () async {
      expect(await repository.save(PlaceDescription.gym), isA<Error<void>>());
      expect(await db.select(db.places).get(), isEmpty);
    });
  });

  test('unknown extras in a row are ignored', () async {
    await db
        .into(db.places)
        .insert(
          PlacesCompanion.insert(
            id: 'h',
            kind: PlaceKind.home,
            equipmentFamilies: [Equipment.bodyweight],
            extras: const ['bench', 'trampoline'],
          ),
        );
    expect(ok(await repository.load(PlaceKind.home))!.extras, [PlaceExtra.bench]);
  });

  test('E05-REQ-05.1 after a PWA import, home and street read as described', () async {
    await importExport(
      pwaExport(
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
      ),
    );
    final places = ok(await repository.loadAll());
    expect(places[PlaceKind.gym], PlaceDescription.gym);
    final home = places[PlaceKind.home]!;
    expect(home.families, [EquipmentFamily.dumbbell, EquipmentFamily.bodyweight]);
    expect(home.dumbbellsKg, [8.0]);
    expect(home.extras, [PlaceExtra.bench]);
    final street = places[PlaceKind.street]!;
    expect(street.families, [EquipmentFamily.bodyweight]);
    expect(street.extras, [PlaceExtra.pullup, PlaceExtra.rings]);
  });

  test('watchPlaces reads again after a save', () async {
    final seen = <PlaceDescription?>[];
    final subscription = repository.watchPlaces().listen((r) => seen.add(ok(r)[PlaceKind.home]));
    await pumpEventQueue();
    await repository.save(homeWithDumbbells);
    await pumpEventQueue();
    await subscription.cancel();
    expect(seen, [null, homeWithDumbbells]);
  });

  group('E05-REQ-06 the last place chosen', () {
    test('06.1 none yet: the gym; choosing it creates its row, once', () async {
      expect(ok(await repository.loadChosen()), PlaceKind.gym);
      expect(await db.select(db.places).get(), isEmpty, reason: 'lire ne crée aucune ligne');
      ok(await repository.choose(PlaceKind.gym));
      ok(await repository.choose(PlaceKind.gym));
      expect((await db.select(db.places).getSingle()).kind, PlaceKind.gym);
    });

    test('06.1 the last one wins, still there when the app starts again, even if the clock went back', () async {
      var now = DateTime(2026, 12, 22, 18);
      final places = PlacesRepository(db, now: () => now);
      ok(await places.save(homeWithDumbbells));
      ok(await places.choose(PlaceKind.home));
      expect(ok(await PlacesRepository(db).loadChosen()), PlaceKind.home);
      now = DateTime(2026, 12, 20);
      ok(await places.choose(PlaceKind.gym));
      expect(ok(await PlacesRepository(db).loadChosen()), PlaceKind.gym);
    });

    test('06.1 a place never described can\'t be chosen: the one before stays', () async {
      ok(await repository.save(homeWithDumbbells));
      ok(await repository.choose(PlaceKind.home));
      final refused = await repository.choose(PlaceKind.street);
      expect((refused as Error<void>).error, isA<PlaceNotDescribed>());
      expect(ok(await repository.loadChosen()), PlaceKind.home);
    });

    test('describing a place again keeps it chosen; the choice is watched', () async {
      final seen = <PlaceKind>[];
      final subscription = repository.watchChosen().listen((r) => seen.add(ok(r)));
      addTearDown(() => unawaited(subscription.cancel()));
      await pumpEventQueue();
      ok(await repository.save(homeWithDumbbells));
      ok(await repository.choose(PlaceKind.home));
      ok(await repository.save(homeWithDumbbells));
      await pumpEventQueue();
      expect((seen.first, seen.last), (PlaceKind.gym, PlaceKind.home));
    });

    test('a row that can\'t be read: an error, not the gym', () async {
      ok(await repository.save(homeWithDumbbells));
      await db.customStatement("UPDATE places SET equipment_families = 'x'");
      expect(await repository.loadChosen(), isA<Error<PlaceKind>>());
      expect(await repository.watchChosen().first, isA<Error<PlaceKind>>());
    });
  });
}
