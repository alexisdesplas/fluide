// Écran d'un lieu : un brouillon du matériel, des charges et du matériel autour. Rien n'est enregistré avant
// « Enregistrer » ; quitter l'écran abandonne le brouillon.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/repositories/places_repository.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

/// Paires d'haltères et kettlebells qu'on peut cocher, en kg (comme la PWA).
const dumbbellLoadChoices = <double>[
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  8,
  9,
  10,
  12,
  14,
  16,
  18,
  20,
  22,
  24,
  26,
  28,
  30,
  32,
  34,
  36,
  38,
  40,
];
const kettlebellLoadChoices = <double>[4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 44, 48];

/// Charges maximales de la barre ; `null` : sans limite.
const barbellMaxChoices = <double?>[null, 20, 30, 40, 50, 60, 70, 80, 90, 100, 120, 140, 160, 180, 200];

/// Pourquoi l'enregistrement n'a pas eu lieu. Le brouillon est gardé.
sealed class PlaceSaveFailure {
  const PlaceSaveFailure();
}

/// Le brouillon est incomplet.
final class PlaceIncomplete extends PlaceSaveFailure {
  const PlaceIncomplete(this.problem);
  final PlaceProblem problem;
}

/// La base n'a pas pu écrire.
final class PlaceWriteFailed extends PlaceSaveFailure {
  const PlaceWriteFailed(this.cause);
  final Object cause;
}

class PlaceViewModel extends ChangeNotifier {
  PlaceViewModel({required this.kind, required PlacesRepository placesRepository})
    : assert(kind != PlaceKind.gym, 'La salle ne se décrit pas.'),
      _repository = placesRepository {
    load = Command0(_load)..execute();
    save = Command0(_save);
  }

  final PlaceKind kind;
  final PlacesRepository _repository;

  /// Lit le lieu enregistré et en fait le brouillon.
  late final Command0<void> load;

  /// Enregistre le brouillon s'il est complet ; sinon l'erreur est un [PlaceSaveFailure] et le brouillon reste.
  late final Command0<void> save;

  bool _loaded = false;
  final Set<EquipmentFamily> _families = {};
  List<double>? _dumbbells = [];
  List<double>? _kettlebells = [];
  double? _barbellMax;
  final Set<PlaceExtra> _extras = {};

  // Charges et barre max du lieu lu : elles restent proposées même décochées, hors des listes de départ.
  List<double> _storedDumbbells = const [];
  List<double> _storedKettlebells = const [];
  double? _storedBarbellMax;

  /// Le brouillon est prêt (lieu lu).
  bool get loaded => _loaded;

  /// Le brouillon, tel qu'il serait enregistré avant normalisation.
  PlaceDescription get draft => PlaceDescription(
    kind: kind,
    families: _families,
    dumbbellsKg: _dumbbells,
    kettlebellsKg: _kettlebells,
    barbellMaxKg: _barbellMax,
    extras: _extras,
  );

  bool hasFamily(EquipmentFamily family) => _families.contains(family);
  bool hasExtra(PlaceExtra extra) => _extras.contains(extra);

  /// Haltères : `null` quand « Toutes » est coché.
  List<double>? get dumbbells => _dumbbells;
  List<double>? get kettlebells => _kettlebells;
  double? get barbellMax => _barbellMax;

  /// Charges proposées, y compris une charge du lieu lu qui n'est pas dans la liste de départ.
  List<double> get dumbbellChoices => _withStored(dumbbellLoadChoices, _storedDumbbells);
  List<double> get kettlebellChoices => _withStored(kettlebellLoadChoices, _storedKettlebells);
  List<double?> get barbellChoices => [
    null,
    ..._withStored(barbellMaxChoices.nonNulls.toList(), [?_storedBarbellMax]),
  ];

  /// Coche ou décoche une famille. Refusé si c'était la dernière : renvoie le problème, rien ne change.
  PlaceProblem? toggleFamily(EquipmentFamily family) {
    if (_families.contains(family)) {
      if (_families.length == 1) return PlaceProblem.noEquipment;
      _families.remove(family);
    } else {
      _families.add(family);
    }
    notifyListeners();
    return null;
  }

  /// « Toutes » : toute la gamme, ou retour à des charges cochées une à une (aucune pour l'instant).
  void toggleAllDumbbells() {
    _dumbbells = _dumbbells == null ? [] : null;
    notifyListeners();
  }

  void toggleDumbbell(double kg) {
    _dumbbells = _toggle(_dumbbells ?? const [], kg);
    notifyListeners();
  }

  void toggleAllKettlebells() {
    _kettlebells = _kettlebells == null ? [] : null;
    notifyListeners();
  }

  void toggleKettlebell(double kg) {
    _kettlebells = _toggle(_kettlebells ?? const [], kg);
    notifyListeners();
  }

  /// Charge maximale de la barre ; `null` : sans limite.
  void setBarbellMax(double? kg) {
    _barbellMax = kg;
    notifyListeners();
  }

  void toggleExtra(PlaceExtra extra) {
    if (!_extras.remove(extra)) _extras.add(extra);
    notifyListeners();
  }

  Future<Result<void>> _load() async {
    final result = await _repository.load(kind);
    if (result case Ok(:final value)) {
      // Jamais décrit : poids du corps seul, sans charge ni matériel autour.
      final place = value ?? PlaceDescription.undescribed(kind);
      _families
        ..clear()
        ..addAll(place.families);
      // Une famille absente repart sans charge cochée, même si une liste traîne dans la ligne.
      _dumbbells = place.has(EquipmentFamily.dumbbell) ? place.dumbbellsKg : [];
      _kettlebells = place.has(EquipmentFamily.kettlebell) ? place.kettlebellsKg : [];
      _barbellMax = place.barbellMaxKg;
      _storedDumbbells = place.dumbbellsKg ?? const [];
      _storedKettlebells = place.kettlebellsKg ?? const [];
      _storedBarbellMax = place.barbellMaxKg;
      _extras
        ..clear()
        ..addAll(place.extras);
      _loaded = true;
      notifyListeners();
    }
    return result;
  }

  Future<Result<void>> _save() async {
    if (!_loaded) return Result.error(StateError('Lieu pas encore lu'));
    final place = draft;
    if (place.validate() case final problem?) return Result.error(PlaceIncomplete(problem));
    final written = await _repository.save(place);
    if (written case Error(:final error)) return Result.error(PlaceWriteFailed(error));
    return const Result.ok(null);
  }

  static List<double> _toggle(List<double> loads, double kg) =>
      loads.contains(kg) ? [...loads.where((w) => w != kg)] : [...loads, kg];

  static List<double> _withStored(List<double> choices, List<double> stored) =>
      {...choices, ...stored}.toList()..sort();
}
