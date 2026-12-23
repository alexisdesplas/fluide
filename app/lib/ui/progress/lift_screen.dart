// Un exercice (E06, story 8, maquettes 18.3 à 18.6) : sa tendance sur les 6 dernières semaines et son écart concret
// (E06-REQ-45, 47), les séries écartées pour un autre matériel (E06-REQ-51.5), ses barres sur tout son historique
// (E06-REQ-14.2, 48), puis chaque semaine, qui ouvre la séance de sa meilleure série. Une baisse sur un muscle à
// maintenir se dit sans reproche (E06-REQ-46.2). Aucun score ni 1RM estimé (E06-REQ-44.7).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import 'lift_bars.dart';
import 'lift_format.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class LiftScreen extends StatelessWidget {
  const LiftScreen({super.key, required this.viewModel, required this.exerciseId, this.backLabel = En.liftsTitle});
  final ProgressViewModel viewModel;
  final String exerciseId;

  /// Le nom de l'écran d'avant : la liste des exercices, ou le muscle d'où il a été ouvert (E06-REQ-52.3).
  final String backLabel;

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: backLabel,
    viewModel: viewModel,
    builder: (context, overview) {
      final lift = overview.liftOf(exerciseId), progress = lift?.progress;
      if (lift == null || progress == null) {
        return [
          if (lift != null) ...[DisplayTitle(lift.name, size: 40), const SizedBox(height: 12)],
          const NoteText(En.liftNotLogged),
        ];
      }
      final isDownOnMaintain = lift.trend == LiftTrend.down && lift.status == MuscleStatus.maintain;
      return [
        DisplayTitle(lift.name, size: 40),
        const SizedBox(height: 4),
        NoteText(En.liftSubtitle(lift.muscle, lift.status, lift.equipment)),
        const SizedBox(height: 20),
        _TrendCard(lift: lift, day: overview.day),
        if (progress.excludedSets > 0) ...[
          const SizedBox(height: 8),
          NoteText(En.setsLeftOut(progress.excludedSets), key: const ValueKey('lift-left-out')),
        ],
        const SizedBox(height: 16),
        FluideTile(
          key: const ValueKey('lift-bars-card'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text(En.bestSetEachWeek, style: Theme.of(context).textTheme.titleMedium)),
              const SizedBox(height: 12),
              LiftBars(lift: lift),
              const SizedBox(height: 12),
              Text(En.barsLegend, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Semantics(header: true, child: const DisplayText(En.weeksTitle, size: 24)),
        const SizedBox(height: 4),
        const NoteText(En.tapAWeek),
        const SizedBox(height: 12),
        _Weeks(lift: lift, day: overview.day),
        if (isDownOnMaintain) ...[const SizedBox(height: 16), _DownOnMaintain(lift: lift)],
        const SizedBox(height: 20),
        Text(En.bestSetNote, style: Theme.of(context).textTheme.bodySmall),
      ];
    },
  );
}

