// « Change » (E02-REQ-51) : les séances types autres que celle proposée sur Aujourd'hui (toutes sans proposition),
// relues à chaque changement de la base, chacune avec « Start », et le mode « Edit » où un exercice se touche pour être
// changé (E02-REQ-51.2, 76). « Start » suit le lieu choisi sur Aujourd'hui (E05-REQ-06).

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart' show PlaceKind;
import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/week_overview.dart';
import '../../data/repositories/place_adaptation_repository.dart';
import '../../data/repositories/places_repository.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/week_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import 'start_workout.dart';

class ChangeViewModel extends ChangeNotifier {
  ChangeViewModel({
    required ProgramRepository programRepository,
    required WeekRepository weekRepository,
    required this._workoutRepository,
    required this._placesRepository,
    required this._adaptationRepository,
    required RestAlarm restAlarm,
  }) : _alarm = restAlarm {
    launch = Command1(_launch)..addListener(notifyListeners);
    _programSubscription = programRepository.watchActiveProgram().listen((result) {
      _programRead = true;
      switch (result) {
        case Ok(:final value):
          _program = value;
          _failed = false;
        case Error():
          _failed = true;
      }
      notifyListeners();
    });
    _weekSubscription = weekRepository.watch().listen((result) {
      _weekRead = true;
      // Semaine illisible : aucune proposition, toutes les séances types sont là.
      final week = result is Ok<WeekOverview> ? result.value : null;
      _proposedId = week?.proposal?.templateId;
      _isDeload = week?.isDeload ?? false;
      notifyListeners();
    });
  }

  final WorkoutRepository _workoutRepository;
  final PlacesRepository _placesRepository;
  final PlaceAdaptationRepository _adaptationRepository;
  final RestAlarm _alarm;
  late final StreamSubscription<Result<ProgramOverview?>> _programSubscription;
  late final StreamSubscription<Result<WeekOverview>> _weekSubscription;

  bool _programRead = false;
  bool _weekRead = false;
  bool _failed = false;
  bool _editing = false;
  ProgramOverview? _program;
  String? _proposedId;
  bool _isDeload = false;
  String? _message;

  bool get loading => !_programRead || !_weekRead;
  bool get failed => _failed;

  /// La séance type proposée sur Aujourd'hui ; null sans proposition.
  TemplateOverview? get proposed => _program?.templates.where((t) => t.id == _proposedId).firstOrNull;

  /// Les séances types à lancer à la place de la proposée, dans l'ordre du programme ; pendant un deload, avec les
  /// séries que le lancement copiera (E06-REQ-04).
  List<TemplateOverview> get templates => [
    for (final t in _program?.templates ?? const <TemplateOverview>[])
      if (t.id != proposed?.id) _isDeload ? t.inDeload() : t,
  ];

  /// Mode « Edit » : les exercices se touchent pour être changés.
  bool get editing => _editing;

  void toggleEditing() {
    _editing = !_editing;
    notifyListeners();
  }

  /// Message d'échec du lancement, tiré de `en.dart`.
  String? get message => _message;

  void clearMessage() {
    _message = null;
    notifyListeners();
  }

  /// Lance une séance type au lieu du jour, ou dit que ses changements sont à voir avant.
  late final Command1<StartOutcome, TemplateOverview> launch;

  Future<Result<StartOutcome>> _launch(TemplateOverview template) async {
    // Lieux illisibles : comme à la salle, Aujourd'hui l'a dit.
    final place = await _placesRepository.loadChosen();
    final result = await startWorkout(
      adaptations: _adaptationRepository,
      workouts: _workoutRepository,
      alarm: _alarm,
      template: template,
      place: place is Ok<PlaceKind> ? place.value : PlaceKind.gym,
    );
    _message = launchMessageOf(result);
    return result;
  }

  @override
  void dispose() {
    _programSubscription.cancel();
    _weekSubscription.cancel();
    launch.removeListener(notifyListeners);
    super.dispose();
  }
}
