// Progress (E06, story 2, maquettes 13.1, 13.2, 13.7 et 13.8) : l'objectif de la semaine en très grand, l'entrée vers les
// exercices, chaque muscle sur sa cible du plus en retard au plus avancé, et l'objectif atteint de chaque semaine du
// bloc. Onglet de gauche ; la pastille du bloc ouvre la même feuille que sur Aujourd'hui.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../home/block_sheets.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.viewModel});
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: ProgressReader(
        viewModel: viewModel,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        title: _TitleRow(viewModel: viewModel),
        builder: (context, overview) {
          final gaps = overview.week.gaps;
          return [
            _TitleRow(viewModel: viewModel),
            const SizedBox(height: 4),
            if (overview.week.goal case final goal?) ...[_WeekGoal(goal: goal), const SizedBox(height: 16)],
            _LiftsTile(overview: overview),
            if (gaps.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _SectionTitle(En.byMuscle),
              for (final gap in gaps) ...[const SizedBox(height: 8), _MuscleRow(gap: gap)],
            ],
            if (overview.blockWeeks.isNotEmpty) ...[const SizedBox(height: 16), _BlockCard(weeks: overview.blockWeeks)],
            if (gaps.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(En.cappedByMuscle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ];
        },
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(header: true, child: DisplayText(text, size: 24));
}

/// « Progress » et la pastille du bloc ; texte agrandi, la pastille passe dessous. Avant tout bloc, le titre seul.
class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.viewModel});
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    const title = _SectionTitle(En.progressTitle);
    final block = viewModel.block;
    final badge = block == null ? null : BlockBadge(controller: viewModel, block: block);
    if (badge != null && usesLargeText(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, badge]);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          const Expanded(child: title),
          if (badge != null) ...[const SizedBox(width: 8), badge],
        ],
      ),
    );
  }
}

/// « 55% of your week, 47 of 84 sets » (E06-REQ-11) : la même lecture que Today (AD-16, E06-REQ-39.3).
class _WeekGoal extends StatelessWidget {
  const _WeekGoal({required this.goal});
  final ({int done, int target}) goal;

  @override
  Widget build(BuildContext context) {
    final sets = goal;
    // Le pourcentage est déjà immense : il ne grandit pas avec le texte du téléphone.
    final percent = MediaQuery.withNoTextScaling(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: DisplayText(
          En.percent(goalPercentOf(goal.done, goal.target)!),
          size: 112,
          lineHeight: 96,
          color: FluideAccents.of(context).done,
        ),
      ),
    );
    final legend = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(En.ofYourWeek, style: Theme.of(context).textTheme.titleMedium),
        NoteText(En.setsOfTarget(sets.done, sets.target)),
      ],
    );
    return MergeSemantics(
      key: const ValueKey('week-goal'),
      child: usesLargeText(context)
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [percent, legend])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(child: percent),
                const SizedBox(width: 12),
                Padding(padding: const EdgeInsets.only(bottom: 8), child: legend),
              ],
            ),
    );
  }
}

