// ViewModels de Mes lieux et de l'écran d'un lieu : brouillon, contrôles avant enregistrement, aucun appel réseau.

import 'dart:io';

import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/ui/places/place_view_model.dart';
import 'package:fluide/ui/places/places_view_model.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoNetwork extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('Aucun appel réseau pour les lieux (INV-5)');
  }
}

void main() {
  late AppDatabase db;
  late PlacesRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = PlacesRepository(db);
  });
  tearDown(() => db.close());

  Future<PlaceViewModel> openPlace(PlaceKind kind) async {
    final vm = PlaceViewModel(kind: kind, placesRepository: repository);
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.loaded, isTrue);
    return vm;
  }

  group('PlacesViewModel', () {
    test('E05-REQ-01.1 empty app: gym complete, home and street to describe', () async {
      final vm = PlacesViewModel(placesRepository: repository);
      addTearDown(vm.dispose);
      expect(vm.loading, isTrue);
      await pumpEventQueue();
      expect(vm.loading, isFalse);
      expect(vm.kinds, [PlaceKind.gym, PlaceKind.home, PlaceKind.street]);
      expect(vm.place(PlaceKind.gym), PlaceDescription.gym);
      expect(vm.place(PlaceKind.home), isNull);
      expect(vm.isEditable(PlaceKind.gym), isFalse);
      expect(vm.isEditable(PlaceKind.home), isTrue);
    });

    test('follows the table after a save', () async {
      final vm = PlacesViewModel(placesRepository: repository);
      addTearDown(vm.dispose);
      await pumpEventQueue();
      await repository.save(PlaceDescription(kind: PlaceKind.street, families: [EquipmentFamily.bodyweight]));
      await pumpEventQueue();
      expect(vm.place(PlaceKind.street)!.families, [EquipmentFamily.bodyweight]);
    });
  });

  group('PlaceViewModel', () {
    test('an undescribed place starts with bodyweight only, no load, nothing around', () async {
      final vm = await openPlace(PlaceKind.home);
      expect(vm.draft.families, [EquipmentFamily.bodyweight]);
      expect(vm.draft.extras, isEmpty);
      expect(vm.dumbbells, isEmpty, reason: 'aucune charge cochée, pas « Toutes »');
      expect(vm.barbellMax, isNull);
    });

    test('E05-REQ-03.1–03.3 describing home: dumbbells 5 and 10 kg, a bench, Enregistrer', () async {
      final vm = await openPlace(PlaceKind.home);
      vm.toggleFamily(EquipmentFamily.dumbbell);
      vm.toggleDumbbell(5);
      vm.toggleDumbbell(10);
      vm.toggleExtra(PlaceExtra.bench);
      await vm.save.execute();
      expect(vm.save.completed, isTrue);
      final row = await db.select(db.places).getSingle();
      expect(row.kind, PlaceKind.home);
      expect(row.equipmentFamilies, [Equipment.dumbbell, Equipment.bodyweight]);
      expect(row.dumbbellsKg, [5.0, 10.0]);
      expect(row.extras, ['bench']);
    });

    test('E05-REQ-03.2 dumbbells without a load: refused, draft kept, nothing written', () async {
      final vm = await openPlace(PlaceKind.home);
      vm.toggleFamily(EquipmentFamily.dumbbell);
      await vm.save.execute();
      expect(vm.save.result, isA<Error<void>>());
      expect((vm.save.result as Error).error, isA<PlaceIncomplete>());
      expect(((vm.save.result as Error).error as PlaceIncomplete).problem, PlaceProblem.noDumbbellLoad);
      expect(vm.hasFamily(EquipmentFamily.dumbbell), isTrue, reason: 'brouillon gardé');
      expect(await db.select(db.places).get(), isEmpty);

      vm.toggleDumbbell(5);
      await vm.save.execute();
      expect(vm.save.completed, isTrue);
    });

    test('kettlebells without a load: refused', () async {
      final vm = await openPlace(PlaceKind.street);
      vm.toggleFamily(EquipmentFamily.kettlebell);
      await vm.save.execute();
      expect(((vm.save.result as Error).error as PlaceIncomplete).problem, PlaceProblem.noKettlebellLoad);
    });

    test('E05-REQ-03.1 the last family cannot be unchecked', () async {
      final vm = await openPlace(PlaceKind.street);
      expect(vm.toggleFamily(EquipmentFamily.bodyweight), PlaceProblem.noEquipment);
      expect(vm.hasFamily(EquipmentFamily.bodyweight), isTrue);
      vm.toggleFamily(EquipmentFamily.band);
      expect(vm.toggleFamily(EquipmentFamily.bodyweight), isNull);
      expect(vm.draft.families, [EquipmentFamily.band]);
    });

    test('« Toutes » and single loads exclude each other', () async {
      final vm = await openPlace(PlaceKind.home);
      vm.toggleFamily(EquipmentFamily.dumbbell);
      vm.toggleDumbbell(5);
      vm.toggleAllDumbbells();
      expect(vm.dumbbells, isNull);
      vm.toggleDumbbell(8);
      expect(vm.dumbbells, [8.0]);
      vm.toggleAllDumbbells();
      expect(vm.dumbbells, isNull);
      vm.toggleAllDumbbells();
      expect(vm.dumbbells, isEmpty);
    });

    test('an unchecked family loses its loads only when saved', () async {
      final vm = await openPlace(PlaceKind.home);
      vm.toggleFamily(EquipmentFamily.dumbbell);
      vm.toggleDumbbell(5);
      vm.toggleFamily(EquipmentFamily.dumbbell);
      vm.toggleFamily(EquipmentFamily.dumbbell);
      expect(vm.dumbbells, [5.0], reason: 'le brouillon garde les charges pendant la saisie');
      vm.toggleFamily(EquipmentFamily.dumbbell);
      vm.toggleFamily(EquipmentFamily.barbell);
      vm.setBarbellMax(60);
      vm.toggleFamily(EquipmentFamily.barbell);
      await vm.save.execute();
      final row = await db.select(db.places).getSingle();
      expect(row.dumbbellsKg, isNull);
      expect(row.barbellMaxKg, isNull);
    });

    test('a stored place opens as it was, its loads included', () async {
      await repository.save(
        PlaceDescription(
          kind: PlaceKind.home,
          families: [EquipmentFamily.barbell, EquipmentFamily.kettlebell],
          kettlebellsKg: const [16, 2.5],
          barbellMaxKg: 65,
          extras: [PlaceExtra.rings],
        ),
      );
      final vm = await openPlace(PlaceKind.home);
      expect(vm.draft.families, [EquipmentFamily.barbell, EquipmentFamily.kettlebell]);
      expect(vm.kettlebells, [2.5, 16.0]);
      expect(vm.kettlebellChoices, contains(2.5), reason: 'une charge reprise hors liste reste cochable');
      expect(vm.barbellMax, 65);
      expect(vm.barbellChoices, containsAllInOrder([null, 60.0, 65.0, 70.0]));
      expect(vm.hasExtra(PlaceExtra.rings), isTrue);
      expect(vm.dumbbells, isEmpty, reason: 'famille absente : aucune charge cochée');
    });

    test('off-list loads and barbell max stay reachable once unchecked or stepped away', () async {
      await repository.save(
        PlaceDescription(
          kind: PlaceKind.home,
          families: [EquipmentFamily.barbell, EquipmentFamily.kettlebell],
          kettlebellsKg: const [2.5],
          barbellMaxKg: 65,
        ),
      );
      final vm = await openPlace(PlaceKind.home);
      vm.toggleKettlebell(2.5);
      expect(vm.kettlebells, isEmpty);
      expect(vm.kettlebellChoices, contains(2.5));
      vm.toggleAllKettlebells();
      vm.toggleAllKettlebells();
      expect(vm.kettlebellChoices, contains(2.5));
      vm.toggleKettlebell(2.5);
      expect(vm.kettlebells, [2.5]);

      vm.setBarbellMax(70);
      expect(vm.barbellChoices, containsAllInOrder([60.0, 65.0, 70.0]));
      final choices = vm.barbellChoices;
      vm.setBarbellMax(choices[choices.indexOf(70) - 1]);
      expect(vm.barbellMax, 65);
    });

    test('E05-REQ-03.1 leaving without Enregistrer keeps the stored place', () async {
      final stored = PlaceDescription(kind: PlaceKind.home, families: [EquipmentFamily.bodyweight]);
      await repository.save(stored);
      final vm = await openPlace(PlaceKind.home);
      vm.toggleFamily(EquipmentFamily.dumbbell);
      vm.toggleDumbbell(5);
      vm.toggleExtra(PlaceExtra.bench);
      // Retour : le brouillon est abandonné sans « Enregistrer ».
      expect((await repository.load(PlaceKind.home) as Ok).value, stored);
    });

    test('INV-5, INV-6 describing a place makes no network call', () async {
      final network = _NoNetwork();
      await HttpOverrides.runWithHttpOverrides(() async {
        final vm = await openPlace(PlaceKind.street);
        vm.toggleExtra(PlaceExtra.pullup);
        await vm.save.execute();
        expect(vm.save.completed, isTrue);
      }, network);
      expect(network.attempts, 0);
    });
  });
}
