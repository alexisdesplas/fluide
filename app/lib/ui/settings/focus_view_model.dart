// Réglages › À faire progresser (E03, story 3.3) : les mouvements choisis, relus à chaque changement de la base, le
// choix d'un mouvement dans le catalogue (recherche sans accents ni casse) et son retrait. Partagé par les écrans
// Réglages, À faire progresser et Choisir un mouvement.

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/catalogue/catalogue.dart';
import '../../data/models/focus.dart';
import '../../data/repositories/focus_repository.dart';
import '../../l10n/en.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import '../../utils/search.dart';

/// Un exercice du catalogue dans l'écran de choix, avec ses notes.
class FocusCandidate {
  const FocusCandidate({required this.exercise, required this.isChosen, required this.isInProgram});

  final CatalogueExercise exercise;

  /// Déjà à faire progresser.
  final bool isChosen;

  /// Porté par une séance type du programme en cours.
  final bool isInProgram;
}

/// Les exercices d'un muscle dans l'écran de choix, par rang.
class FocusCandidateGroup {
  const FocusCandidateGroup({required this.muscle, required this.candidates});
  final Muscle muscle;
  final List<FocusCandidate> candidates;
}

class FocusViewModel extends ChangeNotifier {
  FocusViewModel({required FocusRepository focusRepository, required Catalogue catalogue})
    : _repository = focusRepository,
      _exerciseCatalogue = catalogue {
    choose = Command1(_choose)..addListener(notifyListeners);
    remove = Command1(_remove)..addListener(notifyListeners);
    _subscription = focusRepository.watchFocus().listen((result) {
      _loading = false;
      switch (result) {
        case Ok(:final value):
          _overview = value;
          _failed = false;
        case Error():
          _failed = true;
      }
      notifyListeners();
    });
  }

  final FocusRepository _repository;
  final Catalogue _exerciseCatalogue;
  late final StreamSubscription<Result<FocusOverview>> _subscription;

  bool _loading = true;
  bool _failed = false;
  FocusOverview _overview = FocusOverview.empty;
  String _query = '';
  String? _confirmation;
  String? _message;

  bool get loading => _loading;
  bool get failed => _failed;

  /// Les mouvements à faire progresser, du plus ancien choix au plus récent.
  List<FocusMovement> get movements => _overview.movements;
  int get count => movements.length;
  int get max => focusMax;

  /// Le mouvement qui sera retiré au prochain choix, à trois choisis (E03-REQ-16.1) ; null sinon.
  String? get leavingName => count >= focusMax ? movements.first.name : null;

  /// Ce qu'un choix ou un retrait vient de faire, à montrer une fois (SnackBar) ; null sinon.
  String? get confirmation => _confirmation;
  void clearConfirmation() => _confirmation = null;

  /// Message d'échec d'un choix ou d'un retrait, tiré de `en.dart` ; null sinon.
  String? get message => _message;

  /// Choisit l'exercice dont l'id est passé ; renvoie le nom de la séance type où il a été ajouté, ou null.
  late final Command1<String?, String> choose;

  /// Retire l'exercice dont l'id est passé.
  late final Command1<void, String> remove;

  Future<Result<String?>> _choose(String exerciseId) async {
    final result = await _repository.choose(exerciseId);
    final name = _exerciseCatalogue.byId(exerciseId)?.name ?? exerciseId;
    switch (result) {
      case Ok(value: final template):
        _message = null;
        _confirmation = template == null ? En.focusChosen(name) : En.focusAddedTo(name, template);
      case Error():
        _message = En.focusChooseError;
    }
    return result;
  }

  Future<Result<void>> _remove(String exerciseId) async {
    final result = await _repository.remove(exerciseId);
    switch (result) {
      case Ok():
        _message = null;
        _confirmation = En.focusRemoved(_exerciseCatalogue.byId(exerciseId)?.name ?? exerciseId);
      case Error():
        _message = En.focusRemoveError;
    }
    return result;
  }

  // ——— Choisir un mouvement

  String get query => _query;

  void search(String query) {
    if (query == _query) return;
    _query = query;
    notifyListeners();
  }

  /// Le catalogue qui répond à la recherche, par muscle puis par rang, avec les notes « déjà choisi » et
  /// « au programme ».
  List<FocusCandidateGroup> get candidates {
    final byMuscle = <Muscle, List<FocusCandidate>>{};
    for (final e in _exerciseCatalogue.exercises) {
      if (!matchesSearch(e.name, _query)) continue;
      byMuscle
          .putIfAbsent(e.muscle, () => [])
          .add(
            FocusCandidate(
              exercise: e,
              isChosen: _overview.isFocus(e.id),
              isInProgram: _overview.programExerciseIds.contains(e.id),
            ),
          );
    }
    return [
      for (final muscle in Muscle.values)
        if (byMuscle[muscle] case final list?)
          FocusCandidateGroup(
            muscle: muscle,
            candidates: list..sort((a, b) => a.exercise.rank.compareTo(b.exercise.rank)),
          ),
    ];
  }

  @override
  void dispose() {
    _subscription.cancel();
    choose.removeListener(notifyListeners);
    remove.removeListener(notifyListeners);
    super.dispose();
  }
}
