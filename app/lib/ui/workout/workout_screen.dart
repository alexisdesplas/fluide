// Écran de séance (E02-REQ-02) : toute la séance sur la route /workout, sans autre route.
// Structure des maquettes A‴ (Série à faire, Repos, Corriger une série, Terminer, Abandon, Bilan) dans le thème
// Material ; la DA pop viendra avec le design system, une barre de progression tient lieu de règle graduée.

import 'package:fluide_engine/fluide_engine.dart' show NextLoad;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../../utils/result.dart';
import '../core/formatters.dart';
import 'amrap_panel.dart';
import 'interval_panel.dart';
import 'replace_sheet.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key, required this.viewModel});
  final WorkoutViewModel viewModel;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  bool _leaving = false;

  WorkoutViewModel get vm => widget.viewModel;

  void _home() {
    if (_leaving) return;
    _leaving = true;
    context.go(Routes.home);
  }

  Future<void> _confirmFinish() async {
    if (!(vm.workout?.hasSets ?? false)) {
      // Rien à enregistrer : seule la sortie par l'abandon a un sens.
      return _confirmAbandon(message: En.finishNoSets);
    }
    final ok = await showConfirmSheet(
      context,
      title: En.finishTitle,
      message: En.finishBody,
      confirmLabel: En.finish,
      cancelLabel: En.keepGoing,
    );
    if (ok) await vm.finish.execute();
  }

  Future<void> _confirmAbandon({String message = En.abandonBody}) async {
    final ok = await showConfirmSheet(
      context,
      title: En.abandonTitle,
      message: message == En.abandonBody ? message : '$message\n\n${En.abandonBody}',
      confirmLabel: En.abandonConfirm,
      cancelLabel: En.keepGoing,
      destructive: true,
    );
    if (ok) await vm.abandon.execute();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final mode = vm.mode;
        if (mode == WorkoutMode.gone) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _home();
          });
        }
        final body = switch (mode) {
          WorkoutMode.loading || WorkoutMode.gone => const Center(child: CircularProgressIndicator()),
          WorkoutMode.toDo => _toDo(context),
          WorkoutMode.timed => _timed(context),
          WorkoutMode.interval => IntervalPanel(vm: vm, footer: [_arrows(), ..._endButtons()]),
          WorkoutMode.amrap => AmrapPanel(vm: vm, footer: [_arrows(), ..._endButtons()]),
          WorkoutMode.rest => _rest(context),
          WorkoutMode.correct => _correct(context),
          WorkoutMode.allDone => _allDone(context),
          WorkoutMode.summary => _summary(context),
        };
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            leading: mode == WorkoutMode.summary
                ? null
                : IconButton(tooltip: En.workoutClose, icon: const Icon(Icons.close), onPressed: _home),
            title: Text(vm.summary?.name ?? vm.workout?.name ?? ''),
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (vm.message case final message?) MessageBanner(message: message, onClose: vm.clearMessage),
                if (vm.restOver && mode != WorkoutMode.rest && mode != WorkoutMode.summary) const RestOverBanner(),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _endButtons() => [
    const SizedBox(height: 32),
    OutlinedButton(onPressed: vm.finish.running ? null : _confirmFinish, child: const Text(En.finish)),
    const SizedBox(height: 8),
    TextButton(onPressed: vm.abandon.running ? null : _confirmAbandon, child: const Text(En.abandon)),
  ];

  Widget _arrows() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      IconButton.outlined(
        tooltip: En.previousExercise,
        icon: const Icon(Icons.chevron_left),
        onPressed: vm.hasPrevious ? () => vm.goToEntry.execute(-1) : null,
      ),
      IconButton.outlined(
        tooltip: En.nextExercise,
        icon: const Icon(Icons.chevron_right),
        onPressed: vm.hasNext ? () => vm.goToEntry.execute(1) : null,
      ),
    ],
  );

  // ——— Série à faire (E02-REQ-03 à 07)

  Widget _toDo(BuildContext context) {
    final theme = Theme.of(context);
    final entry = vm.entry!;
    final draft = vm.draft!;
    final superset = vm.superset;
    final noteButton = SizedBox(
      height: 64,
      child: FilledButton(
        key: const ValueKey('note-set'),
        onPressed: vm.noteSet.execute,
        child: const Text(En.setDone),
      ),
    );
    final content = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (superset != null) _roundBand(superset),
        ExercisePhotos(assets: entry.photoAssets),
        Text(_setLabel(entry, superset), style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(entry.name, style: theme.textTheme.headlineSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
        Text(En.plannedReps(formatEntryPrescription(entry)), style: theme.textTheme.bodyMedium),
        if (vm.canReplace) ...[const SizedBox(height: 8), _actions(entry)],
        const SizedBox(height: 24),
        ValueStepper(
          label: En.load,
          value: formatLoadWithPulley(draft.weightKg, entry.equipment, entry.pulleyRatio),
          decreaseLabel: En.lighter,
          increaseLabel: En.heavier,
          onDecrease: vm.lighter,
          onIncrease: vm.heavier,
        ),
        const SizedBox(height: 16),
        ValueStepper(
          label: En.repsLabel,
          value: '${draft.reps}',
          decreaseLabel: En.fewerReps,
          increaseLabel: En.moreReps,
          onDecrease: vm.fewerReps,
          onIncrease: vm.moreReps,
        ),
        const SizedBox(height: 16),
        RpeChips(selected: draft.rpe, onToggle: vm.toggleRpe),
        if (superset == null) ...[const SizedBox(height: 24), noteButton],
        const SizedBox(height: 16),
        _arrows(),
        DoneSets(entry: entry, onTap: vm.startCorrection),
        ..._endButtons(),
      ],
    );
    if (superset == null) return content;
    // La bande du tour allonge l'écran : la suite et « Série faite » restent sous le pouce, sans défiler.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: content),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SupersetNextLine(superset: superset),
              const SizedBox(height: 8),
              noteButton,
            ],
          ),
        ),
      ],
    );
  }

  // ——— Superset (E07-REQ-16) : le tour remplace le numéro de série

  String _setLabel(WorkoutEntry entry, Superset? superset) =>
      superset == null ? En.setOf(vm.setNumber, entry.targetSets) : En.roundOf(superset.round, superset.rounds);

  Widget _roundBand(Superset superset) => RoundBand(
    title: superset.members.length > 2 ? En.triset : En.superset,
    tiles: vm.roundTiles,
    onCorrect: vm.startCorrection,
    onOpen: vm.openEntry.execute,
  );

  // ——— Remplacer et favori (E02-REQ-13 à 20) : rangée d'actions sous le nom (maquette 392:27672)

  Widget _actions(WorkoutEntry entry) => Row(
    children: [
      OutlinedButton.icon(
        key: const ValueKey('replace'),
        onPressed: vm.loadReplacements.running || vm.replace.running ? null : _openReplace,
        icon: const Icon(Icons.swap_horiz),
        label: const Text(En.replaceExercise),
      ),
      const SizedBox(width: 8),
      IconButton.outlined(
        key: const ValueKey('favorite'),
        tooltip: entry.isFavorite ? En.removeFavorite : En.addFavorite,
        isSelected: entry.isFavorite,
        icon: const Icon(Icons.star_border),
        selectedIcon: const Icon(Icons.star),
        onPressed: vm.toggleFavorite.running ? null : _toggleFavorite,
      ),
    ],
  );

  Future<void> _openReplace() async {
    await vm.loadReplacements.execute();
    if (!mounted) return;
    final choices = switch (vm.loadReplacements.result) {
      Ok(:final value?) => value,
      _ => null,
    };
    if (choices == null) return;
    final choice = await showReplaceSheet(context, choices);
    if (choice == null || !mounted) return;
    await vm.replace.execute(choice);
    _showConfirmation();
  }

  Future<void> _toggleFavorite() async {
    await vm.toggleFavorite.execute();
    _showConfirmation();
  }

  void _showConfirmation() {
    final text = vm.confirmation;
    if (text == null || !mounted) return;
    vm.clearConfirmation();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ——— Pas encore mené : un circuit en séries

  Widget _timed(BuildContext context) {
    final theme = Theme.of(context);
    final entry = vm.entry!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ExercisePhotos(assets: entry.photoAssets),
        Text(En.formatName(entry.format), style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(entry.name, style: theme.textTheme.headlineSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 16),
        Text(En.formatComingTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(En.formatComingBody, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 24),
        SizedBox(
          height: 64,
          child: FilledButton(onPressed: vm.passTimed.execute, child: const Text(En.next)),
        ),
        const SizedBox(height: 16),
        _arrows(),
        ..._endButtons(),
      ],
    );
  }

  // ——— Repos (E02-REQ-10 à 12)

  Widget _rest(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = vm.restRemaining;
    final next = vm.entry;
    final rested = vm.restedEntry;
    final superset = vm.superset;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(En.rest, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        BigClock(
          remaining == 0 ? En.restOver : formatClock(remaining),
          textKey: const ValueKey('rest-clock'),
          color: theme.colorScheme.tertiary,
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(value: vm.restProgress, minHeight: 8, color: theme.colorScheme.tertiary),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Semantics(
                label: En.shortenRest,
                excludeSemantics: true,
                child: OutlinedButton(onPressed: () => vm.adjustRest.execute(-15), child: const Text(En.minus15)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Semantics(
                label: En.extendRest,
                excludeSemantics: true,
                child: OutlinedButton(onPressed: () => vm.adjustRest.execute(15), child: const Text(En.plus15)),
              ),
            ),
          ],
        ),
        if (next != null) ...[
          const SizedBox(height: 24),
          Text(
            next.isTimed
                ? En.thenExercise(next.isAmrap ? En.formatName(next.format) : next.name)
                : '${En.thenExercise(next.name)} · ${_setLabel(next, superset)}',
            style: theme.textTheme.titleMedium,
          ),
          if (superset != null) ...[const SizedBox(height: 16), _roundBand(superset)],
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 64,
          child: FilledButton(
            key: const ValueKey('start-set'),
            onPressed: vm.startSet.execute,
            child: Text(superset == null ? En.startSet : En.startRound(superset.round)),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: vm.skipRest.execute, child: const Text(En.skipRest)),
        if (rested != null) DoneSets(entry: rested, onTap: vm.startCorrection),
        ..._endButtons(),
      ],
    );
  }

  // ——— Corriger une série (E02-REQ-08)

  Widget _correct(BuildContext context) {
    final theme = Theme.of(context);
    final entry = vm.correctingEntry!;
    final set = vm.correctingSet!;
    final draft = vm.correction!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(En.correctSetTitle, style: theme.textTheme.headlineSmall),
        Text(
          (entry.isInterval
              ? En.correctRoundSubtitle
              : entry.isAmrap
              ? En.correctAmrapSubtitle
              : En.correctSetSubtitle)(entry.name, entry.sets.indexOf(set) + 1),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        ValueStepper(
          label: En.load,
          value: formatLoadWithPulley(draft.weightKg, entry.equipment, set.pulleyRatio),
          decreaseLabel: En.lighter,
          increaseLabel: En.heavier,
          onDecrease: vm.lighter,
          onIncrease: vm.heavier,
        ),
        const SizedBox(height: 16),
        ValueStepper(
          label: En.repsLabel,
          value: '${draft.reps}',
          decreaseLabel: En.fewerReps,
          increaseLabel: En.moreReps,
          onDecrease: vm.fewerReps,
          onIncrease: vm.moreReps,
        ),
        const SizedBox(height: 16),
        RpeChips(selected: draft.rpe, onToggle: vm.toggleRpe),
        const SizedBox(height: 24),
        SizedBox(
          height: 56,
          child: FilledButton(onPressed: vm.saveCorrection.execute, child: const Text(En.save)),
        ),
        if (vm.canRemoveCorrectedSet) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
            onPressed: vm.removeCorrectedSet.execute,
            child: Text(
              entry.isInterval
                  ? En.removeRound
                  : entry.isAmrap
                  ? En.removeAmrapRound
                  : En.removeSet,
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextButton(onPressed: vm.cancelCorrection, child: const Text(En.cancel)),
      ],
    );
  }

  // ——— Toutes les séries faites

  Widget _allDone(BuildContext context) {
    final theme = Theme.of(context);
    final workout = vm.workout!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Icon(Icons.check_circle_outline, size: 48, color: theme.colorScheme.primary),
        const SizedBox(height: 8),
        Text(En.allSetsDone, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(En.allSetsDoneBody, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        SizedBox(
          height: 64,
          child: FilledButton(onPressed: vm.finish.running ? null : _confirmFinish, child: const Text(En.finish)),
        ),
        for (final e in workout.entries)
          if (e.sets.isNotEmpty) DoneSets(entry: e, onTap: vm.startCorrection, showName: true),
        const SizedBox(height: 24),
        TextButton(onPressed: vm.abandon.running ? null : _confirmAbandon, child: const Text(En.abandon)),
      ],
    );
  }

  // ——— Bilan (E02-REQ-23)

  Widget _summary(BuildContext context) {
    final theme = Theme.of(context);
    final summary = vm.summary!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(En.summaryTitle, style: theme.textTheme.headlineSmall),
        Text(En.date(summary.startedAt), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 16),
        for (final e in summary.entries)
          SummaryEntry(
            entry: e,
            next: summary.nextLoads[e.id],
            nextRoundReps: summary.nextRoundReps[e.id],
            nextAmrap: summary.nextAmraps[e.id],
          ),
        const SizedBox(height: 24),
        SizedBox(
          height: 56,
          child: FilledButton(onPressed: _home, child: const Text(En.backHome)),
        ),
      ],
    );
  }
}

