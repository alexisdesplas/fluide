// Mise en page commune des écrans de la mise en route : titre, texte d'intro en haut, réglages en bas sous le pouce,
// bouton principal tout en bas.

import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({
    super.key,
    required this.title,
    this.intro,
    required this.children,
    required this.actions,
    this.notice,
    this.link,
  });

  final String title;
  final String? intro;
  final List<Widget> children;

  /// Boutons en bas de l'écran, le principal en premier.
  final List<Widget> actions;

  /// Rappel toujours visible, juste au-dessus du bouton principal (alertes du programme proposé).
  final Widget? notice;

  /// Action secondaire en lien, sous les boutons et écartée d'eux (« Decline »).
  final Widget? link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        // Première page du parcours : son navigateur n'a rien dessous, mais l'écran de bienvenue l'est.
        leading: !Navigator.of(context).canPop() && context.canPop() ? BackButton(onPressed: context.pop) : null,
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // L'intro reste en haut ; les réglages descendent au-dessus du bouton, sous le pouce (E02-REQ-81.1).
            // Plus longs que l'écran, ils défilent comme avant.
            Expanded(
              child: LayoutBuilder(
                builder: (context, viewport) => SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: math.max(0, viewport.maxHeight - 32)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (intro case final intro?)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(intro, style: theme.textTheme.bodyLarge),
                          )
                        else
                          const SizedBox.shrink(),
                        Column(
                          key: const ValueKey('onboarding-settings'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (notice case final notice?) ...[notice, const SizedBox(height: 8)],
                  for (final (i, action) in actions.indexed) ...[if (i > 0) const SizedBox(height: 8), action],
                  // À l'écart du bouton principal, pour ne pas le toucher par erreur (E02-REQ-83.1).
                  if (link case final link?) ...[const SizedBox(height: 24), link],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Message d'erreur annoncé par le lecteur d'écran.
class OnboardingError extends StatelessWidget {
  const OnboardingError({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          liveRegion: true,
          child: Text(message, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onErrorContainer)),
        ),
      ),
    );
  }
}
