// La semaine ne peut plus être complète (E04, story 3) : le message, une fois par semaine, en rose sous le retard
// (maquette 10.1), puis à la même place la jauge de l'objectif visé, vert = fait, repère blanc = visé, sur une piste
// en `outline` (maquettes 10.2, 10.3, corrigées en 6.15 : E06-REQ-74.10).
// Le fait est celui de Progress, lu dans la même semaine (AD-16, E06-REQ-39.3) ; le visé se dit « Fluide aims for »
// (E06-REQ-39.4).

import 'package:fluide_engine/fluide_engine.dart' show WeekAim, goalPercentOf;
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_theme.dart';

/// « Your week won't be complete » : les séances faites, l'objectif visé, et « Got it ».
class WeekNoticeTile extends StatelessWidget {
  const WeekNoticeTile({
    super.key,
    required this.aim,
    required this.doneSessions,
    required this.plannedSessions,
    required this.onGotIt,
  });

  final WeekAim aim;
  final int doneSessions;
  final int plannedSessions;
  final VoidCallback onGotIt;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return FluideTile(
      key: const ValueKey('week-notice'),
      color: accents.lateSoft,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: DisplayText(En.weekIncompleteTitle, size: 20, color: accents.late)),
          const SizedBox(height: 4),
          NoteText(En.weekIncompleteBody(doneSessions, plannedSessions, aim.aimPercent)),
          const SizedBox(height: 12),
          FlatActionButton(key: const ValueKey('got-it'), label: En.gotIt, height: 44, onPressed: onGotIt),
        ],
      ),
    );
  }
}

/// « Fluide aims for 70% this week », « 20 of 84 sets done », et la barre : fait en vert sur la piste, visé marqué d'un
/// repère blanc qui dépasse de la barre.
class WeekGauge extends StatelessWidget {
  const WeekGauge({super.key, required this.aim, required this.goal});
  final WeekAim aim;

  /// Le fait de la semaine (`WeekOverview.goal`) ; null sans cible.
  final ({int done, int target})? goal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final goal = this.goal;
    final donePercent = goal == null ? 0 : goalPercentOf(goal.done, goal.target) ?? 0;
    final title = DisplayText(En.aimsFor(aim.aimPercent), size: 20);
    final done = goal == null
        ? const SizedBox.shrink()
        : Text(En.setsDone(goal.done, goal.target), style: theme.textTheme.bodySmall?.copyWith(color: accents.done));
    return Semantics(
      key: const ValueKey('week-gauge'),
      container: true,
      excludeSemantics: true,
      label: En.weekGaugeLabel(aim.aimPercent, goal),
      child: FluideTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Le fait sous le visé : « Fluide aims for … » tient sur une ligne, même à 320 px.
            title,
            done,
            const SizedBox(height: 8),
            SizedBox(
              height: _trackHeight,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  // Centré sur le visé, gardé dans la barre à 0 % et à 100 %.
                  final left = (width * aim.aimPercent / 100 - _aimMarkWidth / 2).clamp(0.0, width - _aimMarkWidth);
                  return Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      _Segment(1, theme.colorScheme.outline),
                      _Segment(donePercent / 100, accents.done),
                      Positioned(
                        key: const ValueKey('week-gauge-aim'),
                        left: left,
                        top: (_trackHeight - _aimMarkHeight) / 2,
                        width: _aimMarkWidth,
                        height: _aimMarkHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.onSurface,
                            borderRadius: const BorderRadius.all(Radius.circular(4)),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La piste de la jauge, et le repère du visé : 4 × 16, rayon 4 (grille 4/8), il dépasse de 4 en haut et en bas.
const _trackHeight = 8.0, _aimMarkWidth = 4.0, _aimMarkHeight = 16.0;

/// Une part de la piste, depuis la gauche.
class _Segment extends StatelessWidget {
  const _Segment(this.share, this.color);
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: Alignment.centerLeft,
    widthFactor: share.clamp(0, 1),
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
    ),
  );
}
