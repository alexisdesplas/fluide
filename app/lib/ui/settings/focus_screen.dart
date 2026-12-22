// Réglages › À faire progresser (E03, story 3.3) : jusqu'à trois mouvements, chacun avec son muscle, sa séance type
// et ce qu'elle prévoit la prochaine fois ; Retirer ; « Choisir un mouvement » toujours là, qui dit, à trois, lequel
// partira (E03-REQ-16.1).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/focus.dart';
import '../../l10n/fr.dart';
import '../core/formatters.dart';
import 'focus_view_model.dart';

class FocusScreen extends StatelessWidget {
  const FocusScreen({super.key, required this.viewModel});
  final FocusViewModel viewModel;

  Future<void> _remove(BuildContext context, FocusMovement movement) async {
    await viewModel.remove.execute(movement.exerciseId);
    if (!context.mounted) return;
    final text = viewModel.remove.completed ? viewModel.confirmation : viewModel.message;
    viewModel.clearConfirmation();
    if (text == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Fr.focusTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final theme = Theme.of(context);
            if (viewModel.loading) return const Center(child: CircularProgressIndicator());
            if (viewModel.failed) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(Fr.focusLoadError, style: theme.textTheme.bodyLarge),
              );
            }
            final movements = viewModel.movements;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(Fr.focusHelp(viewModel.max), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                if (movements.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Icon(Icons.trending_up, size: 40, color: theme.colorScheme.outline),
                        const SizedBox(height: 8),
                        Text(Fr.focusEmpty, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                for (final m in movements) _FocusCard(movement: m, onRemove: () => _remove(context, m)),
                const SizedBox(height: 8),
                if (movements.isEmpty)
                  FilledButton.icon(
                    onPressed: () => context.push(Routes.focusPick),
                    icon: const Icon(Icons.add),
                    label: const Text(Fr.focusPick),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => context.push(Routes.focusPick),
                    icon: const Icon(Icons.add),
                    label: const Text(Fr.focusPick),
                  ),
                if (viewModel.leavingName case final name?)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(Fr.focusWillLeave(name), style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.movement, required this.onRemove});
  final FocusMovement movement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = movement;
    final where = m.templateName == null ? Fr.inNoTemplate : Fr.inTemplate(m.templateName!);
    final next = m.nextWeightKg == null || m.nextReps == null
        ? null
        : Fr.focusNext(formatLoadWithPulley(m.nextWeightKg!, m.equipment, m.pulleyRatio), m.nextReps!);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name, style: theme.textTheme.titleMedium),
                  Text(
                    [Fr.muscleName(m.muscle), Fr.equipmentName(m.equipment), where].join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (next != null) ...[const SizedBox(height: 8), Text(next, style: theme.textTheme.bodyLarge)],
                ],
              ),
            ),
            TextButton(
              onPressed: onRemove,
              child: Text(Fr.focusRemove, semanticsLabel: Fr.focusRemoveLabel(m.name)),
            ),
          ],
        ),
      ),
    );
  }
}
