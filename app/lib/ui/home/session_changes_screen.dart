// « Ce qui change » (E04, maquettes 8.2 à 8.6 ; E05, 7.3 et 7.4 ; E07, 11.1 à 11.6) : écran complet, sans barre
// d'onglets, entre « Start » et la séance. « Suggested », choisi à l'ouverture, montre les exercices changés et
// pourquoi, la semaine, le lieu, puis le format proposé ; « As planned » montre la séance type, avec ce que le lieu
// change : le matériel qui manque manque aux deux versions. Une case garde le format dans la séance type, sur
// « Suggested » seulement, et jamais pour un format de lieu, maison (11.7, 11.10) ou street (11.11, 11.13, 11.14), que
// le lieu propose à chaque fois.
// Un seul « Start », fixé en bas, lance la version affichée ; le retour mène à Aujourd'hui, sans séance.

import 'package:fluide_engine/fluide_engine.dart' show ExerciseFormat, FormatReason, Muscle, TrainingFormat;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/program_overview.dart';
import '../../data/models/session_plan.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/formatters.dart';
import '../core/template_list.dart';
import 'place_change_rows.dart';
import 'plan_failure.dart';
import 'session_changes.dart';
import 'session_changes_view_model.dart';

class SessionChangesScreen extends StatefulWidget {
  const SessionChangesScreen({super.key, required this.viewModel});
  final SessionChangesViewModel viewModel;

  @override
  State<SessionChangesScreen> createState() => _SessionChangesScreenState();
}

class _SessionChangesScreenState extends State<SessionChangesScreen> {
  SessionChangesViewModel get viewModel => widget.viewModel;

