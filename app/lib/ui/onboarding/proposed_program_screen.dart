// Programme proposé (E01-REQ-09 à 12) : chaque séance type avec ses exercices, séries et reps ; puis, repliées, les
// alertes : muscles descendus ou passés sous leur fourchette, formats retirés du programme en cours (E01-REQ-14.15,
// E02-REQ-82) ;
// en haut, le type de programme puis les formats au choix, ceux de Fluide présélectionnés : toucher un autre choix
// change l'aperçu (E01-REQ-08, E08-REQ-05.10 à 05.13). « Valider » enregistre tout d'un bloc, « Refuser » revient à Ta semaine sans rien écrire. En
// regénération (E01-REQ-14) : « Annuler » ramène à l'accueil sans rien écrire ; l'accueil garde l'ancien programme
// jusqu'à « Valider ».

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/en.dart';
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
        if (program == null) return Scaffold(appBar: AppBar(title: const Text(En.proposedTitle)));
        final below = program.belowRange;
        final lowered = [
          for (final m in program.lowered)
            if (!below.contains(m)) m,
        ];
        final warnings = <_Warning>[
          if (viewModel.retiredFormats case final retired when retired.isNotEmpty)
            (text: En.retiredFormatsWarning(retired), strong: false),
          if (below.isNotEmpty)
            (text: En.belowRangeWarning(below, withDiscarded: viewModel.belowRangeWithDiscarded), strong: true),
          if (lowered.isNotEmpty) (text: En.loweredWarning(lowered), strong: false),
        ];
        final regenerating = viewModel.regenerating;
        final recommended = viewModel.recommendedSplit;
        return OnboardingScaffold(
          title: regenerating ? En.regenerateProposedTitle : En.proposedTitle,
          intro: regenerating ? En.regenerateProposedIntro : En.proposedIntro,
          actions: [
            FilledButton(
              onPressed: adopt.running ? null : () => _validate(context),
              child: const Text(En.validateProgram),
            ),
          ],
          // Refuser ou annuler : un lien, écarté de « Accept » (E02-REQ-83.1).
          link: regenerating
              ? TextButton(onPressed: adopt.running ? null : () => _cancel(context), child: const Text(En.cancel))
              : TextButton(
                  onPressed: adopt.running ? null : () => _refuse(context),
                  child: const Text(En.refuseProgram),
                ),
          children: [
            if (adopt.error) const OnboardingError(message: En.adoptError),
            Text(En.programTypeTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final split in viewModel.splitChoices)
                  ChoiceChip(
                    label: Text(En.programName(split)),
                    selected: split == program.split,
                    onSelected: adopt.running ? null : (_) => viewModel.chooseSplit(split),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (recommended != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  recommended == program.split ? En.recommendedSplit : En.otherThanRecommended(recommended),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            if (viewModel.formatStyles.length > 1) ...[
              const SizedBox(height: 16),
              Text(En.formatsTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in viewModel.formatStyles)
                    ChoiceChip(
                      label: Text(En.formatStyleName(f)),
                      selected: f == viewModel.formats,
                      onSelected: adopt.running ? null : (_) => viewModel.chooseFormats(f),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (viewModel.recommendedFormats case final recommendedFormats?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    recommendedFormats == viewModel.formats
                        ? En.recommendedFormats(recommendedFormats)
                        : En.otherThanRecommendedFormats(recommendedFormats),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
            const SizedBox(height: 16),
            Text(
              En.proposedWeek(viewModel.sessionsPerWeek, viewModel.minutesPerSession),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            for (final (i, t) in viewModel.proposedTemplates.indexed) ...[
              TemplateCard(template: t),
              Padding(
                padding: const EdgeInsets.only(top: 0, bottom: 16),
                child: Text(
                  En.estimatedMinutes(program.sessions[i].estimatedMinutes),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
            // Le programme se lit d'abord ; ses alertes suivent, repliées (E02-REQ-82.1, 82.2).
            if (warnings.isNotEmpty) _Alerts(key: const ValueKey('program-alerts'), warnings: warnings),
            Text(En.plannedVolumeTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final MapEntry(key: m, value: target) in program.targets.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(En.muscleName(m))),
                    Text(En.plannedVolume(program.planned[m]!, target)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Une alerte du programme proposé ; [strong] : rouge (muscles sous leur fourchette).
typedef _Warning = ({String text, bool strong});

/// Alertes du programme proposé, repliées sous un titre qui les compte ; le bloc est rouge si l'une l'est.
class _Alerts extends StatelessWidget {
  const _Alerts({super.key, required this.warnings});
  final List<_Warning> warnings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strong = warnings.any((w) => w.strong);
    final color = strong ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Card(
      color: strong ? scheme.errorContainer : scheme.secondaryContainer,
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Icon(Icons.warning_amber_rounded, color: color),
        title: Text(En.programAlerts(warnings.length), style: TextStyle(color: color)),
        iconColor: color,
        collapsedIconColor: color,
        shape: const Border(),
        collapsedShape: const Border(),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          for (final (i, w) in warnings.indexed) ...[
            if (i > 0) const SizedBox(height: 16),
            Text(w.text, style: TextStyle(color: color)),
          ],
        ],
      ),
    );
  }
}
