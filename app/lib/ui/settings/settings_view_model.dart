// Réglages (E02-REQ-52.3) : ce que montrent ses quatre tuiles, relu à chaque changement de la base. Le programme en
// cours, les mouvements à faire progresser et les lieux décrits. Une lecture en échec laisse sa tuile sans chiffres.

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/focus.dart';
import '../../data/models/program_overview.dart';
import '../../data/repositories/focus_repository.dart';
import '../../data/repositories/places_repository.dart';
import '../../data/repositories/program_repository.dart';
import '../../utils/result.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required ProgramRepository programRepository,
    required FocusRepository focusRepository,
    required PlacesRepository placesRepository,
  }) {
    _programSubscription = programRepository.watchActiveProgram().listen((result) {
      _program = result is Ok<ProgramOverview?> ? result.value : null;
      notifyListeners();
    });
    _focusSubscription = focusRepository.watchFocus().listen((result) {
      _focus = result is Ok<FocusOverview> ? result.value : null;
      notifyListeners();
    });
    _placesSubscription = placesRepository.watchPlaces().listen((result) {
      _places = switch (result) {
        Ok(:final value) => [
          for (final kind in PlaceKind.values)
            if (value[kind] != null) kind,
        ],
        Error() => null,
      };
      notifyListeners();
    });
  }

  late final StreamSubscription<Result<ProgramOverview?>> _programSubscription;
  late final StreamSubscription<Result<FocusOverview>> _focusSubscription;
  late final StreamSubscription<Result<Map<PlaceKind, PlaceDescription?>>> _placesSubscription;

  ProgramOverview? _program;
  FocusOverview? _focus;
  List<PlaceKind>? _places;

  /// Le programme en cours ; null tant qu'il n'est pas lu, s'il est illisible ou absent.
  ProgramOverview? get program => _program;

  /// Les mouvements à faire progresser ; null tant qu'ils ne sont pas lus ou s'ils sont illisibles.
  List<FocusMovement>? get focus => _focus?.movements;
  int get maxFocus => focusMax;

  /// Les lieux décrits, la salle toujours ; null tant qu'ils ne sont pas lus ou s'ils sont illisibles.
  List<PlaceKind>? get places => _places;

  @override
  void dispose() {
    _programSubscription.cancel();
    _focusSubscription.cancel();
    _placesSubscription.cancel();
    super.dispose();
  }
}
