// La semaine ne peut plus être complète (E04, story 3) : le message, une fois par semaine, en rose sous le retard
// (maquette 10.1), puis à la même place la jauge de l'objectif visé, vert = fait, gris = visé (maquettes 10.2, 10.3).

import 'package:fluide_engine/fluide_engine.dart' show WeekAim;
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

/// « Aiming for 70% this week », « 24% done », et la barre : fait en vert, visé en gris, sur la piste.
class WeekGauge extends StatelessWidget {
  const WeekGauge({super.key, required this.aim});
  final WeekAim aim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), accents = FluideAccents.of(context);
    final title = DisplayText(En.aimingFor(aim.aimPercent), size: 20);
    final done = Text(En.percentDone(aim.donePercent), style: theme.textTheme.bodySmall?.copyWith(color: accents.done));
    return Semantics(
      key: const ValueKey('week-gauge'),
      container: true,
      excludeSemantics: true,
      label: En.weekGaugeLabel(aim.aimPercent, aim.donePercent),
      child: FluideTile(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Texte agrandi : le fait passe sous le visé.
            if (usesLargeText(context))
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, done])
            else
              Row(
                children: [
                  Expanded(child: title),
                  const SizedBox(width: 8),
                  done,
                ],
              ),
            const SizedBox(height: 8),
            SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Segment(1, theme.colorScheme.surfaceContainerHighest),
                  _Segment(aim.aimPercent / 100, theme.colorScheme.outline),
                  _Segment(aim.donePercent / 100, accents.done),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
