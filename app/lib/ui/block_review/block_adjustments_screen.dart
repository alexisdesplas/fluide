// Les ajustements proposés pour le bloc suivant (E06-REQ-25 à 28, maquettes 14.2, 14.3, 14.6) : chacun s'accepte ou se
// refuse, puis « Done » enregistre tout. Aucune séance type ne change sans accord (INV-1), ni avant lundi.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/block_review.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../home/plan_failure.dart' show BottomActions;
import 'block_review_screen.dart' show closeBlockReview;
import 'block_review_view_model.dart';

class BlockAdjustmentsScreen extends StatefulWidget {
  const BlockAdjustmentsScreen({super.key, required this.viewModel});
  final BlockReviewViewModel viewModel;

  @override
  State<BlockAdjustmentsScreen> createState() => _BlockAdjustmentsScreenState();
}

class _BlockAdjustmentsScreenState extends State<BlockAdjustmentsScreen> {
  BlockReviewViewModel get viewModel => widget.viewModel;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    // Enregistré : l'écran se ferme déjà.
    if (viewModel.save.running || viewModel.save.completed) return;
    await viewModel.save.execute();
    if (!mounted) return;
    if (viewModel.save.completed) return closeBlockReview(context);
    // Le message est en haut de la liste.
    if (_scroll.hasClients) {
      await _scroll.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final review = viewModel.review;
      final remaining = viewModel.remaining, failed = viewModel.save.error;
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Row(
                  children: [
                    RoundButton(
                      icon: FluideIcons.caretLeft,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => context.pop(),
                      size: roundButtonMedium,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(En.blockReview, style: Theme.of(context).textTheme.bodySmall)),
                  ],
                ),
              ),
              Expanded(
                child: review == null
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        key: const ValueKey('adjustments-list'),
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: [
                          const DisplayTitle(En.forNextBlock, size: 40),
                          const SizedBox(height: 12),
                          if (failed)
                            const ErrorTile(
                              En.saveChoicesError,
                              key: ValueKey('choices-error'),
                              icon: FluideIcons.warning,
                            )
                          else
                            NoteText(En.acceptedSetsJoin(review.block.nextStart)),
                          const SizedBox(height: 16),
                          for (final (i, adjustment) in review.adjustments.indexed) ...[
                            if (i > 0) const SizedBox(height: 8),
                            _AdjustmentCard(viewModel: viewModel, adjustment: adjustment),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: review == null
            ? null
            : BottomActions(
                children: [
                  PrimaryButton(
                    key: const ValueKey('save-choices'),
                    label: remaining > 0
                        ? En.leftToDecide(remaining)
                        : failed
                        ? En.tryAgain
                        : En.done,
                    onPressed: remaining > 0 || viewModel.save.running ? null : _done,
                  ),
                ],
              ),
      );
    },
  );
}

/// Un muscle : les séries en plus, pourquoi, où, et le choix.
class _AdjustmentCard extends StatelessWidget {
  _AdjustmentCard({required this.viewModel, required this.adjustment})
    : super(key: ValueKey('adjustment:${adjustment.muscle.key}'));
  final BlockReviewViewModel viewModel;
  final ProposedAdjustment adjustment;

  @override
  Widget build(BuildContext context) {
    final late = FluideAccents.of(context).late;
    final muscle = adjustment.muscle, isAccepted = viewModel.choiceOf(muscle);
    final name = En.adjustmentTitle(muscle, adjustment.addedSets);
    final title = Semantics(header: true, child: DisplayText(name, size: 24));
    final tag = isAccepted == null ? null : _ChoiceTag(isAccepted: isAccepted);
    return FluideTile(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (usesLargeText(context)) ...[
            title,
            if (tag != null) ...[const SizedBox(height: 4), Align(alignment: Alignment.centerLeft, child: tag)],
          ] else
            Row(
              children: [
                Expanded(child: title),
                if (tag != null) ...[const SizedBox(width: 8), tag],
              ],
            ),
          const SizedBox(height: 4),
          Text(En.underTargetIn(adjustment.weeks), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: late)),
          for (final line in adjustment.lines) ...[const SizedBox(height: 4), NoteText(_describe(line))],
          const SizedBox(height: 12),
          if (isAccepted == null)
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _DeclineLink(name: name, onPressed: () => viewModel.decline(muscle)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: _AcceptButton(name: name, onPressed: () => viewModel.accept(muscle)),
                ),
              ],
            )
          else
            OutlineActionButton(
              key: ValueKey('change:${muscle.key}'),
              label: En.change,
              tooltip: En.changeChoice(name),
              onPressed: () => viewModel.change(muscle),
            ),
        ],
      ),
    );
  }

  static String _describe(AdjustmentLine l) => En.adjustmentLine(
    template: l.templateName,
    exercise: l.exerciseName,
    from: l.setsFrom,
    to: l.setsTo,
    minutes: l.minutesAfter == l.minutesBefore ? null : (l.minutesBefore, l.minutesAfter),
  );
}

/// « ✓ Accepted » ou « Declined », annoncé quand il apparaît.
class _ChoiceTag extends StatelessWidget {
  const _ChoiceTag({required this.isAccepted});
  final bool isAccepted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme, accents = FluideAccents.of(context);
    final color = isAccepted ? accents.done : scheme.onSurfaceVariant;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 24),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isAccepted ? accents.doneSoft : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isAccepted) ...[FluideIcon(FluideIcons.check, color: color), const SizedBox(width: 4)],
            Flexible(child: DisplayText(isAccepted ? En.accepted : En.declined, size: 16, color: color)),
          ],
        ),
      ),
    );
  }
}

/// « Decline », en lien : 44 au toucher, loin d'« Accept ».
class _DeclineLink extends StatelessWidget {
  _DeclineLink({required this.name, required this.onPressed}) : super(key: ValueKey('decline'));
  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: En.declineAdjustment(name),
      button: true,
      excludeSemantics: true,
      onTap: onPressed,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          padding: EdgeInsets.zero,
          foregroundColor: theme.colorScheme.onSurface,
          textStyle: theme.textTheme.titleSmall?.copyWith(decoration: TextDecoration.underline),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
        ),
        onPressed: onPressed,
        child: const Text(En.decline),
      ),
    );
  }
}

class _AcceptButton extends StatelessWidget {
  _AcceptButton({required this.name, required this.onPressed}) : super(key: ValueKey('accept'));
  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      label: En.acceptAdjustment(name),
      button: true,
      excludeSemantics: true,
      onTap: onPressed,
      child: FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          textStyle: displayStyle(20, height: 1),
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
        ),
        onPressed: onPressed,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(En.accept.toUpperCase(), maxLines: 1)),
      ),
    );
  }
}
