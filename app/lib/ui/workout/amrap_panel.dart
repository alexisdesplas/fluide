// AMRAP sur l'écran de séance (E07, story 7.2) : avant le chrono (ce qu'est le format la première fois, la durée, la
// charge et les reps de chaque exercice, Lancer), pendant (temps restant, exercice en cours, le suivant, « Exercice
// fait »), après (tours faits et Suivant). Le temps, les tours et l'exercice en cours viennent du ViewModel.

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class AmrapPanel extends StatelessWidget {
  const AmrapPanel({super.key, required this.vm, required this.footer});
  final WorkoutViewModel vm;

  /// Flèches et boutons de fin, communs à l'écran de séance.
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final amrap = vm.amrap!;
    return switch (vm.intervalStage!) {
      IntervalStage.before => _list([..._before(context, amrap), ...footer]),
      IntervalStage.running => _running(context, amrap),
      IntervalStage.after => _list([..._after(context, amrap), ...footer]),
    };
  }

  Widget _list(List<Widget> children) => ListView(padding: const EdgeInsets.all(16), children: children);

  List<Widget> _steppers(WorkoutEntry entry) {
    final draft = vm.draft!;
    return [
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
        label: En.amrapReps,
        value: '${draft.reps}',
        decreaseLabel: En.fewerReps,
        increaseLabel: En.moreReps,
        onDecrease: vm.fewerReps,
        onIncrease: vm.moreReps,
      ),
    ];
  }

  // ——— Avant : la durée, les tours visés, chaque exercice à régler, Lancer (E07-REQ-14, 20, 30)

  List<Widget> _before(BuildContext context, Amrap amrap) {
    final theme = Theme.of(context);
    final entry = vm.entry!, other = vm.otherClockEntry;
    return [
      ExercisePhotos(assets: entry.photoAssets),
      Text(En.formatName(entry.format), style: theme.textTheme.labelLarge),
      const SizedBox(height: 4),
      Text(
        En.amrapSettings(formatSeconds(amrap.seconds), amrap.members.length),
        key: const ValueKey('amrap-settings'),
        style: theme.textTheme.headlineSmall,
      ),
      if (amrap.targetRounds case final target?) Text(En.amrapTarget(target), style: theme.textTheme.titleMedium),
      if (vm.explainsFormat) ...[
        const SizedBox(height: 8),
        Text(En.amrapExplained, key: const ValueKey('format-explained'), style: theme.textTheme.bodyMedium),
      ],
      const SizedBox(height: 16),
      if (amrap.members.length > 1) ...[
        Text(En.amrapSetUp, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
      ],
      for (final (i, tile) in vm.amrapTiles.indexed)
        ListTile(
          key: ValueKey('amrap-member:${tile.entry.id}'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          selected: tile.entry.id == entry.id,
          selectedColor: theme.colorScheme.onPrimaryContainer,
          selectedTileColor: theme.colorScheme.primaryContainer,
          leading: Text('${i + 1}', style: theme.textTheme.titleMedium),
          title: Text(tile.entry.name),
          subtitle: Text(
            En.setLine(
              formatLoadWithPulley(tile.weightKg, tile.entry.equipment, tile.entry.pulleyRatio),
              tile.reps,
              null,
            ),
          ),
          onTap: amrap.members.length > 1 ? () => vm.openEntry.execute(tile.entry.id) : null,
        ),
      // Circuit de mouvements repris de la PWA : un tour les enchaîne tous.
      for (final move in entry.moves) Padding(padding: const EdgeInsets.only(left: 8, top: 8), child: Text(move)),
      const SizedBox(height: 24),
      ..._steppers(entry),
      const SizedBox(height: 24),
      if (other != null) ...[
        Text(
          En.clockRunningElsewhere(other.isAmrap ? En.formatName(other.format) : other.name),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
      ],
      SizedBox(
        height: 64,
        child: FilledButton(
          key: const ValueKey('start-clock'),
          onPressed: other != null || vm.startClock.running ? null : vm.startClock.execute,
          child: const Text(En.startAmrap),
        ),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: vm.passTimed.execute, child: const Text(En.skipFormat)),
      const SizedBox(height: 8),
    ];
  }

  // ——— Pendant : temps restant, exercice en cours, le suivant (E07-REQ-12.2), « Exercice fait » sous le pouce

  Widget _running(BuildContext context, Amrap amrap) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final entry = vm.entry!;
    final alone = amrap.members.length == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _list([
            Text(
              '${En.formatName(entry.format)} · ${En.amrapRoundOf(amrap.roundsDone + 1, amrap.targetRounds)}',
              key: const ValueKey('amrap-round'),
              style: theme.textTheme.titleMedium?.copyWith(color: color),
            ),
            BigClock(formatClock(vm.amrapRemaining), textKey: const ValueKey('amrap-clock'), color: color),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: vm.amrapProgress, minHeight: 8, color: color),
            const SizedBox(height: 16),
            Text(En.nowMove, style: theme.textTheme.labelLarge),
            Text(entry.name, key: const ValueKey('amrap-current'), style: theme.textTheme.headlineMedium),
            for (final move in entry.moves) Text(move, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 16),
            ..._steppers(entry),
            const SizedBox(height: 24),
            if (!alone) RoundBand(title: En.amrapCircuit, tiles: vm.amrapTiles, onCorrect: vm.startCorrection),
            OutlinedButton(
              key: const ValueKey('stop-clock'),
              onPressed: vm.stopClock.running ? null : () => _confirmStop(context),
              child: const Text(En.stopAmrap),
            ),
            for (final e in amrap.members) DoneSets(entry: e, onTap: vm.startCorrection, showName: true),
            const SizedBox(height: 16),
            ...footer,
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!alone) ...[
                Text(
                  (amrap.isLastOfRound ? En.amrapNextRound : En.amrapNext)(amrap.next.name),
                  key: const ValueKey('amrap-next'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                height: 64,
                child: FilledButton(
                  key: const ValueKey('note-set'),
                  onPressed: vm.noteSet.execute,
                  child: Text(amrap.isLastOfRound ? En.amrapRoundDone : En.amrapExerciseDone),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmStop(BuildContext context) async {
    final ok = await showConfirmSheet(
      context,
      title: En.stopAmrapTitle,
      message: En.stopAmrapBody(vm.amrap?.roundsDone ?? 0),
      confirmLabel: En.stopAmrap,
      cancelLabel: En.continueClock,
    );
    if (ok) await vm.stopClock.execute();
  }

  // ——— Après : tours faits et Suivant

  List<Widget> _after(BuildContext context, Amrap amrap) {
    final theme = Theme.of(context);
    return [
      Text(En.formatName(amrap.lead.format), style: theme.textTheme.labelLarge),
      const SizedBox(height: 4),
      Text(En.amrapRounds(amrap.roundsDone), key: const ValueKey('amrap-done'), style: theme.textTheme.headlineSmall),
      const SizedBox(height: 24),
      SizedBox(
        height: 64,
        child: FilledButton(
          key: const ValueKey('interval-next'),
          onPressed: vm.passTimed.execute,
          child: const Text(En.next),
        ),
      ),
      for (final e in amrap.members) DoneSets(entry: e, onTap: vm.startCorrection, showName: true),
      const SizedBox(height: 16),
    ];
  }
}
