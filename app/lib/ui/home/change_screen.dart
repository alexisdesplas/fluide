// « Change » (E02-REQ-51, maquette 1.2) : écran complet, sans barre d'onglets. Les autres séances types, avec leurs
// exercices numérotés, chacune avec « Start ». « Edit », dans l'en-tête, rend les exercices touchables : un tap ouvre
// Changer d'exercice et sa confirmation (INV-1). Hors de ce mode, les lignes sont inertes (E02-REQ-76.1).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/program_overview.dart';
import '../../l10n/en.dart';
import '../../utils/result.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';
import '../core/template_list.dart';
import 'change_view_model.dart';
import 'plan_failure.dart';
import 'session_start.dart';

class ChangeScreen extends StatelessWidget {
  const ChangeScreen({super.key, required this.viewModel});
  final ChangeViewModel viewModel;

  /// « Start » et « Try again » : la même règle que sur Aujourd'hui (E04-REQ-13.1). « Ce qui change » prend la place de
  /// cet écran : son retour mène à Aujourd'hui.
  Future<void> _start(BuildContext context, String templateId) async {
    await viewModel.start.execute(templateId);
    if (!context.mounted) return;
    switch (viewModel.start.result) {
      case Ok(value: StartStep.launched):
        context.go(Routes.workout);
      case Ok(value: StartStep.showChanges):
        context.pushReplacement(Routes.sessionChanges(templateId));
      case _:
        break;
    }
  }

  /// « As planned », quand l'adaptation n'a pas pu être calculée.
  Future<void> _launchAsPlanned(BuildContext context, String templateId) async {
    await viewModel.launch.execute(templateId);
    if (viewModel.launch.completed && context.mounted) context.go(Routes.workout);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: viewModel,
    builder: (context, _) {
      final theme = Theme.of(context);
      final proposed = viewModel.proposed;
      final failed = viewModel.templates.where((t) => t.id == viewModel.failedTemplateId).firstOrNull;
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
                onLaunch: viewModel.starting || t.items.isEmpty ? null : () => _start(context, t.id),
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
                      size: roundButtonMedium,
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
        // Calcul impossible : la séance en cause est nommée, la liste en montre plusieurs.
        bottomNavigationBar: failed == null
            ? null
            : BottomActions(
                children: [
                  DisplayText(failed.name, size: 20),
                  const SizedBox(height: 8),
                  const PlanFailureTile(),
                  const SizedBox(height: 8),
                  PlanFailureActions(
                    onAsPlanned: viewModel.starting ? null : () => _launchAsPlanned(context, failed.id),
                    onTryAgain: viewModel.starting ? null : () => _start(context, failed.id),
                  ),
                ],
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
