// L'écran « ce qui change » (E05-REQ-06.2, 18, 24) : la séance type adaptée au dernier lieu choisi, et son lancement.
// L'adaptation est calculée à l'ouverture ; « Start » lance exactement celle qui est montrée.

import 'package:flutter/foundation.dart';

import '../../data/models/place_adaptation.dart';
import '../../data/repositories/explanation_repository.dart';
import '../../data/repositories/place_adaptation_repository.dart';
import '../../data/repositories/places_repository.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../l10n/en.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import 'start_workout.dart';

class SessionChangesViewModel extends ChangeNotifier {
  SessionChangesViewModel({
    required this.templateId,
    required this._programRepository,
    required this._placesRepository,
    required this._adaptationRepository,
    required this._workoutRepository,
    required this._explanationRepository,
    required this._restAlarm,
  }) {
    launch = Command0(_launch)..addListener(notifyListeners);
    _load();
  }

  final String templateId;
  final ProgramRepository _programRepository;
  final PlacesRepository _placesRepository;
  final PlaceAdaptationRepository _adaptationRepository;
  final WorkoutRepository _workoutRepository;
  final ExplanationRepository _explanationRepository;
  final RestAlarm _restAlarm;

  bool _disposed = false;
  bool _loading = true;
  bool _explanationSeen = true;
  bool _explanationMarked = false;
  PlaceAdaptation? _adaptation;
  String? _message;

  bool get loading => _loading;

  /// La séance adaptée ; null si elle n'a pas pu être calculée ([message] le dit).
  PlaceAdaptation? get adaptation => _adaptation;

  /// Montrer la phrase d'explication : la première fois seulement (E05-REQ-24.1).
  bool get showExplanation => !_explanationSeen;

  /// Message d'échec du calcul ou du lancement, tiré de `en.dart`.
  String? get message => _message;

  void clearMessage() {
    _message = null;
    notifyListeners();
  }

  Future<void> _load() async {
    final adapted = await _adapt();
    final seen = await _explanationRepository.isSeen(Explanation.placeAdaptation);
    if (_disposed) return;
    switch (adapted) {
      case Ok(value: final adaptation) when adaptation.isNothingFeasible:
        _message = En.nothingFeasible(adaptation.planned.name, adaptation.place);
      case Ok(:final value):
        _adaptation = value;
      case Error():
        _message = En.adaptationError;
    }
    // Illisible : pas de phrase.
    _explanationSeen = seen is Ok<bool> ? seen.value : true;
    _loading = false;
    notifyListeners();
  }

  Future<Result<PlaceAdaptation>> _adapt() async {
    final place = await _placesRepository.loadChosen();
    final program = await _programRepository.loadActiveProgram();
    switch ((place, program)) {
      case (Error(:final error), _) || (_, Error(:final error)):
        return Result.error(error);
      case (Ok(value: final place), Ok(value: final program)):
        final template = program?.templates.where((t) => t.id == templateId).firstOrNull;
        if (template == null) return Result.error(StateError('Séance type absente : $templateId'));
        return _adaptationRepository.adapt(template, place);
    }
  }

  /// La phrase vient de s'afficher : elle reste jusqu'à ce qu'on quitte l'écran, et ne revient plus.
  Future<void> explanationShown() async {
    if (_explanationMarked) return;
    _explanationMarked = true;
    await _explanationRepository.markSeen(Explanation.placeAdaptation);
  }

  /// Lance la copie adaptée ; renvoie l'id de la Séance créée.
  late final Command0<String> launch;

  Future<Result<String>> _launch() async {
    final adaptation = _adaptation!;
    final result = await launchTemplate(
      _workoutRepository,
      _restAlarm,
      templateId,
      adapted: adaptation.adapted,
      place: adaptation.place,
    );
    _message = launchMessageOf(result);
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    launch.removeListener(notifyListeners);
    super.dispose();
  }
}
