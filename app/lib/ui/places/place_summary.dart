// Une ligne qui dit ce qu'il y a au lieu : « Haltères de 5 et 10 kg, poids du corps, banc plat ».

import 'package:fluide_engine/fluide_engine.dart';

import '../../l10n/en.dart';
import '../core/formatters.dart';

/// Résumé d'un lieu dans Mes lieux ; `null` : jamais décrit.
String placeSummary(PlaceDescription? place) {
  if (place == null) return En.placeToDescribe;
  if (place.isGym) return En.placeAllEquipment;
  final parts = [
    for (final family in place.families) _familyPart(place, family),
    for (final extra in place.extras) En.extraName(extra),
  ];
  return [for (final (i, part) in parts.indexed) i == 0 ? part : _lowerFirst(part)].join(', ');
}

String _familyPart(PlaceDescription place, EquipmentFamily family) {
  final dumbbells = place.dumbbellsKg, kettlebells = place.kettlebellsKg, barbellMax = place.barbellMaxKg;
  return switch (family) {
    EquipmentFamily.dumbbell when dumbbells != null && dumbbells.isNotEmpty =>
      dumbbells.length == 1 ? En.pairOfDumbbells(formatNumber(dumbbells.single)) : En.dumbbellLoads(_loads(dumbbells)),
    EquipmentFamily.kettlebell when kettlebells != null && kettlebells.isNotEmpty =>
      kettlebells.length == 1
          ? En.oneKettlebell(formatNumber(kettlebells.single))
          : En.kettlebellLoads(_loads(kettlebells)),
    EquipmentFamily.barbell when barbellMax != null => En.barbellUpTo(formatNumber(barbellMax)),
    _ => En.familyName(family),
  };
}

/// « 5 et 10 », « 5, 8 et 10 » ; au-delà de trois charges, « 2 à 12 ».
String _loads(List<double> sorted) {
  final texts = sorted.map(formatNumber).toList();
  return texts.length > 3 ? En.loadRange(texts.first, texts.last) : En.loadList(texts);
}

String _lowerFirst(String text) => text.isEmpty ? text : text[0].toLowerCase() + text.substring(1);
