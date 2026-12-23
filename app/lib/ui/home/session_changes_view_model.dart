// « Ce qui change » (E04-REQ-13 à 16, E05-REQ-06.2, 18, 24) : la séance prévue face à sa version adaptée à la semaine,
// toutes deux au lieu du jour, celle qui est montrée, et son lancement. Rien n'est créé avant « Start ».

import 'package:fluide_engine/fluide_engine.dart' show ExerciseFormat, FormatReason, PlaceKind;
import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/session_plan.dart';
import '../../data/repositories/explanation_repository.dart';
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
    required this._explanationRepository,
    required RestAlarm restAlarm,
  }) : _alarm = restAlarm {
    load = Command0(_load)..addListener(notifyListeners);
    launch = Command0(_launch)..addListener(notifyListeners);
    load.execute();
    _readExplanation();
  }

  final String templateId;
  final SessionPlanRepository _sessionPlanRepository;
  final WorkoutRepository _workoutRepository;
  final ExplanationRepository _explanationRepository;
  final RestAlarm _alarm;

  SessionPlan? _plan;
  bool _failed = false;
  SessionVersion _version = SessionVersion.suggested;
  String? _message;
  bool _disposed = false;
  bool _explanationSeen = true;
  bool _explanationMarked = false;

  /// Compare la séance à la semaine et au lieu ; « Try again » le refait, et le retour dans l'app aussi : la semaine ou
  /// le deload ont pu changer depuis.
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
  /// l'ouverture. Jamais pour le format de la maison (INV-1) : la maison le propose à chaque fois.
  bool get canKeep =>
      version == SessionVersion.suggested && _plan?.format != null && _plan!.format!.reason != FormatReason.home;
  bool get keep => canKeep && _keep;

  void setKeep(bool keep) {
    _keep = keep;
    notifyListeners();
  }

  /// Le lieu change la version montrée. Sans adaptation à la semaine, la suggérée est au lieu comme la prévue.
  bool get isChangedByPlace => switch (_plan) {
    final plan? =>
      (version == SessionVersion.suggested ? plan.adaptedAtPlace ?? plan.plannedAtPlace : plan.plannedAtPlace)
          .isChanged,
    null => false,
  };

  /// Montrer la phrase qui explique le lieu : la première fois qu'il change une séance (E05-REQ-24.1).
  bool get showExplanation => isChangedByPlace && !_explanationSeen;

  /// Illisible : pas de phrase.
  Future<void> _readExplanation() async {
    final seen = await _explanationRepository.isSeen(Explanation.placeAdaptation);
    if (_disposed) return;
    _explanationSeen = seen is Ok<bool> ? seen.value : true;
    notifyListeners();
  }

  /// La phrase vient de s'afficher : elle reste jusqu'à ce qu'on quitte l'écran, et ne revient plus.
  Future<void> explanationShown() async {
    if (_explanationMarked) return;
    _explanationMarked = true;
    await _explanationRepository.markSeen(Explanation.placeAdaptation);
  }

  /// La version montrée, avec les séries que « Start » copiera ; null tant que le calcul n'a pas réussi.
  TemplateOverview? get shown => switch (_plan) {
    final plan? => plan.asLaunched(version == SessionVersion.suggested ? plan.adapted! : plan.asPlanned),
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
    // Le lieu a pu être redécrit depuis « Start » : plus rien à lancer (E05-REQ-13).
    if (_plan case final plan? when plan.isNothingFeasible) {
      _message = En.nothingFeasible(plan.planned.name, plan.place);
    }
    return result;
  }

  Future<Result<String>> _launch() async {
    // La semaine ou le deload ont pu changer écran allumé, à minuit : la séance montrée est refaite juste avant d'être
    // copiée. Si elle n'est plus la même, la nouvelle s'affiche et rien n'est créé.
    if (_copyShown() case final before?) {
      _message = null;
      final result = await _load();
      if (result is Error<SessionPlan>) return Result.error(result.error);
      if (!listEquals(before, _copyShown())) {
        // Plus rien à lancer au lieu : ce message-là reste.
        _message ??= En.planChanged;
        return Result.error(StateError('séance changée depuis son affichage'));
      }
    }
    final plan = _plan;
    final result = await launchTemplate(
      _workoutRepository,
      _alarm,
      templateId,
      // Telle que prévue et sans rien que le lieu change : la séance type elle-même.
      adapted: switch (version) {
        SessionVersion.suggested => plan?.adapted,
        SessionVersion.asPlanned => plan?.plannedAtPlace.isChanged ?? false ? plan!.asPlanned : null,
      },
      place: plan?.place ?? await _sessionPlanRepository.placeOfTheDay(),
      keep: keep ? plan?.format?.proposal : null,
    );
    _message = launchMessageOf(result);
    return result;
  }

  /// Ce que « Start » copierait, dans l'ordre : l'exercice, ses séries, sa charge, son format et son groupe, et le lieu ;
  /// null sans séance montrée.
  List<(PlaceKind, String?, String?, int, int?, double?, ExerciseFormat, String?)>? _copyShown() =>
      switch ((_plan, shown)) {
        (final plan?, final shown?) => [
          for (final i in shown.items)
            (plan.place, i.id, i.exerciseId, i.plannedSets, i.timeSeconds, i.referenceWeightKg, i.format, i.groupKey),
        ],
        _ => null,
      };

  @override
  void dispose() {
    _disposed = true;
    load.removeListener(notifyListeners);
    launch.removeListener(notifyListeners);
    super.dispose();
  }
}
