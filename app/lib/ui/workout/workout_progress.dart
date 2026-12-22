// L'avancement en haut de la Séance (E02-REQ-39) : un segment par exercice, et la ligne qui dit où on en est. Un circuit
// AMRAP compte pour un exercice ; les membres d'un superset sont en cours ensemble.

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart' show StepStage;

class WorkoutProgress {
  const WorkoutProgress({required this.stages, required this.label, this.position});

  final List<StepStage> stages;
  final String label;

  /// Rang de l'exercice à l'écran, de 1 à `stages.length` : les membres d'un superset sont des étapes à part, un
  /// circuit AMRAP n'en fait qu'une. null quand toutes les séries sont faites.
  final int? position;

  int get done => stages.where((s) => s == StepStage.done).length;

  /// [current] : l'exercice à l'écran ; null quand toutes les séries sont faites. [restedRound] : le tour de superset
  /// qui vient de finir, pendant son repos.
  factory WorkoutProgress.of(CurrentWorkout workout, WorkoutEntry? current, {int? restedRound}) {
    final steps = <List<WorkoutEntry>>[];
    for (final e in workout.entries) {
      final members = workout.amrapOf(e)?.members ?? [e];
      if (members.first.id == e.id) steps.add(members);
    }
    bool isDone(List<WorkoutEntry> step) {
      final lead = step.first;
      return lead.isTimed ? lead.sets.isNotEmpty && workout.clockEntryId != lead.id : lead.isComplete;
    }

    int stepOf(WorkoutEntry entry) => steps.indexWhere((step) => step.any((e) => e.id == entry.id));
    final superset = current == null ? null : workout.supersetOf(current);
    final group = {
      if (superset != null) ...[
        for (final m in superset.members) stepOf(m.entry),
      ] else if (current != null)
        stepOf(current),
    };
    final isGroupOpen = group.any((i) => !isDone(steps[i]));
    final stages = [
      for (final (i, step) in steps.indexed)
        isGroupOpen && group.contains(i)
            ? StepStage.current
            : isDone(step)
            ? StepStage.done
            : StepStage.upcoming,
    ];
    final total = steps.length, name = workout.name;
    final String label;
    if (current == null) {
      label = En.exercisesDone(name, stages.where((s) => s == StepStage.done).length, total);
    } else if (superset != null && restedRound != null) {
      label = En.roundRested(name, superset.members.length > 2, restedRound, superset.rounds);
    } else if (superset != null) {
      label = En.exercisesOf(name, group.first + 1, group.last + 1, total);
    } else {
      label = En.exerciseOf(name, group.first + 1, total);
    }
    final at = current == null ? -1 : stepOf(current);
    return WorkoutProgress(stages: stages, label: label, position: at < 0 ? null : at + 1);
  }
}
