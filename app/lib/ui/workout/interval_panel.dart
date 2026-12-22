// EMOM et Tabata sur l'écran de séance (E07, story 7.1) : avant le chrono (ce qu'est le format la première
// fois, ses réglages, Lancer), pendant (round, phase, temps restant recalculé sur l'heure de fin, mouvement, rounds
// notés tout seuls, Arrêter), après (rounds notés et Suivant). Le temps et les rounds viennent du
// ViewModel ; ce widget n'a pas de logique.

import 'package:fluide_engine/fluide_engine.dart' show IntervalPhase, IntervalPlan, IntervalState;
import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class IntervalPanel extends StatelessWidget {
  const IntervalPanel({super.key, required this.vm, required this.footer});
  final WorkoutViewModel vm;

  /// Flèches et boutons de fin, communs à l'écran de séance.
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final entry = vm.entry!;
    final plan = entry.intervalPlan!;
    final children = switch (vm.intervalStage!) {
      IntervalStage.before => _before(context, entry, plan),
      IntervalStage.running => _running(context, entry, plan, vm.intervalState!),
      IntervalStage.after => _after(context, entry, plan),
    };
    return ListView(padding: const EdgeInsets.all(16), children: [...children, ...footer]);
  }

  List<Widget> _title(BuildContext context, WorkoutEntry entry, String label) {
    final theme = Theme.of(context);
    return [
      Text(label, style: theme.textTheme.labelLarge),
      const SizedBox(height: 4),
      Text(entry.name, style: theme.textTheme.headlineSmall, maxLines: 2, overflow: TextOverflow.ellipsis),
    ];
  }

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
        label: En.roundReps,
        value: '${draft.reps}',
        decreaseLabel: En.fewerReps,
        increaseLabel: En.moreReps,
        onDecrease: vm.fewerReps,
        onIncrease: vm.moreReps,
      ),
    ];
  }

  // ——— Avant : ce qu'est le format, la première fois seulement (E07-REQ-30.3), ses réglages, Lancer le chrono

  List<Widget> _before(BuildContext context, WorkoutEntry entry, IntervalPlan plan) {
    final theme = Theme.of(context);
    final other = vm.otherClockEntry;
    final work = formatSeconds(plan.workSeconds), off = formatSeconds(plan.offSeconds);
    final explained = plan.isEmom
        ? En.emomExplained(vm.draft!.reps, formatSeconds(plan.everySeconds))
        : entry.moves.isNotEmpty
        ? En.tabataMovesExplained(entry.moves.length, work, off)
        : En.tabataExplained(work, off);
    return [
      ExercisePhotos(assets: entry.photoAssets),
      ..._title(context, entry, En.formatName(entry.format)),
      const SizedBox(height: 8),
      Text(
        plan.isEmom
            ? En.emomSettings(plan.rounds, formatSeconds(plan.everySeconds))
            : En.tabataSettings(plan.rounds, work, off),
        key: const ValueKey('interval-settings'),
        style: theme.textTheme.titleMedium,
      ),
      if (vm.explainsFormat) ...[
        const SizedBox(height: 8),
        Text(explained, key: const ValueKey('format-explained'), style: theme.textTheme.bodyMedium),
      ],
      if (entry.moves.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(En.movesTitle, style: theme.textTheme.titleSmall),
        for (final (i, move) in entry.moves.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: 40,
            leading: Text('${i + 1}', style: theme.textTheme.titleMedium),
            title: Text(move),
          ),
      ],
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
          child: const Text(En.startClock),
        ),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: vm.passTimed.execute, child: const Text(En.skipFormat)),
      const SizedBox(height: 8),
    ];
  }

  // ——— Pendant : round, phase, temps restant, mouvement, rounds notés, Arrêter (E07-REQ-06, 08, 09, 10, 11)

  List<Widget> _running(BuildContext context, WorkoutEntry entry, IntervalPlan plan, IntervalState st) {
    final theme = Theme.of(context);
    final resting = st.phase == IntervalPhase.rest;
    // « Minute » seulement quand un round dure une minute.
    final phase = plan.isEmom
        ? (plan.everySeconds == 60 ? En.minuteOf : En.intervalRoundOf)(st.round, plan.rounds)
        : '${resting ? En.restPhase : En.effortPhase} · ${En.intervalRoundOf(st.round, plan.rounds)}';
    final color = resting ? theme.colorScheme.tertiary : theme.colorScheme.primary;
    // Tabata à mouvements variés : pendant l'effort, le mouvement du round ; pendant le repos, le suivant.
    final last = st.round >= plan.rounds;
    final String? moveLabel, move;
    if (entry.moves.isEmpty) {
      (moveLabel, move) = (null, null);
    } else if (resting) {
      (moveLabel, move) = last ? (En.lastRoundDone, null) : (En.nextMove, entry.moveOf(st.round + 1));
    } else {
      (moveLabel, move) = (En.nowMove, entry.moveOf(st.round));
    }
    return [
      ..._title(context, entry, En.formatName(entry.format)),
      const SizedBox(height: 16),
      Text(
        phase,
        key: const ValueKey('interval-phase'),
        style: theme.textTheme.titleMedium?.copyWith(color: color),
      ),
      BigClock(formatClock(st.secondsLeft), textKey: const ValueKey('interval-clock'), color: color),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: vm.phaseProgress, minHeight: 8, color: color),
      if (moveLabel != null) ...[
        const SizedBox(height: 16),
        Text(moveLabel, style: theme.textTheme.labelLarge),
        if (move != null) Text(move, key: const ValueKey('interval-move'), style: theme.textTheme.headlineMedium),
      ],
      const SizedBox(height: 8),
      Text(En.roundsNoted(entry.sets.length), style: theme.textTheme.bodyMedium),
      const SizedBox(height: 24),
      ..._steppers(entry),
      const SizedBox(height: 24),
      OutlinedButton(
        key: const ValueKey('stop-clock'),
        onPressed: vm.stopClock.running ? null : () => _confirmStop(context, entry),
        child: const Text(En.stopClock),
      ),
      DoneSets(entry: entry, onTap: vm.startCorrection),
      const SizedBox(height: 8),
    ];
  }

  Future<void> _confirmStop(BuildContext context, WorkoutEntry entry) async {
    final noted = vm.intervalState?.roundsDone ?? entry.sets.length;
    final ok = await showConfirmSheet(
      context,
      title: En.stopClockTitle,
      message: En.stopClockBody(noted),
      confirmLabel: En.stopClock,
      cancelLabel: En.continueClock,
    );
    if (ok) await vm.stopClock.execute();
  }

  // ——— Après : rounds notés et Suivant

  List<Widget> _after(BuildContext context, WorkoutEntry entry, IntervalPlan plan) {
    final theme = Theme.of(context);
    return [
      ..._title(context, entry, En.formatName(entry.format)),
      const SizedBox(height: 8),
      Text(En.roundsDoneTitle(entry.sets.length, plan.rounds), style: theme.textTheme.titleMedium),
      const SizedBox(height: 24),
      SizedBox(
        height: 64,
        child: FilledButton(
          key: const ValueKey('interval-next'),
          onPressed: vm.passTimed.execute,
          child: const Text(En.next),
        ),
      ),
      DoneSets(entry: entry, onTap: vm.startCorrection),
      const SizedBox(height: 16),
    ];
  }
}
