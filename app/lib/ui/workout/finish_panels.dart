// Terminer (maquettes 5.1 à 5.5, 20.1) : toutes les séries faites, le bilan et ses records, et les feuilles qui
// enregistrent ou abandonnent.
// C'est la seule sortie d'une séance (E02-REQ-46).

import 'package:fluide_engine/fluide_engine.dart' show LiftRecord, NextLoad;
import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import '../progress/lift_format.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

/// Tout est fait : chaque série se corrige encore, puis la séance s'enregistre sans autre question (E02-REQ-46.4).
class AllDonePanel extends StatelessWidget {
  const AllDonePanel({super.key, required this.vm, required this.onFinish});
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) => WorkoutFrame(
    vm: vm,
    scrollId: 'all-done',
    header: WorkoutHeader(vm: vm, onFinish: onFinish),
    actions: SizedBox(
      width: double.infinity,
      child: PrimaryButton(
        key: const ValueKey('save-workout'),
        label: En.saveWorkout,
        onPressed: vm.finish.running ? null : vm.saveAllDone,
      ),
    ),
    children: [
      const ResultValue(En.allSetsDone, textKey: ValueKey('all-done')),
      const SizedBox(height: 4),
      NoteText(En.allSetsDoneBody(vm.savedSetCount, vm.elapsedMinutes), align: TextAlign.center),
      const SizedBox(height: 20),
      for (final e in vm.workout!.entries)
        if (e.sets.isNotEmpty) ...[
          Text(e.name, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ChipGrid(
            columns: 3,
            chips: [
              for (final (i, set) in e.sets.indexed)
                NotedSetChip(vm: vm, entry: e, set: set, number: i + 1, showsLoad: true),
            ],
          ),
          const SizedBox(height: 12),
        ],
    ],
  );
}

/// Bilan de la séance enregistrée (E02-REQ-23).
class SummaryPanel extends StatelessWidget {
  const SummaryPanel({super.key, required this.vm, required this.onHome});
  final WorkoutViewModel vm;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), summary = vm.summary!;
    return WorkoutFrame(
      vm: vm,
      scrollId: 'summary',
      gap: 4,
      header: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(En.summaryOverline(summary.startedAt), style: theme.textTheme.bodySmall),
      ),
      // La barre fixe du bas, hors du défilement, même sur un long bilan (E02-REQ-79.1).
      actions: SizedBox(
        width: double.infinity,
        child: PrimaryButton(key: const ValueKey('back-home'), label: En.backHome, onPressed: onHome),
      ),
      children: [
        DisplayTitle(summary.name, size: 56),
        const SizedBox(height: 16),
        SummaryFacts(summary: summary),
        SummaryRecords(summary: summary),
        SummaryProgress(summary: summary),
        const SizedBox(height: 20),
        FluideTile(
          radius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, e) in summary.entries.indexed) ...[
                if (i > 0) const SizedBox(height: 12),
                SummaryEntry(
                  entry: e,
                  next: summary.nextLoads[e.id],
                  nextRoundReps: summary.nextRoundReps[e.id],
                  nextAmrap: summary.nextAmraps[e.id],
                ),
              ],
              // Les exercices sautés, en gris sous ceux qui sont faits (E02-REQ-73.1).
              for (final (i, e) in summary.notStarted.indexed) ...[
                if (i > 0 || summary.entries.isNotEmpty) const SizedBox(height: 12),
                NotStartedEntry(entry: e),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Durée, séries et volume de la séance enregistrée, en tête du bilan (E02-REQ-77.1). Les exercices pas commencés ne
/// comptent dans aucun chiffre (E02-REQ-73.1). Texte agrandi : une tuile par ligne.
class SummaryFacts extends StatelessWidget {
  const SummaryFacts({super.key, required this.summary});
  final FinishedWorkout summary;

  @override
  Widget build(BuildContext context) {
    final sets = summary.entries.fold(0, (sum, e) => sum + e.sets.length);
    final minutes = summary.endedAt.difference(summary.startedAt).inMinutes;
    final isLarge = usesLargeText(context);
    final facts = [
      FactTile(value: '$minutes', caption: En.minutesUnit(minutes), size: 40),
      FactTile(value: '$sets', caption: En.setsUnit(sets), size: 40, color: FluideAccents.of(context).done),
      FactTile(value: formatVolume(workoutVolumeKg(summary.entries)), caption: En.volumeUnit, size: 40),
    ];
    return Flex(
      key: const ValueKey('summary-facts'),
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

/// Les records battus par la séance (20.1, E06-REQ-59) : une carte dorée par exercice, une ligne par record, avec celui
/// qu'il bat. Un record à RPE 10 s'affiche comme les autres (E06-REQ-59.2). Rien sans record, ni si leur lecture a
/// échoué : la séance est enregistrée quand même.
class SummaryRecords extends StatelessWidget {
  const SummaryRecords({super.key, required this.summary});
  final FinishedWorkout summary;

  @override
  Widget build(BuildContext context) {
    final byExercise = <String, List<LiftRecord>>{};
    for (final r in summary.records) {
      byExercise.putIfAbsent(r.set.exerciseId, () => []).add(r);
    }
    if (byExercise.isEmpty) return const SizedBox.shrink();
    final names = <String, String>{};
    for (final e in summary.entries) {
      if (e.exerciseId case final id?) names.putIfAbsent(id, () => e.name);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, MapEntry(key: exerciseId, value: records)) in byExercise.entries.indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 20 : 12),
            child: _RecordCard(
              key: ValueKey('summary-record-$exerciseId'),
              name: names[exerciseId] ?? '',
              records: records,
              day: summary.startedAt,
            ),
          ),
      ],
    );
  }
}

