// Mode « compléter » de l'import PWA (AD-20, E06-REQ-73, parcours 23) : l'aperçu avec le choix compléter ou remplacer,
// et le bilan. Le choix se fait sur l'écran d'aperçu : c'est une saisie, l'aperçu est déjà un écran dédié.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../data/models/import_completion.dart';
import '../../l10n/en.dart';
import '../../pwa_import/import_issue.dart';
import '../core/fluide_components.dart';
import '../core/fluide_theme.dart';
import 'pwa_import_view_model.dart';

/// Aperçu d'un export de la PWA sur une app qui a déjà des données (maquettes 23.1, 23.4, 23.5, 23.6, 23.8).
class CompletionPreviewView extends StatelessWidget {
  const CompletionPreviewView({super.key, required this.viewModel, required this.onReplace, this.error});
  final PwaImportViewModel viewModel;

  /// « Replace everything… » : la confirmation existante d'E01 (E06-REQ-73.9).
  final VoidCallback onReplace;

  /// Message d'erreur à montrer en tête, s'il y en a un.
  final Widget? error;

  @override
  Widget build(BuildContext context) {
    final completion = viewModel.completion!;
    final vm = viewModel;
    final children = <Widget>[?error, FileCard(viewModel: vm), const SizedBox(height: 16)];

    if (!completion.isUnavailable && completion.isNothingToAdd && vm.choice == ImportChoice.complete) {
      // 23.5 : le fichier est rejoué, rien à compléter (E06-REQ-73.10).
      final file = vm.pwaFile!.pwa.completion;
      children.addAll([
        _StatusTile(
          icon: Icons.check,
          title: En.alreadyCompleteTitle,
          body: En.alreadyCompleteBody(
            completion.fileSessions,
            [for (final b in file.blocks) ?_day(b.deloadWeek)],
            [for (final b in file.blocks) ?_day(b.startWeek)],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => _leave(context), child: const Text(En.done)),
        const SizedBox(height: 8),
        // Remplacer passe par le choix « Replace everything » et ses rejets (INV-4, E01-REQ-17.4).
        OutlinedButton(onPressed: () => vm.choose(ImportChoice.replace), child: const Text(En.replaceInsteadButton)),
        const SizedBox(height: 8),
        TextButton(onPressed: vm.pickFile.execute, child: const Text(En.chooseAnotherFile)),
      ]);
      return ListView(padding: const EdgeInsets.all(16), children: children);
    }

    final accents = FluideAccents.of(context);
    final theme = Theme.of(context);
    children.addAll([
      if (completion.isUnavailable)
        _Banner(
          icon: Icons.info_outline,
          color: accents.effort,
          background: accents.effortSoft,
          title: En.noneInFluideTitle,
          body: En.noneInFluideBody,
        )
      else
        _Banner(
          icon: Icons.info_outline,
          color: theme.colorScheme.primary,
          background: accents.selectionSoft,
          body: En.alreadyHasWorkouts(completion.foundSessions, completion.fileSessions),
        ),
      const SizedBox(height: 24),
      _SectionTitle(En.whatShouldFluideDo),
      ChoiceCard(
        title: En.completeOption,
        body: completion.isUnavailable ? En.completeUnavailableBody : En.completeOptionBody,
        tag: completion.isUnavailable ? En.unavailable : En.recommended,
        selected: vm.choice == ImportChoice.complete,
        onTap: completion.isUnavailable ? null : () => vm.choose(ImportChoice.complete),
      ),
      const SizedBox(height: 12),
      ChoiceCard(
        title: En.replaceOption,
        body: completion.isUnavailable ? En.replaceOptionBodyOther : En.replaceOptionBody,
        selected: vm.choice == ImportChoice.replace,
        onTap: () => vm.choose(ImportChoice.replace),
      ),
      const SizedBox(height: 24),
    ]);

    if (vm.choice == ImportChoice.complete) {
      final cantBeAdded = [
        for (final at in completion.missingSessions) En.workoutNotInFluide(at),
        for (final issue in vm.issues)
          if (issue.kind != ImportIssueKind.notImported) En.issue(issue),
      ];
      final notImported = [
        for (final issue in vm.issues)
          if (issue.kind == ImportIssueKind.notImported) En.issue(issue),
      ];
      children.addAll([
        _SectionTitle(En.whatWillBeAdded),
        AddedList(completion: completion),
        const SizedBox(height: 24),
        _SectionTitle(En.whatStays),
        FluideTile(
          child: Column(
            children: [
              _Check(En.staysWorkouts(completion.foundSessions)),
              const _Check(En.staysLoggedSince),
              if (completion.currentBlockStart case final start?) _Check(En.staysCurrentBlock(start)),
              const _Check(En.staysProgram),
            ],
          ),
        ),
        if (cantBeAdded.isNotEmpty) ...[
          const SizedBox(height: 24),
          _SectionTitle(En.cantBeAdded, count: cantBeAdded.length),
          Text(En.cantBeAddedNote, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          _Bullets(cantBeAdded),
        ],
        if (notImported.isNotEmpty) ...[
          const SizedBox(height: 24),
          _SectionTitle(En.issuesTitle),
          _Bullets(notImported),
        ],
        const SizedBox(height: 24),
        // Le bouton vient après ce qui ne sera pas ajouté (INV-4).
        FilledButton(onPressed: vm.completeImport.execute, child: const Text(En.completeButton)),
      ]);
    } else {
      final issues = vm.issues;
      children.addAll([
        // Ce que le remplacement ne reprendra pas, avant le bouton (INV-4, E01-REQ-17.4).
        _SectionTitle(En.issuesTitle),
        if (issues.isEmpty)
          Text(En.noIssues, style: theme.textTheme.bodyMedium)
        else
          _Bullets([for (final i in issues) En.issue(i)]),
        const SizedBox(height: 24),
        _Banner(
          icon: Icons.info_outline,
          color: accents.effort,
          background: accents.effortSoft,
          body: En.replaceConfirmNote,
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: onReplace, child: const Text(En.replaceEverythingButton)),
      ]);
    }
    children.addAll([
      const SizedBox(height: 8),
      TextButton(onPressed: vm.pickFile.execute, child: const Text(En.chooseAnotherFile)),
    ]);
    return ListView(padding: const EdgeInsets.all(16), children: children);
  }
}

DateTime? _day(String? key) => key == null ? null : DateTime.parse(key);

void _leave(BuildContext context) => context.canPop() ? context.pop() : context.go(Routes.home);

/// Le fichier choisi : son nom, puis « PWA export · 10 workouts, Nov 15 – Dec 20 ».
class FileCard extends StatelessWidget {
  const FileCard({super.key, required this.viewModel});
  final PwaImportViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sessions = viewModel.pwaSessions;
    return FluideTile(
      child: Row(
        children: [
          const ExcludeSemantics(child: Icon(Icons.layers_outlined, size: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (viewModel.fileName case final name?) Text(name, style: theme.textTheme.titleSmall),
                if (sessions != null)
                  Text(
                    En.pwaFileSummary(sessions.count, sessions.first, sessions.last),
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une option du choix, comme un bouton radio : tout le cadre se touche ; [onTap] null, elle est indisponible.
class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
    this.tag,
  });
  final String title;
  final String body;
  final String? tag;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accents = FluideAccents.of(context);
    final enabled = onTap != null;
    final muted = enabled ? null : accents.textMuted;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: enabled,
      button: true,
      child: Material(
        color: selected ? accents.selectionSoft : theme.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: selected ? theme.colorScheme.primary : muted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(title, style: theme.textTheme.titleSmall?.copyWith(color: muted)),
                          if (tag case final tag?) _Tag(tag, isPositive: enabled),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(body, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {required this.isPositive});
  final String text;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isPositive ? accents.doneSoft : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: isPositive ? accents.done : accents.textMuted),
        ),
      ),
    );
  }
}

/// Ce qui est ajouté, une ligne par élément (E06-REQ-73.6) : deloads, blocs passés, semaines hors bloc, semaines
/// remesurées, mouvements choisis.
class AddedList extends StatelessWidget {
  const AddedList({super.key, required this.completion});
  final ImportCompletion completion;

  @override
  Widget build(BuildContext context) {
    final c = completion;
    final theme = Theme.of(context);
    final accents = FluideAccents.of(context);
    final blue = (theme.colorScheme.primary, accents.selectionSoft);
    final lines = <Widget>[
      for (final monday in c.deloadWeeks)
        _AddedLine(
          icon: Icons.event,
          colors: (theme.colorScheme.tertiary, theme.colorScheme.tertiaryContainer),
          title: En.deloadWeekAdded(monday),
          body: En.deloadWeekAddedBody,
        ),
      for (final block in c.addedBlocks)
        _AddedLine(
          icon: Icons.layers,
          colors: (accents.block, accents.blockSoft),
          title: En.pastBlockAdded(block.start, block.end),
          body: En.pastBlockAddedBody(block.trainingWeeks),
        ),
      for (final monday in c.weeksOutsideBlock)
        _AddedLine(
          icon: Icons.place_outlined,
          colors: blue,
          title: En.weekOutsideBlock(monday),
          body: En.weekOutsideBlockBody,
        ),
      if (c.remeasuredWeeks > 0)
        _AddedLine(
          icon: Icons.show_chart,
          colors: blue,
          title: En.weeksRemeasured(c.remeasuredWeeks),
          body: En.weeksRemeasuredBody,
        ),
      _AddedLine(
        icon: Icons.trending_up,
        colors: (accents.late, accents.lateSoft),
        title: c.fileFocus == 0 ? En.focusNoneInFile : En.focusInFile(c.fileFocus),
        body: c.fileFocus == 0
            ? En.focusNoneInFileBody
            : c.addedFocus > 0
            ? En.focusAddedBody
            : En.focusKeptBody(c.keptFocus),
      ),
    ];
    return FluideTile(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(children: lines),
    );
  }
}

class _AddedLine extends StatelessWidget {
  const _AddedLine({required this.icon, required this.colors, required this.title, required this.body});
  final IconData icon;
  final (Color, Color) colors;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 16,
                backgroundColor: colors.$2,
                child: Icon(icon, size: 16, color: colors.$1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  Text(body, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.count});
  final String text;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(text, style: theme.textTheme.titleLarge)),
          ),
          if (count case final count?)
            Text('$count', style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.color, required this.background, required this.body, this.title});
  final IconData icon;
  final Color color;
  final Color background;
  final String? title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FluideTile(
      color: background,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 20, color: color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title case final title?) Text(title, style: theme.textTheme.titleSmall),
                Text(body, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accents = FluideAccents.of(context);
    return Semantics(
      liveRegion: true,
      child: FluideTile(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: accents.doneSoft,
                    child: Icon(icon, size: 18, color: accents.done),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
              ],
            ),
            const SizedBox(height: 8),
            Text(body, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        ExcludeSemantics(child: Icon(Icons.check, size: 18, color: FluideAccents.of(context).done)),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    ),
  );
}

