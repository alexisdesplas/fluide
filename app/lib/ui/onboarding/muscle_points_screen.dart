// Points forts et faibles (E01-REQ-04) : un muscle déjà choisi d'un côté ne peut pas l'être de l'autre.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/fr.dart';
import 'onboarding_paths.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_view_model.dart';

class MusclePointsScreen extends StatelessWidget {
  const MusclePointsScreen({super.key, required this.viewModel});
  final OnboardingViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => OnboardingScaffold(
        title: Fr.pointsTitle,
        intro: Fr.pointsIntro,
        actions: [
          FilledButton(
            onPressed: () => context.push(viewModel.mode.paths.muscleGoals),
            child: const Text(Fr.continueButton),
          ),
        ],
        children: [
          Text(Fr.strongPoints, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _MuscleChips(
            key: const ValueKey('strong'),
            selected: viewModel.strong,
            enabled: viewModel.canBeStrong,
            onToggle: viewModel.toggleStrong,
          ),
          const SizedBox(height: 24),
          Text(Fr.weakPoints, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _MuscleChips(
            key: const ValueKey('weak'),
            selected: viewModel.weak,
            enabled: viewModel.canBeWeak,
            onToggle: viewModel.toggleWeak,
          ),
          const SizedBox(height: 16),
          Text(Fr.pointTakenHint, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _MuscleChips extends StatelessWidget {
  const _MuscleChips({super.key, required this.selected, required this.enabled, required this.onToggle});
  final Set<Muscle> selected;
  final bool Function(Muscle) enabled;
  final void Function(Muscle) onToggle;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final m in Muscle.tracked)
        FilterChip(
          label: Text(Fr.muscleName(m)),
          selected: selected.contains(m),
          onSelected: enabled(m) ? (_) => onToggle(m) : null,
        ),
    ],
  );
}
