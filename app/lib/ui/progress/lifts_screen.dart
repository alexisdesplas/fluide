// Les exercices (E06, story 8, maquettes 18.1 à 18.2b) : chaque exercice fait et chaque mouvement choisi, groupés par
// muscle, points faibles d'abord (E06-REQ-54, 55), avec leur tendance sur les 6 dernières semaines (E06-REQ-45). Une
// recherche par nom filtre la liste (E06-REQ-56). Un tap ouvre l'exercice. Tout est lu sur le téléphone (INV-5).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../../utils/search.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class LiftsScreen extends StatefulWidget {
  const LiftsScreen({super.key, required this.viewModel, this.autofocus = false});
  final ProgressViewModel viewModel;

  /// Ouvert depuis le champ de recherche de Progress : le champ prend la main (15.1).
  final bool autofocus;

  @override
  State<LiftsScreen> createState() => _LiftsScreenState();
}

class _LiftsScreenState extends State<LiftsScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: En.progressTitle,
    viewModel: widget.viewModel,
    builder: (context, overview) {
      final query = _search.text.trim();
      final groups = [
        for (final g in overview.liftGroups)
          if (query.isEmpty
                  ? g
                  : LiftGroup(
                      muscle: g.muscle,
                      status: g.status,
                      lifts: [
                        for (final l in g.lifts)
                          if (matchesSearch(l.name, query)) l,
                      ],
                      formats: [
                        for (final f in g.formats)
                          if (matchesSearch(En.formatRowName(g.muscle, f), query)) f,
                      ],
                    )
              case final group when group.lifts.isNotEmpty || group.formats.isNotEmpty)
            group,
      ];
      final count = groups.fold(0, (n, g) => n + g.lifts.length);
      final note = En.oneWeekLifts(overview.oneWeekLifts, overview.deloadOnlyLifts);
      return [
        const DisplayTitle(En.liftsTitle, size: 40),
        if (query.isEmpty) ...[const SizedBox(height: 4), NoteText(En.liftsSubtitle(overview.lifts.length))],
        const SizedBox(height: 16),
        _SearchField(controller: _search, autofocus: widget.autofocus),
        const SizedBox(height: 16),
        if (query.isEmpty) ...[
          if (overview.trendCounts.isNotEmpty) ...[
            TrendCounts(counts: overview.trendCounts),
            const SizedBox(height: 16),
          ],
          if (note != null) ...[NoteText(note), const SizedBox(height: 16)],
        ] else if (groups.isNotEmpty) ...[
          Semantics(liveRegion: true, child: NoteText(En.liftsFound(count, [for (final g in groups) g.muscle]))),
          const SizedBox(height: 16),
        ],
        if (groups.isEmpty && query.isNotEmpty)
          _NoLift(query: query)
        else
          for (final (i, group) in groups.indexed) ...[
            if (i > 0) const SizedBox(height: 16),
            _GroupCard(group: group, day: overview.day),
          ],
      ];
    },
  );
}

/// La recherche par nom (18.2) : sans accents ni casse ; la croix la vide.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.autofocus});
  final TextEditingController controller;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    key: const ValueKey('lift-search'),
    controller: controller,
    autofocus: autofocus,
    decoration: InputDecoration(
      hintText: En.searchLift,
      prefixIcon: const Icon(Icons.search),
      border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
      suffixIcon: controller.text.isEmpty
          ? null
          : IconButton(
              key: const ValueKey('lift-search-clear'),
              tooltip: En.clearSearch,
              icon: const FluideIcon(FluideIcons.close),
              onPressed: controller.clear,
            ),
    ),
    textInputAction: TextInputAction.search,
    // Des noms d'exercices : la correction automatique change « curl » en « ciel ».
    autocorrect: false,
    enableSuggestions: false,
  );
}

/// Un format fait pour ce muscle (18.1) : « Shoulders Tabata », « Counts as sets · no trend ». Ni tendance ni écran.
class _FormatRow extends StatelessWidget {
  const _FormatRow({required this.muscle, required this.format});
  final Muscle muscle;
  final ExerciseFormat format;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      key: ValueKey('lift-format-${muscle.key}-${format.key}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(En.formatRowName(muscle, format), style: theme.textTheme.titleMedium),
              Text(En.formatRowNote, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aucun exercice à ce nom (18.2b).
class _NoLift extends StatelessWidget {
  const _NoLift({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FluideTile(
      key: const ValueKey('no-lift'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(En.noLiftCalled(query), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const NoteText(En.noLiftBody),
        ],
      ),
    ),
  );
}

/// Un muscle et ses exercices (18.1) : son nom, son statut et leur nombre, puis une ligne par exercice.
class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group, required this.day});
  final LiftGroup group;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FluideTile(
      key: ValueKey('lift-group-${group.muscle.key}'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(header: true, child: DisplayText(En.muscleName(group.muscle), size: 24)),
                    if (group.status case final status?) StatusTag(status),
                  ],
                ),
              ),
              if (group.lifts.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(En.liftCount(group.lifts.length), style: theme.textTheme.bodySmall),
              ],
            ],
          ),
          const SizedBox(height: 4),
          for (final (i, lift) in group.lifts.indexed) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: theme.colorScheme.outlineVariant),
            LiftRow(lift: lift, day: day),
          ],
          for (final (i, format) in group.formats.indexed) ...[
            if (i > 0 || group.lifts.isNotEmpty)
              Divider(height: 1, thickness: 1, color: theme.colorScheme.outlineVariant),
            _FormatRow(muscle: group.muscle, format: format),
          ],
        ],
      ),
    );
  }
}
