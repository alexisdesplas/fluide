// « Change » (E02-REQ-51, maquette 1.2) : écran complet, sans barre d'onglets. Les autres séances types, avec leurs
// exercices numérotés, chacune avec « Start ». « Edit », dans l'en-tête, rend les exercices touchables : un tap ouvre
// Changer d'exercice et sa confirmation (INV-1). Hors de ce mode, les lignes sont inertes (E02-REQ-76.1).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/program_overview.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/template_list.dart';
import 'change_view_model.dart';
import 'open_started.dart';

class ChangeScreen extends StatelessWidget {
  const ChangeScreen({super.key, required this.viewModel});
  final ChangeViewModel viewModel;

  Future<void> _launch(BuildContext context, TemplateOverview template) async {
    await viewModel.launch.execute(template);
    if (context.mounted) openStarted(context, viewModel.launch.result, fromChange: true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final theme = Theme.of(context);
      final proposed = viewModel.proposed;
      final Widget content;
      if (viewModel.loading) {
        content = const Center(child: CircularProgressIndicator());
      } else {
        content = ListView(
          key: const ValueKey('change-list'),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const DisplayTitle(En.changeTitle, size: 40),
            if (proposed != null) Text(En.stillProposed(proposed.name), style: theme.textTheme.bodySmall),
            if (viewModel.editing) ...[const SizedBox(height: 4), NoteText(En.tapExerciseHint)],
            if (viewModel.failed) ...[const SizedBox(height: 12), const ErrorTile(En.homeLoadError)],
            for (final t in viewModel.templates) ...[
              const SizedBox(height: 16),
              _TemplateTile(
                template: t,
                onLaunch: viewModel.launch.running || t.items.isEmpty ? null : () => _launch(context, t),
                onItemTap: viewModel.editing ? (item) => context.push(Routes.replaceExercise(item.id!)) : null,
              ),
            ],
          ],
        );
      }
      return Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                child: Row(
                  children: [
                    RoundButton(
                      icon: FluideIcons.caretLeft,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => context.pop(),
                      size: roundButtonSmall,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(En.today, style: theme.textTheme.bodySmall)),
                    TextButton(
                      key: const ValueKey('edit'),
                      onPressed: viewModel.toggleEditing,
                      child: Text(viewModel.editing ? En.done : En.edit),
                    ),
                  ],
                ),
              ),
              // L'échec d'un lancement reste en vue, au-dessus de la liste, même défilée.
              if (viewModel.message case final message?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: ErrorTile(message, key: const ValueKey('launch-error'), onClose: viewModel.clearMessage),
                ),
              Expanded(child: content),
            ],
          ),
        ),
      );
    },
  );
}

/// Une séance type : son nom et « Start », puis ses exercices.
class _TemplateTile extends StatelessWidget {
  const _TemplateTile({required this.template, required this.onLaunch, required this.onItemTap});
  final TemplateOverview template;
  final VoidCallback? onLaunch;
  final void Function(TemplateItemOverview item)? onItemTap;

  @override
  Widget build(BuildContext context) => FluideTile(
    key: ValueKey('template:${template.id}'),
    radius: 20,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Semantics(header: true, child: DisplayText(template.name, size: 28))),
            const SizedBox(width: 8),
            FilledButton(
              key: ValueKey('start:${template.id}'),
              style: compactFilledButton,
              onPressed: onLaunch,
              child: Text(En.launch.toUpperCase(), semanticsLabel: En.launchTemplate(template.name)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ExerciseList(template: template, onItemTap: onItemTap),
      ],
    ),
  );
}
