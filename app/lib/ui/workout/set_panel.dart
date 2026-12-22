// Série à faire (maquettes 2.1, 2.2, 2.4, 2.5) et tour de superset (3.1, 3.2, 3.4), au strict nécessaire : en-tête fixe
// avec le rang et le nom de l'exercice (E02-REQ-65), favori et « Replace » dans le menu « ⋯ » (E02-REQ-45.2), puis le
// mouvement en vignette et la série d'avant (E02-REQ-64, 66), « Set done » en bas. Charge, reps et effort forment un
// bloc fixé en bas de la zone de l'exercice, sous le pouce : − et + de 64 côte à côte à droite, qui répètent tenus, et
// un tap sur la charge pour les charges proches (E02-REQ-67 à 71). Tout tient sans défiler à 390 × 844 (E02-REQ-38) ;
// sur un iPhone SE, le bloc reste entier au-dessus de la rangée ‹ n / N ›, seul le haut défile s'il le faut. En tempo
// lent, une pastille orange entre la charge et les reps le rappelle (E05-REQ-20.1, maquette 12.2).

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../../utils/result.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import 'nearby_loads_sheet.dart';
import 'replace_sheet.dart';
import 'rest_panel.dart';
import 'tempo_reminder.dart';
import 'workout_progress.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class SetPanel extends StatelessWidget {
  const SetPanel({super.key, required this.vm, required this.onFinish});
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final entry = vm.entry!, superset = vm.superset;
    final isShort = MediaQuery.sizeOf(context).height < RestPanel.shortScreen, gap = isShort ? 8.0 : 12.0;
    // Première série d'un exercice jamais fait : ses photos s'ouvrent (E02-REQ-66.2).
    final isOpen = !entry.wasDoneBefore && entry.sets.isEmpty && entry.photoAssets.isNotEmpty;
    return WorkoutFrame(
      vm: vm,
      scrollId: entry.id,
      header: WorkoutHeader(
        vm: vm,
        onFinish: onFinish,
        menu: workoutMenu(context, vm, onReplace: () => _openReplace(context)),
        below: [
          SizedBox(height: isShort ? 4 : 12),
          RankLine(_rank(entry, superset), ready: vm.restOver),
          const SizedBox(height: 4),
          // Plus serré : la série d'avant et la suite tiennent toutes les deux au-dessus de la charge.
          WorkoutTitle(entry.name, compact: isShort || superset != null),
        ],
      ),
      // Le détail de l'exercice suit le nom, juste sous l'en-tête.
      gap: superset == null ? (isShort ? 4 : 8) : gap,
      swipes: true,
      actions: PrimaryButton(key: const ValueKey('note-set'), label: En.setDone, onPressed: vm.noteSet.execute),
      pinned: _controls(context, isShort: isShort),
      pinnedHeight: _controlsHeight(context, isShort: isShort),
      children: [
        if (superset == null)
          Text.rich(
            subtitleSpan(context, entryDetails(entry), rest: En.restAfterSet(formatClock(entry.rest))),
            style: Theme.of(context).textTheme.bodySmall,
          )
        else
          RoundBand(
            tiles: vm.roundTiles,
            onCorrect: (e) => vm.startCorrection(e.lastSet!.id),
            onOpen: vm.openEntry.execute,
          ),
        if (hasMovement(entry)) ...[
          SizedBox(height: gap),
          // Replié ou ouvert, l'état vaut pour cette série de cet exercice : un remplacement ou la série suivante
          // repartent de la règle.
          KeyedSubtree(
            key: ValueKey('move:${entry.id}:${entry.exerciseId}:${vm.setNumber}'),
            child: MovementTile(
              key: const ValueKey('movement'),
              entry: entry,
              isOpen: isOpen,
              // Toujours plus basses que la ligne de la charge (E02-REQ-64.2).
              photoHeight: isShort ? 72 : 88,
            ),
          ),
        ],
        SizedBox(height: gap),
        // Photos ouvertes, la première série n'a pas de série d'avant : sa place réservée irait aux photos. En dernier :
        // « Aim for 10 reps again » se lit juste au-dessus de la charge.
        _Reminder(vm: vm, entry: entry, superset: superset, reservesPlace: !isOpen),
      ],
    );
  }

  /// Taille de la charge en très grand, et sa ligne : plus petite sur un écran court ou dans un superset, toujours
  /// l'élément le plus haut de l'écran (E02-REQ-64.2).
  (double, double) _loadSize({required bool isShort}) => isShort
      ? (96, 80)
      : vm.superset == null
      ? (120, 104)
      : (112, 96);

  /// Hauteur du bloc fixé en bas, écart de 8 au-dessus compris : charge, 8, reps, 8, effort ; en tempo lent, la
  /// pastille et son écart après la charge. L'effort passe sur deux lignes sur un écran de moins de 360 de large.
  double _controlsHeight(BuildContext context, {required bool isShort}) {
    final (_, line) = _loadSize(isShort: isShort);
    final effort = MediaQuery.sizeOf(context).width < 360 ? 116.0 : 52.0;
    final tempo = vm.entry!.isTempo ? TempoReminder.height + 8 : 0.0;
    return 8 + line + ThumbValue.unitLine + 8 + tempo + ThumbValue.tileHeight + 8 + effort;
  }

  /// Charge et reps sous le pouce, en bas de la zone de l'exercice, juste au-dessus de la rangée ‹ n / N › : la valeur à
  /// gauche, − et + de 64 côte à côte à droite (E02-REQ-68, 71). Un tap sur la charge ouvre les charges proches
  /// (E02-REQ-70.1). Au poids du corps, les reps en très grand et le lest dans la tuile, qui ouvre les mêmes charges.
  Widget _controls(BuildContext context, {required bool isShort}) {
    final entry = vm.entry!, draft = vm.draft!, isBodyweight = entry.equipment.isBodyweight;
    final (size, line) = _loadSize(isShort: isShort);
    void pickLoad() => showNearbyLoads(context, vm);
    final load = formatLoadValue(draft.weightKg, entry.equipment);
    // Un autre exercice, un autre bloc : un appui long encore tenu s'arrête avec l'exercice qu'il réglait.
    return KeyedSubtree(
      key: ValueKey('controls:${entry.id}:${entry.exerciseId}'),
      child: Column(
        key: const ValueKey('set-controls'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isBodyweight)
            ThumbValue.large(
              key: const ValueKey('load-row'),
              valueKey: const ValueKey('main-value'),
              label: En.repsLabel,
              value: '${draft.reps}',
              unit: En.repsUnit(draft.reps),
              size: size,
              lineHeight: line,
              decreaseLabel: En.fewerReps,
              increaseLabel: En.moreReps,
              onDecrease: vm.fewerReps,
              onIncrease: vm.moreReps,
            )
          else
            ThumbValue.large(
              key: const ValueKey('load-row'),
              valueKey: const ValueKey('main-value'),
              label: En.load,
              value: load,
              unit: formatLoadUnit(entry.equipment, entry.pulleyRatio),
              size: size,
              lineHeight: line,
              decreaseLabel: En.lighter,
              increaseLabel: En.heavier,
              onDecrease: vm.lighter,
              onIncrease: vm.heavier,
              onValueTap: pickLoad,
            ),
          const SizedBox(height: 8),
          if (entry.isTempo) ...[const TempoReminder(key: ValueKey('tempo-reminder')), const SizedBox(height: 8)],
          if (isBodyweight)
            ThumbValue(
              key: const ValueKey('second-value'),
              label: En.addedWeight,
              caption: En.addedWeightHint,
              value: load,
              decreaseLabel: En.lighter,
              increaseLabel: En.heavier,
              onDecrease: vm.lighter,
              onIncrease: vm.heavier,
              onValueTap: pickLoad,
            )
          else
            ThumbValue(
              key: const ValueKey('second-value'),
              label: En.repsLabel,
              value: '${draft.reps}',
              decreaseLabel: En.fewerReps,
              increaseLabel: En.moreReps,
              onDecrease: vm.fewerReps,
              onIncrease: vm.moreReps,
            ),
          const SizedBox(height: 8),
          EffortTile(selected: draft.rpe, onToggle: vm.toggleRpe),
        ],
      ),
    );
  }

  /// « Exercise 2 / 5 · Set 1 / 3 · 6–10 reps », « Exercises 1–2 / 5 · Round 1 / 3 · 8–12 reps » : le rang suit les
  /// segments du Haut et la pastille ‹ n / N ›.
  String _rank(WorkoutEntry entry, Superset? superset) {
    final workout = vm.workout!, progress = WorkoutProgress.of(workout, entry);
    final total = progress.stages.length;
    final String exercise;
    if (superset == null) {
      exercise = En.exerciseRank(progress.position ?? total, total);
    } else {
      final ranks = [for (final m in superset.members) WorkoutProgress.of(workout, m.entry).position ?? total];
      exercise = En.exercisesRank(ranks.reduce(min), ranks.reduce(max), total);
    }
    return En.rankLine([
      exercise,
      if (superset == null) En.setOf(vm.setNumber, entry.targetSets) else En.roundOf(superset.round, superset.rounds),
      ?formatRepRange(entry),
    ]);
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
  const _Reminder({required this.vm, required this.entry, required this.superset, this.reservesPlace = true});
  final WorkoutViewModel vm;
  final WorkoutEntry entry;
  final Superset? superset;
  final bool reservesPlace;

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
      if (chain == null) return SizedBox(height: reservesPlace ? 44 : 8);
      return Padding(padding: const EdgeInsets.only(top: 8), child: chain);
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
