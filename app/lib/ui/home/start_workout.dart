// « Start », sur Aujourd'hui comme sur « Change » : un seul code (E05-REQ-06). L'adaptation au lieu est recalculée au
// moment du geste ; si rien ne change la séance démarre, sinon l'écran « ce qui change » passe avant.

import 'package:fluide_engine/fluide_engine.dart';

import '../../data/models/program_overview.dart';
import '../../data/repositories/place_adaptation_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../l10n/en.dart';
import '../../utils/result.dart';

/// Où mène « Start ».
sealed class StartOutcome {
  const StartOutcome();
}

/// La séance est lancée.
class WorkoutStarted extends StartOutcome {
  const WorkoutStarted(this.sessionId);
  final String sessionId;
}

/// Le lieu change la séance : à voir avant de la lancer (E05-REQ-06.2). Rien n'est écrit.
class ChangesToReview extends StartOutcome {
  const ChangesToReview(this.templateId);
  final String templateId;
}

/// Aucun exercice de la séance ne se fait au lieu (E05-REQ-13.1).
class NothingFeasible implements Exception {
  const NothingFeasible(this.templateName, this.place);
  final String templateName;
  final PlaceKind place;
}

/// La séance n'a pas pu être adaptée au lieu : rien n'est lancé.
class AdaptationFailed implements Exception {
  const AdaptationFailed(this.cause);
  final Object cause;
}

/// Lance [template] au lieu [place], ou dit qu'il y a des changements à voir avant.
Future<Result<StartOutcome>> startWorkout({
  required PlaceAdaptationRepository adaptations,
  required WorkoutRepository workouts,
  required RestAlarm alarm,
  required TemplateOverview template,
  required PlaceKind place,
}) async {
  switch (await adaptations.adapt(template, place)) {
    case Error(:final error):
      return Result.error(AdaptationFailed(error));
    case Ok(value: final adaptation) when adaptation.isNothingFeasible:
      return Result.error(NothingFeasible(template.name, place));
    case Ok(value: final adaptation) when adaptation.isChanged:
      return Result.ok(ChangesToReview(template.id));
    case Ok():
      return switch (await launchTemplate(workouts, alarm, template.id, place: place)) {
        Ok(:final value) => Result.ok(WorkoutStarted(value)),
        Error(:final error) => Result.error(error),
      };
  }
}

/// Lance la séance type [templateId] (E02-REQ-01), ou sa copie [adapted] à [place] ; sur le geste qui la lance, demande
/// les notifications dont le bip de fin de repos a besoin (E02-REQ-11).
Future<Result<String>> launchTemplate(
  WorkoutRepository repository,
  RestAlarm alarm,
  String templateId, {
  TemplateOverview? adapted,
  PlaceKind place = PlaceKind.gym,
}) async {
  final result = await repository.launch(templateId, adapted: adapted, place: place);
  if (result is Ok<String>) await alarm.requestPermission();
  return result;
}

/// Le message d'un lancement en échec, tiré de `en.dart` ; null s'il a réussi.
String? launchMessageOf(Result<Object?> result) => switch (result) {
  Ok() => null,
  Error(error: WorkoutException(failure: WorkoutFailure.emptyTemplate)) => En.launchEmptyTemplate,
  Error(error: NothingFeasible(:final templateName, :final place)) => En.nothingFeasible(templateName, place),
  Error(error: AdaptationFailed()) => En.adaptationError,
  Error() => En.launchError,
};
