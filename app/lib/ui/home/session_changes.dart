// Ce que montre l'écran « ce qui change » : des sections ordonnées, chacune avec ses exercices changés. La semaine (E04,
// story 2) d'abord, puis le lieu (E05, story 2), puis le format proposé (E07, story 4). Un exercice que la semaine et le
// lieu changent n'est montré qu'une fois, dans la première, avec les deux étiquettes et les deux raisons (maquette 8.5).
// À la maison, le format de la maison (E07, story 5) : une carte par Tabata ou AMRAP (maquettes 11.7, 11.10). Au
// street (E07, story 6) : une carte par EMOM, superset ou AMRAP, dans l'ordre de la séance, et les lignes de la semaine
// ou du lieu qu'ils mènent le disent (maquettes 11.11, 11.13, 11.14).

import 'package:fluide_engine/fluide_engine.dart';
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
    this.members = const [],
  });

  /// L'élément de séance type ; le premier membre d'un superset ou d'un circuit. Un format de la maison, qui peut
  /// reprendre un exercice déjà dit par la semaine ou le lieu : « format: » suivi de son premier membre.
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

/// Les sections de la version suggérée, ou de celle prévue, que seul le lieu change (maquette 8.6) ; vide si rien ne
/// change.
List<ChangeSection> changeSectionsOf(
  SessionPlan plan,
  ColorScheme scheme,
  FluideAccents accents, {
  required bool isSuggested,
}) {
  final rows = placeChangeRows(isSuggested ? plan.adaptedAtPlace ?? plan.plannedAtPlace : plan.plannedAtPlace);
  // Un exercice que le lieu retire n'a plus de séries à annoncer : il est dit une fois, dans la section du lieu.
  final adaptation = plan.adaptedAtPlace;
  final kept = {for (final i in adaptation?.adapted.items ?? const <TemplateItemOverview>[]) i.id};
  final weekChanges = [
    if (isSuggested)
      for (final c in plan.changes)
        if (kept.contains(c.item.id)) c,
  ];
  // Avec des supersets pour le temps, les séries retirées pour le temps vont dans leur section, après eux (11.6).
  final format = isSuggested ? plan.format : null;
  final forTime = format?.reason == FormatReason.time;
  bool removed(SessionChange c) => forTime && c.setsDelta < 0;
  final catchUp = [
    for (final c in weekChanges)
      if (!removed(c)) c,
  ];
  final byWeek = {for (final c in weekChanges) c.item.id};
  final byPlace = {for (final r in rows) r.id: r};
  final onlyPlace = rows.where((r) => !byWeek.contains(r.id));
  // Au street, une ligne de la semaine ou du lieu menée dans un format le dit : « Done in the EMOM below. » (11.14).
  final doneIn = {
    if (format?.reason == FormatReason.street)
      for (final c in format!.proposal.changed)
        c.id: ChangeReason(En.doneInFormatBelow(_formatOf(c)), accents.textMuted),
  };
  return [
    if (catchUp.isNotEmpty)
      ChangeSection(
        title: En.catchUpSection,
        color: accents.late,
        changes: [
          for (final c in catchUp) _weekChange(c, byPlace[c.item.id], plan, scheme, accents, doneIn: doneIn[c.item.id]),
        ],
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
              reasons: [ChangeReason(r.reason, accents.textMuted), ?doneIn[r.id]],
            ),
        ],
      ),
    if (format != null)
      ChangeSection(
        title: switch (format.reason) {
          FormatReason.time => En.fitInTime(plan.minutesPerSession!),
          FormatReason.variety => En.changeOfPace,
          FormatReason.home => En.homeFormatSection,
          FormatReason.street => En.streetFormatSection,
        },
        color: scheme.primary,
        changes: [
          ..._formatChanges(format, plan, accents),
          for (final c in weekChanges)
            if (removed(c)) _weekChange(c, byPlace[c.item.id], plan, scheme, accents),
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
  FluideAccents accents, {
  ChangeReason? doneIn,
}) {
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
      ?doneIn,
    ],
  );
}

/// Le format d'un exercice transformé, tel que la tuile et les lignes le nomment.
TrainingFormat _formatOf(FormattedItem c) => switch (c.format) {
  ExerciseFormat.emom => TrainingFormat.emom,
  ExerciseFormat.amrap => TrainingFormat.amrap,
  ExerciseFormat.tabata => TrainingFormat.tabata,
  _ => TrainingFormat.superset,
};

