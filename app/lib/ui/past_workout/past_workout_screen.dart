// Une séance passée, rouverte depuis le calendrier (E06, story 7 ; maquettes 16.2 et 16.4) : son nom, son jour, son
// lieu et ce qu'elle a fait, une carte par exercice avec ses séries à toucher pour les corriger, une carte par format
// (Tabata, EMOM, AMRAP) sans série à corriger, puis « Delete workout », qui demande confirmation dans une feuille. Une
// série qui a battu un record porte son nom, en or (story 11, E06-REQ-40.6).
// Une séance disparue le dit, avec un chemin de retour.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/past_workout.dart';
import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/formatters.dart';
import 'past_workout_view_model.dart';

class PastWorkoutScreen extends StatefulWidget {
  const PastWorkoutScreen({super.key, required this.viewModel, this.backLabel = En.calendarTitle});
  final PastWorkoutViewModel viewModel;

  /// L'écran où revient la flèche : le calendrier complet, ou Progress pour son mini-calendrier.
  final String backLabel;

  @override
  State<PastWorkoutScreen> createState() => _PastWorkoutScreenState();
}

class _PastWorkoutScreenState extends State<PastWorkoutScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.delete.addListener(_onDeleted);
  }

  @override
  void dispose() {
    widget.viewModel.delete.removeListener(_onDeleted);
    super.dispose();
  }

  /// Supprimée : retour au calendrier, qui ne la montre plus (E06-REQ-42.2).
  void _onDeleted() {
    final delete = widget.viewModel.delete;
    if (delete.completed && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return PastWorkoutFrame(
      backLabel: widget.backLabel,
      child: switch (vm.workout) {
        final workout? => _PastWorkoutBody(vm: vm, workout: workout),
        null when vm.loading => const SizedBox.shrink(),
        null when vm.failed => _Problem(message: En.pastWorkoutReadError, onRetry: vm.retry),
        null => const _Problem(message: En.workoutGone),
      },
    );
  }
}

/// Le cadre des écrans d'une séance passée : la flèche retour et son libellé, puis le contenu qui défile.
class PastWorkoutFrame extends StatelessWidget {
  const PastWorkoutFrame({super.key, required this.backLabel, required this.child, this.bottom});
  final String backLabel;
  final Widget child;

  /// Toujours visible en bas : « Save » de la correction.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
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
                    key: const ValueKey('past-back'),
                    icon: FluideIcons.caretLeft,
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => context.pop(),
                    size: roundButtonMedium,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      backLabel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 8, 20, bottom == null ? 24 + inset : 24),
                child: child,
              ),
            ),
            if (bottom case final bottom?) Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + inset), child: bottom),
          ],
        ),
      ),
    );
  }
}

