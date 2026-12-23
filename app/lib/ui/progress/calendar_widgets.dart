// Le calendrier des semaines (E06, story 6, maquettes 15.1, 16.1 et 22.3) : une rangée par semaine, sa date et son
// sous-libellé (« Deload », « Now », « No block »), ses 7 jours marqués de leurs séances, et son statut dans une colonne
// de taille fixe (E06-REQ-74.3). Chaque statut a sa forme, pas seulement sa couleur (E06-REQ-74.1) : coche, étoile,
// coche jaune du deload, anneau gris « x/y », cercle pointillé « x/y » de la semaine en cours. Texte agrandi, le
// calendrier devient une liste de semaines, la plus récente d'abord (E06-REQ-32.9).
// Dans le calendrier complet comme dans le mini-calendrier de Progress, toute la rangée d'une semaine qui a une séance
// faite se touche, de la date au statut, au moins 44 de haut et sans écart entre rangées (E06-REQ-40.1, 40.7) : une
// séance s'ouvre, deux ou plus se choisissent dans une feuille ([openWeek], E06-REQ-40.3). En liste, de même.

import 'dart:math' as math;

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';

/// Largeur de la colonne des dates, côté du statut d'une semaine et d'un jour, hauteur d'une rangée de semaine : une
/// zone de tap de 44 au moins (E06-REQ-40.7).
const _dateWidth = 48.0, _markSize = 32.0, _daySize = 28.0, _rowHeight = 44.0, _twoLabelRowHeight = 52.0;

/// Une semaine touchée, qui a au moins une séance faite.
typedef OpenWeek = void Function(CalendarWeek week);

/// Les semaines de [weeks], dans l'ordre : en grille, ou en liste de la plus récente à la plus ancienne quand le texte
/// est agrandi. [today] : le jour marqué d'un anneau, les jours d'après atténués.
class CalendarWeeks extends StatelessWidget {
  const CalendarWeeks({super.key, required this.weeks, required this.today, this.onOpen});
  final List<CalendarWeek> weeks;
  final DateTime today;

  /// Une semaine touchée ; null : les semaines ne s'ouvrent pas. Une semaine sans séance faite ne se touche jamais.
  final OpenWeek? onOpen;

  @override
  Widget build(BuildContext context) {
    if (usesLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, week) in weeks.reversed.indexed) ...[
            if (i > 0) const SizedBox(height: 16),
            CalendarWeekItem(week: week, onOpen: onOpen),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _WeekdayHeader(),
        const SizedBox(height: 4),
        // Sans écart : chaque rangée fait 44 de haut au moins, sa zone de tap ne chevauche pas la suivante.
        for (final week in weeks) CalendarWeekRow(week: week, today: today, onOpen: onOpen),
      ],
    );
  }
}

/// « M T W T F S S » au-dessus des jours ; muet pour le lecteur d'écran, chaque rangée se lit d'une phrase.
class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return ExcludeSemantics(
      child: Row(
        children: [
          const SizedBox(width: _dateWidth),
          for (final initial in En.weekdayInitials)
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(initial, style: style, maxLines: 1),
                ),
              ),
            ),
          const SizedBox(width: 4 + _markSize),
        ],
      ),
    );
  }
}

/// Une semaine en rangée : sa date, ses 7 jours, son statut. Lue d'une phrase : « Week of Dec 7, deload, done, 3 of 3
/// workouts » ; un bouton si elle s'ouvre.
class CalendarWeekRow extends StatelessWidget {
  const CalendarWeekRow({super.key, required this.week, required this.today, this.onOpen});
  final CalendarWeek week;
  final DateTime today;

  /// La rangée touchée ; null, ou une semaine sans séance faite : rien à ouvrir.
  final OpenWeek? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sublabels = _sublabels(context, week);
    final trained = week.trainedDays;
    final row = ConstrainedBox(
      // Le deload en cours porte deux mentions, « Now » puis « Deload » : sa rangée fait 52 (15.3).
      constraints: BoxConstraints(minHeight: sublabels.length > 1 ? _twoLabelRowHeight : _rowHeight),
      child: Row(
        children: [
          SizedBox(
            width: _dateWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    En.shortDate(week.monday),
                    maxLines: 1,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  for (final (text, color) in sublabels)
                    Text(
                      text,
                      maxLines: 1,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12, height: 16 / 12, color: color),
                    ),
                ],
              ),
            ),
          ),
          for (var weekday = DateTime.monday; weekday <= DateTime.sunday; weekday++)
            Expanded(
              child: Center(
                child: _Day(
                  date: DateTime(week.monday.year, week.monday.month, week.monday.day + weekday - 1),
                  today: today,
                  isTrained: trained.contains(weekday),
                ),
              ),
            ),
          const SizedBox(width: 4),
          WeekMark(week: week),
        ],
      ),
    );
    final open = _openOf(week, onOpen);
    return Semantics(
      key: ValueKey('calendar-week-${_key(week.monday)}'),
      container: true,
      button: open != null,
      label: _label(week),
      onTap: open,
      excludeSemantics: true,
      child: open == null
          ? row
          : InkWell(
              key: ValueKey('calendar-open-${_key(week.monday)}'),
              borderRadius: BorderRadius.circular(8),
              onTap: open,
              child: row,
            ),
    );
  }
}

