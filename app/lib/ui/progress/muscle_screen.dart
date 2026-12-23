// Un muscle (E06, story 9, maquettes 17.1 à 17.3) : son statut et sa cible, la semaine en cours face à sa cible
// (E06-REQ-53.1, 53.2), ses semaines passées en séries brutes, sans cible (E06-REQ-53.3, D19), puis ses exercices avec
// leur tendance et ses formats (E06-REQ-52.2), qui ouvrent l'exercice (E06-REQ-52.3). Un muscle à maintenir qui tient
// le dit (E06-REQ-46.3). Deload et cible atteinte se lisent par un mot ou une icône, pas la couleur seule
// (E06-REQ-74). Tout est lu sur le téléphone (INV-5).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import 'lift_format.dart';
import 'lifts_screen.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class MuscleScreen extends StatelessWidget {
  const MuscleScreen({super.key, required this.viewModel, required this.muscle, this.backLabel = En.progressTitle});
  final ProgressViewModel viewModel;

  /// null : la route ne nomme aucun muscle connu.
  final Muscle? muscle;

  /// Le nom de l'écran d'avant : Progress, ou la liste des exercices.
  final String backLabel;

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: backLabel,
    viewModel: viewModel,
    builder: (context, overview) {
      final muscle = this.muscle == null ? null : overview.muscleOf(this.muscle!);
      if (muscle == null) return const [NoteText(En.muscleNotFollowed)];
      final name = En.muscleName(muscle.muscle);
      final group = overview.liftGroupOf(muscle.muscle);
      final lifts = group?.lifts ?? const <LiftOverview>[], formats = group?.formats ?? const <ExerciseFormat>[];
      final isHolding = muscle.status == MuscleStatus.maintain && lifts.any((l) => l.trend == LiftTrend.holding);
      return [
        DisplayTitle(name, size: 40),
        if ((muscle.status, muscle.targetSets) case (final status?, final target?) when target > 0) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: MuscleAimTag(key: const ValueKey('muscle-aim'), status: status, target: target),
          ),
        ],
        const SizedBox(height: 20),
        _ThisWeekCard(muscle: muscle, isDeload: overview.week.isDeload, workoutsLeft: overview.week.remainingSessions),
        const SizedBox(height: 24),
        const _Header(En.pastWeeksTitle),
        const NoteText(En.pastWeeksNote),
        const SizedBox(height: 12),
        _PastWeeks(muscle: muscle, day: overview.day),
        const SizedBox(height: 24),
        const _Header(En.liftsTitle),
        const NoteText(En.liftsPeriod),
        const SizedBox(height: 12),
        if (lifts.isEmpty && formats.isEmpty)
          NoteText(En.noMuscleLift(muscle.muscle), key: const ValueKey('muscle-no-lift'))
        else ...[
          for (final (i, lift) in lifts.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            FluideTile(
              padding: EdgeInsets.zero,
              child: LiftRow(
                lift: lift,
                day: overview.day,
                hasChevron: true,
                backLabel: name,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
          for (final (i, format) in formats.indexed) ...[
            if (i > 0 || lifts.isNotEmpty) const SizedBox(height: 8),
            FluideTile(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: FormatRow(muscle: muscle.muscle, format: format),
            ),
          ],
        ],
        if (isHolding) ...[const SizedBox(height: 24), const _HoldingNote()],
      ];
    },
  );
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(header: true, child: DisplayText(text, size: 24));
}

