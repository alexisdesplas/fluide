// Objectif par muscle (E01-REQ-05) : hypertrophie par défaut ; force ou endurance se choisissent dans une feuille.
// Chaque ligne rappelle le statut et la cible qui découlent des écrans précédents.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import 'onboarding_paths.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_view_model.dart';

class MuscleGoalsScreen extends StatelessWidget {
  const MuscleGoalsScreen({super.key, required this.viewModel});
  final OnboardingViewModel viewModel;

  Future<void> _pickGoal(BuildContext context, Muscle muscle) async {
    final goal = await showModalBottomSheet<TrainingGoal>(
      context: context,
      showDragHandle: true,
      builder: (_) => _GoalSheet(muscle: muscle, current: viewModel.muscleGoal(muscle)),
    );
    viewModel.selectMuscleGoal(muscle, goal);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final muscles = viewModel.muscles;
        return OnboardingScaffold(
          title: En.muscleGoalsTitle,
          intro: En.muscleGoalsIntro,
          actions: [
            FilledButton(
              onPressed: () {
                viewModel.propose();
                context.push(viewModel.mode.paths.program);
              },
              child: const Text(En.seeProgram),
            ),
          ],
          children: [
            for (final m in Muscle.tracked)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(En.muscleName(m)),
                subtitle: Text(En.muscleSetting(muscles[m]!.status, muscles[m]!.targetSets, muscles[m]!.goal)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pickGoal(context, m),
              ),
          ],
        );
      },
    );
  }
}

/// Choix rapide de l'objectif d'un muscle. Renvoie l'objectif choisi, ou null si la feuille est fermée.
class _GoalSheet extends StatelessWidget {
  const _GoalSheet({required this.muscle, required this.current});
  final Muscle muscle;
  final TrainingGoal current;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(En.muscleGoalSheetTitle(muscle), style: Theme.of(context).textTheme.titleLarge),
          ),
          RadioGroup<TrainingGoal>(
            groupValue: current,
            onChanged: (g) => Navigator.of(context).pop(g),
            child: Column(
              children: [
                for (final g in TrainingGoal.values)
                  RadioListTile<TrainingGoal>(
                    value: g,
                    title: Text(En.trainingGoalName(g)),
                    subtitle: Text(En.trainingGoalDescription(g)),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
