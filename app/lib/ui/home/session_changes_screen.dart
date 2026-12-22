// Ce qui change avant de lancer la séance (E05-REQ-06.2, maquettes 7.3 et 7.4) : le lieu dans le titre, les chiffres
// d'avant et d'après, un changement par tuile avec sa raison, et un seul « Start ». Le retour ne crée rien.
// Écran minimal : la story 4.2 apporte le définitif, où les changements de la semaine s'ajoutent.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/place_adaptation.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import 'place_changes_section.dart';
import 'place_picker.dart' show IconNote;
import 'session_changes_view_model.dart';

class SessionChangesScreen extends StatelessWidget {
  const SessionChangesScreen({super.key, required this.viewModel, required this.backLabel});
  final SessionChangesViewModel viewModel;

  /// L'écran d'où l'on vient, à côté du retour.
  final String backLabel;

  Future<void> _launch(BuildContext context) async {
    await viewModel.launch.execute();
    if (viewModel.launch.completed && context.mounted) context.go(Routes.workout);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final adaptation = viewModel.adaptation;
      // La phrase n'est marquée vue que si l'écran se voit (E05-REQ-24.1).
      if (adaptation != null && viewModel.showExplanation && (ModalRoute.isCurrentOf(context) ?? false)) {
        WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.explanationShown());
      }
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  children: [
                    RoundButton(
                      icon: FluideIcons.caretLeft,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => context.pop(),
                      size: roundButtonSmall,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(backLabel, style: Theme.of(context).textTheme.bodySmall)),
                  ],
                ),
              ),
              Expanded(
                child: switch (adaptation) {
                  _ when viewModel.loading => const Center(child: CircularProgressIndicator()),
                  final adaptation? => _Changes(adaptation: adaptation, explain: viewModel.showExplanation),
                  null => const SizedBox.shrink(),
                },
              ),
            ],
          ),
        ),
        bottomNavigationBar: viewModel.loading
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (viewModel.message case final message?) ...[
                        ErrorTile(
                          message,
                          key: const ValueKey('launch-error'),
                          onClose: adaptation == null ? null : viewModel.clearMessage,
                        ),
                        const SizedBox(height: 8),
                      ],
                      PrimaryButton(
                        key: const ValueKey('start-adapted'),
                        label: En.launch,
                        onPressed: adaptation == null || viewModel.launch.running ? null : () => _launch(context),
                      ),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}

class _Changes extends StatelessWidget {
  const _Changes({required this.adaptation, required this.explain});
  final PlaceAdaptation adaptation;
  final bool explain;

  @override
  Widget build(BuildContext context) => ListView(
    key: const ValueKey('session-changes'),
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    children: [
      DisplayTitle(En.templateAt(adaptation.planned.name, adaptation.place), size: 40),
      const SizedBox(height: 16),
      _Facts(adaptation),
      if (explain) ...[
        const SizedBox(height: 16),
        FluideTile(
          key: const ValueKey('place-explained'),
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: const NoteText(En.placeExplained),
        ),
      ],
      const SizedBox(height: 16),
      PlaceChangesSection(rows: placeChangeRows(adaptation)),
      if (adaptation.unchangedCount > 0) ...[
        const SizedBox(height: 16),
        IconNote(
          icon: FluideIcons.check,
          color: FluideAccents.of(context).done,
          text: En.unchangedExercises(adaptation.unchangedCount),
        ),
      ],
    ],
  );
}

/// Séries, exercices et minutes : « 52 › 49 » si le lieu les change. Texte agrandi : une tuile par ligne.
class _Facts extends StatelessWidget {
  const _Facts(this.adaptation);
  final PlaceAdaptation adaptation;

  @override
  Widget build(BuildContext context) {
    final PlaceAdaptation(:planned, :adapted) = adaptation;
    final isLarge = usesLargeText(context);
    final facts = [
      _ChangedFact(
        key: const ValueKey('fact-sets'),
        before: planned.plannedSets,
        after: adapted.plannedSets,
        unitOf: En.setsUnit,
      ),
      _ChangedFact(
        key: const ValueKey('fact-exercises'),
        before: planned.items.length,
        after: adapted.items.length,
        unitOf: En.exercisesUnit,
      ),
      _ChangedFact(
        key: const ValueKey('fact-minutes'),
        before: planned.estimatedMinutes,
        after: adapted.estimatedMinutes,
        unitOf: En.minutesUnit,
      ),
    ];
    return Flex(
      direction: isLarge ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment: isLarge ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, fact) in facts.indexed) ...[
          if (i > 0) const SizedBox(width: 8, height: 8),
          if (isLarge) fact else Expanded(child: fact),
        ],
      ],
    );
  }
}

/// Un chiffre, l'ancien en gris devant s'il a changé.
class _ChangedFact extends StatelessWidget {
  const _ChangedFact({super.key, required this.before, required this.after, required this.unitOf});
  final int before;
  final int after;
  final String Function(int n) unitOf;

  @override
  Widget build(BuildContext context) {
    final muted = FluideAccents.of(context).textMuted;
    return Semantics(
      container: true,
      label: before == after ? '$after ${unitOf(after)}' : En.changedFact(before, after, unitOf(after)),
      excludeSemantics: true,
      child: FluideTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (before != after) ...[
                    DisplayText('$before', size: 24, color: muted, maxLines: 1),
                    const SizedBox(width: 4),
                    FluideIcon(FluideIcons.caretRight, size: 16, color: muted),
                    const SizedBox(width: 4),
                  ],
                  DisplayText('$after', size: 24, maxLines: 1),
                ],
              ),
            ),
            FittedBox(fit: BoxFit.scaleDown, child: NoteText(unitOf(after))),
          ],
        ),
      ),
    );
  }
}
