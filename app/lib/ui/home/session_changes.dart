// Ce que montre l'écran « ce qui change » : des sections ordonnées, chacune avec ses exercices changés. La semaine (E04,
// story 2) en remplit une ; une autre adaptation ajoute la sienne et ses étiquettes, sans changer l'écran.

import 'package:material_ui/material_ui.dart';

import '../../data/models/session_plan.dart';
import '../../l10n/en.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';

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

/// Les sections de la version proposée ; vide sans adaptation.
List<ChangeSection> changeSectionsOf(SessionPlan plan, ColorScheme scheme, FluideAccents accents) => [
  if (plan.changes.isNotEmpty)
    ChangeSection(
      title: En.catchUpSection,
      color: accents.late,
      changes: [for (final c in plan.changes) _weekChange(c, plan, scheme, accents)],
    ),
];

ExerciseChange _weekChange(SessionChange change, SessionPlan plan, ColorScheme scheme, FluideAccents accents) {
  final muscle = change.gap.muscle, delta = change.setsDelta;
  return ExerciseChange(
    id: change.item.id!,
    name: change.item.name,
    tags: [
      if (delta < 0)
        ChangeTag(En.setsDelta(delta), color: scheme.onSurfaceVariant, background: scheme.surfaceContainerHighest)
      else
        ChangeTag(
          change.isAdded ? En.newExercise : En.setsDelta(delta),
          color: scheme.primary,
          background: accents.selectionSoft,
        ),
    ],
    detail: [
      formatPrescription(change.item),
      formatListedLoad(change.item),
      if (!change.isAdded) En.setsPlanned(change.plannedSets),
    ].where((p) => p.isNotEmpty).join(' · '),
    reasons: [
      // Des séries ne partent que pour tenir le temps par séance, et seulement si la semaine n'en a plus besoin.
      if (delta < 0)
        ChangeReason(En.setsRemoved(muscle, -delta, plan.minutesPerSession!), accents.textMuted)
      else
        ChangeReason(En.setsMissing(muscle, change.gap.missing), accents.late),
      if (change.originTemplateName case final origin?) ChangeReason(En.fromTemplate(origin), accents.textMuted),
    ],
  );
}
