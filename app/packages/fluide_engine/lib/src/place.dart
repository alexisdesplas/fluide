// Lieu d'entraînement : le matériel qu'on y trouve, ses charges et le matériel autour (AD-3).
// La salle a tout ; chez moi et le street se décrivent. La story 2 d'E05 construit la séance avec.

import 'enums.dart';

/// Famille de matériel qu'on coche pour un lieu, comme dans la PWA : « machines » couvre machines, poulies et Smith.
enum EquipmentFamily {
  machines([Equipment.machine, Equipment.cable, Equipment.smith]),
  barbell([Equipment.barbell]),
  dumbbell([Equipment.dumbbell]),
  kettlebell([Equipment.kettlebell]),
  band([Equipment.band]),
  bodyweight([Equipment.bodyweight]);

  const EquipmentFamily(this.equipment);

  /// Le matériel d'exercice que la famille couvre.
  final List<Equipment> equipment;

  /// Familles présentes dans une liste de matériel, dans l'ordre des familles. Une famille compte dès qu'un de ses
  /// matériels est dans la liste.
  static List<EquipmentFamily> fromEquipment(Iterable<Equipment> equipment) {
    final present = equipment.toSet();
    return [
      for (final family in values)
        if (family.equipment.any(present.contains)) family,
    ];
  }
}

/// Matériel autour, qu'un exercice peut demander (un banc, une barre de traction).
/// Les clés sont celles de la PWA : les lieux importés se lisent sans conversion.
enum PlaceExtra implements KeyedEnum {
  bench('bench'),
  incline('incline'),
  pullup('pullup'),
  dips('dips'),
  rings('rings'),
  chair('chair');

  const PlaceExtra(this.key);
  @override
  final String key;

  static PlaceExtra? fromKey(String? key) {
    for (final extra in values) {
      if (extra.key == key) return extra;
    }
    return null;
  }
}

/// Pourquoi une description de lieu ne s'enregistre pas.
enum PlaceProblem { noEquipment, noDumbbellLoad, noKettlebellLoad }

/// Ce qu'on trouve à un lieu. Charges `null` : toute la gamme ; `barbellMaxKg` `null` : sans limite.
class PlaceDescription {
  PlaceDescription({
    required this.kind,
    required Iterable<EquipmentFamily> families,
    List<double>? dumbbellsKg,
    List<double>? kettlebellsKg,
    this.barbellMaxKg,
    Iterable<PlaceExtra> extras = const [],
  }) : families = List.unmodifiable(EquipmentFamily.values.where(families.toSet().contains)),
       dumbbellsKg = _sorted(dumbbellsKg),
       kettlebellsKg = _sorted(kettlebellsKg),
       extras = List.unmodifiable(PlaceExtra.values.where(extras.toSet().contains));

  /// La salle : tout le matériel, sans limite de charge.
  static final gym = PlaceDescription(kind: PlaceKind.gym, families: EquipmentFamily.values, extras: PlaceExtra.values);

  /// Point de départ d'un lieu jamais décrit : le poids du corps seul, sans charge ni matériel autour.
  factory PlaceDescription.undescribed(PlaceKind kind) =>
      kind == PlaceKind.gym ? gym : PlaceDescription(kind: kind, families: const [EquipmentFamily.bodyweight]);

  final PlaceKind kind;

  /// Familles cochées, dans l'ordre des familles.
  final List<EquipmentFamily> families;

  /// Haltères qu'on a, en kg par haltère, triés ; `null` : toute la gamme.
  final List<double>? dumbbellsKg;

  /// Kettlebells qu'on a, en kg, triés ; `null` : toute la gamme.
  final List<double>? kettlebellsKg;

  /// Charge maximale sur la barre ; `null` : sans limite.
  final double? barbellMaxKg;

  /// Matériel autour, dans l'ordre de [PlaceExtra].
  final List<PlaceExtra> extras;

  /// La salle est toujours complète : rien ne se décrit.
  bool get isGym => kind == PlaceKind.gym;

  bool has(EquipmentFamily family) => families.contains(family);

  /// Le matériel d'exercice disponible, famille par famille.
  List<Equipment> get equipment => [for (final f in families) ...f.equipment];

  /// Ce qui empêche l'enregistrement, ou `null`.
  PlaceProblem? validate() {
    if (families.isEmpty) return PlaceProblem.noEquipment;
    if (has(EquipmentFamily.dumbbell) && dumbbellsKg != null && dumbbellsKg!.isEmpty) {
      return PlaceProblem.noDumbbellLoad;
    }
    if (has(EquipmentFamily.kettlebell) && kettlebellsKg != null && kettlebellsKg!.isEmpty) {
      return PlaceProblem.noKettlebellLoad;
    }
    return null;
  }

  /// La description telle qu'elle s'enregistre : une famille décochée efface ses charges.
  PlaceDescription normalized() => PlaceDescription(
    kind: kind,
    families: families,
    dumbbellsKg: has(EquipmentFamily.dumbbell) ? dumbbellsKg : null,
    kettlebellsKg: has(EquipmentFamily.kettlebell) ? kettlebellsKg : null,
    barbellMaxKg: has(EquipmentFamily.barbell) ? barbellMaxKg : null,
    extras: extras,
  );

  static List<double>? _sorted(List<double>? loads) =>
      loads == null ? null : List.unmodifiable(loads.toSet().toList()..sort());

  @override
  bool operator ==(Object other) =>
      other is PlaceDescription &&
      other.kind == kind &&
      _listEquals(other.families, families) &&
      _nullableListEquals(other.dumbbellsKg, dumbbellsKg) &&
      _nullableListEquals(other.kettlebellsKg, kettlebellsKg) &&
      other.barbellMaxKg == barbellMaxKg &&
      _listEquals(other.extras, extras);

  @override
  int get hashCode => Object.hash(
    kind,
    Object.hashAll(families),
    dumbbellsKg == null ? null : Object.hashAll(dumbbellsKg!),
    kettlebellsKg == null ? null : Object.hashAll(kettlebellsKg!),
    barbellMaxKg,
    Object.hashAll(extras),
  );

  @override
  String toString() =>
      'PlaceDescription(${kind.key}, families: ${families.map((f) => f.name)}, dumbbells: $dumbbellsKg, '
      'kettlebells: $kettlebellsKg, barbellMax: $barbellMaxKg, extras: ${extras.map((x) => x.key)})';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _nullableListEquals<T>(List<T>? a, List<T>? b) => a == null || b == null ? a == b : _listEquals(a, b);
