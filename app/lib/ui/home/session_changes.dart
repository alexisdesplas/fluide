// Ce que montre l'écran « ce qui change » : des sections ordonnées, chacune avec ses exercices changés. La semaine (E04,
// story 2) en remplit une, puis le format proposé (E07, story 4) la sienne ; une autre adaptation ajoute la sienne et ses
// étiquettes, sans changer l'écran.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/program_overview.dart';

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
    this.members = const [],
  });

  /// L'élément de séance type ; le premier membre d'un superset ou d'un circuit.
  final String id;

  /// Son nom ; le titre d'un superset ou d'un circuit (« Superset 1 »).
  final String name;
  final List<ChangeTag> tags;

  /// Ses réglages du jour ; ceux du tour d'un superset ou d'un circuit (« 3 rounds · rest 2:00 »).
  final String detail;
  final List<ChangeReason> reasons;

  /// Les exercices d'un superset ou d'un circuit, dans l'ordre ; vide pour un exercice seul.
  final List<ChangeMember> members;
}

class ChangeMember {
  const ChangeMember({required this.id, required this.name, required this.detail});
  final String id;
  final String name;
  final String detail;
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

/// Les sections de la version proposée, la semaine d'abord, puis le format (E07-REQ-32.1) ; vide sans adaptation. Avec
/// des supersets pour le temps, les séries retirées pour le temps vont dans leur section, après eux (maquette 11.6).
List<ChangeSection> changeSectionsOf(SessionPlan plan, ColorScheme scheme, FluideAccents accents) {
  final format = plan.format;
  final forTime = format?.reason == FormatReason.time;
  bool removed(SessionChange c) => forTime && c.setsDelta < 0;
  final catchUp = [
    for (final c in plan.changes)
      if (!removed(c)) _weekChange(c, plan, scheme, accents),
  ];
  return [
    if (catchUp.isNotEmpty) ChangeSection(title: En.catchUpSection, color: accents.late, changes: catchUp),
    if (format != null)
      ChangeSection(
        title: forTime ? En.fitInTime(plan.minutesPerSession!) : En.changeOfPace,
        color: scheme.primary,
        changes: [
          ..._formatChanges(format, plan, accents),
          for (final c in plan.changes)
            if (removed(c)) _weekChange(c, plan, scheme, accents),
        ],
      ),
  ];
}

/// Les exercices que le format transforme, avec les séries que la séance fera : un superset ou un circuit AMRAP par
/// carte, un EMOM ou un Tabata avec son étiquette, ce qu'il remplace et ce qu'il compte (E07-REQ-26.1).
List<ExerciseChange> _formatChanges(SessionFormat format, SessionPlan plan, FluideAccents accents) {
  final after = {for (final i in plan.asLaunched(plan.adapted!).items) i.id: i};
  ChangeMember member(String id) {
    final item = after[id]!;
    // « 3 × 8–12 · 12 kg » (maquettes 11.1, 11.6).
    final reps = _range(item);
    final detail = [
      if (item.sets != null) [?item.sets?.toString(), ?reps].join(' × ') else _reps(item),
      formatListedLoad(item),
    ].where((p) => p.isNotEmpty).join(' · ');
    return ChangeMember(id: id, name: item.name, detail: detail);
  }

  final groups = format.proposal.groups;
  if (groups.isNotEmpty) {
    return [
      for (final (n, group) in groups.indexed)
        () {
          final members = [for (final c in group) after[c.id]!];
          final rounds = members.map((m) => m.sets ?? 0).reduce((a, b) => a > b ? a : b);
          final rest = formatClock(members.last.rest);
          return ExerciseChange(
            id: group.first.id,
            name: format.format == TrainingFormat.amrap
                ? En.formatName(ExerciseFormat.amrap)
                : En.supersetTitle(n + 1, groups.length),
            tags: const [],
            detail: format.format == TrainingFormat.amrap
                ? [
                    En.minutes((amrapSeconds(members.fold(0, (sum, m) => sum + (m.sets ?? 0))) / 60).round()),
                    En.restAfterSet(rest),
                  ].join(' · ')
                : En.roundsAndRest(rounds, rest),
            reasons: [if (format.format == TrainingFormat.amrap) ChangeReason(En.amrapCounts, accents.textMuted)],
            members: [for (final c in group) member(c.id)],
          );
        }(),
    ];
  }
  return [
    for (final c in format.proposal.changed)
      () {
        final item = after[c.id]!, before = format.before[c.id]!;
        final load = formatListedLoad(item);
        final rounds = item.rounds ?? 0;
        final detail = switch (item.format) {
          ExerciseFormat.emom => [
            En.formatName(item.format),
            En.minutes((rounds * (item.everySeconds ?? 60) / 60).round()),
            En.everyMinute(_reps(item)),
            load,
          ],
          _ => [
            En.formatName(item.format),
            En.rounds(rounds),
            En.tabataRhythm(item.workSeconds ?? 0, item.offSeconds ?? 0),
            _reps(item),
            load,
          ],
        }.where((p) => p.isNotEmpty).join(' · ');
        return ExerciseChange(
          id: c.id,
          name: item.name,
          tags: [ChangeTag(En.formatName(item.format), color: accents.effort, background: accents.effortSoft)],
          detail: detail,
          reasons: [
            ChangeReason(
              [
                En.insteadOf(formatPrescription(before)),
                if (item.muscle case final muscle?)
                  En.roundsCountAs(rounds, countedSets(item.format, rounds, workSeconds: item.workSeconds), muscle),
              ].join(' '),
              accents.textMuted,
            ),
          ],
        );
      }(),
  ];
}

/// « 8–12 », « 6 » ; null sans reps.
String? _range(TemplateItemOverview item) {
  final lo = item.repsMin, hi = item.repsMax;
  if (lo == null && hi == null) return null;
  if (lo == null || hi == null || lo == hi) return '${lo ?? hi}';
  return '$lo–$hi';
}

/// « 8–12 reps », « 6 reps ».
String _reps(TemplateItemOverview item) => switch (_range(item)) {
  final range? => En.reps(range),
  null => '',
};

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
