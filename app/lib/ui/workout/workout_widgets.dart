// Pièces de l'écran de séance : photos du mouvement, réglage ±, puces de RPE, séries notées, feuille de confirmation.

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';

/// Photos du mouvement (départ, arrivée), lues dans les assets de l'app : rien ne passe par le réseau (INV-5).
/// Sans photo, aucun cadre (E02-REQ-28).
class ExercisePhotos extends StatelessWidget {
  const ExercisePhotos({super.key, required this.assets});
  final List<String> assets;

  @override
  Widget build(BuildContext context) {
    if (assets.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          for (final (i, path) in assets.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                // Les photos de free-exercise-db sont en 3/2 (480 × 320) : montrées entières, sans recadrage.
                child: AspectRatio(
                  aspectRatio: 3 / 2,
                  child: Image(
                    key: ValueKey('photo:$path'),
                    // Asset exact : pas de variantes de résolution à chercher dans le manifeste.
                    image: ExactAssetImage(path),
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Une valeur réglée par − et + (charge, reps), en cibles de 48 px.
class ValueStepper extends StatelessWidget {
  const ValueStepper({
    super.key,
    required this.label,
    required this.value,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final String value;
  final String decreaseLabel;
  final String increaseLabel;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Row(
          children: [
            IconButton.filledTonal(
              tooltip: decreaseLabel,
              iconSize: 28,
              icon: const Icon(Icons.remove),
              onPressed: onDecrease,
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
                semanticsLabel: '$label : $value',
              ),
            ),
            IconButton.filledTonal(
              tooltip: increaseLabel,
              iconSize: 28,
              icon: const Icon(Icons.add),
              onPressed: onIncrease,
            ),
          ],
        ),
      ],
    );
  }
}

/// RPE facultatif : un tap choisit, un second tap sur la même puce retire.
class RpeChips extends StatelessWidget {
  const RpeChips({super.key, required this.selected, required this.onToggle});
  final double? selected;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(En.rpeLabel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final rpe in rpeChoices)
              ChoiceChip(label: Text(En.rpeChip(rpe)), selected: selected == rpe, onSelected: (_) => onToggle(rpe)),
          ],
        ),
      ],
    );
  }
}

/// Les séries notées d'un exercice (les rounds d'un EMOM ou d'un Tabata) ; une ligne se touche pour la corriger ou
/// la retirer (E02-REQ-08, E07-REQ-09).
class DoneSets extends StatelessWidget {
  const DoneSets({super.key, required this.entry, required this.onTap, this.showName = false});
  final WorkoutEntry entry;
  final ValueChanged<String> onTap;
  final bool showName;

  String get _title => showName ? entry.name : (entry.isInterval ? En.roundsTitle : En.doneSetsTitle);
  String get _hint => entry.isInterval ? En.roundsFixLater : En.tapToCorrect;

  @override
  Widget build(BuildContext context) {
    if (entry.sets.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_title, style: theme.textTheme.titleSmall),
          if (!showName) Text(_hint, style: theme.textTheme.bodySmall),
          for (final (i, s) in entry.sets.indexed)
            ListTile(
              key: ValueKey('set:${s.id}'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 48,
              leading: Text('${i + 1}', style: theme.textTheme.titleMedium),
              title: Text(formatNotedSet(s, entry.equipment)),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => onTap(s.id),
            ),
        ],
      ),
    );
  }
}

/// Bande du tour d'un superset (E07-REQ-16.1) ou d'un AMRAP : une case par exercice, dans l'ordre. Un exercice fait se
/// touche pour corriger sa dernière série, un exercice à venir pour y aller.
class RoundBand extends StatelessWidget {
  const RoundBand({super.key, required this.title, required this.tiles, required this.onCorrect, this.onOpen});

  final String title;
  final List<RoundTile> tiles;

  /// Reçoit l'id de la série à corriger.
  final ValueChanged<String> onCorrect;