/// « New record » (20.1) : le trophée, le nom de l'exercice, puis « Best set · 70 kg × 12 · was 70 kg × 11 on Dec 15 ».
/// Sur l'or, le texte reste clair (8,42:1) : jamais le gris le plus discret (3,6:1).
class _RecordCard extends StatelessWidget {
  const _RecordCard({super.key, required this.name, required this.records, required this.day});
  final String name;
  final List<LiftRecord> records;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), gold = theme.colorScheme.tertiary;
    String line(LiftRecord r) => En.recordLine(r.kind, formatRecordValue(r.kind, r.set), switch (r.previous) {
      final was? => En.recordWas(formatRecordValue(r.kind, was), formatLiftDate(was.performedAt, day: day)),
      null => null,
    });
    return FluideTile(
      color: theme.colorScheme.tertiaryContainer,
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Row(
              children: [
                FluideIcon(FluideIcons.trophy, size: 20, color: gold),
                const SizedBox(width: 8),
                Flexible(child: DisplayText(En.newRecord, size: 24, color: gold)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(name, style: theme.textTheme.titleMedium),
          for (final r in records) ...[
            const SizedBox(height: 4),
            Text(line(r), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

/// Les exercices dont la charge monte la prochaine fois, avec l'écart lu dans [NextLoad] (E02-REQ-78.1) ; rien du tout
/// si aucune ne monte : pas de phrase d'encouragement inventée.
class SummaryProgress extends StatelessWidget {
  const SummaryProgress({super.key, required this.summary});
  final FinishedWorkout summary;

  @override
  Widget build(BuildContext context) {
    // Une ligne par exercice : `finish()` met en commun les entrées d'un même exercice et donne à chacune le même
    // [NextLoad], calculé avec le rapport de poulie de la dernière. Ordre de première apparition, dernière entrée.
    final last = <String, WorkoutEntry>{};
    for (final e in summary.entries) {
      last[e.exerciseId ?? 'entry:${e.id}'] = e;
    }
    final rising = [
      for (final e in last.values)
        if (summary.nextLoads[e.id] case final next?)
          if (formatLoadIncrease(next, e) case final gap?) (entry: e, gap: gap),
    ];
    if (rising.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context), done = FluideAccents.of(context).done, isLarge = usesLargeText(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: FluideTile(
        key: const ValueKey('summary-progress'),
        radius: 20,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                En.summaryProgressTitle.toUpperCase(),
                semanticsLabel: En.summaryProgressTitle,
                style: theme.textTheme.bodySmall?.copyWith(color: done, fontWeight: FontWeight.w600),
              ),
            ),
            for (final (:entry, :gap) in rising) ...[
              const SizedBox(height: 8),
              _ProgressRow(
                key: ValueKey('progress:${entry.exerciseId ?? entry.id}'),
                isLarge: isLarge,
                name: Text(entry.name, style: theme.textTheme.titleMedium),
                increase: Text(En.loadIncrease(gap), style: theme.textTheme.bodyMedium?.copyWith(color: done)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Le nom, puis la hausse à droite ; texte agrandi : la hausse passe sous le nom.
class _ProgressRow extends StatelessWidget {
  const _ProgressRow({super.key, required this.isLarge, required this.name, required this.increase});
  final bool isLarge;
  final Widget name, increase;

  @override
  Widget build(BuildContext context) => isLarge
      ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [name, increase])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: name),
            const SizedBox(width: 12),
            increase,
          ],
        );
}

/// Exercice du bilan : son nom et ses séries, puis la charge et les reps de la prochaine fois (E03-REQ-15), et le
/// rapport du physique visé qui a gardé la charge (E03-REQ-12.1).
class SummaryEntry extends StatelessWidget {
  const SummaryEntry({super.key, required this.entry, this.next, this.nextRoundReps, this.nextAmrap});
  final WorkoutEntry entry;

  /// null : circuit ou format chronométré, dont la charge ne progresse pas ici.
  final NextLoad? next;

  /// Reps par round de la prochaine fois d'un EMOM ou d'un Tabata (E07-REQ-19) ; null sinon.
  final int? nextRoundReps;

  /// Tours visés et charge de la prochaine fois pour un exercice fait en AMRAP (E07-REQ-20) ; null sinon.
  final NextAmrap? nextAmrap;

  /// Ce qui est prévu la prochaine fois ; null si rien ne se calcule.
  String? get _nextTime {
    String load(double kg) => formatLoad(kg, entry.equipment);
    if (next case final next?) return En.nextTime(load(next.weightKg), next.reps);
    if (nextAmrap case (:final rounds, :final weightKg)) {
      return En.nextAmrap(rounds, weightKg == null ? null : load(weightKg));
    }
    // La charge de la séance type, qui ne bouge pas (E07-REQ-18), même si les rounds ont été faits plus lourd.
    final planned = entry.plannedWeightKg;
    return nextRoundReps == null ? null : En.nextRoundReps(nextRoundReps!, planned == null ? null : load(planned));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = entry.isTimed ? En.rounds(entry.sets.length) : En.summarySets(entry.sets.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text(entry.name, style: theme.textTheme.titleMedium)),
            const SizedBox(width: 12),
            Text(count, style: theme.textTheme.bodySmall),
          ],
        ),
        // En gris : le vert du bilan ne marque que ce qui monte, dans la carte du haut (E02-REQ-78.1).
        if (_nextTime case final text?) Text(text, style: theme.textTheme.bodySmall),
        if (next?.ratioGroup case final group?) Text(En.ratioKept(group), style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// Exercice du bilan dont rien n'a été enregistré : son nom et « Not started », en gris, sans prochaine fois
/// (E02-REQ-73.1).
class NotStartedEntry extends StatelessWidget {
  const NotStartedEntry({super.key, required this.entry});
  final WorkoutEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), muted = FluideAccents.of(context).textMuted;
    return Row(
      key: ValueKey('not-started:${entry.id}'),
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(entry.name, style: theme.textTheme.titleMedium?.copyWith(color: muted)),
        ),
        const SizedBox(width: 12),
        Text(En.notStartedTag, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
      ],
    );
  }
}

/// « Finish » (5.3, 5.5) : enregistrer, continuer ou abandonner ; sans série, il n'y a rien à enregistrer. Le chrono ou
/// le repos continue derrière la feuille, et elle suit les rounds qui se notent (E02-REQ-46.2).
Future<void> showFinishSheet(BuildContext context, WorkoutViewModel vm) async {
  final choice = await showFluideSheet<_FinishChoice>(
    context,
    builder: (context) => ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        void choose(_FinishChoice? choice) => Navigator.of(context).pop(choice);
        final hasSets = vm.workout?.hasSets ?? false;
        final discard = OutlineActionButton(
          key: const ValueKey('discard'),
          label: En.abandon,
          height: 48,
          isDanger: true,
          onPressed: () => choose(_FinishChoice.discard),
        );
        return FluideSheet(
          title: En.finishTitle,
          actions: hasSets
              ? [
                  PrimaryButton(
                    key: const ValueKey('save-workout'),
                    label: En.saveWorkout,
                    onPressed: () => choose(_FinishChoice.save),
                  ),
                  FlatActionButton(
                    key: const ValueKey('keep-going'),
                    label: En.keepGoing,
                    onPressed: () => choose(null),
                  ),
                  discard,
                ]
              : [
                  PrimaryButton(key: const ValueKey('keep-going'), label: En.keepGoing, onPressed: () => choose(null)),
                  discard,
                ],
          children: [
            NoteText(hasSets ? En.finishBody(vm.savedSetCount) : En.finishNoSets),
            // Sans série, tout est « pas commencé » : la phrase du dessus le dit déjà (E02-REQ-72.1).
            if (hasSets && vm.notStartedCount > 0) ...[
              const SizedBox(height: 8),
              NoteText(En.notStarted(vm.notStartedCount), key: const ValueKey('not-started')),
            ],
          ],
        );
      },
    ),
  );
  if (choice == _FinishChoice.save) await vm.finish.execute();
  if (choice != _FinishChoice.discard || !context.mounted) return;
  // Sans aucune série, il n'y a rien à perdre ; avec, l'abandon se confirme (E02-REQ-46.3).
  if (vm.loggedSetCount == 0 || await _confirmDiscard(context, vm)) await vm.abandon.execute();
}

enum _FinishChoice { save, discard }

Future<bool> _confirmDiscard(BuildContext context, WorkoutViewModel vm) async =>
    await showFluideSheet<bool>(
      context,
      builder: (context) => ListenableBuilder(
        listenable: vm,
        builder: (context, _) => FluideSheet(
          title: En.abandonTitle,
          actions: [
            PrimaryButton(
              key: const ValueKey('keep-going'),
              label: En.keepGoing,
              onPressed: () => Navigator.of(context).pop(false),
            ),
            OutlineActionButton(
              key: const ValueKey('confirm-discard'),
              label: En.abandonConfirm,
              height: 48,
              isDanger: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
          children: [NoteText(En.abandonBody(vm.loggedSetCount))],
        ),
      ),
    ) ??
    false;
