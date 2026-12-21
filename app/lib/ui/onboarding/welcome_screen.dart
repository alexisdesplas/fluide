// Bienvenue, au premier lancement sans données : créer son programme ou reprendre ses données (E01-REQ-01.1, 01.4).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, this.onImportBackup});

  /// Import d'une sauvegarde v1 (E01 story 2, pas encore fusionnée) : le bouton n'apparaît que s'il est fourni.
  final VoidCallback? onImportBackup;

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
              Text(Fr.welcomeTitle, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 16),
              Text(Fr.welcomeBody, style: theme.textTheme.bodyLarge),
              const Spacer(),
              FilledButton(onPressed: () => context.push(Routes.onboardingWeek), child: const Text(Fr.createProgram)),
              const SizedBox(height: 24),
              Text(Fr.welcomeImportHint, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.push(Routes.pwaImportAndPick),
                child: const Text(Fr.importFromPwa),
              ),
              if (onImportBackup case final onImport?) ...[
                const SizedBox(height: 8),
                OutlinedButton(onPressed: onImport, child: const Text(Fr.importBackup)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
