// Progress (E06, stories 2, 6, 8, 9 et 10, maquettes 15.1 à 15.3 et 22.1 à 22.4) : de haut en bas, le titre et la
// pastille du bloc, le bandeau de l'historique repris, la série de semaines faites et la semaine en cours, le calendrier
// des 7 dernières semaines et son lien vers le calendrier complet, chaque muscle sur sa cible, points faibles en tête,
// qui s'ouvre sur ses semaines, puis les exercices : leurs tendances sur 6 semaines, la recherche et les trois premiers,
// puis le physique visé : dos, bras et jambes face aux pecs. Sans séance, un état vide et la semaine en cours seule.
// Onglet de gauche ; la pastille du bloc ouvre la même feuille que sur Aujourd'hui.

import 'dart:math' show max;

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../home/block_sheets.dart';
import 'badge_widgets.dart';
import 'calendar_widgets.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

/// Semaines du calendrier de Progress ; les autres sont dans le calendrier complet.
const progressCalendarWeeks = 7;

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, required this.viewModel});
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: ProgressReader(
        viewModel: viewModel,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        title: _TitleRow(viewModel: viewModel),
        builder: (context, overview) {
          if (!overview.hasWorkouts) {
            return [
              _TitleRow(viewModel: viewModel),
              const SizedBox(height: 16),
              const _EmptyCard(),
              const SizedBox(height: 16),
              _CalendarCard(overview: overview),
            ];
          }
          final muscles = [
            for (final m in overview.muscles)
              if (m.gap != null) m,
          ];
          return [
            _TitleRow(viewModel: viewModel),
            const SizedBox(height: 16),
            if (viewModel.importedHistory case final history?) ...[
              _HistoryInBanner(history: history, onDismiss: viewModel.dismissHistoryIn),
              const SizedBox(height: 16),
            ],
            _StreakCard(overview: overview),
            const SizedBox(height: 16),
            _CalendarCard(overview: overview),
            if (overview.badges case final badges?) ...[const SizedBox(height: 24), _BadgesSection(badges: badges)],
            if (muscles.isNotEmpty) ...[
              const SizedBox(height: 24),
              const _SectionTitle(En.musclesTitle),
              const NoteText(En.musclesNote),
              const SizedBox(height: 8),
              for (final muscle in muscles) _MuscleRow(muscle: muscle),
            ],
            const SizedBox(height: 24),
            _LiftsSection(overview: overview),
            if (overview.physiqueRatios.isNotEmpty) ...[
              const SizedBox(height: 24),
              _PhysiqueSection(overview: overview),
            ],
          ];
        },
      ),
    ),
  );
}

/// Badges (15.1, E06-REQ-63) : le titre et « See all n », n comptant les familles (9, ou 8 sans Variety quand les lieux
/// sont éteints, E05-REQ-30), le début du décompte, puis les trois badges les plus près de leur niveau suivant.
class _BadgesSection extends StatelessWidget {
  const _BadgesSection({required this.badges});
  final Badges badges;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('badges-section'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(child: _SectionTitle(En.badgesTitle)),
          TextButton(
            key: const ValueKey('all-badges'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => context.push(Routes.progressBadges),
            child: Text(En.seeAllBadges(badges.levels.length)),
          ),
        ],
      ),
      NoteText(En.badgesSinceNote(badges.since)),
      const SizedBox(height: 8),
      BadgeGrid(badges: closestBadges(badges.levels), onOpen: (family) => context.push(Routes.progressBadge(family))),
    ],
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(header: true, child: DisplayText(text, size: 24));
}

/// « Progress » et la pastille du bloc numéroté (« Block 2 · Week 1/4 ») ; texte agrandi, la pastille passe dessous.
/// Avant tout bloc, le titre seul.
class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.viewModel});
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    const title = _SectionTitle(En.progressTitle);
    final block = viewModel.block;
    final badge = block == null
        ? null
        : BlockBadge(controller: viewModel, block: block, number: viewModel.overview?.blockNumber);
    if (badge != null && usesLargeText(context)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, badge]);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          const Expanded(child: title),
          if (badge != null) ...[const SizedBox(width: 8), Flexible(child: badge)],
        ],
      ),
    );
  }
}

