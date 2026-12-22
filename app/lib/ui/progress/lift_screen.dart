// Un exercice (E06, story 2, maquettes 13.4 à 13.6) : sa dernière meilleure série, sa courbe sur 6 semaines avec le
// début du bloc (E06-REQ-31), puis chaque semaine (E06-REQ-14).

import 'package:material_ui/material_ui.dart';

import '../../data/models/progress_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_theme.dart';
import 'lift_chart.dart';
import 'lift_format.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class LiftScreen extends StatelessWidget {
  const LiftScreen({super.key, required this.viewModel, required this.exerciseId});
  final ProgressViewModel viewModel;
  final String exerciseId;

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: En.yourLifts,
    viewModel: viewModel,
    builder: (context, overview) {
      final lift = overview.liftOf(exerciseId), progress = lift?.progress;
      if (lift == null || progress == null) {
        return [
          if (lift != null) ...[DisplayTitle(lift.name, size: 40), const SizedBox(height: 12)],
          const NoteText(En.liftNotLogged),
        ];
      }
      return [
        DisplayTitle(lift.name, size: 40),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            NoteText(En.equipmentAndMuscle(lift.equipment, lift.muscle)),
            if (lift.hasProgressed) const LiftUpTag(En.liftGoingUp),
          ],
        ),
        const SizedBox(height: 20),
        _CurveCard(lift: lift, day: overview.day),
        const SizedBox(height: 20),
        Semantics(header: true, child: const DisplayText(En.weekByWeek, size: 24)),
        for (final week in progress.weeks.reversed) ...[
          const SizedBox(height: 4),
          _WeekRow(
            date: formatLiftWeek(week, day: overview.day),
            set: formatLiftSet(week, lift.equipment),
          ),
        ],
        const SizedBox(height: 20),
        Text(En.bestSetNote, style: Theme.of(context).textTheme.bodySmall),
      ];
    },
  );
}

class _CurveCard extends StatelessWidget {
  const _CurveCard({required this.lift, required this.day});
  final LiftOverview lift;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final progress = lift.progress!, curve = lift.curve!, latest = progress.latest;
    return FluideTile(
      key: const ValueKey('lift-card'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: DisplayTitle.maxTextScale,
                child: DisplayText(
                  formatLiftSet(latest, lift.equipment),
                  size: 40,
                  color: FluideAccents.of(context).done,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: NoteText(formatLiftWhen(latest, day: day, equipment: lift.equipment)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Une seule semaine (13.6) : pas encore de courbe.
          if (progress.weeks.length == 1)
            const NoteText(En.curveStartsLater)
          else if (curve.points.isEmpty)
            const NoteText(En.notDoneInSixWeeks)
          else
            LiftChart(curve: curve, equipment: lift.equipment),
        ],
      ),
    );
  }
}

/// Une semaine : sa date, puis sa meilleure série à droite.
class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.date, required this.set});
  final String date;
  final String set;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: NoteText(date)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(set, textAlign: TextAlign.end, style: Theme.of(context).textTheme.titleMedium),
          ),
        ],
      ),
    ),
  );
}
