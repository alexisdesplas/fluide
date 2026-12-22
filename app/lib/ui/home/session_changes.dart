// Ce que montre l'écran « ce qui change » : des sections ordonnées, chacune avec ses exercices changés. La semaine (E04,
// story 2) d'abord, puis le lieu (E05, story 2). Un exercice que les deux changent n'est montré qu'une fois, dans la
// première, avec les deux étiquettes et les deux raisons (maquette 8.5).

import 'package:material_ui/material_ui.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/session_plan.dart';
import '../../l10n/en.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import 'place_change_rows.dart';

class ChangeSection {
  const ChangeSection({required this.title, required this.color, required this.changes});

  /// Affiché, dans sa couleur, seulement s'il y a plusieurs sections.
  final String title;
  final Color color;
  final List<ExerciseChange> changes;
}

/// Un exercice changé : son nom, ses étiquettes, ses réglages du jour et pourquoi il change.
class ExerciseChange {
  const ExerciseChange({
    required this.id,
    required this.name,
    required this.tags,
    required this.detail,
    this.reasons = const [],
  });

  /// L'élément de séance type.
  final String id;
  final String name;
  final List<ChangeTag> tags;
  final String detail;
  final List<ChangeReason> reasons;
}

class ChangeTag {
  const ChangeTag(this.label, {required this.color, required this.background});
  final String label;
  final Color color;
  final Color background;
}

class ChangeReason {
  const ChangeReason(this.text, this.color);
  final String text;
  final Color color;
}

/// Les sections de la version suggérée, ou de celle prévue, que seul le lieu change (maquette 8.6) ; vide si rien ne
/// change.
List<ChangeSection> changeSectionsOf(
  SessionPlan plan,
  ColorScheme scheme,
  FluideAccents accents, {
  required bool isSuggested,
}) {
  final rows = placeChangeRows(isSuggested ? plan.adaptedAtPlace! : plan.plannedAtPlace);
  // Un exercice que le lieu retire n'a plus de séries à annoncer : il est dit une fois, dans la section du lieu.
  final adaptation = plan.adaptedAtPlace;
  final kept = {for (final i in adaptation?.adapted.items ?? const <TemplateItemOverview>[]) i.id};
  final weekChanges = [
    if (isSuggested)
      for (final c in plan.changes)
        if (kept.contains(c.item.id)) c,
  ];
  final byWeek = {for (final c in weekChanges) c.item.id};
  final byPlace = {for (final r in rows) r.id: r};
  final onlyPlace = rows.where((r) => !byWeek.contains(r.id));
  return [
    if (weekChanges.isNotEmpty)
      ChangeSection(
        title: En.catchUpSection,
        color: accents.late,
        changes: [for (final c in weekChanges) _weekChange(c, byPlace[c.item.id], plan, scheme, accents)],
      ),
    if (onlyPlace.isNotEmpty)
      ChangeSection(
        title: En.atPlace(plan.place),
        color: scheme.tertiary,
        changes: [
          for (final r in onlyPlace)
            ExerciseChange(
              id: r.id,
              name: r.name,
              tags: [_placeTag(r, scheme, accents)],
              detail: r.detail,
              reasons: [ChangeReason(r.reason, accents.textMuted)],
            ),
        ],
      ),
  ];
}

/// Retiré en gris, tempo lent en orange (maquette 12.1), le reste dans la couleur du lieu.
ChangeTag _placeTag(PlaceChangeRow row, ColorScheme scheme, FluideAccents accents) => switch (row) {
  PlaceChangeRow(isRemoved: true) => ChangeTag(
    row.tag,
    color: scheme.onSurfaceVariant,
    background: scheme.surfaceContainerHighest,
  ),
  PlaceChangeRow(isTempo: true) => ChangeTag(row.tag, color: accents.effort, background: accents.effortSoft),
  _ => ChangeTag(row.tag, color: scheme.tertiary, background: scheme.tertiaryContainer),
};

/// [place] : ce que le lieu change au même exercice ; null s'il le laisse tel quel.
ExerciseChange _weekChange(
  SessionChange change,
  PlaceChangeRow? place,
  SessionPlan plan,
  ColorScheme scheme,
  FluideAccents accents,
) {
  final muscle = change.gap.muscle, delta = change.setsDelta;
  return ExerciseChange(
    id: change.item.id!,
    name: place?.name ?? change.item.name,
    tags: [
      if (delta < 0)
        ChangeTag(En.setsDelta(delta), color: scheme.onSurfaceVariant, background: scheme.surfaceContainerHighest)
      else
        ChangeTag(
          change.isAdded ? En.newExercise : En.setsDelta(delta),
          color: scheme.primary,
          background: accents.selectionSoft,
        ),
      if (place != null) _placeTag(place, scheme, accents),
    ],
    detail: [
      if (place != null) place.detail else ...[formatPrescription(change.item), formatListedLoad(change.item)],
      if (!change.isAdded) En.setsPlanned(change.plannedSets),
    ].where((p) => p.isNotEmpty).join(' · '),
    reasons: [
      // Des séries ne partent que pour tenir le temps par séance, et seulement si la semaine n'en a plus besoin.
      if (delta < 0)
        ChangeReason(En.setsRemoved(muscle, -delta, plan.minutesPerSession!), accents.textMuted)
      else
        ChangeReason(En.setsMissing(muscle, change.gap.missing), accents.late),
      if (change.originTemplateName case final origin?) ChangeReason(En.fromTemplate(origin), accents.textMuted),
      if (place != null) ChangeReason(place.shortReason, accents.textMuted),
    ],
  );
}