/// Une séance ou une série qui n'est plus là, ou illisible : le dire, et revenir au calendrier.
class _Problem extends StatelessWidget {
  const _Problem({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('past-workout-problem'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ErrorTile(message, icon: FluideIcons.warning),
      const SizedBox(height: 16),
      if (onRetry case final onRetry?) ...[
        PrimaryButton(label: En.tryAgain, onPressed: onRetry),
        const SizedBox(height: 8),
      ],
      FlatActionButton(
        key: const ValueKey('back-to-calendar'),
        label: En.backToCalendar,
        onPressed: () => context.go(Routes.progressCalendar),
      ),
    ],
  );
}

/// Ce qu'une séance a fait : « 21 sets + Shoulders Tabata ».
String pastWorkoutAmount(PastWorkout workout) => En.workoutAmount(
  sets: workout.seriesSets,
  rounds: workout.formatEntries.fold(0, (n, e) => n + e.sets.length),
  formats: [for (final e in workout.formatEntries) _formatTitle(e)],
);

/// Le nom d'une carte de format : « Shoulders Tabata », ou le nom de son circuit.
String _formatTitle(WorkoutEntry entry) => entry.isCircuit
    ? entry.name
    : [if (entry.muscle case final m?) En.muscleName(m), En.formatName(entry.format)].join(' ');

class _PastWorkoutBody extends StatelessWidget {
  const _PastWorkoutBody({required this.vm, required this.workout});
  final PastWorkoutViewModel vm;
  final PastWorkout workout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final series = workout.seriesEntries, formats = workout.formatEntries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: DisplayTitle(workout.name, size: 40)),
        const SizedBox(height: 4),
        NoteText(
          En.pastWorkoutSummary(
            day: workout.startedAt,
            place: workout.place,
            isDeload: workout.isDeload,
            amount: pastWorkoutAmount(workout),
          ),
        ),
        if (series.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              FluideIcon(FluideIcons.pencil, size: 16, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              const Expanded(child: NoteText(En.pastWorkoutHint)),
            ],
          ),
        ],
        for (final entry in series) ...[
          const SizedBox(height: 16),
          _ExerciseCard(vm: vm, workout: workout, entry: entry),
        ],
        for (final entry in formats) ...[const SizedBox(height: 16), _FormatCard(entry: entry)],
        const SizedBox(height: 32),
        ListenableBuilder(
          listenable: vm.delete,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (vm.delete.error) ...[
                const ErrorTile(En.deleteWorkoutError, key: ValueKey('delete-error')),
                const SizedBox(height: 8),
              ],
              OutlineActionButton(
                key: const ValueKey('delete-workout'),
                label: En.deleteWorkout,
                height: 48,
                isDanger: true,
                onPressed: vm.delete.running ? null : () => _confirmDelete(context, vm, workout),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// « Delete this workout? » (16.4) : supprimer, ou la garder.
Future<void> _confirmDelete(BuildContext context, PastWorkoutViewModel vm, PastWorkout workout) async {
  final isConfirmed =
      await showFluideSheet<bool>(
        context,
        builder: (context) => FluideSheet(
          title: En.deleteWorkoutTitle,
          actions: [
            OutlineActionButton(
              key: const ValueKey('confirm-delete'),
              label: En.delete,
              height: 48,
              isDanger: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            FlatActionButton(
              key: const ValueKey('keep-workout'),
              label: En.keepIt,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
          children: [
            Text(
              En.deleteWorkoutSummary(workout.name, workout.startedAt, pastWorkoutAmount(workout)),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const NoteText(En.deleteWorkoutBody),
          ],
        ),
      ) ??
      false;
  if (isConfirmed) await vm.delete.execute();
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.vm, required this.workout, required this.entry});
  final PastWorkoutViewModel vm;
  final PastWorkout workout;
  final WorkoutEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final planned = _plannedOf(entry);
    return FluideTile(
      key: ValueKey('past-entry-${entry.id}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name, style: theme.textTheme.titleMedium),
                if (entry.muscle case final muscle?) NoteText(En.muscleName(muscle)),
                if (planned != null) NoteText(En.plannedLine(planned), key: ValueKey('planned-${entry.id}')),
              ],
            ),
          ),
          const SizedBox(height: 4),
          for (final (i, set) in entry.sets.indexed)
            _SetRow(
              number: i + 1,
              set: set,
              entry: entry,
              records: workout.records[set.id] ?? const [],
              onTap: () => context.push(Routes.pastSet(workout.id, set.id)),
            ),
        ],
      ),
    );
  }
}

