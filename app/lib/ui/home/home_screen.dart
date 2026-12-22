// Accueil : séances types du programme en cours, ou état vide « Importer mes données ». « Mes données » et
// Réglages en barre.
// Un exercice se touche pour le changer (E01-REQ-13) ; « Modifier mon programme » lance une regénération (E01-REQ-14).
// Tant qu'aucun nouveau programme n'est validé, l'accueil montre celui en base. Pendant une séance, le programme
// ne se modifie pas : la séance en cours s'appuie sur ses séances types.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import '../core/template_list.dart';
import 'home_view_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.viewModel});
  final HomeViewModel viewModel;

  void _import(BuildContext context) => context.push(Routes.pwaImportAndPick);

  void _openData(BuildContext context) => context.push(Routes.data);

  Future<void> _launch(BuildContext context, String templateId) async {
    await viewModel.launch.execute(templateId);
    if (viewModel.launch.completed && context.mounted) context.go(Routes.workout);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final program = viewModel.program;
        final Widget body;
        if (viewModel.loading) {
          body = const Center(child: CircularProgressIndicator());
        } else if (viewModel.failed) {
          // Lecture en échec : les données existent peut-être, on ne propose pas l'import comme pour une app vide.
          body = Padding(
            padding: const EdgeInsets.all(24),
            child: Text(Fr.homeLoadError, style: theme.textTheme.bodyLarge),
          );
        } else if (program == null) {
          body = ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(Fr.homeEmptyTitle, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(Fr.homeEmptyBody, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 24),
              FilledButton(onPressed: () => _import(context), child: const Text(Fr.importMyData)),
            ],
          );
        } else {
          final active = viewModel.activeWorkout;
          final canLaunch = active == null && !viewModel.launch.running;
          body = ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (active != null) _ResumeCard(name: active.name, onResume: () => context.go(Routes.workout)),
              if (viewModel.message case final message?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(message, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.error)),
                ),
              Text(program.name, style: theme.textTheme.titleLarge),
              if (program.otherProgramCount > 0)
                Text(Fr.otherPrograms(program.otherProgramCount), style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              if (active == null) ...[
                OutlinedButton.icon(
                  onPressed: () => context.push(Routes.regenerateWeek),
                  icon: const Icon(Icons.tune),
                  label: const Text(Fr.editProgram),
                ),
                const SizedBox(height: 16),
                Text(Fr.tapExerciseHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
              ],
              for (final t in program.templates)
                TemplateCard(
                  template: t,
                  onLaunch: canLaunch && t.items.isNotEmpty ? () => _launch(context, t.id) : null,
                  showLaunch: true,
                  onItemTap: active == null ? (item) => context.push(Routes.replaceExercise(item.id!)) : null,
                ),
            ],
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text(Fr.homeTitle),
            actions: [
              // Toujours là, même app vide, lecture en échec ou séance en cours : l'export peut encore sauver les
              // données. L'import, lui, est fermé pendant une séance, dans Mes données (il remplacerait tout).
              IconButton(
                tooltip: Fr.myData,
                icon: const Icon(Icons.import_export),
                onPressed: () => _openData(context),
              ),
              IconButton(
                tooltip: Fr.settingsTitle,
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => context.push(Routes.settings),
              ),
            ],
          ),
          body: SafeArea(child: body),
        );
      },
    );
  }
}

/// Séance en cours : un tap la reprend là où elle en était (INV-3).
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.name, required this.onResume});
  final String name;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Fr.workoutInProgress, style: theme.textTheme.labelLarge),
                  Text(name, style: theme.textTheme.titleMedium),
                ],
              ),
            ),
            FilledButton(onPressed: onResume, child: const Text(Fr.resume)),
          ],
        ),
      ),
    );
  }
}
