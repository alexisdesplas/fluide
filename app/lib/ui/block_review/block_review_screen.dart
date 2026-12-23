// Le bilan de bloc (E06, story 3, maquettes 14.1, 14.4, 14.5) : ce que les semaines finies du bloc ont donné, en
// chiffres, sans jugement ; puis les ajustements proposés, ou pourquoi il n'y en a pas.

import 'dart:math' as math;

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/block_review.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../home/plan_failure.dart' show BottomActions;
import '../progress/lift_format.dart';
import '../progress/progress_widgets.dart' show LiftUpTag, ReadErrorTile;
import 'block_review_view_model.dart';

/// Ferme le bilan entier, d'un seul mouvement : ses deux écrans vivent dans leur propre navigation.
void closeBlockReview(BuildContext context) => Navigator.of(context, rootNavigator: true).pop();

/// Autour des deux écrans : relit le bilan au retour dans l'app, et le ferme une fois le deload fini.
class BlockReviewFlow extends StatefulWidget {
  const BlockReviewFlow({super.key, required this.viewModel, required this.child});
  final BlockReviewViewModel viewModel;
  final Widget child;

  @override
  State<BlockReviewFlow> createState() => _BlockReviewFlowState();
}

class _BlockReviewFlowState extends State<BlockReviewFlow> {
  BlockReviewViewModel get viewModel => widget.viewModel;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => viewModel.save.running ? null : viewModel.load.execute());
    viewModel.addListener(_closeIfOver);
  }

  void _closeIfOver() {
    // Déjà en train de se fermer : ne pas fermer l'écran dessous.
    if (!viewModel.isOver || !mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    viewModel.removeListener(_closeIfOver);
    closeBlockReview(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    viewModel.removeListener(_closeIfOver);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class BlockReviewScreen extends StatelessWidget {
  const BlockReviewScreen({super.key, required this.viewModel});
  final BlockReviewViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final review = viewModel.review;
      if (review != null) WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.contentShown());
      final adjustments = review?.adjustments.length ?? 0;
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(child: NoteText(review == null ? '' : En.reviewDay(review.block.monday))),
                    const SizedBox(width: 12),
                    RoundButton(
                      key: const ValueKey('close-review'),
                      icon: FluideIcons.close,
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      onPressed: () => closeBlockReview(context),
                      size: roundButtonMedium,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: review == null && !viewModel.failed
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        key: const ValueKey('review-list'),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        children: [
                          const DisplayTitle(En.blockReview, size: 40),
                          const SizedBox(height: 12),
                          if (review == null)
                            ReadErrorTile(name: 'review', message: En.reviewReadError, onRetry: viewModel.load.execute)
                          else
                            ..._content(context, review),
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
                    key: const ValueKey('review-next'),
                    label: adjustments == 0 ? En.done : En.seeAdjustments(adjustments),
                    onPressed: () =>
                        adjustments == 0 ? closeBlockReview(context) : context.push(Routes.blockReviewAdjustments),
                  ),
                ],
              ),
      );
    },
  );

  List<Widget> _content(BuildContext context, BlockReview review) {
    final accents = FluideAccents.of(context);
    final weeks = review.weeks.length, goal = review.averageGoal, start = review.startingGoal;
    final acceptance = review.weightAcceptance.rate;
    return [
      if (viewModel.showExplanation) ...[
        FluideTile(
          key: const ValueKey('review-explained'),
          color: accents.blockSoft,
          child: NoteText(En.reviewExplained(weeks)),
        ),
        const SizedBox(height: 12),
      ],
      _MeasureGrid([
        _Measure(
          key: const ValueKey('review-weeks'),
          value: En.outOf(review.completeWeeks, weeks),
          spoken: En.outOfSpoken(review.completeWeeks, weeks),
          label: En.weeksFullyLogged(weeks),
          color: review.completeWeeks == weeks ? accents.done : null,
        ),
        _Measure(
          key: const ValueKey('review-goal'),
          value: goal == null ? En.noMeasure : En.percent(goalPercent(goal)),
          label: En.averageGoal(start == null ? null : goalPercent(start)),
          color: goal == null ? null : accents.done,
        ),
        _Measure(
          key: const ValueKey('review-lifts'),
          value: review.canCompareLifts ? En.outOf(review.focusLiftsUp, review.focusLifts.length) : En.noMeasure,
          spoken: review.canCompareLifts ? En.outOfSpoken(review.focusLiftsUp, review.focusLifts.length) : null,
          label: En.focusLiftsWentUp,
        ),
        _Measure(
          key: const ValueKey('review-weights'),
          value: acceptance == null ? En.noMeasure : En.percent(_acceptancePercent(acceptance)),
          label: En.suggestedWeightsAsIs,
        ),
      ]),
      if (review.focusLifts.isNotEmpty) ...[const SizedBox(height: 8), _FocusLifts(review.focusLifts)],
      const SizedBox(height: 8),
      _Rpe10Sets(review.weeks),
      ..._notes(accents, review),
    ];
  }

  /// Pourquoi un muscle resté sous sa cible n'a pas de série en plus ; sinon, si rien ne change, le dire.
  List<Widget> _notes(FluideAccents accents, BlockReview review) => [
    if (review.musclesWithMissedWorkouts.isNotEmpty)
      _Note(
        key: const ValueKey('review-missed'),
        icon: FluideIcons.warning,
        color: accents.late,
        text: En.underTargetMissed(review.musclesWithMissedWorkouts),
      ),
    if (review.musclesWithoutRoom.isNotEmpty)
      _Note(
        key: const ValueKey('review-no-room'),
        icon: FluideIcons.warning,
        color: accents.late,
        text: En.underTargetNoRoom(review.musclesWithoutRoom),
      ),
    if (review.adjustments.isEmpty && review.musclesWithMissedWorkouts.isEmpty && review.musclesWithoutRoom.isEmpty)
      _Note(
        key: const ValueKey('review-nothing'),
        icon: FluideIcons.check,
        color: accents.done,
        text: En.nothingToAdjust,
      ),
  ];
}

