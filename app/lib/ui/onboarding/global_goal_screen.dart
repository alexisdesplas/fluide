// Objectif global : perte de poids ou prise de volume (E01-REQ-02.1). « Continuer » s'active après un choix.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_view_model.dart';

class GlobalGoalScreen extends StatelessWidget {
  const GlobalGoalScreen({super.key, required this.viewModel});
  final OnboardingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => OnboardingScaffold(
        title: Fr.globalGoalTitle,
        intro: viewModel.profileOnly ? Fr.profileAfterImport : Fr.globalGoalIntro,
        actions: [
          FilledButton(
            onPressed: viewModel.goal == null
                ? null
                : () => context.push(viewModel.profileOnly ? Routes.profilePhysique : Routes.onboardingPhysique),
            child: const Text(Fr.continueButton),
          ),
        ],
        children: [
          RadioGroup<GlobalGoal>(
            groupValue: viewModel.goal,
            onChanged: viewModel.selectGoal,
            child: Column(
              children: [
                for (final g in GlobalGoal.values)
                  RadioListTile<GlobalGoal>(
                    value: g,
                    title: Text(Fr.globalGoalName(g)),
                    subtitle: Text(Fr.globalGoalDescription(g)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