/// La tendance (18.3 à 18.6) : l'étiquette, la dernière meilleure série de la période et son jour, puis d'où elle part.
/// Une seule semaine : « One week so far » et ce qu'il faut faire pour voir une tendance (E06-REQ-49.1).
class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.lift, required this.day});
  final LiftOverview lift;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final progress = lift.progress!, state = progress.periodState;
    final last = progress.periodLast ?? progress.latest, first = progress.periodFirst;
    String setOf(LiftWeek week) => formatLiftSet(week, lift.equipment);
    String dateOf(LiftWeek week) => formatLiftDate(week.bestAt, day: day);
    final tag = switch (state) {
      LiftPeriodState.trend => TrendTag(trend: lift.trend!, label: formatTrendTag(lift)!),
      LiftPeriodState.oneWeek => const NeutralTag(En.oneWeekSoFar),
      LiftPeriodState.deloadOnly => const NeutralTag(En.liftDeloadOnly),
      LiftPeriodState.outside => const NeutralTag(En.liftNotInPeriod),
    };
    final note = switch (state) {
      LiftPeriodState.trend when setOf(first!) == setOf(last) =>
        lift.equipment == Equipment.bodyweight && last.best.weightKg == 0
            ? En.sameAsOnBodyweight(dateOf(first))
            : En.sameAsOn(dateOf(first)),
      LiftPeriodState.trend => En.fromSetOn(setOf(first!), dateOf(first)),
      LiftPeriodState.oneWeek => En.doItAgain,
      LiftPeriodState.deloadOnly => En.deloadOnlyBody,
      LiftPeriodState.outside => En.notInPeriodBody,
    };
    return FluideTile(
      key: const ValueKey('lift-card'),
      padding: const EdgeInsets.all(16),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tag,
            const SizedBox(height: 8),
            Text(En.setOn(setOf(last), dateOf(last)), style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            NoteText(note),
          ],
        ),
      ),
    );
  }
}

/// Chaque semaine, la plus récente d'abord (18.3) : sa date, « Deload », sa meilleure série et ses séries. Touchée, elle
/// ouvre la séance de sa meilleure série.
class _Weeks extends StatelessWidget {
  const _Weeks({required this.lift, required this.day});
  final LiftOverview lift;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), isLarge = usesLargeText(context);
    final weeks = lift.progress!.weeks.reversed.toList();
    return FluideTile(
      key: const ValueKey('lift-weeks'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, week) in weeks.indexed) ...[
            if (i > 0)
              Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: theme.colorScheme.outlineVariant),
            _WeekRow(lift: lift, week: week, day: day, isLarge: isLarge),
          ],
        ],
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.lift, required this.week, required this.day, required this.isLarge});
  final LiftOverview lift;
  final LiftWeek week;
  final DateTime day;
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = week.bestSessionId;
    final date = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(formatLiftDate(week.monday, day: day), style: theme.textTheme.bodySmall),
        if (week.isDeload)
          Text(En.deload, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.tertiary)),
      ],
    );
    final set = Text(formatLiftSet(week, lift.equipment), style: theme.textTheme.titleMedium);
    final sets = Text(
      En.setsCount(week.sets),
      style: theme.textTheme.bodySmall?.copyWith(color: FluideAccents.of(context).textMuted),
    );
    return Semantics(
      button: session != null,
      child: InkWell(
        key: ValueKey('lift-week-${mondayKey(week.monday)}'),
        onTap: session == null ? null : () => context.push(Routes.pastWorkout(session), extra: lift.name),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                if (isLarge)
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [date, set, sets]),
                  )
                else ...[
                  SizedBox(width: MediaQuery.textScalerOf(context).scale(72), child: date),
                  const SizedBox(width: 12),
                  Expanded(child: set),
                  const SizedBox(width: 8),
                  sets,
                ],
                if (session != null) ...[
                  const SizedBox(width: 8),
                  FluideIcon(FluideIcons.caretRight, color: theme.colorScheme.onSurfaceVariant),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Une baisse sur un muscle à maintenir (18.4, E06-REQ-46.2) : le changement, en neutre, et pourquoi ce n'est pas une
/// alerte.
class _DownOnMaintain extends StatelessWidget {
  const _DownOnMaintain({required this.lift});
  final LiftOverview lift;

  @override
  Widget build(BuildContext context) {
    final progress = lift.progress!, first = progress.periodFirst!.best, last = progress.periodLast!.best;
    return FluideTile(
      key: const ValueKey('lift-maintain-note'),
      padding: const EdgeInsets.all(16),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              En.downOnMaintainTitle(
                isLighter: last.realWeightKg < first.realWeightKg - 0.01,
                hasMoreReps: last.reps > first.reps,
              ),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            NoteText(En.downOnMaintainBody(lift.muscle)),
          ],
        ),
      ),
    );
  }
}
