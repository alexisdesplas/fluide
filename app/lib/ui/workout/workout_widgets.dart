// Pièces de l'écran de séance : photos du mouvement, réglage ±, puces de RPE, séries notées, feuille de confirmation.

import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/fr.dart';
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
        Text(Fr.rpeLabel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final rpe in rpeChoices)
              ChoiceChip(label: Text(Fr.rpeChip(rpe)), selected: selected == rpe, onSelected: (_) => onToggle(rpe)),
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

  String get _title => showName ? entry.name : (entry.isInterval ? Fr.roundsTitle : Fr.doneSetsTitle);
  String get _hint => entry.isInterval ? Fr.roundsFixLater : Fr.tapToCorrect;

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
            Text(Fr.restOver, style: theme.textTheme.titleMedium?.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

/// Message d'erreur en tête d'écran, tiré de `fr.dart`.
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
