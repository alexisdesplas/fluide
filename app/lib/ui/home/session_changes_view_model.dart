// « Ce qui change » (E04-REQ-13 à 16) : la séance prévue face à sa version adaptée à la semaine, celle qui est montrée,
// et son lancement. Rien n'est créé avant « Start ».

import 'package:fluide_engine/fluide_engine.dart' show ExerciseFormat;
import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/session_plan.dart';
import '../../data/repositories/session_plan_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../l10n/en.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import 'session_start.dart';

enum SessionVersion { suggested, asPlanned }

class SessionChangesViewModel extends ChangeNotifier {
  SessionChangesViewModel({
    required this.templateId,
    required this._sessionPlanRepository,
    required this._workoutRepository,
    required RestAlarm restAlarm,
  }) : _alarm = restAlarm {
    load = Command0(_load)..addListener(notifyListeners);
    launch = Command0(_launch)..addListener(notifyListeners);
    load.execute();
  }

  final String templateId;
  final SessionPlanRepository _sessionPlanRepository;
  final WorkoutRepository _workoutRepository;
  final RestAlarm _alarm;

  SessionPlan? _plan;
  bool _failed = false;
  SessionVersion _version = SessionVersion.suggested;
  String? _message;

  /// Compare la séance à la semaine ; « Try again » le refait, et le retour dans l'app aussi : la semaine ou le deload ont
  /// pu changer depuis.
  late final Command0<SessionPlan> load;

  /// Lance la version montrée ; telle que prévue si l'adaptation n'a pas pu être calculée. Renvoie l'id de la Séance.
  late final Command0<String> launch;

  /// null tant que le calcul n'a pas réussi.
  SessionPlan? get plan => _plan;

  /// Le calcul a échoué (maquette 8.7).
  bool get failed => _failed;
  bool get busy => load.running || launch.running;

  /// Deux versions à comparer ; sans adaptation, la séance est montrée telle quelle.
  bool get hasSuggestion => _plan?.adapted != null;

  /// La version montrée, que « Start » lance (E04-REQ-15.1, 16.1).
  SessionVersion get version => hasSuggestion ? _version : SessionVersion.asPlanned;

  void show(SessionVersion version) {
    _version = version;
    notifyListeners();
  }

  bool _keep = false;

  /// « Keep… in Upper » (E07-REQ-28.1, 31.2) : seulement sur Suggested, quand un format est proposé ; décochée à
  /// l'ouverture.
  bool get canKeep => version == SessionVersion.suggested && _plan?.format != null;
  bool get keep => canKeep && _keep;

  void setKeep(bool keep) {
    _keep = keep;
    notifyListeners();
  }

  /// La version montrée, avec les séries que « Start » copiera ; null tant que le calcul n'a pas réussi.
  TemplateOverview? get shown => switch (_plan) {
    final plan? => plan.asLaunched(version == SessionVersion.suggested ? plan.adapted! : plan.planned),
    null => null,
  };

  /// Message d'échec du lancement, tiré de `en.dart`.
  String? get message => _message;

  void clearMessage() {
    _message = null;
    notifyListeners();
  }

  Future<Result<SessionPlan>> _load() async {
    final result = await _sessionPlanRepository.load(templateId);
    // L'erreur reste en vue pendant un nouvel essai. Une adaptation d'avant l'échec n'est plus sûre : elle s'efface.
    _failed = result is Error<SessionPlan>;
    _plan = switch (result) {
      Ok(:final value) => value,
      Error() => null,
    };
    return result;
  }

  Future<Result<String>> _launch() async {
    // La semaine ou le deload ont pu changer écran allumé, à minuit : la séance montrée est refaite juste avant d'être
    // copiée. Si elle n'est plus la même, la nouvelle s'affiche et rien n'est créé.
    if (_setsShown() case final before?) {
      _message = null;
      final result = await _load();
      if (result is Error<SessionPlan>) return Result.error(result.error);
      if (!listEquals(before, _setsShown())) {
        _message = En.planChanged;
        return Result.error(StateError('séance changée depuis son affichage'));
      }
    }
    final adapted = version == SessionVersion.suggested ? _plan?.adapted : null;
    final result = await launchTemplate(
      _workoutRepository,
      _alarm,
      templateId,
      adapted: adapted,
      keep: keep ? _plan?.format?.proposal : null,
    );
    _message = launchMessageOf(result);
    return result;
  }

  /// Les séries que « Start » copierait, dans l'ordre, avec leur format et leur groupe ; null sans séance montrée.
  List<(String?, int, int?, ExerciseFormat, String?)>? _setsShown() => switch (shown) {
    final shown? => [for (final i in shown.items) (i.id, i.plannedSets, i.timeSeconds, i.format, i.groupKey)],
    null => null,
  };

  @override
  void dispose() {
    load.removeListener(notifyListeners);
    launch.removeListener(notifyListeners);
    super.dispose();
  }
}
