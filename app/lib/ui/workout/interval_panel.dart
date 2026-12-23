// EMOM et Tabata (E07, maquettes 4.1 à 4.8) : avant le chrono (réglages, ce qu'est le format la première fois),
// pendant (mouvement, phase, temps restant, rounds notés tout seuls), après (rounds faits et la suite). Le temps et les
// rounds viennent du ViewModel ; ce widget n'a pas de logique. Le Tabata de la maison (E07, story 5, maquettes 11.8 et
// 11.9) se mène en blocs : les rounds du bloc en cours, puis une minute de repos entre deux blocs.

import 'package:fluide_engine/fluide_engine.dart' show IntervalPhase, IntervalPlan, IntervalState;
import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class IntervalPanel extends StatelessWidget {
  const IntervalPanel({super.key, required this.vm, required this.onFinish});
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final entry = vm.entry!, plan = entry.intervalPlan!, stage = vm.intervalStage!;
    final (children, actions) = switch (stage) {
      IntervalStage.before => _before(context, entry, plan),
      IntervalStage.running => _running(context, entry, plan, vm.intervalState!),
      IntervalStage.after => _after(context, entry, plan),
    };
    return WorkoutFrame(
      vm: vm,
      scrollId: '${entry.id}:${stage.name}',
      header: WorkoutHeader(vm: vm, onFinish: onFinish),
      swipes: true,
      actions: actions,
      children: children,
    );
  }

  /// « Barbell · glutes · EMOM », ou « 4 movements · abs · bodyweight » pour un circuit de mouvements. [load] : la
  /// charge des rounds faits.
  Widget _title(BuildContext context, WorkoutEntry entry, {String? load}) {
    final format = En.formatName(entry.format);
    return WorkoutTitle(
      entry.name,
      subtitle: subtitleSpan(context, [
        if (entry.isTabataGroup) ...[
          En.moves(entry.moves.length),
          format,
        ] else if (entry.moves.isNotEmpty) ...[
          En.moves(entry.moves.length),
          if (entry.muscle case final muscle?) En.musclePhrase(muscle),
          load ?? En.equipmentName(entry.equipment).toLowerCase(),
        ] else ...[
          ...entryDetails(entry),
          load == null ? format : En.formatAt(format, load),
        ],
      ]),
      trailing: favoriteButton(context, vm),
    );
  }

  // ——— Avant : ce qu'est le format, la première fois seulement (E07-REQ-30.3), ses réglages, lancer le chrono

  (List<Widget>, Widget) _before(BuildContext context, WorkoutEntry entry, IntervalPlan plan) {
    final other = vm.otherClockEntry, draft = vm.draft!;
    final movement = movementButton(context, entry), isBodyweight = entry.equipment.isBodyweight;
    return (
      [
        _title(context, entry),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ?movement,
            SkipButton(vm: vm),
          ],
        ),
        const SizedBox(height: 20),
        MainValue(
          vm: vm,
          entry: entry,
          draft: draft,
          pulleyRatio: entry.pulleyRatio,
          size: isBodyweight ? 112 : 136,
          label: ValueLabel(isBodyweight ? En.roundReps : En.load, ready: vm.restOver),
        ),
        const SizedBox(height: 20),
        // Le Tabata de la maison : les reps se règlent pour tous, chaque exercice garde sa charge prévue.
        if (entry.isTabataGroup)
          _Members(entry)
        else
          SecondValueTile(vm: vm, entry: entry, draft: draft, repsLabel: En.roundReps),
        SizedBox(height: vm.explainsFormat ? 8 : 20),
        _settings(entry, plan),
        if (vm.explainsFormat) ...[
          const SizedBox(height: 20),
          FluideTile(child: NoteText(_explained(entry, plan), key: const ValueKey('format-explained'))),
        ],
        if (other != null) ...[const SizedBox(height: 20), OtherClockNote(other)],
      ],
      PrimaryButton(
        key: const ValueKey('start-clock'),
        label: En.startClock,
        onPressed: other != null || vm.startClock.running ? null : vm.startClock.execute,
      ),
    );
  }

  String _explained(WorkoutEntry entry, IntervalPlan plan) {
    final work = formatSeconds(plan.workSeconds), off = formatSeconds(plan.offSeconds);
    return plan.isEmom
        ? En.emomExplained(vm.draft!.reps, formatSeconds(plan.everySeconds))
        : plan.hasBlocks
        ? En.tabataBlocksExplained(entry.moves.isEmpty ? 1 : entry.moves.length, work, off, plan.blockRounds)
        : entry.moves.isNotEmpty
        ? En.tabataMovesExplained(entry.moves.length, work, off)
        : En.tabataExplained(work, off);
  }

  Widget _settings(WorkoutEntry entry, IntervalPlan plan) {
    final rounds = plan.rounds, moves = entry.moves.length;
    final roundSeconds = plan.isEmom ? plan.everySeconds : plan.workSeconds + plan.offSeconds;
    final spread = plan.isEmom && plan.everySeconds == 60
        ? En.asManyMinutes
        : plan.hasBlocks
        ? En.blocksOf(plan.blocks, plan.blockRounds)
        : moves > 0 && rounds % moves == 0
        ? En.roundsPerMove(rounds ~/ moves)
        : En.totalTime(formatClock(rounds * roundSeconds));
    return Row(
      key: const ValueKey('interval-settings'),
      children: [
        Expanded(
          child: FactTile(value: En.rounds(rounds), caption: spread),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: plan.isEmom
              ? FactTile(value: formatClock(plan.everySeconds), caption: En.restIncluded)
              : FactTile(
                  value: '${formatClock(plan.workSeconds)} / ${formatClock(plan.offSeconds)}',
                  caption: En.workAndRest,
                ),
        ),
      ],
    );
  }

  // ——— Pendant : mouvement, phase, temps restant, rounds notés, arrêter (E07-REQ-06, 08, 09, 10, 11)

  (List<Widget>, Widget) _running(BuildContext context, WorkoutEntry entry, IntervalPlan plan, IntervalState st) {
    final isResting = st.phase == IntervalPhase.rest, draft = vm.draft!;
    final set = formatSet(draft.weightKg, draft.reps, entry.equipment, entry.pulleyRatio);
    final setLine = plan.isEmom && plan.everySeconds == 60 ? En.everyMinute(set) : En.everyRound(set);
    // « Minute » seulement quand un round dure une minute.
    final phase = plan.isEmom
        ? (plan.everySeconds == 60 ? En.minuteOf : En.intervalRoundOf)(st.round, plan.rounds)
        : st.isBlockRest
        ? En.blockRestOf(st.block, st.blocks)
        : (isResting ? En.restRoundOf : En.workRoundOf)(st.round, plan.rounds);
    // En blocs, les rounds du bloc en cours ; pendant la minute de repos, ceux du bloc fini (maquettes 11.8, 11.9).
    final (first, last) = plan.roundsOf(st.block);
    final noted = entry.sets.length;
    final String notes;
    if (st.isBlockRest) {
      final (nextFirst, nextLast) = plan.roundsOf(st.block + 1);
      notes = En.nextBlock(noted, st.block + 1, nextFirst, nextLast);
    } else if (plan.hasBlocks) {
      // Les rounds notés du bloc, un round retiré au milieu compris (voir `WorkoutEntry.setRounds`).
      final inBlock = [for (var i = 0; i < noted; i++) entry.roundOfSet(i)].where((r) => r >= first && r <= last);
      notes = '${En.blockRoundsNoted(st.block, st.blocks, inBlock.length)} ${En.roundsFixLater}';
    } else {
      notes = noted == 0 ? '${En.roundsNoted(0)}.' : '${En.roundsNoted(noted)}. ${En.roundsFixLater}';
    }
    // Tabata à mouvements variés : pendant l'effort, le mouvement du round ; pendant le repos, le suivant.
    String? moveOf(int round) => round > plan.rounds ? null : entry.moveOf(round);
    final shown = isResting ? st.round + 1 : st.round, move = moveOf(shown), after = moveOf(shown + 1);
    return (
      [
        WorkoutTitle(
          move ?? entry.name,
          key: move == null ? null : const ValueKey('interval-move'),
          overline: move == null ? setLine : (isResting ? En.getReady : En.nowMove),
          trailing: movementIconButton(context, entry),
        ),
        const SizedBox(height: 20),
        ClockBlock(
          label: phase,
          labelKey: const ValueKey('interval-phase'),
          clockKey: const ValueKey('interval-clock'),
          remainingSeconds: st.secondsLeft,
          totalSeconds: st.phaseSeconds,
          color: isResting ? Theme.of(context).colorScheme.tertiary : FluideAccents.of(context).effort,
        ),
        if (after != null) ...[
          const SizedBox(height: 20),
          NextCard(text: isResting ? En.moveAfterNext(after) : En.nextMove(after)),
        ],
        const SizedBox(height: 20),
        NoteText(notes, key: const ValueKey('rounds-noted')),
        const SizedBox(height: 8),
        ChipGrid(
          columns: last - first + 1 > 8 ? 5 : 4,
          chips: [
            // Chaque puce à son round. Un round retiré avant le dernier noté ne se note plus : il reste « pas noté »,
            // les suivants gardent leur place. Le round en cours est celui du chrono (pendant un repos, le suivant).
            for (var round = first; round <= last; round++)
              if (entry.setOfRound(round) case final noted?)
                NotedSetChip(vm: vm, entry: entry, set: noted, number: round, hasCheck: true)
              else if (round < entry.lastNotedRound)
                _MissedRound(round: round)
              else
                _ComingRound(vm: vm, round: round, reps: draft.reps, set: set, isCurrent: round == st.roundsDone + 1),
          ],
        ),
      ],
      OutlineActionButton(
        key: const ValueKey('stop-clock'),
        label: En.stopClock,
        height: 64,
        radius: 16,
        onPressed: vm.stopClock.running ? null : () => _confirmStop(context, entry),
      ),
    );
  }

  Future<void> _confirmStop(BuildContext context, WorkoutEntry entry) async {
    final noted = vm.intervalState?.roundsDone ?? entry.sets.length;
    final ok = await showStopSheet(
      context,
      title: En.stopClockTitle,
      message: En.stopClockBody(noted),
      confirmLabel: En.stopClock,
    );
    if (ok) await vm.stopClock.execute();
  }

  // ——— Après : rounds faits, corrigeables, et la suite

  (List<Widget>, Widget) _after(BuildContext context, WorkoutEntry entry, IntervalPlan plan) {
    final last = entry.lastSet!, movement = movementButton(context, entry);
    final hasLoad = last.weightKg > 0 || !entry.equipment.isBodyweight;
    final done = entry.sets.length;
    return (
      [
        _title(
          context,
          entry,
          // Le Tabata de la maison : chaque exercice à sa charge, aucune ne le résume.
          load: hasLoad && !entry.isTabataGroup
              ? formatLoadWithPulley(last.weightKg, entry.equipment, last.pulleyRatio)
              : null,
        ),
        if (movement != null) ...[const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: movement)],
        const SizedBox(height: 32),
        ValueLabel(En.roundsDone, color: FluideAccents.of(context).done),
        const SizedBox(height: 8),
        ResultValue('$done / ${plan.rounds}', textKey: const ValueKey('rounds-done')),
        if (vm.clockWasStopped || entry.lastNotedRound >= plan.rounds) ...[
          const SizedBox(height: 8),
          NoteText(vm.clockWasStopped ? En.clockStopped : En.clockOverTitle, align: TextAlign.center),
        ],
        const SizedBox(height: 32),
        const NoteText(En.roundsFixLater),
        const SizedBox(height: 8),
        ChipGrid(
          columns: plan.rounds > 8 ? 5 : 4,
          chips: [
            for (final (i, set) in entry.sets.indexed)
              NotedSetChip(vm: vm, entry: entry, set: set, number: entry.roundOfSet(i), hasCheck: true),
          ],
        ),
      ],
      ContinueActions(vm: vm),
    );
  }
}