/// La semaine en cours (17.1, 17.3) : ses séries face à sa cible, divisée en deload, la jauge, puis ce qui reste à faire,
/// ou la coche et « Target reached this week ». Sans cible : ses séries seules, sans jauge.
class _ThisWeekCard extends StatelessWidget {
  const _ThisWeekCard({required this.muscle, required this.isDeload, required this.workoutsLeft});
  final MuscleOverview muscle;
  final bool isDeload;
  final int workoutsLeft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final gap = muscle.gap, done = muscle.setsThisWeek;
    return FluideTile(
      key: const ValueKey('muscle-this-week'),
      padding: const EdgeInsets.all(16),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(isDeload ? En.thisWeekDeload : En.thisWeek, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                // Le chiffre est déjà grand : il suit le texte du téléphone jusqu'à × 1,3 seulement.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: DisplayTitle.maxTextScale,
                  child: DisplayText('$done', size: 40),
                ),
                Text(gap == null ? En.setsWord(done) : En.ofTargetSets(gap.target), style: theme.textTheme.titleMedium),
              ],
            ),
            if (gap == null) ...[
              const SizedBox(height: 8),
              const NoteText(En.noTargetThisWeek),
            ] else ...[
              const SizedBox(height: 12),
              MuscleGauge(done: gap.done, target: gap.target),
              const SizedBox(height: 12),
              if (gap.isLate)
                NoteText(
                  En.muscleToGo(
                    gap.missing,
                    workoutsLeft: workoutsLeft,
                    isMaintain: muscle.status == MuscleStatus.maintain,
                  ),
                )
              else
                Row(
                  key: const ValueKey('muscle-target-reached'),
                  children: [
                    FluideIcon(FluideIcons.check, color: accents.done),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        En.targetReachedThisWeek,
                        style: theme.textTheme.titleMedium?.copyWith(color: accents.done),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Les semaines finies, la plus ancienne d'abord (17.1) : la date, « Deload » en jaune dessous, une barre rapportée à
/// la semaine la plus chargée, jaune en deload, vide sans série, et « 10 sets ». Aucune cible (D19). Aucune semaine
/// finie : une phrase.
class _PastWeeks extends StatelessWidget {
  const _PastWeeks({required this.muscle, required this.day});
  final MuscleOverview muscle;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final weeks = muscle.pastWeeks;
    if (weeks.isEmpty) {
      // Jamais travaillé : aucune semaine à montrer ; travaillé pour la première fois cette semaine : la suite viendra.
      return NoteText(
        muscle.weeks.isEmpty ? En.noMuscleSets : En.noPastWeeks,
        key: const ValueKey('muscle-no-past-weeks'),
      );
    }
    final most = weeks.fold(1, (n, w) => w.sets > n ? w.sets : n);
    return FluideTile(
      key: const ValueKey('muscle-past-weeks'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final week in weeks) _PastWeekRow(week: week, most: most, day: day)],
      ),
    );
  }
}

class _PastWeekRow extends StatelessWidget {
  const _PastWeekRow({required this.week, required this.most, required this.day});
  final MuscleWeek week;
  final int most;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, isLarge = usesLargeText(context);
    final date = formatLiftDate(week.monday, day: day);
    final dateColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(date, style: theme.textTheme.bodySmall),
        if (week.isDeload) Text(En.deload, style: theme.textTheme.bodySmall?.copyWith(color: scheme.tertiary)),
      ],
    );
    final bar = ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(8)),
      child: SizedBox(
        height: 8,
        // La piste à 3:1 sur la carte (E06-REQ-74.2) : une semaine sans série se voit vide.
        child: ColoredBox(
          color: scheme.outline,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: week.sets / most,
            child: DecoratedBox(
              key: ValueKey('muscle-week-bar-${mondayKey(week.monday)}'),
              decoration: BoxDecoration(
                color: week.isDeload ? scheme.tertiary : scheme.onSurfaceVariant,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
            ),
          ),
        ),
      ),
    );
    final sets = Text(
      En.setsCount(week.sets),
      textAlign: TextAlign.end,
      style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurface),
    );
    return Semantics(
      key: ValueKey('muscle-week-${mondayKey(week.monday)}'),
      container: true,
      label: En.muscleWeekLabel(date, week.sets, isDeload: week.isDeload),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: isLarge
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [dateColumn, sets],
                    ),
                    const SizedBox(height: 4),
                    bar,
                  ],
                )
              : Row(
                  children: [
                    SizedBox(width: MediaQuery.textScalerOf(context).scale(72), child: dateColumn),
                    const SizedBox(width: 12),
                    Expanded(child: bar),
                    const SizedBox(width: 12),
                    ConstrainedBox(constraints: const BoxConstraints(minWidth: 56), child: sets),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Un muscle à maintenir qui tient (17.2, E06-REQ-46.3) : ce que veut dire « Holding ».
class _HoldingNote extends StatelessWidget {
  const _HoldingNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    return MergeSemantics(
      key: const ValueKey('muscle-holding-note'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(En.trendName(LiftTrend.holding), style: theme.textTheme.titleMedium?.copyWith(color: accents.done)),
          const SizedBox(height: 4),
          const NoteText(En.holdingNote),
        ],
      ),
    );
  }
}
