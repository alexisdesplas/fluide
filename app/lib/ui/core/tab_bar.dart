// Barre d'onglets (E02-REQ-52.1) : Aujourd'hui au centre dans un rond blanc, Réglages à droite, la place de gauche
// laissée vide pour Progrès (E06 story 2). Un point sous l'onglet ouvert. 48 de haut, posée sur la barre d'accueil de
// l'iPhone (8 au moins sous elle). Absente pendant la Séance : l'écran de séance est hors des onglets.

import 'dart:math';
import 'dart:ui' show SemanticsRole;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import 'fluide_icon.dart';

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

  /// 0 : Aujourd'hui ; 1 : Réglages.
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
                // Progrès viendra ici (E06 story 2).
                const Expanded(child: SizedBox()),
                Expanded(
                  child: _Tab(
                    key: const ValueKey('tab-today'),
                    label: En.today,
                    isActive: index == 0,
                    onTap: () => onSelect(0),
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
                    isActive: index == 1,
                    onTap: () => onSelect(1),
                    child: SizedBox.square(
                      dimension: 40,
                      child: Center(child: FluideIcon(FluideIcons.sliders, size: 24, color: scheme.onSurface)),
                    ),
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
