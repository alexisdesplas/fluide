import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  group('EquipmentFamily', () {
    test('machines cover machines, cables and Smith, as in the PWA', () {
      expect(EquipmentFamily.machines.equipment, [Equipment.machine, Equipment.cable, Equipment.smith]);
    });

    test('every equipment belongs to exactly one family', () {
      final covered = [for (final f in EquipmentFamily.values) ...f.equipment];
      expect(covered.toSet(), Equipment.values.toSet());
      expect(covered, hasLength(Equipment.values.length));
    });

    test('fromEquipment reads families in family order, from any of their equipment', () {
      expect(EquipmentFamily.fromEquipment([Equipment.bodyweight, Equipment.cable, Equipment.dumbbell]), [
        EquipmentFamily.machines,
        EquipmentFamily.dumbbell,
        EquipmentFamily.bodyweight,
      ]);
      expect(EquipmentFamily.fromEquipment(const []), isEmpty);
    });
  });

  group('PlaceExtra', () {
    test('keeps the PWA keys', () {
      expect(PlaceExtra.values.map((x) => x.key), ['bench', 'incline', 'pullup', 'dips', 'rings', 'chair']);
    });

    test('fromKey rejects unknown keys', () {
      expect(PlaceExtra.fromKey('pullup'), PlaceExtra.pullup);
      expect(PlaceExtra.fromKey('trampoline'), isNull);
      expect(PlaceExtra.fromKey(null), isNull);
    });
  });

  group('PlaceDescription', () {
    test('E05-REQ-02.1 the gym has everything, without load limits', () {
      final gym = PlaceDescription.gym;
      expect(gym.kind, PlaceKind.gym);
      expect(gym.isGym, isTrue);
      expect(gym.families, EquipmentFamily.values);
      expect(gym.equipment.toSet(), Equipment.values.toSet());
      expect(gym.dumbbellsKg, isNull);
      expect(gym.kettlebellsKg, isNull);
      expect(gym.barbellMaxKg, isNull);
      expect(gym.extras, PlaceExtra.values);
      expect(gym.validate(), isNull);
    });

    test('an undescribed place starts with bodyweight only, no load, nothing around', () {
      final home = PlaceDescription.undescribed(PlaceKind.home);
      expect(home.families, [EquipmentFamily.bodyweight]);
      expect(home.extras, isEmpty);
      expect(home.dumbbellsKg, isNull);
      expect(home.barbellMaxKg, isNull);
      expect(PlaceDescription.undescribed(PlaceKind.gym), PlaceDescription.gym);
    });

    test('families, loads and extras are kept in a stable order, without duplicates', () {
      final p = PlaceDescription(
        kind: PlaceKind.home,
        families: [EquipmentFamily.bodyweight, EquipmentFamily.dumbbell],
        dumbbellsKg: [10, 5, 10],
        extras: [PlaceExtra.chair, PlaceExtra.bench],
      );
      expect(p.families, [EquipmentFamily.dumbbell, EquipmentFamily.bodyweight]);
      expect(p.dumbbellsKg, [5, 10]);
      expect(p.extras, [PlaceExtra.bench, PlaceExtra.chair]);
      expect(p.equipment, [Equipment.dumbbell, Equipment.bodyweight]);
    });

    group('validate', () {
      test('E05-REQ-03.1 no equipment family is refused', () {
        expect(PlaceDescription(kind: PlaceKind.street, families: const []).validate(), PlaceProblem.noEquipment);
      });

      test('E05-REQ-03.2 dumbbells checked without any load are refused', () {
        final p = PlaceDescription(kind: PlaceKind.home, families: [EquipmentFamily.dumbbell], dumbbellsKg: const []);
        expect(p.validate(), PlaceProblem.noDumbbellLoad);
      });

      test('kettlebells checked without any load are refused', () {
        final p = PlaceDescription(
          kind: PlaceKind.home,
          families: [EquipmentFamily.kettlebell],
          kettlebellsKg: const [],
        );
        expect(p.validate(), PlaceProblem.noKettlebellLoad);
      });

      test('null loads mean the whole range and are valid', () {
        final p = PlaceDescription(
          kind: PlaceKind.home,
          families: [EquipmentFamily.dumbbell, EquipmentFamily.kettlebell],
        );
        expect(p.validate(), isNull);
      });

      test('empty loads of an unchecked family do not matter', () {
        final p = PlaceDescription(
          kind: PlaceKind.street,
          families: [EquipmentFamily.bodyweight],
          dumbbellsKg: const [],
          kettlebellsKg: const [],
        );
        expect(p.validate(), isNull);
      });
    });

    test('normalized clears the loads of unchecked families', () {
      final p = PlaceDescription(
        kind: PlaceKind.home,
        families: [EquipmentFamily.bodyweight],
        dumbbellsKg: const [5],
        kettlebellsKg: const [16],
        barbellMaxKg: 60,
        extras: [PlaceExtra.bench],
      ).normalized();
      expect(p.dumbbellsKg, isNull);
      expect(p.kettlebellsKg, isNull);
      expect(p.barbellMaxKg, isNull);
      expect(p.extras, [PlaceExtra.bench]);
    });

    test('normalized keeps the loads of checked families', () {
      final p = PlaceDescription(
        kind: PlaceKind.home,
        families: [EquipmentFamily.barbell, EquipmentFamily.dumbbell],
        dumbbellsKg: const [5, 10],
        barbellMaxKg: 60,
      ).normalized();
      expect(p.dumbbellsKg, [5, 10]);
      expect(p.barbellMaxKg, 60);
    });

    test('equality compares every field', () {
      PlaceDescription home({List<double>? dumbbells}) =>
          PlaceDescription(kind: PlaceKind.home, families: [EquipmentFamily.dumbbell], dumbbellsKg: dumbbells);
      expect(home(dumbbells: [5]), home(dumbbells: [5]));
      expect(home(dumbbells: [5]).hashCode, home(dumbbells: [5]).hashCode);
      expect(home(dumbbells: [5]), isNot(home(dumbbells: [10])));
      expect(home(dumbbells: []), isNot(home()));
    });
  });
}
