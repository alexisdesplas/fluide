// Bienvenue, au premier lancement sans données : créer son programme ou reprendre ses données (E01-REQ-01.1, 01.4).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/en.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Text(En.welcomeTitle, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 16),
              Text(En.welcomeBody, style: theme.textTheme.bodyLarge),
              const Spacer(),
              FilledButton(onPressed: () => context.push(Routes.onboardingWeek), child: const Text(En.createProgram)),
              const SizedBox(height: 24),
              Text(En.welcomeImportHint, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              // Une sauvegarde Fluide ou l'export de la PWA : l'écran d'import reconnaît les deux (E01-REQ-01.4).
              OutlinedButton(
                onPressed: () => context.push(Routes.pwaImportAndPick),
                child: const Text(En.importMyData),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
