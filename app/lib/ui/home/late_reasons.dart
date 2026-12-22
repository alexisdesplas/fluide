// Pourquoi cette séance est proposée (E04-REQ-07) : les muscles en retard qu'elle travaille, avec leurs séries
// manquantes, puis, la première fois, une phrase sur la façon de choisir (E04-REQ-20).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/fr.dart';

/// Une raison affichée : « Jambes : 12 séries manquent cette semaine », et le détail par muscle s'il y en a plusieurs.
typedef LateReason = ({String text, String? detail});

/// Une raison par muscle, dans l'ordre du retard. Les muscles des jambes n'en font qu'une, à la place du premier, avec
/// le détail : on parle d'une séance Jambes, pas d'une séance Quadris. Seul en retard, un muscle des jambes garde son nom.
List<LateReason> lateReasonsOf(List<MuscleGap> late) {
  final legs = [
    for (final g in late)
      if (SessionKind.legs.muscles.contains(g.muscle)) g,
  ];
  return [
    for (final g in late)
      if (legs.length < 2 || !legs.contains(g))
        (text: Fr.missingSets(Fr.muscleName(g.muscle), g.missing), detail: null)
      else if (g == legs.first)
        (
          text: Fr.missingSets(Fr.legs, legs.fold(0, (sum, l) => sum + l.missing)),
          detail: [for (final l in legs) '${Fr.muscleName(l.muscle)} ${l.missing}'].join(' · '),
        ),
  ];
}

class LateReasons extends StatelessWidget {
  const LateReasons({super.key, required this.lateMuscles, required this.explain});
  final List<MuscleGap> lateMuscles;

  /// Montrer la phrase d'explication.
  final bool explain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (lateMuscles.isEmpty) return Text(Fr.nothingToCatchUp, style: theme.textTheme.bodyMedium);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final reason in lateReasonsOf(lateMuscles)) ...[
          Text(reason.text, style: theme.textTheme.bodyMedium),
          if (reason.detail case final detail?) Text(detail, style: theme.textTheme.bodySmall),
        ],
        if (explain) ...[
          const SizedBox(height: 8),
          Text(Fr.proposalExplained, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}