/// L'entrée vers « Your lifts » ; inerte tant qu'aucun exercice n'a de progression (13.7).
class _LiftsTile extends StatelessWidget {
  const _LiftsTile({required this.overview});
  final ProgressOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final isOpen = overview.hasLifts, up = overview.focusLiftsGoingUp;
    return Semantics(
      button: isOpen,
      child: FluideTile(
        key: const ValueKey('your-lifts'),
        onTap: isOpen ? () => context.push(Routes.progressLifts) : null,
        child: Row(
          children: [
            FluideIcon(FluideIcons.trend, size: 24, color: isOpen ? accents.done : accents.textMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(En.yourLifts, style: theme.textTheme.titleMedium),
                  NoteText(
                    !isOpen
                        ? En.liftsNotYet
                        : up > 0
                        ? En.focusLiftsGoingUp(up)
                        : En.liftsWeekByWeek,
                  ),
                ],
              ),
            ),
            if (isOpen) ...[
              const SizedBox(width: 12),
              FluideIcon(FluideIcons.caretRight, color: theme.colorScheme.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}

/// Les séries d'un muscle sur sa cible (E06-REQ-12), cochées quand elle est atteinte.
class _MuscleRow extends StatelessWidget {
  const _MuscleRow({required this.gap});
  final MuscleGap gap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final muscle = En.muscleName(gap.muscle);
    final name = Text(muscle, style: theme.textTheme.titleMedium);
    final gauge = ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(8)),
      child: SizedBox(
        height: 8,
        child: ColoredBox(
          color: theme.colorScheme.surfaceContainerHighest,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: 1 - gap.lag,
            child: DecoratedBox(
              decoration: BoxDecoration(color: accents.done, borderRadius: const BorderRadius.all(Radius.circular(8))),
            ),
          ),
        ),
      ),
    );
    final count = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (!gap.isLate) ...[FluideIcon(FluideIcons.check, color: accents.done), const SizedBox(width: 4)],
        Text(
          En.plannedVolume(gap.done, gap.target),
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface),
        ),
      ],
    );
    return Semantics(
      key: ValueKey('muscle-${gap.muscle.key}'),
      label: '$muscle, ${En.setsOfTarget(gap.done, gap.target)}',
      excludeSemantics: true,
      child: usesLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [name, count],
                ),
                const SizedBox(height: 4),
                gauge,
              ],
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Row(
                children: [
                  // 100 dans la maquette ; plus large quand le texte est un peu agrandi.
                  SizedBox(width: MediaQuery.textScalerOf(context).scale(100), child: name),
                  const SizedBox(width: 12),
                  Expanded(child: gauge),
                  const SizedBox(width: 12),
                  ConstrainedBox(constraints: const BoxConstraints(minWidth: 64), child: count),
                ],
              ),
            ),
    );
  }
}

/// « This block » : une barre par semaine, à la hauteur de son objectif atteint (E06-REQ-13).
class _BlockCard extends StatelessWidget {
  const _BlockCard({required this.weeks});
  final List<BlockWeek> weeks;

  @override
  Widget build(BuildContext context) => FluideTile(
    key: const ValueKey('this-block'),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(En.thisBlock),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, week) in weeks.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _BlockWeekBar(week: week)),
            ],
          ],
        ),
      ],
    ),
  );
}

class _BlockWeekBar extends StatelessWidget {
  const _BlockWeekBar({required this.week});
  final BlockWeek week;

  /// Hauteur d'une semaine à 100 %.
  static const _fullHeight = 80;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, accents = FluideAccents.of(context);
    final isCurrent = week.stage == BlockWeekStage.current;
    final goal = week.goal, percent = week.percent;
    // Multiple de 4, au moins 8 : une semaine à 0 % se voit encore.
    final height = goal == null ? 8.0 : (goal * _fullHeight ~/ 4 * 4).clamp(8, _fullHeight).toDouble();
    return Semantics(
      key: ValueKey('block-week-${week.week}'),
      container: true,
      label: En.blockWeekStatus(week.isDeload ? En.deload : En.weekNumber(week.week), percent, week.stage),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (percent != null) ...[
            FittedBox(
              fit: BoxFit.scaleDown,
              child: DisplayText(
                En.percent(percent),
                size: 20,
                color: isCurrent ? accents.block : scheme.onSurface,
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Container(
            height: height,
            decoration: BoxDecoration(
              color: percent == null
                  ? scheme.surfaceContainerHighest
                  : isCurrent
                  ? accents.block
                  : accents.done,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
            ),
          ),
          const SizedBox(height: 8),
          // Même hauteur pour tous : « Deload », réduit quand le texte est agrandi, ne décale pas sa barre.
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(20),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                week.isDeload ? En.deload : En.shortWeek(week.week),
                maxLines: 1,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isCurrent ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
