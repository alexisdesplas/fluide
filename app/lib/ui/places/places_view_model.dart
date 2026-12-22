// Mes lieux : les trois lieux et ce qu'on y trouve, relus à chaque changement de la table (un import, un lieu décrit).

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/repositories/places_repository.dart';
import '../../utils/result.dart';

class PlacesViewModel extends ChangeNotifier {
  PlacesViewModel({required PlacesRepository placesRepository}) {
    _subscription = placesRepository.watchPlaces().listen((result) {
      _loading = false;
      switch (result) {
        case Ok(:final value):
          _places = value;
          _failed = false;
        case Error():
          _failed = true;
      }
      notifyListeners();
    });
  }

  late final StreamSubscription<Result<Map<PlaceKind, PlaceDescription?>>> _subscription;

  bool _loading = true;
  bool _failed = false;
  Map<PlaceKind, PlaceDescription?> _places = const {};

  bool get loading => _loading;
  bool get failed => _failed;

  /// Les lieux, dans l'ordre salle, chez moi, street.
  List<PlaceKind> get kinds => PlaceKind.values;

  /// Description d'un lieu ; `null` : jamais décrit.
  PlaceDescription? place(PlaceKind kind) => _places[kind];

  /// La salle est complète : seuls chez moi et le street s'ouvrent.
  bool isEditable(PlaceKind kind) => kind != PlaceKind.gym;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
