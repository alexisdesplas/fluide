// Écrans de l'import (sauvegarde v1 ou export PWA) : aperçu (ce qui sera repris, ce qui ne le sera pas),
// confirmation, résultat. Un fichier refusé affiche sa raison avant toute autre action (E01-REQ-23.3).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../../pwa_import/import_issue.dart';
import '../../utils/features.dart';
import '../core/template_list.dart';
import 'import_completion_views.dart';
import 'pwa_import_view_model.dart';

class PwaImportScreen extends StatefulWidget {
  const PwaImportScreen({super.key, required this.viewModel, this.openPickerOnStart = false});

  final PwaImportViewModel viewModel;

  /// Arrivée depuis « Importer mes données » ou « Importer un fichier » : le sélecteur s'ouvre tout de suite
  /// (E01-REQ-16.1).
  final bool openPickerOnStart;

  @override
  State<PwaImportScreen> createState() => _PwaImportScreenState();
}

class _PwaImportScreenState extends State<PwaImportScreen> {
  PwaImportViewModel get vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    if (widget.openPickerOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => vm.pickFile.execute());
    }
  }

  Future<void> _onImport() async {
    if (vm.hasExistingData) {
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (_) => const ReplaceDataSheet(),
      );
      if (confirmed != true) return; // Annuler : rien ne change (E01-REQ-18.2).
    }
    await vm.confirmImport.execute();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([vm, vm.pickFile, vm.confirmImport, vm.completeImport]),
      builder: (context, _) {
        final Widget body;
        if (vm.imported) {
          body = ImportResultView(viewModel: vm);
        } else if (vm.completed != null) {
          body = CompletionResultView(viewModel: vm);
        } else if (vm.pickFile.running) {
          body = const _Busy(label: En.reading);
        } else if (vm.confirmImport.running) {
          body = const _Busy(label: En.importing);
        } else if (vm.completeImport.running) {
          body = const _Busy(label: En.completing);
        } else if (vm.preview != null && vm.completion != null) {
          // Un export de la PWA que l'app a déjà : compléter ou remplacer (E06-REQ-73.8).
          body = CompletionPreviewView(
            viewModel: vm,
            onReplace: _onImport,
            error: switch (vm.error) {
              final error? => _ErrorMessage(error: error),
              null => null,
            },
          );
        } else if (vm.preview != null) {
          body = _PreviewView(viewModel: vm, onImport: _onImport);
        } else {
          body = _IntroView(viewModel: vm);
        }
        final title = vm.imported
            ? En.resultTitle
            : vm.completed != null
            ? En.dataCompletedTitle
            : En.importTitle;
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: SafeArea(child: body),
        );
      },
    );
  }
}

class _Busy extends StatelessWidget {
  const _Busy({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [const CircularProgressIndicator(), const SizedBox(height: 16), Text(label)],
    ),
  );
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.error});
  final PwaImportError error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, body) = switch (error) {
      PwaImportError.unreadableFile => (En.unreadableFileTitle, En.unreadableFileBody),
      PwaImportError.notFluideFile => (En.notFluideFileTitle, En.notFluideFileBody),
      PwaImportError.newerBackup => (En.newerBackupTitle, En.newerBackupBody),
      PwaImportError.pickerFailed => (null, En.pickerError),
      PwaImportError.writeFailed => (null, En.writeError),
    };
    return Card(
      color: theme.colorScheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null)
                Text(title, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onErrorContainer)),
              Text(body, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onErrorContainer)),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({required this.viewModel});
  final PwaImportViewModel viewModel;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      if (viewModel.error case final error?) _ErrorMessage(error: error),
      Text(En.importIntro, style: Theme.of(context).textTheme.bodyLarge),
      const SizedBox(height: 24),
      FilledButton(onPressed: viewModel.pickFile.execute, child: const Text(En.chooseFile)),
    ],
  );
}

class _PreviewView extends StatelessWidget {
  const _PreviewView({required this.viewModel, required this.onImport});
  final PwaImportViewModel viewModel;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = viewModel.summary!;
    final week = summary.week;
    final counts = [
      if (week != null) En.week(week.sessionsPerWeek, week.minutesPerSession),
      En.countMuscles(summary.muscles),
      En.countPrograms(summary.programs),
      En.countTemplates(summary.templates),
      En.countTemplateItems(summary.templateItems),
      En.countSessions(summary.sessions),
      En.countSets(summary.sets),
      // Lieux éteints : repris et gardés en base, mais pas montrés (E05-REQ-26, INV-6).
      if (placesEnabled) En.countPlaces(summary.places),
      En.countExerciseSettings(summary.exerciseSettings),
      if (summary.circuits > 0) En.countCircuits(summary.circuits),
    ];
    final issues = viewModel.issues;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (viewModel.error case final error?) _ErrorMessage(error: error),
        Text(En.previewTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final line in counts) _Line(icon: Icons.check, text: line),
        const SizedBox(height: 24),
        Text(En.issuesTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (issues.isEmpty) Text(En.noIssues, style: theme.textTheme.bodyMedium),
        for (final issue in issues)
          _Line(icon: issue.kind == ImportIssueKind.notImported ? Icons.remove : Icons.close, text: En.issue(issue)),
        const SizedBox(height: 24),
        // Le bouton vient après la liste des rejets (E01-REQ-17.4).
        FilledButton(onPressed: onImport, child: const Text(En.importButton)),
        const SizedBox(height: 8),
        TextButton(onPressed: viewModel.pickFile.execute, child: const Text(En.chooseAnotherFile)),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 20)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    ),
  );
}

/// Feuille de confirmation quand l'app a déjà des données (INV-1, E01-REQ-18.1). Renvoie true pour remplacer.
class ReplaceDataSheet extends StatelessWidget {
  const ReplaceDataSheet({super.key});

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
            Text(En.replaceTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(En.replaceBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(En.replace),
            ),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => Navigator.of(context).pop(false), child: const Text(En.cancel)),
          ],
        ),
      ),
    );
  }
}

/// Résultat : les séances types reprises, avec la charge de référence de chaque exercice (E01-REQ-16.10).
class ImportResultView extends StatelessWidget {
  const ImportResultView({super.key, required this.viewModel});
  final PwaImportViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final program = viewModel.result;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (program == null || program.templates.isEmpty)
          Text(En.resultNoProgram, style: theme.textTheme.bodyLarge)
        else ...[
          Text(program.name, style: theme.textTheme.titleLarge),
          if (program.otherProgramCount > 0)
            Text(En.otherPrograms(program.otherProgramCount), style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Text(En.resultBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          for (final t in program.templates) TemplateCard(template: t),
        ],
        const SizedBox(height: 8),
        FilledButton(onPressed: () => context.go('/'), child: const Text(En.done)),
      ],
    );
  }
}