/// Les exercices du Tabata de la maison, chacun avec ses rounds et sa charge prévue : « Push-ups · 12 rounds ·
/// bodyweight ».
class _Members extends StatelessWidget {
  const _Members(this.entry);
  final WorkoutEntry entry;

  @override
  Widget build(BuildContext context) {
    final rounds = [for (var i = 0; i < entry.tabataMembers.length; i++) entry.moveOrder.where((o) => o == i).length];
    return FluideTile(
      key: const ValueKey('tabata-members'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, m) in entry.tabataMembers.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            Text(m.name, style: Theme.of(context).textTheme.titleMedium),
            NoteText(
              '${En.rounds(rounds[i])} · ${formatLoadWithPulley(m.plannedWeightKg ?? 0, m.equipment, m.pulleyRatio)}',
            ),
          ],
        ],
      ),
    );
  }
}

/// Un round pas encore noté : en cours (contour bleu) ou à venir. Un tap règle les prochains rounds.
/// Un round passé sans série (retiré pendant le chrono) : ni à venir ni en cours, sans tap.
class _MissedRound extends StatelessWidget {
  const _MissedRound({required this.round});
  final int round;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: En.roundNotLogged(round),
    excludeSemantics: true,
    child: ValueChip(
      key: ValueKey('missed-round:$round'),
      text: En.noMeasure,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      textColor: FluideAccents.of(context).textMuted,
    ),
  );
}

class _ComingRound extends StatelessWidget {
  const _ComingRound({
    required this.vm,
    required this.round,
    required this.reps,
    required this.set,
    required this.isCurrent,
  });

  final WorkoutViewModel vm;
  final int round, reps;
  final String set;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: En.roundChip(round, set, isCurrent ? En.nowMove : En.roundUpcoming),
      excludeSemantics: true,
      onTap: vm.startPreparing,
      child: ValueChip(
        key: ValueKey('coming-round:$round'),
        text: '$reps',
        color: scheme.surfaceContainerLow,
        textColor: isCurrent ? scheme.primary : FluideAccents.of(context).textMuted,
        outline: isCurrent ? scheme.primary : null,
        onTap: vm.startPreparing,
      ),
    );
  }
}
