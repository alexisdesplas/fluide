// « Your lifts » (E06, story 2, maquette 13.3) : chaque exercice fait, les mouvements à faire progresser en tête
// (E06-REQ-15), marqués « Up » quand ils ont monté depuis la semaine 1 du bloc. Un tap ouvre la courbe.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import 'lift_format.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class LiftsScreen extends StatelessWidget {
  const LiftsScreen({super.key, required this.viewModel});
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: En.progressTitle,
    viewModel: viewModel,
    builder: (context, overview) => [
      const DisplayTitle(En.yourLifts, size: 40),
      const SizedBox(height: 20),
      if (overview.focusLifts.isNotEmpty) ..._section(En.focusTitle, overview.focusLifts, overview),
      if (overview.focusLifts.isNotEmpty && overview.otherLifts.isNotEmpty) const SizedBox(height: 20),
      if (overview.otherLifts.isNotEmpty)
        ..._section(overview.focusLifts.isEmpty ? null : En.otherExercises, overview.otherLifts, overview),
    ],
  );

  List<Widget> _section(String? title, List<LiftOverview> lifts, ProgressOverview overview) => [
    if (title != null) ...[Semantics(header: true, child: DisplayText(title, size: 24)), const SizedBox(height: 8)],
    for (final (i, lift) in lifts.indexed) ...[
      if (i > 0) const SizedBox(height: 8),
      _LiftTile(lift: lift, hasBlock: overview.week.block != null),
    ],
  ];
}

class _LiftTile extends StatelessWidget {
  const _LiftTile({required this.lift, required this.hasBlock});
  final LiftOverview lift;
  final bool hasBlock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), isLarge = usesLargeText(context);
    // Un mouvement choisi mais jamais fait n'a rien à ouvrir.
    final isOpen = lift.progress != null;
    final tag = lift.hasProgressed ? const LiftUpTag(En.liftUp) : null;
    return Semantics(
      button: isOpen,
      child: FluideTile(
        key: ValueKey('lift-${lift.exerciseId}'),
        onTap: isOpen ? () => context.push(Routes.progressLift(lift.exerciseId)) : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lift.name, style: theme.textTheme.titleMedium),
                  NoteText(formatLiftSummary(lift, hasBlock: hasBlock)),
                  if (tag != null && isLarge) ...[const SizedBox(height: 4), tag],
                ],
              ),
            ),
            if (tag != null && !isLarge) ...[const SizedBox(width: 8), tag],
            if (isOpen) ...[
              const SizedBox(width: 8),
              FluideIcon(FluideIcons.caretRight, color: theme.colorScheme.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}
