// La collection des badges (E06, story 12, maquette 19.1 ; E06-REQ-63) : le début du décompte, les niveaux gagnés et
// les familles les plus près du niveau suivant, puis les badges en grille : 9, ou 8 sans Variety quand les lieux sont
// éteints (E05-REQ-30). Toucher un badge ouvre son détail (19.2).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import 'badge_widgets.dart';
import 'progress_view_model.dart';
import 'progress_widgets.dart';

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key, required this.viewModel});
  final ProgressViewModel viewModel;

  @override
  Widget build(BuildContext context) => ProgressDetailScaffold(
    backLabel: En.progressTitle,
    viewModel: viewModel,
    builder: (context, overview) {
      final badges = overview.badges;
      if (badges == null) return const [DisplayTitle(En.badgesTitle, size: 40)];
      final theme = Theme.of(context);
      final earned = badges.levels.fold(0, (sum, b) => sum + b.level);
      final closest = nextClosest(badges.levels);
      return [
        const DisplayTitle(En.badgesTitle, size: 40),
        const SizedBox(height: 4),
        NoteText(En.badgesSince(badges.since)),
        const SizedBox(height: 16),
        FluideTile(
          key: const ValueKey('badges-summary'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(En.levelsEarned(earned), style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              NoteText(closest == null ? En.allLevelsEarned : En.nextClosest(closest.families, closest.toGo)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        BadgeGrid(badges: badges.levels, onOpen: (family) => context.push(Routes.progressBadge(family))),
      ];
    },
  );
}

/// Les familles qui ont le moins à faire pour leur niveau suivant, et ce qui leur manque (19.1). Physique n'y entre
/// pas : son reste se compte en semaines et en rapports à la fois. null quand toutes sont au niveau 6.
({List<BadgeFamily> families, int toGo})? nextClosest(List<BadgeLevel> levels) {
  final open = [
    for (final b in levels)
      if (b.next != null && b.family != BadgeFamily.physique) b,
  ];
  if (open.isEmpty) return null;
  final toGo = open.map((b) => b.toGo).reduce((a, b) => a < b ? a : b);
  return (
    families: [
      for (final b in open)
        if (b.toGo == toGo) b.family,
    ],
    toGo: toGo,
  );
}
