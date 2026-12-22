// Pourquoi cette séance est proposée (E04-REQ-07) : le retard résumé sur une ligne rose, son détail au tap
// (E02-REQ-75.1, 47.2), puis, la première fois, une phrase sur la façon de choisir (E04-REQ-20).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_theme.dart';

/// Le retard d'une séance : une ligne, et le détail par muscle (« Quads 6 / 12 · Hamstrings 3 / 6 »).
typedef LateSummary = ({String label, String detail});

/// Un muscle seul : son nom ; seulement des muscles des jambes : « Legs » ; sinon leur nombre. Le détail donne les
/// séries faites sur la cible de chaque muscle, dans l'ordre du retard. null : aucun retard.
LateSummary? lateSummaryOf(List<MuscleGap> late) {
  if (late.isEmpty) return null;
  final label = switch (late) {
    [final only] => En.muscleBehind(En.muscleName(only.muscle)),
    _ when late.every((g) => SessionKind.legs.muscles.contains(g.muscle)) => En.muscleBehind(En.legs),
    _ => En.musclesBehind(late.length),
  };
  return (
    label: label,
    detail: [for (final g in late) En.doneOfTarget(En.muscleName(g.muscle), g.target - g.missing, g.target)]
        .join(' · '),
  );
}

class LateReasons extends StatefulWidget {
  const LateReasons({super.key, required this.lateMuscles, required this.explain});
  final List<MuscleGap> lateMuscles;

  /// Montrer la phrase d'explication.
  final bool explain;

  @override
  State<LateReasons> createState() => _LateReasonsState();
}

class _LateReasonsState extends State<LateReasons> {
  bool _showsDetail = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final summary = lateSummaryOf(widget.lateMuscles);
    if (summary == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DisplayText(En.upToDate, size: 20, color: accents.done),
          const SizedBox(height: 4),
          NoteText(En.nothingToCatchUp),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Une ligne qui se touche : 48 de haut au moins, le détail s'ouvre dessous (pas de feuille : elles servent aux
        // confirmations).
        Semantics(
          button: true,
          expanded: _showsDetail,
          hint: _showsDetail ? En.hideLateDetail : En.showLateDetail,
          child: InkWell(
            key: const ValueKey('late-line'),
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _showsDetail = !_showsDetail),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Align(
                alignment: Alignment.centerLeft,
                // Toujours une ligne (E02-REQ-75.1) : elle rétrécit plutôt que de passer à la ligne.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DisplayText(summary.label, size: 20, color: accents.late, maxLines: 1),
                ),
              ),
            ),
          ),
        ),
        if (_showsDetail) Text(summary.detail, key: const ValueKey('late-detail'), style: theme.textTheme.bodySmall),
        if (widget.explain) ...[const SizedBox(height: 12), FluideTile(child: NoteText(En.proposalExplained))],
      ],
    );
  }
}
