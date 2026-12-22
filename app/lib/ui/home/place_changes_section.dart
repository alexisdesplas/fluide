// Ce que le lieu change (E05-REQ-18, maquettes 7.3, 7.4). Les textes sont d'abord des données (`placeChangeRows`), puis
// des tuiles qui ne font que les montrer : la story 4.2 reprendra ces données dans l'écran définitif.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/place_adaptation.dart';
import '../../data/models/program_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';

/// Un changement prêt à lire : ce qu'on fera (ou ce qui sort), son étiquette, son détail et sa raison.
@immutable
class PlaceChangeRow {
  const PlaceChangeRow({
    required this.name,
    required this.tag,
    required this.detail,
    required this.reason,
    this.isRemoved = false,
  });
  final String name;
  final String tag;
  final String detail;
  final String reason;

  /// Sort de la séance : l'étiquette est grise.
  final bool isRemoved;
}

/// Les changements de [adaptation], dans leur ordre.
List<PlaceChangeRow> placeChangeRows(PlaceAdaptation adaptation) =>
    List.unmodifiable([for (final change in adaptation.changes) _rowOf(change, adaptation.place)]);

PlaceChangeRow _rowOf(PlaceChange change, PlaceKind place) => switch (change) {
  MuscleRemoved(:final muscle, :final sets, :final missingSets) => PlaceChangeRow(
    name: En.muscleName(muscle),
    tag: En.tagRemoved,
    detail: En.setCount(sets),
    reason: [En.nothingTrains(muscle, place), ?En.setsStayMissing(sets, missingSets, muscle: muscle)].join(' '),
    isRemoved: true,
  ),
  ExerciseRemoved(:final item, :final sets, :final missingSets) => PlaceChangeRow(
    name: item.name,
    tag: En.tagRemoved,
    detail: En.setCount(sets),
    reason: [En.nothingReplaces(place), ?En.setsStayMissing(sets, missingSets)].join(' '),
    isRemoved: true,
  ),
  ExerciseSwapped(:final planned, :final item) => PlaceChangeRow(
    name: item.name,
    tag: En.tagSwapped,
    detail: _detailOf(item),
    reason: '${En.insteadOf(planned.name)} ${_whySwapped(change, place)}',
  ),
  LoadChanged(:final item, :final plannedKg) => PlaceChangeRow(
    name: item.name,
    tag: item.referenceWeightKg! < plannedKg ? En.tagLighter : En.tagHeavier,
    detail: _detailOf(item),
    reason: En.closestWeight(formatLoad(plannedKg, item.equipment), place),
  ),
};

/// « 3 × 6–10 · 24 kg », « 3 × 6–10 · bodyweight ».
String _detailOf(TemplateItemOverview item) => [
  formatPrescription(item, showsUnit: false),
  if (item.referenceWeightKg == null && item.equipment.isBodyweight) En.bodyweight else formatItemLoad(item),
].where((part) => part.isNotEmpty).join(' · ');

/// Ce qui manque au lieu, puis ce qui remplace.
String _whySwapped(ExerciseSwapped change, PlaceKind place) {
  final ExerciseSwapped(:planned, :item, :obstacle, :isSameMovement) = change;
  // Sans matériel du tout : dire ce qui manque n'apprend rien de plus que « sans machine ».
  if (obstacle case MissingEquipment(:final equipment) when isSameMovement && item.equipment.isBodyweight) {
    return En.sameMovementWithout(equipment);
  }
  final missing = switch (obstacle) {
    MissingEquipment() when !isSameMovement && !change.hasLoads => En.noEquipmentForMovement(place),
    MissingEquipment(:final equipment) => En.noneAt(En.missingEquipment(equipment), place),
    MissingNeed(:final need) => En.noneAt(En.missingNeed(need), place),
    // Au poids du corps, la charge visée est un lest : « 10 kg », sans le « + ».
    NoCloseLoad(:final targetKg) => En.noCloseLoad(
      planned.equipment.isBodyweight ? '${formatNumber(targetKg)} ${En.kg}' : formatLoad(targetKg, planned.equipment),
      place,
    ),
  };
  final replacement = isSameMovement ? En.sameMovementWith(item.equipment) : En.anotherExercise(item.muscle);
  return '$missing: $replacement';
}

/// Une tuile par changement.
class PlaceChangesSection extends StatelessWidget {
  const PlaceChangesSection({super.key, required this.rows});
  final List<PlaceChangeRow> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, row) in rows.indexed) ...[
        if (i > 0) const SizedBox(height: 8),
        _ChangeTile(row, key: ValueKey('change:$i')),
      ],
    ],
  );
}

class _ChangeTile extends StatelessWidget {
  const _ChangeTile(this.row, {super.key});
  final PlaceChangeRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = Text(row.name, style: theme.textTheme.titleMedium);
    final tag = _Tag(row.tag, isMuted: row.isRemoved);
    return MergeSemantics(
      child: FluideTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Texte agrandi : l'étiquette passe sous le nom.
            if (usesLargeText(context)) ...[
              name,
              const SizedBox(height: 4),
              tag,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: name),
                  const SizedBox(width: 8),
                  tag,
                ],
              ),
            const SizedBox(height: 4),
            NoteText(row.detail),
            Text(row.reason, style: theme.textTheme.bodySmall?.copyWith(color: FluideAccents.of(context).textMuted)),
          ],
        ),
      ),
    );
  }
}

/// « SWAPPED » en jaune ; « REMOVED » en gris.
class _Tag extends StatelessWidget {
  const _Tag(this.text, {required this.isMuted});
  final String text;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isMuted ? scheme.surfaceContainerHighest : scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: DisplayText(text, size: 16, color: isMuted ? scheme.onSurfaceVariant : scheme.tertiary),
      ),
    );
  }
}