/// Exercice du bilan : son nom, une ligne par série (charge × reps, RPE), puis la charge et les reps de la prochaine
/// fois pour un exercice fait en séries (E03-REQ-15), et le rapport du physique visé qui a gardé la charge
/// (E03-REQ-12.1).
class SummaryEntry extends StatelessWidget {
  const SummaryEntry({super.key, required this.entry, this.next, this.nextRoundReps, this.nextAmrap});
  final WorkoutEntry entry;

  /// null : circuit ou format chronométré, dont la charge ne progresse pas ici.
  final NextLoad? next;

  /// Reps par round de la prochaine fois d'un EMOM ou d'un Tabata (E07-REQ-19) ; null sinon.
  final int? nextRoundReps;

  /// Tours visés et charge de la prochaine fois pour un exercice fait en AMRAP (E07-REQ-20) ; null sinon.
  final NextAmrap? nextAmrap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(entry.name, style: theme.textTheme.titleMedium),
          Text(
            (entry.isInterval
                ? En.roundsNoted
                : entry.isAmrap
                ? En.amrapRounds
                : En.summarySets)(entry.sets.length),
            style: theme.textTheme.bodySmall,
          ),
          for (final s in entry.sets) Text(formatNotedSet(s, entry.equipment), style: theme.textTheme.bodyLarge),
          if (next case final next?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                En.nextTime(formatLoad(next.weightKg, entry.equipment), next.reps),
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary),
              ),
            ),
          if (next?.ratioGroup case final group?) Text(En.ratioKept(group), style: theme.textTheme.bodySmall),
          if (nextAmrap case (:final rounds, :final weightKg))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                En.nextAmrap(rounds, weightKg == null ? null : formatLoad(weightKg, entry.equipment)),
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary),
              ),
            ),
          if (nextRoundReps case final reps?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                // La charge de la séance type, qui ne bouge pas (E07-REQ-18), même si les rounds ont été faits plus lourd.
                En.nextRoundReps(reps, switch (entry.plannedWeightKg) {
                  final kg? => formatLoad(kg, entry.equipment),
                  null => null,
                }),
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary),
              ),
            ),
        ],
      ),
    );
  }
}
