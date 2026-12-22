// Série à faire (maquettes 2.1, 2.2, 2.4, 2.5) et tour de superset (3.1, 3.2, 3.4) : la charge en très grand, ou les
// reps au poids du corps, la série d'avant, l'effort, « Set done » en bas. Tout tient sans défiler à 390 × 844
// (E02-REQ-38).

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../../utils/result.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import 'replace_sheet.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class SetPanel extends StatelessWidget {
  const SetPanel({super.key, required this.vm, required this.onFinish});
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final entry = vm.entry!, draft = vm.draft!, superset = vm.superset;
    final movement = movementButton(context, entry);
    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (vm.canReplace)
          SecondaryButton(
            key: const ValueKey('replace'),
            label: En.replaceExercise,
            icon: FluideIcons.swap,
            onPressed: vm.loadReplacements.running || vm.replace.running ? null : () => _openReplace(context),
          ),
        ?movement,
      ],
    );
    final range = formatRepRange(entry);
    final label = [
      if (superset == null) En.setOf(vm.setNumber, entry.targetSets) else En.roundOf(superset.round, superset.rounds),
      ?range,
    ].join(' · ');
    return WorkoutFrame(
      vm: vm,
      scrollId: entry.id,
      header: WorkoutHeader(vm: vm, onFinish: onFinish),
      // Écarts resserrés pour la rangée ‹ n / N › au-dessus de la barre (E02-REQ-59) : tout tient encore à 390 × 844.
      gap: 16,
      swipes: true,
      actions: PrimaryButton(key: const ValueKey('note-set'), label: En.setDone, onPressed: vm.noteSet.execute),
      children: [
        WorkoutTitle(
          entry.name,
          // Plus serré : la série d'avant et la suite tiennent toutes les deux sous la charge.
          compact: superset != null,
          subtitle: superset == null
              ? subtitleSpan(context, entryDetails(entry), rest: En.restAfterSet(formatClock(entry.rest)))
              : null,
          trailing: favoriteButton(context, vm),
        ),
        if (superset != null) ...[
          const SizedBox(height: 12),
          RoundBand(
            tiles: vm.roundTiles,
            onCorrect: (e) => vm.startCorrection(e.lastSet!.id),
            onOpen: vm.openEntry.execute,
          ),
        ],
        const SizedBox(height: 8),
        buttons,
        const SizedBox(height: 12),
        MainValue(
          vm: vm,
          entry: entry,
          draft: draft,
          pulleyRatio: entry.pulleyRatio,
          size: superset == null ? 136 : 112,
          label: ValueLabel(label, key: const ValueKey('set-label'), ready: vm.restOver),
        ),
        _Reminder(vm: vm, entry: entry, superset: superset),
        // Seul, le rappel tient sur une ligne au milieu de ses 44 : l'air y est déjà.
        if (superset != null) const SizedBox(height: 8),
        SecondValueTile(vm: vm, entry: entry, draft: draft, repsLabel: En.repsLabel),
        const SizedBox(height: 8),
        EffortTile(selected: draft.rpe, onToggle: vm.toggleRpe),
      ],
    );
  }

  Future<void> _openReplace(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await vm.loadReplacements.execute();
    if (!context.mounted) return;
    final choices = switch (vm.loadReplacements.result) {
      Ok(:final value?) => value,
      _ => null,
    };
    if (choices == null) return;
    final choice = await showReplaceSheet(context, choices);
    if (choice == null) return;
    await vm.replace.execute(choice);
    showConfirmation(messenger, vm);
  }
}

/// Sous la charge : la série d'avant et ce qu'il faut viser (E02-REQ-40), puis ce qui s'enchaîne dans un superset
/// (E07-REQ-16.2). Un tap ouvre les séries notées pour les corriger. Sans série notée, sa place reste réservée.
class _Reminder extends StatelessWidget {
  const _Reminder({required this.vm, required this.entry, required this.superset});
  final WorkoutViewModel vm;
  final WorkoutEntry entry;
  final Superset? superset;

  @override
  Widget build(BuildContext context) {
    final last = entry.lastSet, scheme = Theme.of(context).colorScheme;
    final chain = superset == null
        ? null
        : IconLine(
            icon: FluideIcons.link,
            color: scheme.primary,
            text: supersetNextText(superset!),
            textKey: const ValueKey('superset-next'),
          );
    if (last == null) {
      return chain == null ? const SizedBox(height: 44) : Padding(padding: const EdgeInsets.only(top: 8), child: chain);
    }
    return Semantics(
      button: true,
      hint: En.tapToCorrect,
      child: InkWell(
        key: const ValueKey('previous-set'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => pickNotedSet(context, vm, entry),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconLine(
                icon: FluideIcons.trend,
                color: FluideAccents.of(context).done,
                text: previousSetText(entry),
                trailing: FluideIcon(FluideIcons.pencil, size: 16, color: FluideAccents.of(context).textMuted),
              ),
              if (chain != null) ...[const SizedBox(height: 4), chain],
            ],
          ),
        ),
      ),
    );
  }
}

/// « Set 1: 62.5 kg × 10. Aim for 10 reps again. » : viser les reps prévues, ou celles de la série d'avant si elles
/// les dépassent. Sans reps prévues, seulement la série d'avant.
String previousSetText(WorkoutEntry entry) {
  final last = entry.lastSet!, planned = entry.plannedReps ?? entry.repsMax;
  final set = formatSet(last.weightKg, last.reps, entry.equipment, last.pulleyRatio);
  final reminder = En.previousSet(entry.sets.length, set);
  if (planned == null) return reminder;
  final aim = max(planned, last.reps);
  return '$reminder ${En.aimFor(aim, again: last.reps == aim)}';
}

/// Ce qui suit la série à faire d'un superset (E07-REQ-16.2).
String supersetNextText(Superset superset) => switch (superset.next) {
  ChainNext(:final entry) => En.chainWith(entry.name),
  RoundNext(:final restSeconds, :final round) => En.restThenRound(formatClock(restSeconds), round),
  ExerciseNext(:final restSeconds, :final entry) =>
    '${superset.isLastRound ? '${En.lastRound} ' : ''}${En.restThenExercise(formatClock(restSeconds), entry.name)}',
  NothingNext() => En.lastSetOfWorkout,
};

/// Circuit en séries : pas encore mené, on passe à la suite.
class ComingFormatPanel extends StatelessWidget {
  const ComingFormatPanel({super.key, required this.vm, required this.onFinish});
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final entry = vm.entry!, movement = movementButton(context, entry);
    return WorkoutFrame(
      vm: vm,
      scrollId: entry.id,
      header: WorkoutHeader(vm: vm, onFinish: onFinish),
      swipes: true,
      actions: PrimaryButton(label: En.next, onPressed: vm.passTimed.execute),
      children: [
        WorkoutTitle(entry.name, subtitle: subtitleSpan(context, entryDetails(entry))),
        if (movement != null) ...[const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: movement)],
        const SizedBox(height: 20),
        FluideTile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(En.formatComingTitle, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              const NoteText(En.formatComingBody),
            ],
          ),
        ),
      ],
    );
  }
}
