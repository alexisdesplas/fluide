// Repos (maquettes 2.3 et 3.3) : le temps restant en très grand et sa règle graduée, la série à venir à préparer dans
// la carte « Up next » juste dessous, son mouvement, puis les séries faites à corriger (E02-REQ-43, 44, 62).

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

class RestPanel extends StatelessWidget {
  const RestPanel({super.key, required this.vm, required this.onFinish});
  final WorkoutViewModel vm;
  final VoidCallback onFinish;

  /// Sous cette hauteur (iPhone SE), titre, chrono et écarts se resserrent : la carte « Up next » tient sans défiler.
  static const shortScreen = 720.0;

  @override
  Widget build(BuildContext context) {
    final next = vm.entry, superset = vm.superset;
    final isShort = MediaQuery.sizeOf(context).height < shortScreen, gap = isShort ? 12.0 : 20.0;
    // Entre deux tours, la liste montre le tour qui vient de finir ; sinon les séries de l'exercice fait, même quand la
    // suite est un superset déjà commencé.
    final isBetweenRounds =
        superset != null && superset.round > 1 && superset.members.any((m) => m.entry.id == vm.restedEntry?.id);
    final restedRound = isBetweenRounds ? superset.round - 1 : null;
    final rest = formatClock((restedRound == null ? vm.restedEntry : superset!.members.last.entry)?.rest ?? 0);
    final movement = next == null ? null : movementButton(context, next);
    final (startLabel, name) = switch (next) {
      null => (En.next, En.rest),
      final e when e.isTimed => (En.next, e.isAmrap ? En.formatName(e.format) : e.name),
      final e => (superset == null ? En.startSet(vm.setNumber) : En.startRound(superset.round), e.name),
    };
    return WorkoutFrame(
      vm: vm,
      scrollId: 'rest:${next?.id}',
      gap: gap,
      header: WorkoutHeader(vm: vm, onFinish: onFinish, restedRound: restedRound),
      actions: Row(
        children: [
          RoundButton(
            label: En.minus15,
            size: roundButtonLarge,
            tooltip: En.shortenRest,
            onPressed: () => vm.adjustRest.execute(-15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PrimaryButton(key: const ValueKey('start-set'), label: startLabel, onPressed: vm.startSet.execute),
          ),
          const SizedBox(width: 8),
          RoundButton(
            label: En.plus15,
            size: roundButtonLarge,
            tooltip: En.extendRest,
            onPressed: () => vm.adjustRest.execute(15),
          ),
        ],
      ),
      children: [
        WorkoutTitle(
          name,
          compact: isShort,
          subtitle: restedRound == null
              ? subtitleSpan(
                  context,
                  next == null || next.isAmrap ? const [] : entryDetails(next),
                  rest: En.restAfterSet(rest),
                )
              : subtitleSpan(context, [
                  superset!.members.length > 2 ? En.triset : En.superset,
                ], rest: En.restAfterRound(rest)),
          trailing: favoriteButton(context, vm),
        ),
        SizedBox(height: gap),
        ClockBlock(
          label: En.rest,
          clockKey: const ValueKey('rest-clock'),
          remainingSeconds: vm.restRemaining,
          totalSeconds: vm.workout!.restSeconds ?? vm.restRemaining,
          color: Theme.of(context).colorScheme.tertiary,
          compact: isShort,
        ),
        if (next != null) ...[const SizedBox(height: 16), _upNext(next, superset, isShort: isShort)],
        // « Movement » parle de l'exercice qui vient, que la carte nomme : dessous, il ne repousse plus la carte sous la
        // barre d'action (iPhone SE en 375 × 667, iPhone en 393 × 852).
        if (movement != null) ...[const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: movement)],
        if (_rows(next, superset, restedRound) case final rows when rows.isNotEmpty) ...[
          SizedBox(height: gap),
          FluideTile(
            radius: 20,
            padding: const EdgeInsets.all(4),
            child: Column(children: rows),
          ),
        ],
      ],
    );
  }

  /// Les séries faites, à corriger : celles du tour qui vient de finir, sinon celles de l'exercice fait.
  List<Widget> _rows(WorkoutEntry? next, Superset? superset, int? restedRound) {
    final rested = vm.restedEntry;
    return [
      if (restedRound != null)
        for (final member in superset!.members)
          if ((member.entry, _setOf(member, restedRound)) case (final entry, final set?))
            notedSetRow(entry, set, name: entry.name, onTap: () => vm.startCorrection(set.id)),
      if (restedRound == null && rested != null)
        for (final set in rested.sets)
          notedSetRow(
            rested,
            set,
            name: rested.id == next?.id ? null : rested.name,
            onTap: () => vm.startCorrection(set.id),
          ),
    ];
  }

  /// La série de [member] au tour [round]. Un remplaçant compte aussi les tours de l'exercice remplacé, dont les séries
  /// ne sont pas les siennes.
  NotedSet? _setOf(SupersetMember member, int round) {
    final sets = member.entry.sets, index = round - 1 - (member.doneRounds - sets.length);
    return index < 0 ? null : sets.elementAtOrNull(index);
  }

  /// La série à venir, avec les valeurs qui s'ouvriront : un tap les prépare (E02-REQ-44). Un format chronométré se
  /// règle sur son écran, avant son chrono : la carte le nomme, sans charge ni tap.
  Widget _upNext(WorkoutEntry next, Superset? superset, {required bool isShort}) {
    const key = ValueKey('next-set');
    if (next.isTimed) {
      return next.isAmrap
          ? UpNextCard(key: key, name: En.formatName(next.format))
          : UpNextCard(key: key, name: next.name, rank: En.formatName(next.format));
    }
    final draft = vm.draft!;
    final load = draft.weightKg == 0 && next.equipment.isBodyweight
        ? null
        : formatLoadWithPulley(draft.weightKg, next.equipment, next.pulleyRatio);
    return UpNextCard(
      key: key,
      name: next.name,
      rank: superset == null ? En.setOf(vm.setNumber, next.targetSets) : En.roundOf(superset.round, superset.rounds),
      value: En.upNextValue(load, draft.reps),
      onTap: vm.startPreparing,
      compact: isShort,
    );
  }
}
