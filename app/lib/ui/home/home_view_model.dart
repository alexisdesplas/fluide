// Accueil : les séances types du programme en cours, relues à chaque changement de la base,
// la séance en cours s'il y en a une, et le lancement d'une séance type (E02-REQ-01). La séance type qui comble le
// plus de retard dans la semaine vient en tête, avec sa raison (E04-REQ-06, 07).

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/week_overview.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/week_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../l10n/fr.dart';
import '../../utils/command.dart';
import '../../utils/clock.dart';
import '../../utils/result.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required ProgramRepository programRepository,
    required this._settingsRepository,
    required WorkoutRepository workoutRepository,
    required this._weekRepository,
    required RestAlarm restAlarm,
    Now? now,
  }) : _now = now ?? DateTime.now,
       _workoutRepository = workoutRepository,
       _alarm = restAlarm {
    launch = Command1(_launch)..addListener(notifyListeners);
    _recorded = _recordWeeks();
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
      _workoutRead = true;
      _workoutKnown = result is Ok<CurrentWorkout?>;
      if (result case Ok(:final value)) _activeWorkout = value;
      notifyListeners();
    });
    _weekSubscription = _weekRepository.watch().listen(_showWeek);
  }

  final SettingsRepository _settingsRepository;
  final WeekRepository _weekRepository;
  final Now _now;
  final WorkoutRepository _workoutRepository;
  final RestAlarm _alarm;
  late final StreamSubscription<Result<ProgramOverview?>> _subscription;
  late final StreamSubscription<Result<CurrentWorkout?>> _workoutSubscription;
  late final StreamSubscription<Result<WeekOverview>> _weekSubscription;
  late final Future<Result<void>> _recorded;
  bool _disposed = false;

  /// Semaines enregistrées jusqu'à aujourd'hui : leurs séances prévues, puis leur mesure.
  Future<Result<void>> get weeksRecorded => _recorded;

  /// À chaque ouverture : les semaines sans séances prévues sont complétées avec Ta semaine (E01-REQ-24.1), puis
  /// mesurées (E04-REQ-19). Un échec ici ne gêne pas l'accueil ; la prochaine ouverture rattrape ce qui manque.
  Future<Result<void>> _recordWeeks() async {
    final planned = await _settingsRepository.recordPlannedWeeks(_now());
    return planned is Error<void> ? planned : _weekRepository.recordMeasures();
  }

  /// L'app revient au premier plan, peut-être un autre jour : la semaine et la séance proposée sont relues à la date
  /// du moment, sans attendre un changement de la base.
  Future<void> refresh() async {
    await _recordWeeks();
    final week = await _weekRepository.load();
    if (!_disposed) _showWeek(week);
  }

  /// Semaine illisible : l'accueil garde ses séances types, sans proposition.
  void _showWeek(Result<WeekOverview> result) {
    _weekRead = true;
    _week = result is Ok<WeekOverview> ? result.value : null;
    notifyListeners();
  }

  bool _loading = true;
  bool _failed = false;
  bool _weekRead = false;
  bool _workoutRead = false;
  bool _workoutKnown = false;
  ProgramOverview? _program;
  CurrentWorkout? _activeWorkout;
  WeekOverview? _week;
  String? _message;

  /// La semaine et la séance en cours sont attendues aussi : une séance n'est jamais proposée pendant une autre, et rien
  /// ne se déplace sous le doigt.
  bool get loading => _loading || (_program != null && !(_weekRead && _workoutRead));
  bool get failed => _failed;

  /// Programme en cours ; null tant que rien n'a été importé.
  ProgramOverview? get program => _program;

  /// Séance en cours, à reprendre ; null sinon.
  CurrentWorkout? get activeWorkout => _activeWorkout;

  /// La séance type qui comble le plus de retard (E04-REQ-06) ; null pendant une séance, tant qu'on ne sait pas s'il y
  /// en a une, ou sans séance à proposer.
  TemplateOverview? get proposedTemplate {
    final id = _week?.proposal?.templateId;
    if (id == null || !_workoutKnown || _activeWorkout != null) return null;
    return _program?.templates.where((t) => t.id == id).firstOrNull;
  }

  /// Les séances types à montrer sous la proposition : toutes les autres, qui se lancent aussi.
  List<TemplateOverview> get otherTemplates {
    final proposed = proposedTemplate;
    return [
      for (final t in _program?.templates ?? const <TemplateOverview>[])
        if (t.id != proposed?.id) t,
    ];
  }

  /// Les muscles en retard que la séance proposée travaille, le plus en retard d'abord (E04-REQ-07).
  List<MuscleGap> get lateMuscles => _week?.proposal?.lateMuscles ?? const [];

  /// Une séance est déjà faite aujourd'hui : la proposée est la prochaine.
  bool get isDoneToday => _week?.isDoneToday ?? false;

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
    _disposed = true;
    _subscription.cancel();
    _workoutSubscription.cancel();
    _weekSubscription.cancel();
    launch.removeListener(notifyListeners);
    super.dispose();
  }
}
