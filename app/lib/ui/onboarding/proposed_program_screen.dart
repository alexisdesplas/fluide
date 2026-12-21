// Programme proposé (E01-REQ-09 à 12) : chaque séance type avec ses exercices, séries et reps ; les muscles descendus
// ou passés sous leur fourchette sont nommés ; « Valider » enregistre tout d'un bloc, « Refuser » revient à Ta semaine
// sans rien écrire.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import '../core/template_list.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_view_model.dart';

class ProposedProgramScreen extends StatelessWidget {
  const ProposedProgramScreen({super.key, required this.viewModel});
  final OnboardingViewModel viewModel;

  Future<void> _validate(BuildContext context) async {
    await viewModel.adopt.execute();
    if (viewModel.adopt.completed && context.mounted) context.go(Routes.home);
  }

  /// Retour à Ta semaine, première page du parcours : on dépile ses écrans, le même ViewModel garde les réglages
  /// et l'écran de bienvenue reste dessous.
  void _refuse(BuildContext context) {
    viewModel.refuse();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final adopt = viewModel.adopt;
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, adopt]),
      builder: (context, _) {
        final theme = Theme.of(context);
        // La proposition est créée avant d'arriver ici ; après un refus, l'écran qui s'en va n'en a plus.
        final program = viewModel.proposal;
        if (program == null) return Scaffold(appBar: AppBar(title: const Text(Fr.proposedTitle)));
        final below = program.belowRange;
        final lowered = [
          for (final m in program.lowered)
            if (!below.contains(m)) m,
        ];
        return OnboardingScaffold(
          title: Fr.proposedTitle,
          intro: Fr.proposedIntro,
          actions: [
            FilledButton(
              onPressed: adopt.running ? null : () => _validate(context),
              child: const Text(Fr.validateProgram),
            ),
            OutlinedButton(
              onPressed: adopt.running ? null : () => _refuse(context),
              child: const Text(Fr.refuseProgram),
            ),
          ],
          children: [
            if (adopt.error) const OnboardingError(message: Fr.adoptError),
            Text(Fr.programName(program.split), style: theme.textTheme.titleLarge),
            Text(
              Fr.proposedWeek(viewModel.sessionsPerWeek, viewModel.minutesPerSession),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (below.isNotEmpty) _Warning(text: Fr.belowRangeWarning(below), strong: true),
            if (lowered.isNotEmpty) _Warning(text: Fr.loweredWarning(lowered)),
            for (final (i, t) in viewModel.proposedTemplates.indexed) ...[
              TemplateCard(template: t),
              Padding(
                padding: const EdgeInsets.only(top: 0, bottom: 16),
                child: Text(
                  Fr.estimatedMinutes(program.sessions[i].estimatedMinutes),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            Text(Fr.plannedVolumeTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final MapEntry(key: m, value: target) in program.targets.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(Fr.muscleName(m))),
                    Text(Fr.plannedVolume(program.planned[m]!, target)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning({required this.text, this.strong = false});
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: strong ? scheme.errorContainer : scheme.secondaryContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, style: TextStyle(color: strong ? scheme.onErrorContainer : scheme.onSecondaryContainer)),
      ),
    );
  }
}
