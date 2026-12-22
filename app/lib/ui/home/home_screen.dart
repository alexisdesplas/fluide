// Accueil : séances types du programme en cours, ou état vide « Importer mes données ». « Mes données » et
// Réglages en barre.
// Un exercice se touche pour le changer (E01-REQ-13) ; « Modifier mon programme » lance une regénération (E01-REQ-14).
// La séance type qui comble le plus de retard vient en tête des séances, avec sa raison ; les autres se lancent dessous
// (E04). L'en-tête du programme reste au-dessus : la liste d'une séance Full body le repousserait loin sous l'écran.
// Tant qu'aucun nouveau programme n'est validé, l'accueil montre celui en base. Pendant une séance, le programme
// ne se modifie pas : la séance en cours s'appuie sur ses séances types.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/program_overview.dart';
import '../../l10n/en.dart';
import '../core/template_list.dart';
import 'home_view_model.dart';
import 'late_reasons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.viewModel});
  final HomeViewModel viewModel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HomeViewModel get viewModel => widget.viewModel;

  // L'app reste ouverte d'un jour à l'autre : au retour, la séance du jour est relue à la bonne date.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => viewModel.refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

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
            child: Text(En.homeLoadError, style: theme.textTheme.bodyLarge),
          );
        } else if (program == null) {
          body = ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(En.homeEmptyTitle, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(En.homeEmptyBody, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 24),
              FilledButton(onPressed: () => _import(context), child: const Text(En.importMyData)),
            ],
          );
        } else {
          final active = viewModel.activeWorkout;
          final canLaunch = active == null && !viewModel.launch.running;
          final proposed = viewModel.proposedTemplate;
          final others = viewModel.otherTemplates;
          final explain = proposed != null && viewModel.lateMuscles.isNotEmpty && viewModel.showExplanation;
          if (explain && (ModalRoute.isCurrentOf(context) ?? false)) {
            WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.explanationShown());
          }
          TemplateCard card(TemplateOverview t, {({String overline, Widget reason})? highlight}) => TemplateCard(
            template: t,
            highlight: highlight,
            onLaunch: canLaunch && t.items.isNotEmpty ? () => _launch(context, t.id) : null,
            showLaunch: true,
            onItemTap: active == null ? (item) => context.push(Routes.replaceExercise(item.id!)) : null,
          );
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
                Text(En.otherPrograms(program.otherProgramCount), style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              if (active == null) ...[
                OutlinedButton.icon(
                  onPressed: () => context.push(Routes.regenerateWeek),
                  icon: const Icon(Icons.tune),
                  label: const Text(En.editProgram),
                ),
                const SizedBox(height: 16),
                Text(En.tapExerciseHint, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
              ],
              if (proposed != null)
                card(
                  proposed,
                  highlight: (
                    overline: viewModel.isDoneToday ? En.nextSession : En.todaySession,
                    reason: LateReasons(lateMuscles: viewModel.lateMuscles, explain: explain),
                  ),
                ),
              if (proposed != null && others.isNotEmpty) ...[
                Text(En.otherSessions, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
              ],
              for (final t in others) card(t),
            ],
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text(En.homeTitle),
            actions: [
              // Toujours là, même app vide, lecture en échec ou séance en cours : l'export peut encore sauver les
              // données. L'import, lui, est fermé pendant une séance, dans Mes données (il remplacerait tout).
              IconButton(
                tooltip: En.myData,
                icon: const Icon(Icons.import_export),
                onPressed: () => _openData(context),
              ),
              IconButton(
                tooltip: En.settingsTitle,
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
                  Text(En.workoutInProgress, style: theme.textTheme.labelLarge),
                  Text(name, style: theme.textTheme.titleMedium),
                ],
              ),
            ),
            FilledButton(onPressed: onResume, child: const Text(En.resume)),
          ],
        ),
      ),
    );
  }
}
