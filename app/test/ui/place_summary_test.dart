// Résumé d'un lieu dans Mes lieux.

import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/places/place_summary.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PlaceDescription place(
    List<EquipmentFamily> families, {
    List<double>? dumbbells,
    List<double>? kettlebells,
    double? barbellMax,
    List<PlaceExtra> extras = const [],
  }) => PlaceDescription(
    kind: PlaceKind.home,
    families: families,
    dumbbellsKg: dumbbells,
    kettlebellsKg: kettlebells,
    barbellMaxKg: barbellMax,
    extras: extras,
  );

  test('the gym has everything; an undescribed place is to describe', () {
    expect(placeSummary(PlaceDescription.gym), En.placeAllEquipment);
    expect(placeSummary(PlaceDescription.gym), 'All equipment');
    expect(placeSummary(null), 'Not set up yet');
  });

  test('one dumbbell load reads as a pair', () {
    expect(
      placeSummary(
        place([EquipmentFamily.dumbbell, EquipmentFamily.bodyweight], dumbbells: [8], extras: [PlaceExtra.bench]),
      ),
      '2 × 8 kg dumbbells, bodyweight, flat bench',
    );
  });

  test('two or three loads are listed, more read as a range', () {
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [10, 5])), '5 and 10 kg dumbbells');
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [5, 8, 10])), '5, 8 and 10 kg dumbbells');
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [2, 4, 8, 12])), '2 to 12 kg dumbbells');
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [2.5, 5])), '2.5 and 5 kg dumbbells');
  });

  test('kettlebells the same way', () {
    expect(placeSummary(place([EquipmentFamily.kettlebell], kettlebells: [16])), '16 kg kettlebell');
    expect(placeSummary(place([EquipmentFamily.kettlebell], kettlebells: [12, 16])), '12 and 16 kg kettlebells');
  });

  test('the whole range reads as the family name', () {
    expect(placeSummary(place([EquipmentFamily.dumbbell, EquipmentFamily.kettlebell])), 'Dumbbells, kettlebells');
  });

  test('barbell with its maximum load, families in order, then extras in lower case', () {
    expect(
      placeSummary(
        place(
          [EquipmentFamily.bodyweight, EquipmentFamily.barbell, EquipmentFamily.machines, EquipmentFamily.band],
          barbellMax: 60,
          extras: [PlaceExtra.pullup, PlaceExtra.bench],
        ),
      ),
      'Machines and cables, barbell up to 60 kg, resistance bands, bodyweight, flat bench, pull-up bar',
    );
    expect(placeSummary(place([EquipmentFamily.barbell])), 'Barbells');
  });

  test('street with a pull-up bar and rings', () {
    expect(
      placeSummary(place([EquipmentFamily.bodyweight], extras: [PlaceExtra.rings, PlaceExtra.pullup])),
      'Bodyweight, pull-up bar, rings or straps',
    );
  });
}
