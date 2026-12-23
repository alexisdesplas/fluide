// Le lieu du jour sur Aujourd'hui (E05-REQ-06, maquettes 7.1, 7.2, 7.5, 7.6) : trois pastilles, une phrase sur ce que
// le lieu change, et la feuille d'un lieu qui n'est pas encore décrit.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';

/// Salle, Maison, Street : le lieu choisi en jaune.
class PlacePicker extends StatelessWidget {
  const PlacePicker({super.key, required this.selected, required this.onSelect});
  final PlaceKind selected;
  final ValueChanged<PlaceKind> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, kind) in PlaceKind.values.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: _PlaceChip(kind: kind, isSelected: kind == selected, onTap: () => onSelect(kind)),
        ),
      ],
    ],
  );
}

class _PlaceChip extends StatelessWidget {
  const _PlaceChip({required this.kind, required this.isSelected, required this.onTap});
  final PlaceKind kind;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      child: Material(
        key: ValueKey('place:${kind.key}'),
        color: isSelected ? scheme.tertiary : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DisplayText(
                    En.placeName(kind),
                    size: 20,
                    color: isSelected ? scheme.onTertiary : scheme.onSurface,
                    maxLines: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// « 4 exercises change at Home. You'll see them before you start. »
class PlaceChangesNote extends StatelessWidget {
  const PlaceChangesNote({super.key, required this.count, required this.place});
  final int count;
  final PlaceKind place;

  @override
  Widget build(BuildContext context) => IconNote(
    icon: FluideIcons.pin,
    color: Theme.of(context).colorScheme.tertiary,
    text: En.placeChanges(count, place),
  );
}

/// Une phrase derrière son icône, sans fond.
class IconNote extends StatelessWidget {
  const IconNote({super.key, required this.icon, required this.color, required this.text});
  final FluideIcons icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FluideIcon(icon, size: 20, color: color),
      const SizedBox(width: 8),
      Expanded(child: NoteText(text)),
    ],
  );
}

/// Une phrase à ne pas manquer : jaune, le lieu ne permet rien (7.5) ou des séries acceptées n'ont pas été ajoutées ;
/// rouge, les lieux sont illisibles (7.7).
class PlaceAlert extends StatelessWidget {
  const PlaceAlert(this.message, {super.key, this.isError = false});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme, accents = FluideAccents.of(context);
    return Semantics(
      liveRegion: true,
      child: FluideTile(
        color: isError ? accents.dangerSoft : scheme.tertiaryContainer,
        padding: const EdgeInsets.all(12),
        child: IconNote(icon: FluideIcons.warning, color: isError ? accents.danger : scheme.tertiary, text: message),
      ),
    );
  }
}

/// Le lieu touché n'est pas encore décrit (7.6). Vrai : « Set up » ; sinon le lieu d'avant, [current], reste.
Future<bool> askToSetUpPlace(BuildContext context, PlaceKind place, {required PlaceKind current}) async =>
    await showFluideSheet<bool>(
      context,
      builder: (context) => FluideSheet(
        title: En.setUpPlaceFirst(place),
        actions: [
          PrimaryButton(
            key: const ValueKey('set-up-place'),
            label: En.setUpPlace(place),
            onPressed: () => Navigator.of(context).pop(true),
          ),
          FlatActionButton(
            key: const ValueKey('stay-at-place'),
            label: En.stayAt(current),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
        children: const [NoteText(En.setUpPlaceBody)],
      ),
    ) ??
    false;
