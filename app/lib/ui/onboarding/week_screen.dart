// Ta semaine : séances par semaine (2 à 6) et temps par séance (30 à 90 min), en steppers bornés (E01-REQ-01.2, 01.3).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_view_model.dart';

class WeekScreen extends StatelessWidget {
  const WeekScreen({super.key, required this.viewModel});
  final OnboardingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => OnboardingScaffold(
        title: Fr.weekTitle,
        intro: Fr.weekIntro,
        actions: [
          FilledButton(onPressed: () => context.push(Routes.onboardingGoal), child: const Text(Fr.continueButton)),
        ],
        children: [
          ValueStepper(
            label: Fr.sessionsPerWeekLabel,
            value: Fr.sessionsValue(viewModel.sessionsPerWeek),
            decreaseLabel: Fr.fewerSessions,
            increaseLabel: Fr.moreSessions,
            onDecrease: viewModel.canRemoveSession ? viewModel.removeSession : null,
            onIncrease: viewModel.canAddSession ? viewModel.addSession : null,
          ),
          const SizedBox(height: 16),
          ValueStepper(
            label: Fr.minutesPerSessionLabel,
            hint: Fr.minutesPerSessionHint,
            value: Fr.minutesValue(viewModel.minutesPerSession),
            decreaseLabel: Fr.lessTime,
            increaseLabel: Fr.moreTime,
            onDecrease: viewModel.canRemoveTime ? viewModel.removeTime : null,
            onIncrease: viewModel.canAddTime ? viewModel.addTime : null,
          ),
        ],
      ),
    );
  }
}

/// Valeur réglée par − et + ; un bouton nul est désactivé (borne atteinte).
class ValueStepper extends StatelessWidget {
  const ValueStepper({
    super.key,
    required this.label,
    this.hint,
    required this.value,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final String? hint;
  final String value;
  final String decreaseLabel;
  final String increaseLabel;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.titleMedium),
              if (hint case final hint?) Text(hint, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        IconButton.outlined(tooltip: decreaseLabel, onPressed: onDecrease, icon: const Icon(Icons.remove)),
        SizedBox(
          width: 96,
          child: Semantics(
            liveRegion: true,
            child: Text(value, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
          ),
        ),
        IconButton.outlined(tooltip: increaseLabel, onPressed: onIncrease, icon: const Icon(Icons.add)),
      ],
    );
  }
}