class _Bullets extends StatelessWidget {
  const _Bullets(this.lines);
  final List<String> lines;

  @override
  Widget build(BuildContext context) => FluideTile(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('• $line', style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    ),
  );
}

/// Bilan du mode « compléter » (maquettes 23.2, 23.3, E06-REQ-73.6).
class CompletionResultView extends StatelessWidget {
  const CompletionResultView({super.key, required this.viewModel});
  final PwaImportViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final c = viewModel.completed!;
    final theme = Theme.of(context);
    final accents = FluideAccents.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Semantics(
          liveRegion: true,
          child: Text(En.completedFrom(viewModel.fileName), style: theme.textTheme.bodyMedium),
        ),
        const SizedBox(height: 16),
        FluideTile(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(En.workoutsInFile, style: theme.textTheme.bodySmall),
              const SizedBox(height: 8),
              MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    DisplayText('${c.foundSessions}', size: 40),
                    const SizedBox(width: 8),
                    Text(En.foundOf(c.fileSessions), style: theme.textTheme.titleSmall),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (c.missingSessions.isNotEmpty) ...[
                    ExcludeSemantics(child: Icon(Icons.close, size: 18, color: accents.textMuted)),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: Text(En.notFound(c.missingSessions), style: theme.textTheme.bodySmall)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const _SectionTitle(En.whatWasAdded),
        AddedList(completion: c),
        const SizedBox(height: 24),
        FilledButton(onPressed: () => context.go(Routes.progress), child: const Text(En.seeProgress)),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => context.go(Routes.home), child: const Text(En.done)),
      ],
    );
  }
}
