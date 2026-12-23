// Corriger une série ou un round (maquettes 2.6 et 4.9) et préparer ce qui vient (2.7), en écrans entiers : la valeur
// en très grand, sa tuile, l'effort d'une série, puis Enregistrer ou Garder. La flèche ‹ revient sans rien changer.

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

/// Corriger une série notée (E02-REQ-08), un round (E07-REQ-09) ou une série d'AMRAP.
class CorrectPanel extends StatelessWidget {
  const CorrectPanel({super.key, required this.vm});
  final WorkoutViewModel vm;

  @override
  Widget build(BuildContext context) {
    final entry = vm.correctingEntry!, set = vm.correctingSet!, draft = vm.correction!;
    // Un round garde son numéro, même après un round retiré avant lui (Tabata de la maison).
    final number = entry.roundOfSet(entry.sets.indexOf(set));
    final canRemove = vm.canRemoveCorrectedSet;
    return _EditFrame(
      vm: vm,
      onBack: vm.cancelCorrection,
      title: entry.isTimed ? En.correctRound(number) : En.correctSet(number),
      entry: entry,
      draft: draft,
      pulleyRatio: set.pulleyRatio,
      repsLabel: En.repsLabel,
      // Un round n'a pas d'effort ressenti ; celui d'une séance importée reste enregistré tel quel.
      hasEffort: !entry.isTimed,
      notes: [if (vm.workout!.clockEndsAt != null) En.clockGoesOn, if (entry.isAmrap && canRemove) En.removeAmrapRound],
      actions: Row(
        children: [
          if (canRemove) ...[
            SizedBox(
              width: 112,
              child: OutlineActionButton(
                key: const ValueKey('remove-set'),
                label: En.remove,
                height: 64,
                radius: 16,
                isDanger: true,
                onPressed: vm.removeCorrectedSet.execute,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: PrimaryButton(key: const ValueKey('save-set'), label: En.save, onPressed: vm.saveCorrection.execute),
          ),
        ],
      ),
    );
  }
}

/// Préparer la série à venir pendant le repos (E02-REQ-44.2), ou les prochains rounds pendant un chrono.
class PreparePanel extends StatelessWidget {
  const PreparePanel({super.key, required this.vm});
  final WorkoutViewModel vm;

  @override
  Widget build(BuildContext context) {
    final entry = vm.entry!, superset = vm.superset;
    final rest = vm.restRemaining > 0 ? En.restGoesOn : En.restIsOver;
    final (title, note, keep) = entry.isTimed
        ? (En.prepareRounds, En.roundsWillLog, En.keepForRounds)
        : superset == null
        ? (En.prepareSet(vm.setNumber), '${En.setWillOpen(vm.setNumber)} $rest', En.keepForSet(vm.setNumber))
        : (
            En.prepareRound(superset.round),
            '${En.roundWillOpen(superset.round)} $rest',
            En.keepForRound(superset.round),
          );
    return _EditFrame(
      vm: vm,
      onBack: vm.cancelPreparing,
      title: title,
      entry: entry,
      draft: vm.preparing!,
      pulleyRatio: entry.pulleyRatio,
      repsLabel: En.targetReps,
      notes: [note],
      actions: PrimaryButton(key: const ValueKey('keep-prepared'), label: keep, onPressed: vm.keepPrepared),
    );
  }
}

class _EditFrame extends StatelessWidget {
  const _EditFrame({
    required this.vm,
    required this.onBack,
    required this.title,
    required this.entry,
    required this.draft,
    required this.pulleyRatio,
    required this.repsLabel,
    this.hasEffort = false,
    this.notes = const [],
    required this.actions,
  });

  final WorkoutViewModel vm;
  final VoidCallback onBack;
  final String title;
  final WorkoutEntry entry;
  final SetDraft draft;
  final double? pulleyRatio;
  final String repsLabel;
  final bool hasEffort;
  final List<String> notes;
  final Widget actions;

  @override
  Widget build(BuildContext context) => WorkoutFrame(
    vm: vm,
    scrollId: title,
    gap: 16,
    header: Row(
      children: [
        RoundButton(
          key: const ValueKey('edit-back'),
          icon: FluideIcons.caretLeft,
          size: roundButtonSmall,
          tooltip: En.back,
          onPressed: onBack,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            En.editFrom(vm.workout!.name),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
    actions: actions,
    children: [
      WorkoutTitle(
        title,
        subtitleGap: 4,
        subtitle: TextSpan(text: [entry.name, if (entry.isTimed) En.formatName(entry.format)].join(' · ')),
      ),
      const SizedBox(height: 20),
      MainValue(
        vm: vm,
        entry: entry,
        draft: draft,
        pulleyRatio: pulleyRatio,
        label: ValueLabel(entry.equipment.isBodyweight ? repsLabel : En.load),
      ),
      SizedBox(height: entry.isTimed ? 20 : 52),
      SecondValueTile(vm: vm, entry: entry, draft: draft, repsLabel: repsLabel),
      if (hasEffort) ...[const SizedBox(height: 8), EffortTile(selected: draft.rpe, onToggle: vm.toggleRpe)],
      for (final (i, note) in notes.indexed) ...[SizedBox(height: i == 0 ? 20 : 8), NoteText(note)],
    ],
  );
}
