// Un exercice (E06, stories 8 et 11, maquettes 18.3 à 18.6) : sa tendance sur les 6 dernières semaines et son écart
// concret (E06-REQ-45, 47), les séries écartées pour un autre matériel (E06-REQ-51.5), ses barres sur tout son historique
// (E06-REQ-14.2, 48), ses records à clé égale (E06-REQ-60), puis chaque semaine, qui ouvre la séance de sa meilleure
// série. Une baisse sur un muscle à maintenir se dit sans reproche (E06-REQ-46.2). Aucun score ni 1RM estimé
// (E06-REQ-44.7).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../../utils/result.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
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
        _RecordsSection(viewModel: viewModel, exerciseId: exerciseId, liftKey: progress.key, overview: overview),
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

/// « Records » (18.3 à 18.6, E06-REQ-60), lus à l'ouverture de l'écran puis à chaque nouvelle lecture de Progress : une
/// séance corrigée ou supprimée les change (E06-REQ-60.3). Progress ne les calcule pas pour chaque exercice (O6.2). Rien
/// tant qu'ils ne sont pas lus, ni si leur lecture échoue : le reste de l'écran ne dépend pas d'eux.
class _RecordsSection extends StatefulWidget {
  const _RecordsSection({
    required this.viewModel,
    required this.exerciseId,
    required this.liftKey,
    required this.overview,
  });
  final ProgressViewModel viewModel;
  final String exerciseId;
  final LiftKey liftKey;

  /// La lecture de Progress affichée : une nouvelle relit les records.
  final ProgressOverview overview;

  @override
  State<_RecordsSection> createState() => _RecordsSectionState();
}

class _RecordsSectionState extends State<_RecordsSection> {
  LiftRecords? _records;

  /// La dernière lecture demandée : une réponse plus ancienne, arrivée après, ne l'écrase pas.
  int _reading = 0;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void didUpdateWidget(_RecordsSection old) {
    super.didUpdateWidget(old);
    if (!identical(old.overview, widget.overview) ||
        old.exerciseId != widget.exerciseId ||
        old.liftKey != widget.liftKey) {
      _read();
    }
  }

  Future<void> _read() async {
    final reading = ++_reading;
    final result = await widget.viewModel.readRecords(widget.exerciseId, widget.liftKey);
    if (!mounted || reading != _reading) return;
    // Une lecture ratée garde ce qui était affiché.
    if (result case Ok(:final value)) setState(() => _records = value);
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    if (records == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Semantics(header: true, child: const DisplayText(En.recordsTitle, size: 24)),
        const SizedBox(height: 4),
        const NoteText(En.sameEquipmentOnly),
        const SizedBox(height: 12),
        _Records(records: records, day: widget.overview.day),
      ],
    );
  }
}

/// Les records de l'exercice à sa clé (18.3 à 18.6, E06-REQ-60) : une rangée par record, son nom, sa valeur et le jour de
/// sa séance. Sans record : « No record yet » et la série à battre (E06-REQ-60.2) ; records partiels : la série jamais
/// battue en dernière rangée, comme série à battre.
class _Records extends StatelessWidget {
  const _Records({required this.records, required this.day});
  final LiftRecords records;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), isLarge = usesLargeText(context);
    if (records.isEmpty) {
      final toBeat = records.toBeat;
      final set = formatSet(toBeat.set.weightKg, toBeat.set.reps, toBeat.equipment, toBeat.set.pulleyRatio);
      final date = formatLiftDate(toBeat.performedAt, day: day);
      return FluideTile(
        key: const ValueKey('lift-records'),
        padding: const EdgeInsets.all(16),
        child: MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FluideIcon(FluideIcons.trophy, size: 20, color: FluideAccents.of(context).textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(En.noRecordYet, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    NoteText(
                      records.sessions == 1
                          ? En.firstTimeToBeat(set, date)
                          : En.bestSoFarToBeat(
                              set,
                              date,
                              isFirstTime: records.isFirstSession,
                              nextReps: records.nextReps,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    final all = records.all, unbeaten = records.unbeaten;
    final rows = [
      for (final r in all) _RecordRow(kind: r.kind, set: r.set, day: day, isLarge: isLarge),
      if (unbeaten != null)
        _RecordRow(kind: records.toBeatKind, set: unbeaten, day: day, isLarge: isLarge, isBeaten: false),
    ];
    return FluideTile(
      key: const ValueKey('lift-records'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: theme.colorScheme.outlineVariant),
            row,
          ],
        ],
      ),
    );
  }
}

/// Un record : le trophée, son nom, sa valeur, et le jour à droite ; texte agrandi : le jour passe sous la valeur. Un
/// seul nœud pour le lecteur d'écran : « Best set: 80 kg × 12, Nov 17 ». [isBeaten] faux : la série jamais battue des
/// records partiels, trophée éteint, « Best set to beat ».
class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.kind,
    required this.set,
    required this.day,
    required this.isLarge,
    this.isBeaten = true,
  });
  final LiftRecordKind kind;
  final LiftSet set;
  final DateTime day;
  final bool isLarge, isBeaten;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = isBeaten ? En.recordKindName(kind) : En.toBeatName(kind), value = formatRecordValue(kind, set);
    final date = formatLiftDate(set.performedAt, day: day);
    final dateText = Text(date, style: theme.textTheme.bodySmall);
    return Semantics(
      key: ValueKey(isBeaten ? 'lift-record-${kind.name}' : 'lift-record-to-beat'),
      container: true,
      label: En.recordRowLabel(name, value, date),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              FluideIcon(
                FluideIcons.trophy,
                size: 20,
                color: isBeaten ? theme.colorScheme.tertiary : FluideAccents.of(context).textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.bodySmall),
                    Text(value, style: theme.textTheme.titleMedium),
                    if (isLarge) dateText,
                  ],
                ),
              ),
              if (!isLarge) ...[const SizedBox(width: 8), dateText],
            ],
          ),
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
