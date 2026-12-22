// Réglages › À faire progresser › Choisir un mouvement (E03, story 3.3) : écran dédié, recherche sans accents ni
// casse, le catalogue par muscle puis par rang, notes « déjà choisi » et « au programme ». Un tap choisit, revient
// et dit où le mouvement est passé (E03-REQ-19.2) ; aucune question.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import 'focus_view_model.dart';

class FocusPickScreen extends StatelessWidget {
  const FocusPickScreen({super.key, required this.viewModel});
  final FocusViewModel viewModel;

  Future<void> _pick(BuildContext context, String exerciseId) async {
    await viewModel.choose.execute(exerciseId);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (viewModel.choose.completed) {
      final text = viewModel.confirmation;
      viewModel.clearConfirmation();
      if (text != null) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text)));
      }
      context.pop();
    } else if (viewModel.message case final text?) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(En.focusPick)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final theme = Theme.of(context);
            final groups = viewModel.candidates;
            final busy = viewModel.choose.running;
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  sliver: SliverList.list(
                    children: [
                      Text(En.focusPickSubtitle, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: const InputDecoration(
                          hintText: En.searchExercise,
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.search,
                        // Des noms d'exercices : la correction automatique change « curl » en « ciel ».
                        autocorrect: false,
                        enableSuggestions: false,
                        onChanged: viewModel.search,
                      ),
                      if (groups.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(En.noExerciseFound, style: theme.textTheme.bodyLarge),
                        ),
                    ],
                  ),
                ),
                for (final group in groups) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    sliver: SliverToBoxAdapter(
                      child: Text(En.muscleName(group.muscle), style: theme.textTheme.titleSmall),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: group.candidates.length,
                    itemBuilder: (context, i) {
                      final c = group.candidates[i];
                      final notes = [
                        En.equipmentName(c.exercise.equipment),
                        if (c.isChosen) En.alreadyChosen,
                        if (c.isInProgram) En.inProgram,
                      ].join(' · ');
                      return ListTile(
                        title: Text(c.exercise.name),
                        subtitle: Text(notes),
                        trailing: Icon(c.isChosen ? Icons.check : Icons.add),
                        enabled: !busy,
                        onTap: () => _pick(context, c.exercise.id),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