  // L'app reste ouverte d'un jour à l'autre : au retour, l'adaptation est refaite pour la bonne semaine.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => viewModel.busy ? null : viewModel.load.execute());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _launch(BuildContext context) async {
    await viewModel.launch.execute();
    if (viewModel.launch.completed && context.mounted) context.go(Routes.workout);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final plan = viewModel.plan;
      // La phrase n'est marquée vue que si l'écran se voit (E05-REQ-24.1).
      if (viewModel.showExplanation && (ModalRoute.isCurrentOf(context) ?? false)) {
        WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.explanationShown());
      }
      final Widget content;
      if (plan != null) {
        content = _list(_children(context, plan));
      } else if (viewModel.failed) {
        content = _list(const [PlanFailureTile()]);
      } else {
        content = const Center(child: CircularProgressIndicator());
      }
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  children: [
                    RoundButton(
                      icon: FluideIcons.caretLeft,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => context.pop(),
                      size: roundButtonMedium,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(En.today, style: Theme.of(context).textTheme.bodySmall)),
                  ],
                ),
              ),
              Expanded(child: content),
            ],
          ),
        ),
        bottomNavigationBar: BottomActions(
          children: [
            // L'échec d'un lancement reste en vue, juste au-dessus de « Start ».
            if (viewModel.message case final message?) ...[
              ErrorTile(message, key: const ValueKey('launch-error'), onClose: viewModel.clearMessage),
              const SizedBox(height: 8),
            ],
            if (viewModel.canKeep && plan != null) ...[
              _KeepTile(
                label: En.keepFormat(plan.format!.format, plan.planned.name, plural: _isPlural(plan)),
                value: viewModel.keep,
                onChanged: viewModel.busy ? null : viewModel.setKeep,
              ),
              const SizedBox(height: 8),
            ],
            if (viewModel.failed)
              PlanFailureActions(
                onAsPlanned: viewModel.busy ? null : () => _launch(context),
                onTryAgain: viewModel.busy ? null : viewModel.load.execute,
              )
            else
              PrimaryButton(
                key: const ValueKey('start-version'),
                label: En.launch,
                onPressed: plan == null || plan.isNothingFeasible || viewModel.busy ? null : () => _launch(context),
              ),
          ],
        ),
      );
    },
  );

  Widget _list(List<Widget> children) => ListView(
    key: const ValueKey('changes-list'),
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    children: children,
  );

  List<Widget> _children(BuildContext context, SessionPlan plan) {
    final name = plan.planned.name, planned = plan.asLaunched(plan.planned);
    final isSuggested = viewModel.version == SessionVersion.suggested, isChangedByPlace = viewModel.isChangedByPlace;
    final format = plan.format, minutes = plan.minutesPerSession;
    // Le format seul se dit dans une tuile ; avec la semaine ou le lieu, sa section suffit. Le format de la maison se
    // dit toujours (maquettes 11.7, 11.10) ; celui du street, seul seulement (11.11, 11.13, pas 11.14).
    final formatNote = switch (format) {
      final format? when isSuggested && format.reason == FormatReason.home => (
        FluideIcons.bolt,
        _homeNote(plan, format),
      ),
      final format? when isSuggested && format.reason == FormatReason.street && _isFormatAlone(plan) => (
        FluideIcons.bolt,
        _streetNote(plan, format),
      ),
      final format? when isSuggested && _isFormatAlone(plan) => switch (format.reason) {
        _ when viewModel.keep => (
          format.reason == FormatReason.time ? FluideIcons.timer : FluideIcons.bolt,
          En.formatKept(format.format, name, plural: _isPlural(plan)),
        ),
        FormatReason.time => (
          FluideIcons.timer,
          En.supersetsSave(
            format.proposal.minutesBefore,
            minutes!,
            format.proposal.minutesBefore - viewModel.shown!.estimatedMinutes,
          ),
        ),
        FormatReason.variety || FormatReason.home || FormatReason.street => (
          FluideIcons.bolt,
          En.formatDue(format.format, [
            ...{for (final id in format.ids) ?format.before[id]?.muscle},
          ]),
        ),
      },
      _ when !isSuggested && minutes != null && planned.estimatedMinutes > minutes => (
        FluideIcons.timer,
        En.overTime(planned.estimatedMinutes, minutes),
      ),
      _ => null,
    };
    return [
      DisplayTitle(switch (isSuggested) {
        _ when isChangedByPlace => En.templateAt(name, plan.place),
        true when format?.reason.isPlace ?? false => En.templateAt(name, plan.place),
        false => En.asPlannedTitle(name),
        true when plan.changes.isEmpty && format != null => En.formatTitle(
          name,
          format.format,
          forTime: format.reason == FormatReason.time,
        ),
        true when plan.isLastSession => En.lastOfWeekTitle(name),
        true => En.catchUpTitle(name),
      }, size: 40),
      const SizedBox(height: 12),
      if (viewModel.hasSuggestion) ...[
        _VersionPicker(version: viewModel.version, onPick: viewModel.show),
        const SizedBox(height: 16),
      ],
      _Facts(planned: planned, shown: viewModel.shown!),
      const SizedBox(height: 16),
      if (formatNote case (final icon, final text)) ...[
        _FormatNote(key: const ValueKey('format-note'), icon: icon, text: text),
        const SizedBox(height: 16),
      ],
      if (viewModel.showExplanation) ...[
        FluideTile(
          key: const ValueKey('place-explained'),
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: const NoteText(En.placeExplained),
        ),
        const SizedBox(height: 16),
      ],
      if (isSuggested || isChangedByPlace)
        ..._changes(context, plan, isSuggested: isSuggested)
      else
        ExerciseList(template: planned),
    ];
  }

  List<Widget> _changes(BuildContext context, SessionPlan plan, {required bool isSuggested}) {
    final accents = FluideAccents.of(context);
    final sections = changeSectionsOf(plan, Theme.of(context).colorScheme, accents, isSuggested: isSuggested);
    // Face à l'autre version, la section du lieu porte son nom même seule (maquette 8.6).
    final showsTitles = sections.length > 1 || (viewModel.hasSuggestion && !isSuggested);
    final minutes = plan.minutesPerSession, unchanged = plan.unchangedCount(isSuggested: isSuggested);
    final tempo = slowTempoNote(isSuggested ? plan.adaptedAtPlace ?? plan.plannedAtPlace : plan.plannedAtPlace);
    // Le format seul dit le temps dans sa tuile.
    final fits = minutes != null && viewModel.shown!.estimatedMinutes <= minutes;
    // Au street, ce qui reste en séries et pourquoi (maquette 11.13).
    final street = isSuggested && plan.format?.reason == FormatReason.street ? plan.format : null;
    final priority = [
      if (street != null)
        for (final i in plan.adapted!.items)
          if (i.isFocus && i.format == ExerciseFormat.series && !street.ids.contains(i.id)) i.name,
    ];
    final unpaired = [
      if (street != null)
        for (final i in plan.adapted!.items)
          if (street.proposal.unpaired.contains(i.id)) i.name,
    ];
    List<String> inList(List<String> names) => [
      for (final (n, name) in names.indexed) n == 0 ? name : inSentence(name),
    ];
    final footer = [
      if (unchanged > 0) En.unchangedExercises(unchanged),
      if (priority.isNotEmpty) En.priorityMovements(inList(priority)),
      if (unpaired.isNotEmpty) En.noPartnerLeft(inList(unpaired)),
      if (isSuggested && fits && !_isFormatAlone(plan) && !plan.hasRemovedSets) En.withinTime(minutes),
    ].join(' ');
    return [
      for (final section in sections) ...[
        if (showsTitles) ...[
          Semantics(header: true, child: DisplayText(section.title, size: 20, color: section.color)),
          const SizedBox(height: 8),
        ],
        for (final change in section.changes) ...[_ChangeTile(change), const SizedBox(height: 8)],
      ],
      // Le tempo lent compte pour la semaine sans toucher à la référence (maquette 12.1).
      if (tempo != null) ...[
        FluideTile(key: const ValueKey('slow-tempo-note'), color: accents.effortSoft, child: NoteText(tempo)),
        const SizedBox(height: 8),
      ],
      if (footer.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              FluideIcon(FluideIcons.check, size: 20, color: accents.done),
              const SizedBox(width: 8),
              Expanded(child: NoteText(footer)),
            ],
          ),
        ),
    ];
  }
}

