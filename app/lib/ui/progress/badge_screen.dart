// Le détail d'un badge (E06, story 12, maquette 19.2 ; E06-REQ-63.4) : ce qui le fait monter, la médaille et le niveau
// atteint, ses 6 niveaux avec leur seuil et leur couleur (faits, le suivant avec sa barre, les autres verrouillés), puis
// le garde-fou (E06-REQ-65). La liste « Latest records » de la maquette n'est pas de cette story.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import 'badge_widgets.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class BadgeScreen extends StatelessWidget {
  const BadgeScreen({super.key, required this.viewModel, required this.family});
  final ProgressViewModel viewModel;
  final BadgeFamily family;

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: En.badgesTitle,
    viewModel: viewModel,
    builder: (context, overview) {
      final badges = overview.badges;
      final title = DisplayTitle(En.badgeName(family), size: 40);
      if (badges == null) return [title];
      final badge = badges.of(family);
      final theme = Theme.of(context);
      return [
        title,
        const SizedBox(height: 4),
        NoteText(En.badgeDescription(family)),
        const SizedBox(height: 24),
        Row(
          children: [
            SizedBox(
              width: 104,
              child: Column(
                children: [
                  BadgeMedal(family: family, level: badge.level),
                  const SizedBox(height: 8),
                  BadgeMarks(level: badge.level),
                  const SizedBox(height: 12),
                  ExcludeSemantics(
                    child: Column(
                      children: [
                        Text(En.badgeName(family), style: theme.textTheme.titleSmall, textAlign: TextAlign.center),
                        Text(
                          badge.isEarned ? En.badgeLevel(badge.level) : En.notYet,
                          style: theme.textTheme.bodySmall?.copyWith(color: badgeColor(badge.level)),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DisplayText(
                    badge.isEarned ? En.badgeLevel(badge.level) : En.notYet,
                    size: 24,
                    color: badgeColor(badge.level),
                  ),
                  const SizedBox(height: 4),
                  Text(En.badgeSinceValue(family, badge.value, badges.since), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        FluideTile(
          key: const ValueKey('badge-levels'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              for (var level = 1; level <= badgeLevelCount; level++) ...[
                if (level > 1) const Divider(height: 1),
                _LevelRow(badge: badge, level: level),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: ExcludeSemantics(child: Icon(Icons.info_outline, size: 16, color: FluideColors.textMuted)),
            ),
            const SizedBox(width: 8),
            const Expanded(child: NoteText(En.badgeGuard)),
          ],
        ),
      ];
    },
  );
}

/// Un niveau du badge : son nom dans sa couleur et son seuil ; fait (coche, « Done »), le suivant (sa barre et « 7 of
/// 12 · 5 to go »), ou verrouillé. Le niveau 6 porte une étoile.
class _LevelRow extends StatelessWidget {
  const _LevelRow({required this.badge, required this.level});
  final BadgeLevel badge;
  final int level;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (:color, :soft) = badgeLevelColors[level - 1];
    final isDone = level <= badge.level;
    final isNext = level == badge.level + 1;
    final threshold = badge.family == BadgeFamily.physique
        ? En.physiqueStep(physiqueBadgeSteps[level - 1].groups, physiqueBadgeSteps[level - 1].weeks)
        : En.badgeAmount(badge.family, badgeThresholds[badge.family]![level - 1]);
    final Widget icon = isDone
        ? FluideIcon(FluideIcons.check, size: 16, color: color)
        : level == badgeLevelCount
        ? FluideIcon(FluideIcons.star, size: 16, color: color)
        : Icon(Icons.lock_outline, size: 16, color: color);
    return Padding(
      key: ValueKey('badge-level-$level'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: soft, shape: BoxShape.circle),
                  child: icon,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(En.badgeLevel(level), style: theme.textTheme.titleSmall?.copyWith(color: color)),
                    Text(threshold, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (isDone) Text(En.levelDone, style: theme.textTheme.bodySmall?.copyWith(color: FluideColors.green)),
            ],
          ),
          if (isNext && badge.next != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (badge.value / badge.next!).clamp(0, 1).toDouble(),
                minHeight: 8,
                color: color,
                backgroundColor: FluideColors.fieldBorder,
                semanticsLabel: En.badgeLevel(level),
              ),
            ),
            const SizedBox(height: 8),
            Text(En.badgeToGo(badge), style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
