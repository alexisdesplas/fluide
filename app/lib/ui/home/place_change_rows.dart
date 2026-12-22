// Ce que le lieu change (E05-REQ-18, maquettes 7.3, 7.4, 8.5) : les textes de chaque changement. `session_changes.dart` en
// fait la section du lieu, ou les ajoute à l'exercice que la semaine change aussi.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/place_adaptation.dart';
import '../../data/models/program_overview.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';

/// Un changement prêt à lire : ce qu'on fera (ou ce qui sort), son étiquette, son détail et sa raison.
@immutable
class PlaceChangeRow {
  const PlaceChangeRow({
    required this.id,
    required this.name,
    required this.tag,
    required this.detail,
    required this.reason,
    String? shortReason,
    this.isRemoved = false,
  }) : shortReason = shortReason ?? reason;

  /// L'élément de séance type, ou « muscle:back » pour un muscle entier.
  final String id;
  final String name;
  final String tag;
  final String detail;
  final String reason;

  /// La même sans dire ce qui remplace : sous un exercice que la semaine change aussi (maquette 8.5).
  final String shortReason;

  /// Sort de la séance : l'étiquette est grise.
  final bool isRemoved;
}

/// Les changements de [adaptation], dans leur ordre.
List<PlaceChangeRow> placeChangeRows(PlaceAdaptation adaptation) =>
    List.unmodifiable([for (final change in adaptation.changes) _rowOf(change, adaptation.place)]);

PlaceChangeRow _rowOf(PlaceChange change, PlaceKind place) => switch (change) {
  MuscleRemoved(:final muscle, :final sets, :final missingSets) => PlaceChangeRow(
    id: 'muscle:${muscle.key}',
    name: En.muscleName(muscle),
    tag: En.tagRemoved,
    detail: En.setCount(sets),
    reason: [En.nothingTrains(muscle, place), ?En.setsStayMissing(sets, missingSets, muscle: muscle)].join(' '),
    isRemoved: true,
  ),
  ExerciseRemoved(:final item, :final sets, :final missingSets) => PlaceChangeRow(
    id: item.id!,
    name: item.name,
    tag: En.tagRemoved,
    detail: En.setCount(sets),
    reason: [En.nothingReplaces(place), ?En.setsStayMissing(sets, missingSets)].join(' '),
    isRemoved: true,
  ),
  ExerciseSwapped(:final planned, :final item) => PlaceChangeRow(
    id: item.id!,
    name: item.name,
    tag: En.tagSwapped,
    detail: _detailOf(item),
    reason: '${En.insteadOf(planned.name)} ${_whySwapped(change, place)}',
    shortReason: '${En.insteadOf(planned.name)} ${_whySwapped(change, place, isShort: true)}',
  ),
  LoadChanged(:final item, :final plannedKg) => PlaceChangeRow(
    id: item.id!,
    name: item.name,
    tag: item.referenceWeightKg! < plannedKg ? En.tagLighter : En.tagHeavier,
    detail: _detailOf(item),
    reason: En.closestWeight(formatLoad(plannedKg, item.equipment), place),
  ),
};

/// « 3 × 6–10 reps · 24 kg », « 3 × 6–10 reps · bodyweight ».
String _detailOf(TemplateItemOverview item) =>
    [formatPrescription(item), formatListedLoad(item)].where((part) => part.isNotEmpty).join(' · ');

/// Ce qui manque au lieu, puis ce qui remplace ; [isShort] : ce qui manque seulement.
String _whySwapped(ExerciseSwapped change, PlaceKind place, {bool isShort = false}) {
  final ExerciseSwapped(:planned, :item, :obstacle, :isSameMovement) = change;
  // Sans matériel du tout : dire ce qui manque n'apprend rien de plus que « sans machine ».
  if (obstacle case MissingEquipment(:final equipment) when isSameMovement && item.equipment.isBodyweight) {
    return En.sameMovementWithout(equipment);
  }
  final missing = switch (obstacle) {
    MissingEquipment() when !isSameMovement && !change.hasLoads => En.noEquipmentForMovement(place),
    MissingEquipment(:final equipment) => En.noneAt(En.missingEquipment(equipment), place),
    MissingNeed(:final need) => En.noneAt(En.missingNeed(need), place),
    // Au poids du corps, la charge visée est un lest : « 10 kg », sans le « + ».
    NoCloseLoad(:final targetKg) => En.noCloseLoad(
      planned.equipment.isBodyweight ? '${formatNumber(targetKg)} ${En.kg}' : formatLoad(targetKg, planned.equipment),
      place,
    ),
  };
  if (isShort) return '$missing.';
  final replacement = isSameMovement ? En.sameMovementWith(item.equipment) : En.anotherExercise(item.muscle);
  return '$missing: $replacement';
}
