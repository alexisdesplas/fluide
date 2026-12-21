// Mise en page commune des écrans de la mise en route : titre, texte d'intro, contenu, bouton principal en bas.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({super.key, required this.title, this.intro, required this.children, required this.actions});

  final String title;
  final String? intro;
  final List<Widget> children;

  /// Boutons en bas de l'écran, le principal en premier.
  final List<Widget> actions;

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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (intro case final intro?) ...[
                    Text(intro, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 16),
                  ],
                  ...children,
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, action) in actions.indexed) ...[if (i > 0) const SizedBox(height: 8), action],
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
