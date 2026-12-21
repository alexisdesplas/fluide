// Accueil : les séances types du programme en cours, relues à chaque changement de la base,
// la séance en cours s'il y en a une, et le lancement d'une séance type (E02-REQ-01).

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../l10n/fr.dart';
import '../../utils/clock.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required ProgramRepository programRepository,
    required WorkoutRepository workoutRepository,
    required RestAlarm restAlarm,
    required SettingsRepository settingsRepository,
    Clock clock = systemClock,
  }) : _workoutRepository = workoutRepository,
       _alarm = restAlarm {
    launch = Command1(_launch)..addListener(notifyListeners);
    // À chaque ouverture : les semaines sans séances prévues sont complétées avec Ta semaine (E01-REQ-24.1).
    // Un échec ici ne gêne pas l'accueil ; la prochaine ouverture rattrape les semaines manquantes.
    _recorded = settingsRepository.recordPlannedWeeks(clock());
    _subscription = programRepository.watchActiveProgram().listen((result) {
      _loading = false;
      switch (result) {
        case Ok(:final value):
          _program = value;
          _failed = false;
        case Error():
          _failed = true;
      }
      notifyListeners();
    });
    _workoutSubscription = workoutRepository.watchActive().listen((result) {
      if (result case Ok(:final value)) {
        _activeWorkout = value;
        notifyListeners();
      }
    });
  }

  final WorkoutRepository _workoutRepository;
  final RestAlarm _alarm;
  late final StreamSubscription<Result<ProgramOverview?>> _subscription;
  late final StreamSubscription<Result<CurrentWorkout?>> _workoutSubscription;
  late final Future<Result<void>> _recorded;

  /// Séances prévues enregistrées pour les semaines jusqu'à aujourd'hui.
  Future<Result<void>> get plannedWeeksRecorded => _recorded;

  bool _loading = true;
  bool _failed = false;
  ProgramOverview? _program;
  CurrentWorkout? _activeWorkout;
  String? _message;

  bool get loading => _loading;
  bool get failed => _failed;

  /// Programme en cours ; null tant que rien n'a été importé.
  ProgramOverview? get program => _program;

  /// Séance en cours, à reprendre ; null sinon.
  CurrentWorkout? get activeWorkout => _activeWorkout;

  /// Message d'échec du lancement, tiré de `fr.dart`.
  String? get message => _message;

  /// Lance la séance type dont l'id est passé ; renvoie l'id de la Séance créée.
  late final Command1<String, String> launch;

  Future<Result<String>> _launch(String templateId) async {
    final result = await _workoutRepository.launch(templateId);
    switch (result) {
      case Ok():
        _message = null;
        // Sur le geste qui lance la séance : le bip de fin de repos a besoin des notifications (E02-REQ-11).
        await _alarm.requestPermission();
      case Error(:final error):
        _message = error is WorkoutException && error.failure == WorkoutFailure.emptyTemplate
            ? Fr.launchEmptyTemplate
            : Fr.launchError;
    }
    return result;
  }

  @override
  void dispose() {
    _subscription.cancel();
    _workoutSubscription.cancel();
    launch.removeListener(notifyListeners);
    super.dispose();
  }
}