/// Les exercices que le format transforme, avec les séries que la séance fera : un superset ou un circuit AMRAP par
/// carte, un EMOM ou un Tabata avec son étiquette, ce qu'il remplace et ce qu'il compte (E07-REQ-26.1).
List<ExerciseChange> _formatChanges(SessionFormat format, SessionPlan plan, FluideAccents accents) {
  if (format.reason == FormatReason.home) return _homeChanges(format, plan, accents);
  if (format.reason == FormatReason.street) return _streetChanges(format, plan, accents);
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

/// Le format de la maison (maquettes 11.7, 11.10) : une carte par groupe, son Tabata en blocs ou son AMRAP et ses tours
/// visés, ses exercices du jour, ce qu'ils remplacent et ce qu'ils comptent (E07-REQ-34 à 36).
List<ExerciseChange> _homeChanges(SessionFormat format, SessionPlan plan, FluideAccents accents) {
  final after = {for (final i in plan.asLaunched(plan.adapted!).items) i.id: i};
  return [
    for (final group in format.proposal.groups)
      () {
        final members = [for (final c in group) after[c.id]!];
        final befores = [for (final c in group) format.before[c.id]!];
        final instead = _insteadOf(befores);
        final burpees = [
          for (final (i, m) in members.indexed)
            if (m.exerciseId != befores[i].exerciseId) En.burpeesInstead(inSentence(befores[i].name)),
        ];
        final isTabata = members.first.format == ExerciseFormat.tabata;
        if (isTabata) {
          final rounds = members.fold(0, (sum, m) => sum + (m.rounds ?? 0));
          final lead = members.first;
          final plan = IntervalPlan.tabata(rounds: rounds, blockRounds: homeTabataBlockRounds);
          return ExerciseChange(
            id: 'format:${group.first.id}',
            name: En.formatName(ExerciseFormat.tabata),
            tags: const [],
            detail: En.roundsInBlocks(rounds, plan.blocks),
            reasons: [
              ChangeReason(
                [
                  instead,
                  ...burpees,
                  En.tabataBlocksRhythm(
                    alternates: members.length > 1,
                    work: lead.workSeconds ?? 0,
                    off: lead.offSeconds ?? 0,
                    blockRounds: homeTabataBlockRounds,
                  ),
                  En.roundsCountAsEach(_countsByMuscle(members)),
                ].join(' '),
                accents.textMuted,
              ),
            ],
            members: [
              for (final m in members)
                ChangeMember(
                  id: m.id!,
                  name: m.name,
                  detail: [En.rounds(m.rounds ?? 0), formatListedLoad(m)].where((p) => p.isNotEmpty).join(' · '),
                ),
            ],
          );
        }
        return _amrapChange(group.first.id, members, [instead, ...burpees], accents);
      }(),
  ];
}

/// La carte d'un circuit AMRAP de lieu : sa durée et ses tours visés, ses exercices, puis [reasons] et ce qu'il compte.
ExerciseChange _amrapChange(
  String firstId,
  List<TemplateItemOverview> members,
  List<String> reasons,
  FluideAccents accents,
) {
  final sets = members.fold(0, (sum, m) => sum + (m.sets ?? 0));
  final aim = members.map((m) => m.rounds ?? m.sets ?? 0).reduce((a, b) => a > b ? a : b);
  return ExerciseChange(
    id: 'format:$firstId',
    name: En.formatName(ExerciseFormat.amrap),
    tags: const [],
    detail: En.amrapAim((amrapSeconds(sets) / 60).round(), aim),
    reasons: [
      ChangeReason([...reasons, En.amrapCounts].join(' '), accents.textMuted),
    ],
    members: [
      for (final m in members)
        ChangeMember(
          id: m.id!,
          name: m.name,
          detail: [_reps(m), formatListedLoad(m)].where((p) => p.isNotEmpty).join(' · '),
        ),
    ],
  );
}

/// « Instead of 3 × 8–12 each. », « Instead of 3 × 8–12 and 2 × 10–15. »
String _insteadOf(List<TemplateItemOverview> befores) {
  final prescriptions = [
    ...{for (final b in befores) formatPrescription(b)},
  ];
  return befores.length > 1 && prescriptions.length == 1
      ? En.insteadOfEach(prescriptions.single)
      : En.insteadOfAll(prescriptions);
}

/// Le format du street (maquettes 11.11, 11.13, 11.14) : dans l'ordre de la séance, une carte par EMOM, par superset
/// tirer / pousser et pour le circuit AMRAP, avec ce qu'ils remplacent et ce qu'ils comptent (E07-REQ-37, 38).
List<ExerciseChange> _streetChanges(SessionFormat format, SessionPlan plan, FluideAccents accents) {
  final after = {for (final i in plan.asLaunched(plan.adapted!).items) i.id: i};
  final caughtUp = {
    for (final c in plan.changes)
      if (c.setsDelta > 0 && !c.isAdded) c.item.id,
  };
  final groups = format.proposal.groups;
  final supersets = groups.where((g) => g.first.format == ExerciseFormat.series).length;
  final shown = <String>{};
  var superset = 0;
  final cards = <ExerciseChange>[];
  for (final c in format.proposal.changed) {
    if (c.groupKey == null) {
      // Un EMOM seul : « 9 min · 2 reps a minute ».
      final item = after[c.id]!, before = format.before[c.id]!;
      final rounds = item.rounds ?? 0;
      final reps = item.repsMin ?? item.repsMax ?? 0;
      // « 3 × 5–8 », comme les membres d'un superset (maquette 11.11).
      final prescription = switch ((before.sets, _range(before))) {
        (final sets?, final range?) => '$sets × $range',
        _ => formatPrescription(before),
      };
      cards.add(
        ExerciseChange(
          id: 'format:${c.id}',
          name: En.formatName(ExerciseFormat.emom),
          tags: const [],
          detail: [En.minutes((rounds * (item.everySeconds ?? 60) / 60).round()), En.repsAMinute(reps)].join(' · '),
          reasons: [
            ChangeReason(
              [
                caughtUp.contains(c.id) ? En.insteadOfWithCatchUp(prescription) : En.insteadOf(prescription),
                if (item.muscle case final muscle?)
                  En.roundsCountAs(rounds, countedSets(item.format, rounds, workSeconds: item.workSeconds), muscle),
              ].join(' '),
              accents.textMuted,
            ),
          ],
          members: [
            ChangeMember(
              id: c.id,
              name: item.name,
              detail: [En.repsAMinute(reps), formatListedLoad(item)].where((p) => p.isNotEmpty).join(' · '),
            ),
          ],
        ),
      );
      continue;
    }
    if (!shown.add(c.groupKey!)) continue;
    final group = groups.firstWhere((g) => g.first.groupKey == c.groupKey);
    final members = [for (final m in group) after[m.id]!];
    if (c.format == ExerciseFormat.amrap) {
      cards.add(
        _amrapChange(c.id, members, [
          _insteadOf([for (final m in group) format.before[m.id]!]),
        ], accents),
      );
      continue;
    }
    superset++;
    final rounds = members.map((m) => m.sets ?? 0).reduce((a, b) => a > b ? a : b);
    final sets = {for (final m in members) m.sets};
    bool isPull(TemplateItemOverview m) => SessionKind.pull.muscles.contains(m.muscle);
    bool isPush(TemplateItemOverview m) => SessionKind.push.muscles.contains(m.muscle);
    final reason = switch (members) {
      [final a, final b] when (isPull(a) && isPush(b)) || (isPush(a) && isPull(b)) => En.pullThenPush(
        sets.length == 1 ? sets.single : null,
      ),
      _ when members.every(isPush) => En.twoPushes,
      _ when members.every(isPull) => En.twoPulls,
      _ => En.twoMuscles,
    };
    cards.add(
      ExerciseChange(
        id: 'format:${c.id}',
        name: En.supersetTitle(superset, supersets),
        tags: const [],
        detail: En.roundsAndRest(rounds, formatClock(members.last.rest)),
        reasons: [ChangeReason(reason, accents.textMuted)],
        members: [
          for (final m in members)
            ChangeMember(
              id: m.id!,
              name: m.name,
              detail: [
                [?m.sets?.toString(), ?_range(m)].join(' × '),
                formatListedLoad(m),
              ].where((p) => p.isNotEmpty).join(' · '),
            ),
        ],
      ),
    );
  }
  return cards;
}

/// Les rounds du Tabata de la maison et les séries qu'ils comptent, par muscle, dans l'ordre : deux quadriceps devenus
/// burpees s'additionnent.
List<(int rounds, int sets, Muscle muscle)> _countsByMuscle(List<TemplateItemOverview> members) {
  final rounds = <Muscle, int>{}, sets = <Muscle, int>{};
  for (final m in members) {
    if (m.muscle case final muscle?) {
      rounds[muscle] = (rounds[muscle] ?? 0) + (m.rounds ?? 0);
      sets[muscle] = (sets[muscle] ?? 0) + countedSets(m.format, m.rounds ?? 0, workSeconds: m.workSeconds);
    }
  }
  return [for (final muscle in rounds.keys) (rounds[muscle]!, sets[muscle]!, muscle)];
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
