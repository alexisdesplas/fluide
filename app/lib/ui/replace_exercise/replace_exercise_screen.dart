// Écran dédié au choix du remplaçant (E01-REQ-13.1), puis feuille de confirmation (13.2) : « Annuler » ne change
// rien (13.3), « Confirmer » remplace l'exercice en gardant ses séries et ses reps (13.4) et ramène à l'accueil.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/catalogue/catalogue.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';
import '../onboarding/onboarding_scaffold.dart';
import 'replace_exercise_view_model.dart';

class ReplaceExerciseScreen extends StatelessWidget {
  const ReplaceExerciseScreen({super.key, required this.viewModel});
  final ReplaceExerciseViewModel viewModel;

  Future<void> _choose(BuildContext context, CatalogueExercise replacement) async {
    final item = viewModel.item!;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (_) => _ConfirmSheet(
        body: En.replaceConfirmBody(
          item.name,
          replacement.name,
          viewModel.templateName ?? '',
          formatPrescription(item),
          loaded: replacement.equipment != Equipment.bodyweight,
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await viewModel.replace.execute(replacement.id);
    if (viewModel.replace.completed && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.replace]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final current = viewModel.current;
        final Widget body;
        if (viewModel.load.error) {
          body = const Padding(
            padding: EdgeInsets.all(16),
            child: OnboardingError(message: En.replaceExerciseLoadError),
          );
        } else if (current == null) {
          body = const Center(child: CircularProgressIndicator());
        } else {
          final candidates = viewModel.candidates;
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (viewModel.replace.error) const OnboardingError(message: En.replaceExerciseError),
                    Text(En.replaceExerciseIntro(current.name, current.muscle), style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 16),
                    TextField(
                      onChanged: viewModel.setQuery,
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        labelText: En.searchCatalogue,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: candidates.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          viewModel.query.trim().isEmpty ? En.noOtherSameMuscle : En.noCatalogueMatch,
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.builder(
                        itemCount: candidates.length,
                        itemBuilder: (context, i) {
                          final e = candidates[i];
                          return ListTile(
                            title: Text(e.name),
                            subtitle: Text(En.exerciseDetail(e.muscle, e.equipment)),
                            enabled: !viewModel.replace.running,
                            onTap: () => _choose(context, e),
                          );
                        },
                      ),
              ),
            ],
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text(En.changeExerciseTitle)),
          body: SafeArea(child: body),
        );
      },
    );
  }
}

/// Confirmation du remplacement : renvoie true pour « Confirmer », false ou null sinon.
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.body});
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(En.replaceConfirmTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(body, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text(En.confirm)),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: const Text(En.cancel)),
          ],
        ),
      ),
    );
  }
}