/// « Your history is in » (15.2, E06-REQ-32.7) : les séances reprises de la PWA comptent dans le calendrier et la
/// série. « Got it » le retire pour de bon (E06-REQ-32.11).
class _HistoryInBanner extends StatelessWidget {
  const _HistoryInBanner({required this.history, required this.onDismiss});
  final ImportedHistory history;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    return FluideTile(
      key: const ValueKey('history-in'),
      color: accents.selectionSoft,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(child: Icon(Icons.info_outline, size: 20, color: theme.colorScheme.primary)),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(header: true, child: Text(En.historyInTitle, style: theme.textTheme.titleMedium)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          NoteText(En.historyInBody(history.workouts, history.first, history.last)),
          const SizedBox(height: 4),
          TextButton(
            key: const ValueKey('history-in-got-it'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48), padding: EdgeInsets.zero),
            onPressed: onDismiss,
            child: const Text(En.gotIt),
          ),
        ],
      ),
    );
  }
}

/// La série de semaines faites (15.1, 15.3, 22.1 ; E06-REQ-35) puis la semaine en cours : ses séances et ses séries
/// faites, les mêmes que Today (E06-REQ-11.2). Jamais de reproche quand la série repart de zéro (E06-REQ-38.2).
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.overview});
  final ProgressOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context), isLarge = usesLargeText(context);
    final regularity = overview.regularity, week = overview.week;
    final streak = regularity.streak, best = regularity.best;
    // « Your first week is done » : la seule semaine faite de tout l'historique, pas la seule d'affilée.
    final detail = streak == 1 && regularity.weeks.where((w) => w.isDone).length == 1
        ? En.firstWeekDone
        : best == 0
        ? En.startStreak
        : En.bestStreak(best);
    // Le chiffre est déjà grand : il suit le texte du téléphone jusqu'à × 1,3 seulement.
    final number = MediaQuery.withClampedTextScaling(
      maxScaleFactor: DisplayTitle.maxTextScale,
      child: DisplayText('$streak', size: 64, lineHeight: 64),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(En.weeksInARow(streak), style: theme.textTheme.titleMedium),
        Text(detail, style: theme.textTheme.bodySmall),
      ],
    );
    final flame = Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: accents.effortSoft, shape: BoxShape.circle),
      child: FluideIcon(FluideIcons.flame, size: 28, color: accents.effort),
    );
    final current = regularity.current;
    final goal = week.goal;
    return FluideTile(
      key: const ValueKey('streak'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            key: const ValueKey('streak-count'),
            container: true,
            label: En.streakLabel(streak, detail),
            excludeSemantics: true,
            child: isLarge
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [number, words])
                : Row(
                    children: [
                      flame,
                      const SizedBox(width: 12),
                      number,
                      const SizedBox(width: 12),
                      Expanded(child: words),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, thickness: 1, color: theme.colorScheme.outlineVariant),
          ),
          MergeSemantics(
            key: const ValueKey('week-goal'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  En.thisWeekWorkouts(week.doneSessions, current?.plannedSessions, isDeload: week.isDeload),
                  style: theme.textTheme.titleMedium,
                ),
                if (goal != null) Text(En.setsDone(goal.done, goal.target), style: theme.textTheme.bodySmall),
                if (week.isDeload) NoteText(En.deloadKeepsStreak),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Le calendrier des 7 dernières semaines (15.1, E06-REQ-32.1), sa légende et le lien vers le calendrier complet
/// (E06-REQ-32.4). Sans séance, la semaine en cours seule, sans légende ni lien (22.2).
class _CalendarCard extends StatelessWidget {
  const _CalendarCard({required this.overview});
  final ProgressOverview overview;

  @override
  Widget build(BuildContext context) {
    final regularity = overview.regularity, weeks = regularity.weeks;
    final shown = weeks.length > progressCalendarWeeks ? weeks.sublist(weeks.length - progressCalendarWeeks) : weeks;
    final hasWorkouts = overview.hasWorkouts;
    return FluideTile(
      key: const ValueKey('calendar'),
      padding: EdgeInsets.fromLTRB(16, 16, 16, hasWorkouts ? 4 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CalendarWeeks(
            weeks: shown,
            today: overview.day,
            onOpen: (week) => openWeek(context, week, backLabel: En.progressTitle),
          ),
          if (hasWorkouts && !usesLargeText(context)) ...[
            const SizedBox(height: 16),
            CalendarLegend(current: regularity.current),
          ],
          if (hasWorkouts && regularity.since != null) ...[
            const SizedBox(height: 8),
            _FullCalendarLink(since: regularity.since!),
          ],
        ],
      ),
    );
  }
}

/// « Full calendar · since Nov 9 » : ouvre le calendrier complet, par mois (16.1).
class _FullCalendarLink extends StatelessWidget {
  const _FullCalendarLink({required this.since});
  final DateTime since;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), primary = theme.colorScheme.primary;
    return Semantics(
      button: true,
      child: InkWell(
        key: const ValueKey('full-calendar'),
        onTap: () => context.push(Routes.progressCalendar),
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              FluideIcon(FluideIcons.calendar, size: 20, color: primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(En.fullCalendarSince(since), style: theme.textTheme.titleMedium?.copyWith(color: primary)),
              ),
              const SizedBox(width: 8),
              FluideIcon(FluideIcons.caretRight, color: primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aucune séance notée (22.2, E06-REQ-32.8) : ce que Progress montrera, et le chemin vers Today.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    return FluideTile(
      key: const ValueKey('progress-empty'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: accents.selectionSoft, shape: BoxShape.circle),
              child: FluideIcon(FluideIcons.chart, size: 24, color: theme.colorScheme.primary),
            ),
          ),
          const SizedBox(height: 12),
          Semantics(header: true, child: const DisplayText(En.nothingYetTitle, size: 24)),
          const SizedBox(height: 8),
          const NoteText(En.nothingYetBody),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('go-to-today'),
            onPressed: () => context.go(Routes.home),
            child: const Text(En.goToToday),
          ),
        ],
      ),
    );
  }
}

