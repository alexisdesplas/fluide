// Accueil : séances types du programme en cours, ou état vide « Importer depuis la PWA ».
// Un exercice se touche pour le changer (E01-REQ-13) ; « Modifier mon programme » lance une regénération (E01-REQ-14).
// Tant qu'aucun nouveau programme n'est validé, l'accueil montre celui en base.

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
              FilledButton(onPressed: () => _import(context), child: const Text(Fr.importFromPwa)),
            ],
          );
        } else {
          body = ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(program.name, style: theme.textTheme.titleLarge),
              if (program.otherProgramCount > 0)
                Text(Fr.otherPrograms(program.otherProgramCount), style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => context.push(Routes.regenerateWeek),
                icon: const Icon(Icons.tune),
                label: const Text(Fr.editProgram),
              ),
              const SizedBox(height: 16),
              Text(Fr.tapExerciseHint, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              for (final t in program.templates)
                TemplateCard(template: t, onItemTap: (item) => context.push(Routes.replaceExercise(item.id!))),
            ],
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text(Fr.homeTitle),
            actions: [
              if (program != null)
                IconButton(
                  tooltip: Fr.importFromPwa,
                  icon: const Icon(Icons.file_download_outlined),
                  onPressed: () => _import(context),
                ),
            ],
          ),
          body: SafeArea(child: body),
        );
      },
    );
  }
}
