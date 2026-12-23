// Le calendrier complet (E06, story 6, maquette 16.1 ; E06-REQ-32.4) : tout l'historique, une carte par mois, les mois
// récents d'abord. Une semaine va au mois de son jeudi. La légende suit le dernier mois. Une semaine qui a une séance
// faite l'ouvre ; deux séances ou plus se choisissent dans une feuille (story 7, 16.5 ; E06-REQ-40).

import 'package:material_ui/material_ui.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import 'calendar_widgets.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key, required this.viewModel});
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: En.progressTitle,
    viewModel: viewModel,
    builder: (context, overview) {
      final regularity = overview.regularity;
      final months = calendarMonths(regularity.weeks);
      return [
        const DisplayTitle(En.calendarTitle, size: 40),
        if (regularity.since case final since?) ...[
          const SizedBox(height: 4),
          NoteText(En.calendarSinceTap(since, regularity.workouts)),
        ],
        for (final (i, month) in months.indexed) ...[
          const SizedBox(height: 24),
          Semantics(header: true, child: DisplayText(En.monthYear(month.month), size: 24)),
          const SizedBox(height: 12),
          FluideTile(
            key: ValueKey('calendar-month-${month.month.year}-${month.month.month}'),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CalendarWeeks(
                  weeks: month.weeks,
                  today: overview.day,
                  onOpen: (week) => openWeek(context, week, backLabel: En.calendarTitle),
                ),
                if (i == months.length - 1 && !usesLargeText(context)) ...[
                  const SizedBox(height: 16),
                  CalendarLegend(current: regularity.current),
                ],
              ],
            ),
          ),
        ],
      ];
    },
  );
}

/// Les semaines de [weeks] par mois, le mois le plus récent d'abord, chaque mois dans l'ordre de ses semaines. Une
/// semaine va au mois de son jeudi : celle du 30 novembre 2026 est en décembre.
List<({DateTime month, List<CalendarWeek> weeks})> calendarMonths(List<CalendarWeek> weeks) {
  final byMonth = <DateTime, List<CalendarWeek>>{};
  for (final week in weeks) {
    final thursday = DateTime(week.monday.year, week.monday.month, week.monday.day + 3);
    byMonth.putIfAbsent(DateTime(thursday.year, thursday.month), () => []).add(week);
  }
  final months = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final month in months) (month: month, weeks: byMonth[month]!)];
}