/// Lifts (15.1) : le titre et « All 36 », la période, le champ de recherche qui ouvre la liste, les exercices par
/// tendance, ceux qui n'ont qu'une semaine, puis les trois premiers exercices avec une tendance, dans l'ordre de la
/// liste. Avant tout exercice, une phrase (13.7).
class _LiftsSection extends StatelessWidget {
  const _LiftsSection({required this.overview});
  final ProgressOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOpen = overview.hasLifts;
    final note = En.oneWeekLifts(overview.oneWeekLifts, overview.deloadOnlyLifts);
    final first = overview.lifts.where((l) => l.trend != null).take(3).toList();
    return Column(
      key: const ValueKey('lifts-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: _SectionTitle(En.liftsTitle)),
            if (isOpen)
              TextButton(
                key: const ValueKey('all-lifts'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => context.push(Routes.progressLifts),
                child: Text(En.allLifts(overview.lifts.length)),
              ),
          ],
        ),
        NoteText(isOpen ? En.liftsPeriod : En.liftsNotYet),
        if (isOpen) ...[
          const SizedBox(height: 12),
          const _SearchEntry(),
          if (overview.trendCounts.isNotEmpty) ...[
            const SizedBox(height: 12),
            TrendCounts(counts: overview.trendCounts),
          ],
          if (note != null) ...[const SizedBox(height: 12), Text(note, style: theme.textTheme.bodySmall)],
          for (final lift in first) ...[
            const SizedBox(height: 8),
            FluideTile(
              padding: EdgeInsets.zero,
              child: LiftRow(
                lift: lift,
                day: overview.day,
                hasChevron: true,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

/// « Search a lift » : a l'air d'un champ, ouvre la liste, son champ actif (15.1).
class _SearchEntry extends StatelessWidget {
  const _SearchEntry();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: En.searchLift,
      excludeSemantics: true,
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('lift-search-entry'),
          onTap: () => context.push(Routes.progressLifts, extra: true),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.search, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(child: Text(En.searchLift, style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Un muscle sur sa cible de la semaine (15.1, E06-REQ-12) : son nom et son statut, la jauge, « 7 / 18 » et la coche à
/// la cible, puis le chevron : la ligne ouvre le muscle (E06-REQ-52.1).
class _MuscleRow extends StatelessWidget {
  const _MuscleRow({required this.muscle});
  final MuscleOverview muscle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context), isLarge = usesLargeText(context);
    final gap = muscle.gap!, status = muscle.status, name = En.muscleName(muscle.muscle);
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, style: theme.textTheme.titleMedium),
        if (status != null)
          Text(
            En.statusName(status),
            style: theme.textTheme.bodySmall?.copyWith(
              color: status == MuscleStatus.weakPoint ? accents.late : accents.textMuted,
            ),
          ),
      ],
    );
    final gauge = MuscleGauge(done: gap.done, target: gap.target);
    final count = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (!gap.isLate) ...[FluideIcon(FluideIcons.check, color: accents.done), const SizedBox(width: 4)],
        Text(
          En.plannedVolume(gap.done, gap.target),
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface),
        ),
      ],
    );
    final chevron = FluideIcon(FluideIcons.caretRight, color: theme.colorScheme.onSurfaceVariant);
    void open() => context.push(Routes.progressMuscle(muscle.muscle));
    return Semantics(
      key: ValueKey('muscle-${muscle.muscle.key}'),
      button: true,
      label: En.muscleRowLabel(muscle.muscle, status, gap.done, gap.target),
      // Le libellé remplace les enfants : le lecteur d'écran ouvre le muscle par cette action.
      onTap: open,
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                if (isLarge)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [label, count],
                        ),
                        const SizedBox(height: 4),
                        gauge,
                      ],
                    ),
                  )
                else ...[
                  // 100 dans la maquette ; plus large quand le texte est un peu agrandi.
                  SizedBox(width: MediaQuery.textScalerOf(context).scale(100), child: label),
                  const SizedBox(width: 12),
                  Expanded(child: gauge),
                  const SizedBox(width: 12),
                  ConstrainedBox(constraints: const BoxConstraints(minWidth: 64), child: count),
                ],
                const SizedBox(width: 8),
                chevron,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Target physique (15.1, E06-REQ-67) : le physique visé, puis dos, bras et jambes face aux pecs, chacun avec sa jauge,
