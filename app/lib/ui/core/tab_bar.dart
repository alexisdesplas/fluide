// Barre d'onglets (E02-REQ-52.1, maquette 441:8708) : Progress à gauche (E06, story 2), Aujourd'hui au centre dans un
// rond blanc, Réglages à droite. Chaque icône a sa place de 32 de haut et son libellé dessous, alignés d'un onglet à
// l'autre ; l'onglet ouvert a un fond derrière son icône et un libellé blanc en gras, les autres sont gris (E06-REQ-75.1,
// 75.3). Pour le lecteur d'écran, chaque onglet est un bouton nommé, l'ouvert sélectionné (E06-REQ-75.2). Posée sur la
// barre d'accueil de l'iPhone (8 au moins sous elle). Absente pendant la Séance : l'écran de séance est hors des onglets.

import 'dart:math';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import 'fluide_icon.dart';
import 'fluide_theme.dart';

/// Hauteur de la barre, sans la marge du bas : la place des icônes (32), 4, le libellé (16). Pas plus : « Start » reste
/// sous 85 % de la hauteur de l'écran, au pouce, même sur un écran de 667 (E02-REQ-50.1).
const tabBarHeight = 52.0;

/// Hauteur du libellé d'un onglet : il rétrécit plutôt que de grandir avec le texte du téléphone, ou de se couper.
const _labelHeight = 16.0;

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
            container: true,
            explicitChildNodes: true,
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
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: scheme.onSurface, shape: BoxShape.circle),
                      child: FluideIcon(FluideIcons.dumbbell, size: 20, color: scheme.surface),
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

/// L'icône d'un onglet de côté, dans sa place de 40 × 32 ; ouvert, la place a un fond arrondi en `outline`, à 3,96:1
/// sur la barre (E06-REQ-74.9).
class _SideIcon extends StatelessWidget {
  const _SideIcon(this.icon, {required this.isActive});
  final FluideIcons icon;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: isActive ? const ValueKey('tab-active-background') : null,
      width: 40,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isActive ? scheme.outline : Colors.transparent,
        borderRadius: const BorderRadius.all(Radius.circular(16)),
      ),
      child: FluideIcon(icon, size: 24, color: isActive ? scheme.onSurface : FluideAccents.of(context).textMuted),
    );
  }
}

/// Un onglet : son icône, puis son libellé de 12, en gras et blanc s'il est ouvert. Toute la case se touche.
class _Tab extends StatelessWidget {
  const _Tab({super.key, required this.label, required this.isActive, required this.onTap, required this.child});
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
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
            SizedBox(
              height: _labelHeight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    color: isActive ? theme.colorScheme.onSurface : FluideAccents.of(context).textMuted,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
