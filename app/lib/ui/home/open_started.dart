// Où l'on va après « Start », depuis Aujourd'hui ou « Change » : la séance, ou d'abord ce que le lieu change.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../utils/result.dart';
import 'start_workout.dart';

/// En échec, rien : l'écran montre le message.
void openStarted(BuildContext context, Result<StartOutcome>? result, {bool fromChange = false}) {
  switch (result) {
    case Ok(value: WorkoutStarted()):
      context.go(Routes.workout);
    case Ok(value: ChangesToReview(:final templateId)):
      context.push(Routes.sessionChanges(templateId, fromChange: fromChange));
    case Error() || null:
  }
}