/// le repère de sa cible et sa bande dite en mots (E06-REQ-74). Sans physique visé, ou sans développé couché dans les 8
/// semaines, une seule phrase ; un groupe sans mouvement de référence dit lequel faire.
class _PhysiqueSection extends StatelessWidget {
  const _PhysiqueSection({required this.overview});
  final ProgressOverview overview;

  /// La pleine largeur des jauges (maquette 15.1 : la cible 1,0 à 198 px sur 318) ; plus large pour garder chaque cible
  /// et chaque rapport dans la barre.
  static const _minScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final ratios = overview.physiqueRatios, physique = overview.physique;
    final hasPhysique = physique != null && ratios.any((r) => r.state != PhysiqueState.noPhysique);
    final hasChest = ratios.any((r) => r.state != PhysiqueState.noChest);
    // Une seule échelle pour la section : les rangées se comparent.
    var scale = _minScale;
    for (final r in ratios) {
      if (r.target case final target?) scale = max(scale, target * 1.25);
      if (r.ratio case final ratio?) scale = max(scale, ratio);
    }
    return Column(
      key: const ValueKey('physique-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(En.physiqueSectionTitle),
        if (hasPhysique) NoteText(En.physiqueSubtitle(physique)),
        const SizedBox(height: 8),
        FluideTile(
          padding: const EdgeInsets.all(16),
          child: !hasPhysique
              ? const NoteText(En.physiqueNoPhysique, key: ValueKey('physique-none'))
              : !hasChest
              ? const NoteText(En.physiqueNoChest, key: ValueKey('physique-no-chest'))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, ratio) in ratios.indexed) ...[
                      if (i > 0) const SizedBox(height: 16),
                      _PhysiqueRow(ratio: ratio, scale: scale),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

/// Un groupe face aux pecs (15.1) : son nom et « 85% of chest · target 85% », la jauge et le repère de la cible, puis
/// la bande, du moteur, jamais du pourcentage arrondi. Sans mouvement du groupe : « target 85% » et ce qu'il faut faire.
/// Texte agrandi : la première ligne passe à la ligne.
class _PhysiqueRow extends StatelessWidget {
  const _PhysiqueRow({required this.ratio, required this.scale});
  final GroupRatio ratio;

  /// La pleine largeur de la jauge, en rapport aux pecs.
  final double scale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final group = ratio.group, target = ratio.target!, value = ratio.ratio, band = ratio.band;
    final targetPercent = (target * 100).round();
    final ratioPercent = value == null ? null : (value * 100).round();
    final isLarge = usesLargeText(context);
    final name = Text(En.physiqueGroupTitle(group), style: theme.textTheme.titleMedium);
    final detail = Text(
      ratioPercent == null ? En.physiqueTarget(targetPercent) : En.physiqueValue(ratioPercent, targetPercent),
      textAlign: isLarge ? TextAlign.start : TextAlign.end,
      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface),
    );
    final line = isLarge
        ? Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [name, detail],
          )
        : Row(
            children: [
              name,
              const SizedBox(width: 8),
              Expanded(child: detail),
            ],
          );
    final hasRatio = value != null && band != null && ratioPercent != null;
    return Semantics(
      key: ValueKey('physique-${group.name}'),
      container: true,
      excludeSemantics: true,
      label: hasRatio
          ? En.physiqueRowLabel(group, ratioPercent, targetPercent, band)
          : En.physiqueNoGroupLabel(group, targetPercent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line,
          if (hasRatio) ...[
            const SizedBox(height: 8),
            AimBar(done: value / scale, aim: target / scale, aimKey: ValueKey('physique-${group.name}-aim')),
            const SizedBox(height: 4),
            Text(
              En.ratioBandName(band),
              key: ValueKey('physique-${group.name}-band'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: band == RatioBand.within ? accents.done : accents.textMuted,
              ),
            ),
          ] else ...[
            const SizedBox(height: 4),
            NoteText(En.physiqueNoGroup(group), key: ValueKey('physique-${group.name}-missing')),
          ],
        ],
      ),
    );
  }
}
