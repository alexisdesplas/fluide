// Barre d'onglets (E02-REQ-52.1) : Progress à gauche (E06, story 2), Aujourd'hui au centre dans un rond blanc, Réglages à
// droite. L'icône de l'onglet ouvert est blanche, avec un point dessous ; les autres sont grises. 48 de haut, posée sur la barre d'accueil de
// l'iPhone (8 au moins sous elle). Absente pendant la Séance : l'écran de séance est hors des onglets.

import 'dart:math';
import 'dart:ui' show SemanticsRole;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import 'fluide_icon.dart';
import 'fluide_theme.dart';

/// Hauteur de la barre, sans la marge du bas.
const tabBarHeight = 48.0;

/// Le cadre des onglets : l'onglet ouvert au-dessus, la barre en dessous.
class TabShell extends StatelessWidget {
  const TabShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: FluideTabBar(
      index: shell.currentIndex,
      // Un tap sur l'onglet ouvert le ramène à sa racine.
      onSelect: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
    ),
  );
}

class FluideTabBar extends StatelessWidget {
  const FluideTabBar({super.key, required this.index, required this.onSelect});

  /// Le rang des branches du routeur : 0, Progress ; 1, Aujourd'hui ; 2, Réglages.
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottom = max(MediaQuery.paddingOf(context).bottom, 8.0);
    return ColoredBox(
      color: scheme.surface,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          height: tabBarHeight,
          child: Semantics(
            role: SemanticsRole.tabBar,
            container: true,
            child: Row(
              children: [
                Expanded(
                  child: _Tab(
                    key: const ValueKey('tab-progress'),
                    label: En.progressTitle,
                    isActive: index == 0,
                    onTap: () => onSelect(0),
                    child: _SideIcon(FluideIcons.chart, isActive: index == 0),
                  ),
                ),
                Expanded(
                  child: _Tab(
                    key: const ValueKey('tab-today'),
                    label: En.today,
                    isActive: index == 1,
                    onTap: () => onSelect(1),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: scheme.onSurface, shape: BoxShape.circle),
                      child: FluideIcon(FluideIcons.dumbbell, size: 24, color: scheme.surface),
                    ),
                  ),
                ),
                Expanded(
                  child: _Tab(
                    key: const ValueKey('tab-settings'),
                    label: En.settingsTitle,
                    isActive: index == 2,
                    onTap: () => onSelect(2),
                    child: _SideIcon(FluideIcons.sliders, isActive: index == 2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// L'icône d'un onglet de côté, dans sa place de 40.
class _SideIcon extends StatelessWidget {
  const _SideIcon(this.icon, {required this.isActive});
  final FluideIcons icon;
  final bool isActive;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: Center(
      child: FluideIcon(
        icon,
        size: 24,
        color: isActive ? Theme.of(context).colorScheme.onSurface : FluideAccents.of(context).textMuted,
      ),
    ),
  );
}

/// Un onglet : son icône de 40, puis un point de 4 s'il est ouvert. Toute la case se touche.
class _Tab extends StatelessWidget {
  const _Tab({super.key, required this.label, required this.isActive, required this.onTap, required this.child});
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    role: SemanticsRole.tab,
    selected: isActive,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: InkResponse(
      onTap: onTap,
      radius: 32,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          child,
          const SizedBox(height: 4),
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: isActive ? Theme.of(context).colorScheme.onSurface : Colors.transparent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    ),
  );
}