/// « Suggested » ou « As planned » : la version montrée, que « Start » lance (E04-REQ-13.2).
class _VersionPicker extends StatelessWidget {
  const _VersionPicker({required this.version, required this.onPick});
  final SessionVersion version;
  final void Function(SessionVersion version) onPick;

  @override
  Widget build(BuildContext context) => FluideTile(
    padding: const EdgeInsets.all(4),
    child: Row(
      children: [
        for (final (v, label) in const [
          (SessionVersion.suggested, En.suggested),
          (SessionVersion.asPlanned, En.asPlanned),
        ])
          Expanded(
            child: _VersionButton(
              key: ValueKey('version:${v.name}'),
              label: label,
              isSelected: v == version,
              onTap: () => onPick(v),
            ),
          ),
      ],
    ),
  );
}

class _VersionButton extends StatelessWidget {
  const _VersionButton({super.key, required this.label, required this.isSelected, required this.onTap});
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: isSelected ? scheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DisplayText(
                    label,
                    size: 20,
                    maxLines: 1,
                    color: isSelected ? scheme.onPrimary : scheme.onSurfaceVariant,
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

/// Séries, exercices et durée de la version montrée, avec ceux de la séance type devant s'ils changent. Texte agrandi :
/// une tuile par ligne.
class _Facts extends StatelessWidget {
  const _Facts({required this.planned, required this.shown});
  final TemplateOverview planned, shown;

  @override
  Widget build(BuildContext context) {
    final isLarge = usesLargeText(context);
    final facts = [
      _ChangingFact(
        key: const ValueKey('change-sets'),
        before: planned.volumeSets,
        after: shown.volumeSets,
        unitOf: En.setsUnit,
      ),
      _ChangingFact(
        key: const ValueKey('change-exercises'),
        before: planned.items.length,
        after: shown.items.length,
        unitOf: En.exercisesUnit,
      ),
      _ChangingFact(
        key: const ValueKey('change-minutes'),
        before: planned.estimatedMinutes,
        after: shown.estimatedMinutes,
        unitOf: En.minutesUnit,
      ),
    ];
    return Flex(
      direction: isLarge ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment: isLarge ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, fact) in facts.indexed) ...[
          if (i > 0) const SizedBox(width: 8, height: 8),
          if (isLarge) fact else Expanded(child: fact),
        ],
      ],
    );
  }
}

