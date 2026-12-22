// AMRAP (E07, maquettes 4.10 à 4.13) : avant le chrono (ce qu'est le format la première fois, la durée, la charge et
// les reps de chaque exercice), pendant (exercice en cours, temps restant, bande du circuit, ce qui suit), après (tours
// faits et la suite). Le temps, les tours et l'exercice en cours viennent du ViewModel.

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class AmrapPanel extends StatelessWidget {
  const AmrapPanel({super.key, required this.vm, required this.onFinish});
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final amrap = vm.amrap!, stage = vm.intervalStage!;
    final (children, actions) = switch (stage) {
      IntervalStage.before => _before(context, amrap),
      IntervalStage.running => _running(context, amrap),
      IntervalStage.after => _after(context, amrap),
    };
    return WorkoutFrame(
      vm: vm,
      scrollId: '${amrap.lead.id}:${stage.name}',
      header: WorkoutHeader(vm: vm, onFinish: onFinish),
      gap: stage == IntervalStage.after ? 20 : 16,
      // Pendant le chrono, l'ordre du circuit est fixé : pas d'exercice voisin où aller (pas de flèches avant).
      swipes: stage != IntervalStage.running,
      actions: actions,
      children: children,
    );
  }

  /// « AMRAP », puis « 12:00 · 3 exercises · target: 6 rounds ».
  Widget _title(BuildContext context, Amrap amrap, {Widget? trailing}) => WorkoutTitle(
    En.formatName(amrap.lead.format),
    key: const ValueKey('amrap-settings'),
    subtitle: subtitleSpan(context, [
      En.amrapSettings(formatClock(amrap.seconds), amrap.members.length),
      if (amrap.targetRounds case final target?) En.amrapTarget(target),
    ]),
    trailing: trailing,
  );

  // ——— Avant : la durée, les tours visés, chaque exercice à régler, lancer (E07-REQ-14, 20, 30)

  (List<Widget>, Widget) _before(BuildContext context, Amrap amrap) {
    final entry = vm.entry!, draft = vm.draft!, other = vm.otherClockEntry, isAlone = amrap.members.length == 1;
    final movement = movementIconButton(context, entry), isLarge = usesLargeText(context);
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (movement != null) ...[movement, const SizedBox(width: 8)],
        SkipButton(vm: vm),
      ],
    );
    return (
      [
        _title(context, amrap, trailing: isLarge ? null : buttons),
        if (isLarge) ...[const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: buttons)],
        if (vm.explainsFormat) ...[
          const SizedBox(height: 16),
          const FluideTile(child: NoteText(En.amrapExplained, key: ValueKey('format-explained'))),
        ],
        if (!isAlone) ...[
          const SizedBox(height: 16),
          const NoteText(En.amrapSetUp),
          const SizedBox(height: 8),
          FluideTile(
            radius: 20,
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                for (final (i, tile) in vm.amrapTiles.indexed)
                  _member(tile, number: i + 1, isSelected: tile.entry.id == entry.id),
              ],
            ),
          ),
        ],
        if (entry.moves.isNotEmpty) ...[const SizedBox(height: 16), NoteText(entry.moves.join(' · '))],
        const SizedBox(height: 16),
        MainValue(
          vm: vm,
          entry: entry,
          draft: draft,
          pulleyRatio: entry.pulleyRatio,
          size: 112,
          label: ValueLabel(entry.name, ready: vm.restOver),
        ),
        const SizedBox(height: 16),
        SecondValueTile(vm: vm, entry: entry, draft: draft, repsLabel: En.amrapReps),
        if (other != null) ...[const SizedBox(height: 16), OtherClockNote(other)],
      ],
      PrimaryButton(
        key: const ValueKey('start-clock'),
        label: En.startAmrap,
        onPressed: other != null || vm.startClock.running ? null : vm.startClock.execute,
      ),
    );
  }

  Widget _member(RoundTile tile, {required int number, required bool isSelected}) {
    final entry = tile.entry;
    return Semantics(
      selected: isSelected,
      child: SetRow(
        key: ValueKey('amrap-member:${entry.id}'),
        stage: isSelected ? StepStage.current : StepStage.upcoming,
        number: number,
        text: entry.name,
        trailing: formatSet(tile.weightKg, tile.reps, entry.equipment, entry.pulleyRatio),
        isHighlighted: isSelected,
        hasPencil: false,
        onTap: () => vm.openEntry.execute(entry.id),
      ),
    );
  }

  // ——— Pendant : exercice en cours, temps restant, bande, ce qui suit (E07-REQ-12.2), « Exercise done »

  (List<Widget>, Widget) _running(BuildContext context, Amrap amrap) {
    final entry = vm.entry!, draft = vm.draft!, isAlone = amrap.members.length == 1;
    final accents = FluideAccents.of(context), primary = Theme.of(context).colorScheme.primary;
    final set = DisplayText(
      formatSet(draft.weightKg, draft.reps, entry.equipment, entry.pulleyRatio),
      key: const ValueKey('amrap-set'),
      size: 24,
      color: primary,
    );
    return (
      [
        WorkoutTitle(
          entry.name,
          key: const ValueKey('amrap-current'),
          overline: En.nowMove,
          trailing: movementIconButton(context, entry),
        ),
        // Seul dans le circuit : pas de bande, la charge se règle ici ; ses tours notés se corrigent plus bas.
        if (isAlone)
          InkWell(
            key: const ValueKey('amrap-prepare'),
            borderRadius: BorderRadius.circular(12),
            onTap: vm.startPreparing,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Flexible(child: set),
                  const SizedBox(width: 8),
                  FluideIcon(FluideIcons.pencil, color: primary),
                ],
              ),
            ),
          )
        else ...[
          const SizedBox(height: 4),
          set,
        ],
        if (entry.moves.isNotEmpty) ...[const SizedBox(height: 4), NoteText(entry.moves.join(' · '))],
        const SizedBox(height: 16),
        ClockBlock(
          label: En.amrapRoundOf(amrap.roundsDone + 1, amrap.targetRounds),
          labelKey: const ValueKey('amrap-round'),
          clockKey: const ValueKey('amrap-clock'),
          remainingSeconds: vm.amrapRemaining,
          totalSeconds: amrap.seconds,
          color: accents.effort,
        ),
        const SizedBox(height: 16),
        if (!isAlone) ...[
          RoundBand(
            tiles: vm.amrapTiles,
            onCorrect: (e) => pickNotedSet(context, vm, e),
            onNow: vm.startPreparing,
            // À venir ce tour-ci, mais ses tours d'avant restent corrigeables.
            onOpen: amrap.roundsDone == 0
                ? null
                : (id) => pickNotedSet(context, vm, amrap.members.firstWhere((e) => e.id == id)),
          ),
          const SizedBox(height: 16),
          NextCard(
            text: (amrap.isLastOfRound ? En.amrapNextRound : En.amrapNext)(amrap.next.name),
            textKey: const ValueKey('amrap-next'),
          ),
        ] else if (entry.sets.isNotEmpty)
          SetRow(
            stage: StepStage.done,
            text: En.amrapRounds(entry.sets.length),
            onTap: () => pickNotedSet(context, vm, entry),
          ),
      ],
      Row(
        children: [
          SizedBox(
            width: 112,
            child: OutlineActionButton(
              key: const ValueKey('stop-clock'),
              label: En.stop,
              tooltip: En.stopAmrap,
              height: 64,
              radius: 16,
              onPressed: vm.stopClock.running ? null : () => _confirmStop(context),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PrimaryButton(
              key: const ValueKey('note-set'),
              label: amrap.isLastOfRound ? En.amrapRoundDone : En.amrapExerciseDone,
              onPressed: vm.noteSet.execute,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmStop(BuildContext context) async {
    final ok = await showStopSheet(
      context,
      title: En.stopAmrapTitle,
      message: En.stopAmrapBody(vm.amrap?.roundsDone ?? 0),
      confirmLabel: En.stopAmrap,
    );
    if (ok) await vm.stopClock.execute();
  }

  // ——— Après : tours faits, corrigeables par exercice, et la suite

  (List<Widget>, Widget) _after(BuildContext context, Amrap amrap) => (
    [
      _title(context, amrap),
      const SizedBox(height: 32),
      ValueLabel(vm.clockWasStopped ? En.clockStopped : En.timeUp, color: FluideAccents.of(context).done),
      const SizedBox(height: 8),
      ResultValue(En.rounds(amrap.roundsDone), textKey: const ValueKey('amrap-done')),
      const SizedBox(height: 8),
      const NoteText(En.amrapOverBody, align: TextAlign.center),
      const SizedBox(height: 32),
      const NoteText(En.amrapFixLater),
      const SizedBox(height: 8),
      FluideTile(
        radius: 20,
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            for (final e in amrap.members)
              if (e.lastSet case final last?)
                SetRow(
                  key: ValueKey('amrap-member:${e.id}'),
                  stage: StepStage.done,
                  minHeight: 48,
                  text: e.name,
                  trailing: En.amrapSets(
                    e.sets.length,
                    last.reps,
                    last.weightKg == 0 && e.equipment.isBodyweight
                        ? null
                        : formatLoadWithPulley(last.weightKg, e.equipment, last.pulleyRatio),
                  ),
                  onTap: () => pickNotedSet(context, vm, e),
                ),
          ],
        ),
      ),
    ],
    ContinueActions(vm: vm),
  );
}