/// Les mesures, deux par ligne à la même hauteur ; texte agrandi : une par ligne.
class _MeasureGrid extends StatelessWidget {
  const _MeasureGrid(this.measures);
  final List<Widget> measures;

  @override
  Widget build(BuildContext context) {
    if (usesLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, measure) in measures.indexed) ...[if (i > 0) const SizedBox(height: 8), measure],
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < measures.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: measures[i]),
                const SizedBox(width: 8),
                Expanded(child: measures[i + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Un chiffre de 40 et ce qu'il compte, lus d'un tenant.
class _Measure extends StatelessWidget {
  const _Measure({super.key, required this.value, this.spoken, required this.label, this.color});
  final String value;

  /// Le chiffre pour le lecteur d'écran, si son écriture se lit mal.
  final String? spoken;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${spoken ?? (value == En.noMeasure ? En.noMeasureSpoken : value)} $label',
    excludeSemantics: true,
    child: FluideTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: DisplayText(value, size: 40, color: color, maxLines: 1),
          ),
          const SizedBox(height: 4),
          NoteText(label),
        ],
      ),
    ),
  );
}

/// Les mouvements à faire progresser, un par un : ceux qui ont monté portent « Up ». Rien n'est proposé pour les autres.
class _FocusLifts extends StatelessWidget {
  const _FocusLifts(this.lifts);
  final List<LiftOverview> lifts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FluideTile(
      key: const ValueKey('review-focus'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(En.focusTitle, style: theme.textTheme.titleMedium)),
          for (final lift in lifts) ...[
            const SizedBox(height: 12),
            MergeSemantics(
              key: ValueKey('review-lift:${lift.exerciseId}'),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lift.name, style: theme.textTheme.bodyMedium),
                      NoteText(formatLiftSummary(lift, hasBlock: true)),
                    ],
                  ),
                  if (lift.hasProgressed) const LiftUpTag(En.liftUp),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Les séries à RPE 10 de chaque semaine (E06-REQ-23) : un compte, sans seuil.
class _Rpe10Sets extends StatelessWidget {
  const _Rpe10Sets(this.weeks);
  final List<BlockReviewWeek> weeks;

  @override
  Widget build(BuildContext context) {
    final effort = FluideAccents.of(context).effort;
    return FluideTile(
      key: const ValueKey('review-rpe10'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(En.setsAtRpe10, style: Theme.of(context).textTheme.titleMedium)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final week in weeks)
                Expanded(
                  child: Semantics(
                    container: true,
                    label: En.rpe10Week(week.week, week.rpe10Sets),
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        DisplayText('${week.rpe10Sets}', size: 24, color: week.rpe10Sets > 0 ? effort : null),
                        NoteText(En.shortWeek(week.week)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({super.key, required this.icon, required this.color, required this.text});
  final FluideIcons icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FluideIcon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(child: NoteText(text)),
      ],
    ),
  );
}

/// Le taux de charges gardées (OKR-5) en pour cent, arrondi au plus proche : ce n'est pas l'objectif de la semaine
/// (AD-16), qui s'arrondit vers le bas. 100 seulement si toutes sont gardées.
int _acceptancePercent(double rate) => rate >= 1 ? 100 : math.min(99, (rate * 100).round());
