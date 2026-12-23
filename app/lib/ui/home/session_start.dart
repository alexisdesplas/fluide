// Lancer une séance type, depuis Aujourd'hui et depuis « Change » : « Start » compare d'abord la séance à la semaine et
// au lieu du jour. Rien à adapter, elle part tout de suite ; sinon l'écran « ce qui change » s'ouvre (E04-REQ-13.1,
// E05-REQ-06). Un calcul impossible garde l'écran, avec « As planned » et « Try again » (maquette 8.7).

import 'package:fluide_engine/fluide_engine.dart' show FormatProposal, PlaceKind;
import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/session_plan.dart';
import '../../data/repositories/session_plan_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../l10n/en.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

/// Ce que « Start » a fait : la Séance est lancée, ou ses changements sont à montrer d'abord.
enum StartStep { launched, showChanges }

class SessionStarter extends ChangeNotifier {
  SessionStarter({required this._sessionPlanRepository, required this._workoutRepository, required RestAlarm restAlarm})
    : _alarm = restAlarm {
    start = Command1(_start)..addListener(notifyListeners);
    launch = Command1(_launch)..addListener(notifyListeners);
  }

  final SessionPlanRepository _sessionPlanRepository;
  final WorkoutRepository _workoutRepository;
  final RestAlarm _alarm;

  /// « Start » et « Try again » : compare la séance type dont l'id est passé à la semaine et au lieu, puis la lance ou
  /// laisse voir ce qui change.
  late final Command1<StartStep, String> start;

  /// Lance la séance type dont l'id est passé telle quelle (« As planned »), au lieu du jour ; renvoie l'id de la
  /// Séance créée.
  late final Command1<String, String> launch;

  bool get running => start.running || launch.running;

  String? _message;

  /// Message d'échec du lancement, tiré de `en.dart`.
  String? get message => _message;

  void clearMessage() {
    _message = null;
    notifyListeners();
  }

  String? _failedTemplateId;

  /// La séance type dont l'adaptation n'a pas pu être calculée ; null sinon.
  String? get failedTemplateId => _failedTemplateId;

  Future<Result<StartStep>> _start(String templateId) async {
    _message = null;
    final plan = await _sessionPlanRepository.load(templateId);
    switch (plan) {
      case Error(:final error):
        _failedTemplateId = templateId;
        return Result.error(error);
      case Ok(value: SessionPlan(isNothingFeasible: true, :final planned, :final place)):
        _failedTemplateId = null;
        _message = En.nothingFeasible(planned.name, place);
        return Result.error(StateError('rien de faisable au lieu du jour'));
      case Ok(value: SessionPlan(needsReview: true)):
        _failedTemplateId = null;
        return const Result.ok(StartStep.showChanges);
      case Ok(value: SessionPlan(:final place)):
        _failedTemplateId = null;
        return switch (await _launchAt(place, templateId)) {
          Ok() => const Result.ok(StartStep.launched),
          Error(:final error) => Result.error(error),
        };
    }
  }

  Future<Result<String>> _launch(String templateId) async =>
      _launchAt(await _sessionPlanRepository.placeOfTheDay(), templateId);

  Future<Result<String>> _launchAt(PlaceKind place, String templateId) async {
    final result = await launchTemplate(_workoutRepository, _alarm, templateId, place: place);
    _message = launchMessageOf(result);
    return result;
  }

  @override
  void dispose() {
    start.removeListener(notifyListeners);
    launch.removeListener(notifyListeners);
    super.dispose();
  }
}

/// Lance la séance type [templateId] (E02-REQ-01), telle quelle ou dans sa version [adapted] du jour, faite à [place],
/// en gardant le format [keep] dans la séance type si demandé (E07-REQ-28.1) ; sur le geste qui la lance, demande les
/// notifications dont le bip de fin de repos a besoin (E02-REQ-11).
Future<Result<String>> launchTemplate(
  WorkoutRepository repository,
  RestAlarm alarm,
  String templateId, {
  TemplateOverview? adapted,
  PlaceKind place = PlaceKind.gym,
  FormatProposal? keep,
}) async {
  final result = await repository.launch(templateId, adapted: adapted, place: place, keep: keep);
  if (result is Ok<String>) await alarm.requestPermission();
  return result;
}

/// Le message d'un lancement en échec, tiré de `en.dart` ; null s'il a réussi.
String? launchMessageOf(Result<String> result) => switch (result) {
  Ok() => null,
  Error(:final error) when error is WorkoutException && error.failure == WorkoutFailure.emptyTemplate =>
    En.launchEmptyTemplate,
  Error() => En.launchError,
};