/// L'action d'une semaine qui s'ouvre ; null sans séance faite ou sans [onOpen].
VoidCallback? _openOf(CalendarWeek week, OpenWeek? onOpen) =>
    onOpen == null || week.workouts.isEmpty ? null : () => onOpen(week);

/// Un jour : son numéro, sur un disque bleu s'il a une séance ; aujourd'hui, un anneau blanc ; les jours d'après,
/// atténués.
class _Day extends StatelessWidget {
  const _Day({required this.date, required this.today, required this.isTrained});
  final DateTime date, today;
  final bool isTrained;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, accents = FluideAccents.of(context);
    final isToday = isSameDay(date, today);
    final isLater = !isToday && date.isAfter(today);
    // Les jours à venir, plus discrets que les jours passés mais lisibles (E06-REQ-74.8) ; ils ne sont qu'à droite de
    // l'anneau d'aujourd'hui, dans la semaine en cours : c'est leur place qui les distingue, pas seulement leur teinte.
    final color = isTrained
        ? FluideColors.white
        : isToday
        ? scheme.onSurface
        : isLater
        ? accents.textUpcoming
        : accents.textMuted;
    // Un rond, jamais un ovale : à 320 px, la place d'un jour descend sous 28.
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(_daySize, constraints.maxWidth);
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isTrained ? FluideColors.blueVivid : null,
            border: isToday ? Border.all(color: scheme.onSurface, width: 2) : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${date.day}',
                maxLines: 1,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: color,
                  fontWeight: isTrained || isToday ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Le statut d'une semaine, dans un carré fixe de [size] (E06-REQ-74.1, 74.3).
class WeekMark extends StatelessWidget {
  const WeekMark({super.key, required this.week, this.size = _markSize});
  final CalendarWeek week;
  final double size;

  @override
  Widget build(BuildContext context) =>
      _Mark(mark: week.mark, count: En.weekCount(week.sessions.length, week.plannedSessions), size: size);
}

class _Mark extends StatelessWidget {
  const _Mark({required this.mark, required this.count, required this.size});
  final CalendarMark mark;
  final String count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme, accents = FluideAccents.of(context);
    Widget disk(Color background, FluideIcons icon, Color color) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: background),
      // Multiple de 4 (grille 4/8) : 20 dans 32, 16 dans 24.
      child: FluideIcon(icon, size: (size * 0.625 / 4).round() * 4.0, color: color),
    );
    Widget ring(Color color, {required bool isDashed}) => CustomPaint(
      size: Size.square(size),
      painter: _RingPainter(color: color, isDashed: isDashed),
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              count,
              maxLines: 1,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                height: 1,
                fontWeight: FontWeight.w600,
                color: isDashed ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: KeyedSubtree(
        key: ValueKey('mark-${mark.name}'),
        child: switch (mark) {
          CalendarMark.current => ring(scheme.primary, isDashed: true),
          CalendarMark.notDone => ring(scheme.outline, isDashed: false),
          CalendarMark.perfect => disk(accents.doneSoft, FluideIcons.star, accents.done),
          CalendarMark.done => disk(accents.doneSoft, FluideIcons.check, accents.done),
          CalendarMark.deloadDone => disk(scheme.tertiaryContainer, FluideIcons.check, scheme.tertiary),
        },
      ),
    );
  }
}

/// Un anneau de 2, plein ou en pointillés.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.color, required this.isDashed});
  final Color color;
  final bool isDashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    if (!isDashed) {
      canvas.drawOval(rect, paint);
      return;
    }
    // 12 traits et 12 vides égaux autour du cercle.
    const dashes = 12;
    const sweep = math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, -math.pi / 2 + i * 2 * sweep, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.isDashed != isDashed;
}

/// Une semaine dans la liste du texte agrandi : son statut, sa date, puis son détail (22.3). Toute la semaine se
/// touche si elle a une séance faite, comme sa rangée dans la grille.
class CalendarWeekItem extends StatelessWidget {
  const CalendarWeekItem({super.key, required this.week, this.onOpen});
  final CalendarWeek week;
  final OpenWeek? onOpen;

