// Ta semaine : séances par semaine (2 à 6) et temps par séance (30 à 90 min), en steppers bornés (E01-REQ-01.2, 01.3).
// Première page d'une regénération : elle attend les réglages en base avant de les montrer (E01-REQ-14.1).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import 'onboarding_paths.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_view_model.dart';

class WeekScreen extends StatelessWidget {
  const WeekScreen({super.key, required this.viewModel});
  final OnboardingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) {
        if (viewModel.load.error) {
          return OnboardingScaffold(
            title: En.weekTitle,
            actions: const [],
            children: const [OnboardingError(message: En.regenerateLoadError)],
          );
        }
        if (viewModel.loading) {
          // Dans la mise en page du parcours : son bouton retour permet de quitter pendant la lecture.
          return const OnboardingScaffold(
            title: En.weekTitle,
            actions: [],
            children: [Center(child: CircularProgressIndicator())],
          );
        }
        return _form(context);
      },
    );
  }

  Widget _form(BuildContext context) => OnboardingScaffold(
    title: En.weekTitle,
    intro: viewModel.regenerating ? En.regenerateWeekIntro : En.weekIntro,
    actions: [
      FilledButton(onPressed: () => context.push(viewModel.mode.paths.goal), child: const Text(En.continueButton)),
    ],
    children: [
      ValueStepper(
        label: En.sessionsPerWeekLabel,
        value: En.sessionsValue(viewModel.sessionsPerWeek),
        decreaseLabel: En.fewerSessions,
        increaseLabel: En.moreSessions,
        onDecrease: viewModel.canRemoveSession ? viewModel.removeSession : null,
        onIncrease: viewModel.canAddSession ? viewModel.addSession : null,
      ),
      const SizedBox(height: 16),
      ValueStepper(
        label: En.minutesPerSessionLabel,
        hint: En.minutesPerSessionHint,
        value: En.minutesValue(viewModel.minutesPerSession),
        decreaseLabel: En.lessTime,
        increaseLabel: En.moreTime,
        onDecrease: viewModel.canRemoveTime ? viewModel.removeTime : null,
        onIncrease: viewModel.canAddTime ? viewModel.addTime : null,
      ),
    ],
  );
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
