// Programme proposé (E01-REQ-09 à 12) : chaque séance type avec ses exercices, séries et reps ; les muscles descendus
// ou passés sous leur fourchette sont nommés, ainsi que les formats retirés du programme en cours (E01-REQ-14.15) ;
// « Valider » enregistre tout d'un bloc, « Refuser » revient à Ta semaine sans rien écrire. En regénération
// (E01-REQ-14) : « Autre proposition » passe à la répartition suivante, « Annuler » ramène à l'accueil sans rien
// écrire ; l'accueil garde l'ancien programme jusqu'à « Valider ».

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
    if (!viewModel.regenerating) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Quitter la regénération : le parcours et ses réglages en mémoire disparaissent, la base n'a pas changé.
  void _cancel(BuildContext context) => context.go(Routes.home);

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
        final regenerating = viewModel.regenerating;
        // Une autre proposition repart du haut de l'écran.
        return KeyedSubtree(
          key: ValueKey(program),
          child: OnboardingScaffold(
            title: regenerating ? Fr.regenerateProposedTitle : Fr.proposedTitle,
            intro: regenerating ? Fr.regenerateProposedIntro : Fr.proposedIntro,
            actions: [
              // Au-dessus des boutons : visible même en bas de la liste, là où on vient de toucher.
              if (viewModel.noOtherOption) const _Warning(text: Fr.noOtherProposal, live: true),
              FilledButton(
                onPressed: adopt.running ? null : () => _validate(context),
                child: const Text(Fr.validateProgram),
              ),
              OutlinedButton(
                onPressed: adopt.running ? null : () => _refuse(context),
                child: Text(regenerating ? Fr.otherProposal : Fr.refuseProgram),
              ),
              if (regenerating)
                TextButton(onPressed: adopt.running ? null : () => _cancel(context), child: const Text(Fr.cancel)),
            ],
            children: [
              if (adopt.error) const OnboardingError(message: Fr.adoptError),
              Text(Fr.programName(program.split), style: theme.textTheme.titleLarge),
              Text(
                Fr.proposedWeek(viewModel.sessionsPerWeek, viewModel.minutesPerSession),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              if (viewModel.retiredFormats case final retired when retired.isNotEmpty)
                _Warning(text: Fr.retiredFormatsWarning(retired)),
              if (below.isNotEmpty)
                _Warning(
                  text: Fr.belowRangeWarning(below, withDiscarded: viewModel.belowRangeWithDiscarded),
                  strong: true,
                ),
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
          ),
        );
      },
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning({required this.text, this.strong = false, this.live = false});
  final String text;
  final bool strong;

  /// Annoncé par le lecteur d'écran dès qu'il apparaît.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: strong ? scheme.errorContainer : scheme.secondaryContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          liveRegion: live,
          child: Text(text, style: TextStyle(color: strong ? scheme.onErrorContainer : scheme.onSecondaryContainer)),
        ),
      ),
    );
  }
}