  /// Reçoit l'id de l'exercice ; null : l'ordre est fixé (AMRAP lancé), un exercice à venir ne s'ouvre pas.
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.labelLarge),
          for (final tile in tiles) Padding(padding: const EdgeInsets.only(top: 8), child: _tile(context, tile)),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, RoundTile tile) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final entry = tile.entry;
    final isNow = tile.state == RoundTileState.now;
    final load = En.setLine(formatLoadWithPulley(tile.weightKg, entry.equipment, entry.pulleyRatio), tile.reps, null);
    final (icon, value) = switch (tile.state) {
      RoundTileState.done => (Icons.check_circle, '${En.roundDone} · $load'),
      RoundTileState.now => (Icons.play_circle_outline, '${En.restOver} · $load'),
      RoundTileState.upcoming => (Icons.radio_button_unchecked, '${En.roundUpcoming} · $load'),
      RoundTileState.finished => (Icons.check_circle, '${En.roundFinished} · ${En.summarySets(entry.sets.length)}'),
    };
    final color = isNow ? scheme.onPrimaryContainer : scheme.onSurface;
    final onTap = switch (tile.state) {
      RoundTileState.now => null,
      RoundTileState.done || RoundTileState.finished => () => onCorrect(entry.lastSet!.id),
      RoundTileState.upcoming => onOpen == null ? null : () => onOpen!(entry.id),
    };
    // Une case, un élément pour le lecteur d'écran : l'exercice, son état et sa charge, puis ce que fait un tap.
    return Semantics(
      key: ValueKey('round:${tile.state.name}:${entry.id}'),
      container: true,
      button: onTap != null,
      child: Material(
        color: isNow ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.name, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
                      Text(value, style: theme.textTheme.titleSmall?.copyWith(color: color)),
                    ],
                  ),
                ),
                if (tile.state == RoundTileState.done || tile.state == RoundTileState.finished)
                  Icon(Icons.edit_outlined, color: color, semanticLabel: En.roundTileCorrect(entry.name)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ce qui suit la série à faire d'un superset (E07-REQ-16.2).
class SupersetNextLine extends StatelessWidget {
  const SupersetNextLine({super.key, required this.superset});
  final Superset superset;

  @override
  Widget build(BuildContext context) => Text(
    switch (superset.next) {
      ChainNext(:final entry) => En.chainWith(entry.name),
      RoundNext(:final restSeconds, :final round) => En.restThenRound(formatClock(restSeconds), round),
      ExerciseNext(:final restSeconds, :final entry) =>
        '${superset.isLastRound ? '${En.lastRound} ' : ''}${En.restThenExercise(formatClock(restSeconds), entry.name)}',
      NothingNext() => En.lastSetOfWorkout,
    },
    key: const ValueKey('superset-next'),
    style: Theme.of(context).textTheme.bodyMedium,
  );
}

/// Chrono en grand, sur une ligne : il rétrécit si la place manque (petit écran, grande taille de texte).
class BigClock extends StatelessWidget {
  const BigClock(this.text, {super.key, required this.textKey, required this.color});
  final String text;
  final Key textKey;
  final Color color;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      key: textKey,
      maxLines: 1,
      style: Theme.of(context).textTheme.displayLarge?.copyWith(color: color),
    ),
  );
}

/// Repos écoulé : « À toi » en tête de la série à faire.
class RestOverBanner extends StatelessWidget {
  const RestOverBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    return Material(
      key: const ValueKey('rest-over'),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.timer_off_outlined, color: color),
            const SizedBox(width: 8),
            Text(En.restOver, style: theme.textTheme.titleMedium?.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

/// Message d'erreur en tête d'écran, tiré de `en.dart`.
class MessageBanner extends StatelessWidget {
  const MessageBanner({super.key, required this.message, required this.onClose});
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(message, style: TextStyle(color: scheme.onErrorContainer)),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: Icon(Icons.close, color: scheme.onErrorContainer),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

/// Feuille de confirmation (Terminer, Abandonner) : true si l'utilisateur confirme.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(message, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 24),
              FilledButton(
                style: destructive
                    ? FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                        foregroundColor: theme.colorScheme.onError,
                      )
                    : null,
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(confirmLabel),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(cancelLabel)),
            ],
          ),
        ),
      );
    },
  );
  return confirmed ?? false;
}
