// Résumé d'un lieu dans Mes lieux.

import 'package:fluide/l10n/fr.dart';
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
    expect(placeSummary(PlaceDescription.gym), Fr.placeAllEquipment);
    expect(placeSummary(PlaceDescription.gym), 'Tout le matériel');
    expect(placeSummary(null), 'À décrire');
  });

  test('one dumbbell load reads as a pair', () {
    expect(
      placeSummary(
        place([EquipmentFamily.dumbbell, EquipmentFamily.bodyweight], dumbbells: [8], extras: [PlaceExtra.bench]),
      ),
      '2 haltères de 8 kg, poids du corps, banc plat',
    );
  });

  test('two or three loads are listed, more read as a range', () {
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [10, 5])), 'Haltères de 5 et 10 kg');
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [5, 8, 10])), 'Haltères de 5, 8 et 10 kg');
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [2, 4, 8, 12])), 'Haltères de 2 à 12 kg');
    expect(placeSummary(place([EquipmentFamily.dumbbell], dumbbells: [2.5, 5])), 'Haltères de 2,5 et 5 kg');
  });

  test('kettlebells the same way', () {
    expect(placeSummary(place([EquipmentFamily.kettlebell], kettlebells: [16])), 'Kettlebell de 16 kg');
    expect(placeSummary(place([EquipmentFamily.kettlebell], kettlebells: [12, 16])), 'Kettlebells de 12 et 16 kg');
  });

  test('the whole range reads as the family name', () {
    expect(placeSummary(place([EquipmentFamily.dumbbell, EquipmentFamily.kettlebell])), 'Haltères, kettlebells');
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
      'Machines et poulies, barre jusqu\'à 60 kg, élastiques, poids du corps, banc plat, barre de traction',
    );
    expect(placeSummary(place([EquipmentFamily.barbell])), 'Barres');
  });

  test('street with a pull-up bar and rings', () {
    expect(
      placeSummary(place([EquipmentFamily.bodyweight], extras: [PlaceExtra.rings, PlaceExtra.pullup])),
      'Poids du corps, barre de traction, anneaux ou sangles',
    );
  });
}