/// Ce que la séance prévoyait pour [entry], copié au lancement : « 4 × 8–10 · 80 kg ». Une entrée importée de la PWA
/// n'a rien de prévu : pas de ligne.
String? _plannedOf(WorkoutEntry entry) {
  final range = switch ((entry.repsMin, entry.repsMax)) {
    (final min?, final max?) when min != max => '$min–$max',
    (final min?, _) => '$min',
    (_, final max?) => '$max',
    _ => null,
  };
  final sets = entry.plannedSets;
  final parts = [
    if (sets != null && range != null) '$sets × $range' else if (sets != null) En.countSets(sets) else ?range,
    if (entry.plannedWeightKg case final kg?) formatLoad(kg, entry.equipment),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// Une série touchable : « 1   80 kg × 10   RPE 8 › », toute la ligne fait au moins 44 de haut. Une série qui a battu
/// un record porte son étiquette dorée entre la série et le RPE (16.2, E06-REQ-40.6) ; texte agrandi : dessous.
class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.number,
    required this.set,
    required this.entry,
    required this.onTap,
    this.records = const [],
  });
  final int number;
  final NotedSet set;
  final WorkoutEntry entry;
  final VoidCallback onTap;

  /// Les records qu'elle a battus, contre les séances d'avant.
  final List<LiftRecordKind> records;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final load = formatSet(set.weightKg, set.reps, entry.equipment, set.pulleyRatio);
    final rpe = set.rpe;
    final loadText = Text(load, style: theme.textTheme.bodyLarge);
    return Semantics(
      button: true,
      label: En.pastSetLabel(
        number,
        [load, if (rpe != null) En.rpeOf(rpe), if (records.isNotEmpty) En.recordTagLabel(records)].join(' · '),
      ),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('past-set-${set.id}'),
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                SizedBox(width: 24, child: Text('$number', style: theme.textTheme.bodySmall)),
                Expanded(
                  child: records.isEmpty
                      ? loadText
                      : usesLargeText(context)
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            loadText,
                            const SizedBox(height: 4),
                            _RecordTag(key: ValueKey('record-tag-${set.id}'), records: records),
                          ],
                        )
                      : Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            loadText,
                            _RecordTag(key: ValueKey('record-tag-${set.id}'), records: records),
                          ],
                        ),
                ),
                if (rpe != null) ...[const SizedBox(width: 8), Text(En.rpeOf(rpe), style: theme.textTheme.bodySmall)],
                const SizedBox(width: 4),
                FluideIcon(FluideIcons.caretRight, color: theme.colorScheme.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// L'étiquette d'une série record (16.2) : le trophée et le nom du record, « Best set · Heaviest », en or.
class _RecordTag extends StatelessWidget {
  const _RecordTag({super.key, required this.records});
  final List<LiftRecordKind> records;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: scheme.tertiaryContainer, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FluideIcon(FluideIcons.trophy, size: 16, color: scheme.tertiary),
          const SizedBox(width: 4),
          Flexible(child: DisplayText(En.recordTag(records), size: 16, color: scheme.tertiary)),
        ],
      ),
    );
  }
}

/// Un format fait (Tabata, EMOM, AMRAP, circuit) : ses rounds et ses charges, ce qu'il compte (AD-4), sans série à
/// corriger ici ; il n'entre pas dans les tendances (E06-REQ-44).
class _FormatCard extends StatelessWidget {
  const _FormatCard({required this.entry});
  final WorkoutEntry entry;

  @override
  Widget build(BuildContext context) {
    final counted = countedSets(entry.format, entry.sets.length, workSeconds: entry.workSeconds);
    return FluideTile(
      key: ValueKey('past-format-${entry.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_formatTitle(entry), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          NoteText(formatRoundsLine(entry)),
          const SizedBox(height: 4),
          NoteText(En.countsAsSetsFor(counted, entry.muscle)),
        ],
      ),
    );
  }
}

/// Les rounds d'un format et leurs charges : « 10 rounds · 6 at 5 kg, 4 at 8 kg · 12 reps each ». Une seule charge :
/// « 10 rounds · 5 kg » ; reps différentes d'un round à l'autre : pas de « each ».
String formatRoundsLine(WorkoutEntry entry) {
  final loads = <double, int>{};
  for (final set in entry.sets) {
    loads[set.weightKg] = (loads[set.weightKg] ?? 0) + 1;
  }
  final isBodyweight = loads.length == 1 && loads.keys.single == 0;
  final reps = {for (final set in entry.sets) set.reps};
  return [
    En.rounds(entry.sets.length),
    if (!isBodyweight)
      loads.length == 1
          ? formatLoad(loads.keys.single, entry.equipment)
          : [for (final MapEntry(:key, :value) in loads.entries) En.roundsAt(value, formatLoad(key, entry.equipment))]
                .join(', '),
    if (reps.length == 1) En.repsEach(reps.single),
  ].join(' · ');
}