/// « 15 › 19 sets » ; une seule valeur si elle ne change pas.
class _ChangingFact extends StatelessWidget {
  const _ChangingFact({super.key, required this.before, required this.after, required this.unitOf});
  final int before, after;
  final String Function(int n) unitOf;

  @override
  Widget build(BuildContext context) {
    final muted = FluideAccents.of(context).textMuted;
    final unit = unitOf(after), changes = before != after;
    return Semantics(
      container: true,
      label: changes ? En.factChange(before, after, unit) : '$after $unit',
      excludeSemantics: true,
      child: FluideTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (changes) ...[
                    DisplayText('$before', size: 24, color: muted, maxLines: 1),
                    const SizedBox(width: 4),
                    FluideIcon(FluideIcons.caretRight, size: 16, color: muted),
                    const SizedBox(width: 4),
                  ],
                  DisplayText('$after', size: 24, maxLines: 1),
                ],
              ),
            ),
            FittedBox(fit: BoxFit.scaleDown, child: NoteText(unit)),
          ],
        ),
      ),
    );
  }
}

/// Un exercice changé. Texte agrandi : ses étiquettes passent sous son nom.
class _ChangeTile extends StatelessWidget {
  _ChangeTile(this.change) : super(key: ValueKey('change:${change.id}'));
  final ExerciseChange change;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (change.members.isNotEmpty) return _group(context);
    final name = Text(change.name, style: theme.textTheme.titleMedium);
    final tags = Wrap(spacing: 4, runSpacing: 4, children: [for (final tag in change.tags) _Tag(tag)]);
    return FluideTile(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (usesLargeText(context)) ...[
            name,
            const SizedBox(height: 4),
            tags,
            const SizedBox(height: 4),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: name),
                const SizedBox(width: 8),
                tags,
              ],
            ),
          NoteText(change.detail),
          for (final reason in change.reasons)
            Text(reason.text, style: theme.textTheme.bodySmall?.copyWith(color: reason.color)),
        ],
      ),
    );
  }
}

extension on _ChangeTile {
  /// Un superset ou un circuit AMRAP (maquette 11.1) : son titre et son tour, puis ses exercices.
  Widget _group(BuildContext context) {
    final theme = Theme.of(context);
    final title = DisplayText(change.name, size: 20, color: theme.colorScheme.primary);
    final round = NoteText(change.detail);
    return FluideTile(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (usesLargeText(context)) ...[
            title,
            round,
          ] else
            Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: 8),
                round,
              ],
            ),
          for (final m in change.members) ...[
            const SizedBox(height: 8),
            Semantics(
              key: ValueKey('member:${m.id}'),
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(m.name, style: theme.textTheme.titleMedium),
                  NoteText(m.detail),
                ],
              ),
            ),
          ],
          for (final reason in change.reasons) ...[
            const SizedBox(height: 4),
            Text(reason.text, style: theme.textTheme.bodySmall?.copyWith(color: reason.color)),
          ],
        ],
      ),
    );
  }
}

/// Pourquoi le format est proposé, ou ce que la case garde (maquettes 11.1, 11.2, 11.4) ; en « As planned », le temps
/// qu'elle dépasse (11.3).
class _FormatNote extends StatelessWidget {
  const _FormatNote({super.key, required this.icon, required this.text});
  final FluideIcons icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FluideAccents.of(context).selectionSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FluideIcon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
  }
}