  @override
  Widget build(BuildContext context) {
    final item = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _rowHeight),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WeekMark(week: week),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(En.shortDate(week.monday), style: Theme.of(context).textTheme.titleMedium),
                NoteText(
                  En.calendarWeekDetail(
                    done: week.sessions.length,
                    planned: week.plannedSessions,
                    isCurrent: week.isCurrent,
                    isDone: week.isDone,
                    isPerfect: week.isPerfect,
                    isDeload: week.isDeload,
                    hasBlock: week.hasBlock,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final open = _openOf(week, onOpen);
    return Semantics(
      key: ValueKey('calendar-week-${_key(week.monday)}'),
      container: true,
      button: open != null,
      label: _label(week),
      onTap: open,
      excludeSemantics: true,
      child: open == null
          ? item
          : InkWell(
              key: ValueKey('calendar-open-${_key(week.monday)}'),
              borderRadius: BorderRadius.circular(8),
              onTap: open,
              child: item,
            ),
    );
  }
}

/// Une séance faite de la feuille d'une semaine (16.5) : une rangée de 64, son nom, puis « Tue, Dec 15 · Gym · 21
/// sets », et un chevron.
class CalendarWorkoutTile extends StatelessWidget {
  const CalendarWorkoutTile({super.key, required this.workout, required this.onTap});
  final CalendarWorkout workout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = En.workoutAmount(
      sets: workout.sets,
      rounds: workout.rounds,
      formats: [for (final f in workout.formats) En.formatName(f)],
    );
    final line = En.calendarWorkoutLine(workout.startedAt, workout.place, amount);
    return Semantics(
      button: true,
      label: '${workout.name}, $line',
      excludeSemantics: true,
      onTap: onTap,
      child: FluideTile(
        key: ValueKey('calendar-workout-${workout.id}'),
        color: theme.colorScheme.surfaceContainerHighest,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(workout.name, style: theme.textTheme.titleMedium),
                    NoteText(line),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const FluideIcon(FluideIcons.caretRight),
            ],
          ),
        ),
      ),
    );
  }
}

/// La légende des statuts (E06-REQ-34.3) : Done, Perfect · 90%+, Deload, This week. Muette : chaque semaine se lit
/// déjà d'une phrase.
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key, this.current});

  /// La semaine en cours, pour son « x/y » ; null : « 0 ».
  final CalendarWeek? current;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    Widget item(CalendarMark mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Mark(
          mark: mark,
          count: current == null ? '0' : En.weekCount(current!.sessions.length, current!.plannedSessions),
          size: 24,
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(label, style: style)),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        key: const ValueKey('calendar-legend'),
        spacing: 16,
        runSpacing: 8,
        children: [
          item(CalendarMark.done, En.legendDone),
          item(CalendarMark.perfect, En.legendPerfect),
          item(CalendarMark.deloadDone, En.deload),
          item(CalendarMark.current, En.legendThisWeek),
        ],
      ),
    );
  }
}

/// Les mentions sous la date (15.1, 15.3) : « Now » en bleu clair pour la semaine en cours, puis « Deload » en jaune ;
/// « No block » en gris hors bloc ; vide sinon.
List<(String, Color)> _sublabels(BuildContext context, CalendarWeek week) {
  final scheme = Theme.of(context).colorScheme;
  return [
    if (week.isCurrent) (En.now, scheme.primary),
    if (week.isDeload) (En.deload, scheme.tertiary),
    if (!week.isCurrent && !week.isDeload && !week.hasBlock) (En.noBlock, FluideAccents.of(context).textMuted),
  ];
}

String _label(CalendarWeek week) => En.calendarWeekLabel(
  monday: week.monday,
  done: week.sessions.length,
  planned: week.plannedSessions,
  isCurrent: week.isCurrent,
  isDone: week.isDone,
  isPerfect: week.isPerfect,
  isDeload: week.isDeload,
  hasBlock: week.hasBlock,
);

/// « 2026-12-07 » : la clé d'une semaine dans les tests.
String _key(DateTime monday) =>
    '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';

/// Ouvre une semaine touchée, dans le calendrier complet ou le mini-calendrier de Progress : sa séance, ou si elle en a
/// deux ou plus, la feuille « Week of Dec 14 · 4 workouts » qui les liste dans l'ordre des jours (16.5, E06-REQ-40.3).
/// [backLabel] : le nom de l'écran d'où la semaine s'ouvre, sous la flèche retour de la séance.
Future<void> openWeek(BuildContext context, CalendarWeek week, {required String backLabel}) async {
  final workouts = week.workouts;
  if (workouts.isEmpty) return;
  final chosen = workouts.length == 1
      ? workouts.single
      : await showFluideSheet<CalendarWorkout>(
          context,
          builder: (context) => FluideSheet(
            key: const ValueKey('week-workouts'),
            title: En.weekWorkoutsTitle(week.monday, workouts.length),
            gap: 12,
            children: [
              for (final (i, workout) in workouts.indexed) ...[
                if (i > 0) const SizedBox(height: 12),
                CalendarWorkoutTile(workout: workout, onTap: () => Navigator.of(context).pop(workout)),
              ],
            ],
          ),
        );
  if (chosen != null && context.mounted) await context.push(Routes.pastWorkout(chosen.id), extra: backLabel);
}