/// « Keep… in Upper » (E07-REQ-28.1, 31.2) : décochée à l'ouverture.
class _KeepTile extends StatelessWidget {
  const _KeepTile({required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      checked: value,
      enabled: onChanged != null,
      child: Material(
        key: const ValueKey('keep-format'),
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          borderRadius: BorderRadius.circular(16),
          child: FluideTile(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 24),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: value ? scheme.primary : Colors.transparent,
                      border: Border.all(color: value ? scheme.primary : scheme.onSurfaceVariant, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: value
                        ? Center(child: FluideIcon(FluideIcons.check, size: 16, color: scheme.onPrimary))
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La tuile du format de la maison : un Tabata de ses exercices, un AMRAP, ou les deux par muscle (11.7, 11.10).
String _homeNote(SessionPlan plan, SessionFormat format) {
  final after = {for (final i in plan.adapted!.items) i.id: i};
  final groups = [
    for (final group in format.proposal.groups) [for (final c in group) after[c.id]!],
  ];
  final tabata = groups.where((g) => g.first.format == ExerciseFormat.tabata).firstOrNull;
  final amrap = groups.where((g) => g.first.format == ExerciseFormat.amrap).firstOrNull;
  List<Muscle> muscles(List<TemplateItemOverview> g) => [
    ...{for (final i in g) ?i.muscle},
  ];
  if (tabata != null && amrap != null) return En.homeAmrapAndTabata(muscles(amrap), muscles(tabata));
  // Chaque nom une fois, dans l'ordre : deux quadriceps devenus burpees font « a Tabata of burpee ».
  List<String> names(List<TemplateItemOverview> g) => [
    ...{for (final i in g) inSentence(i.name)},
  ];
  if (amrap != null) return En.homeAmrap(names(amrap));
  final lead = tabata!.first;
  return En.homeTabata(names(tabata), lead.workSeconds ?? 0, lead.offSeconds ?? 0);
}

/// La tuile du format du street (11.11, 11.13) : ses parties dans l'ordre des cartes, tous les EMOM en une.
String _streetNote(SessionPlan plan, SessionFormat format) {
  final after = {for (final i in plan.adapted!.items) i.id: i};
  String nameOf(String id) => inSentence(after[id]!.name);
  final emoms = [
    for (final c in format.proposal.changed)
      if (c.format == ExerciseFormat.emom) nameOf(c.id),
  ];
  final groups = format.proposal.groups;
  final parts = <String>[];
  final shown = <String>{};
  for (final c in format.proposal.changed) {
    if (c.groupKey == null) {
      // Les clés de groupe sont « format-n » : « emom » ne s'y confond pas.
      if (shown.add('emom')) parts.add(En.streetEmomPart(emoms));
    } else if (shown.add(c.groupKey!)) {
      final group = groups.firstWhere((g) => g.first.groupKey == c.groupKey);
      parts.add(
        c.format == ExerciseFormat.amrap
            ? En.streetAmrapPart([for (final m in group) nameOf(m.id)])
            : En.streetSupersetPart(nameOf(group.first.id), nameOf(group.last.id)),
      );
    }
  }
  return En.streetNote(parts);
}

/// Seul le format change la séance : il se dit dans une tuile, pas dans un titre de section.
bool _isFormatAlone(SessionPlan plan) =>
    plan.format != null && plan.changes.isEmpty && !(plan.adaptedAtPlace ?? plan.plannedAtPlace).isChanged;

/// Plusieurs supersets : la case et la tuile en parlent au pluriel.
bool _isPlural(SessionPlan plan) =>
    plan.format?.format == TrainingFormat.superset && plan.format!.proposal.groups.length > 1;

class _Tag extends StatelessWidget {
  const _Tag(this.tag);
  final ChangeTag tag;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 24),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: tag.background, borderRadius: BorderRadius.circular(8)),
    child: DisplayText(tag.label, size: 16, color: tag.color, maxLines: 1),
  );
}
