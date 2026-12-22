// Feuille Remplacer (maquette A‴ 393:36125, vide 393:36259) : la seule feuille de choix de l'écran de séance
// (E02-REQ-02.1). Deux temps : l'exercice (même mouvement avec un autre matériel, puis les autres exercices du muscle),
// puis la raison ; rien ne change avant la raison (E02-REQ-15.1). Vignettes lues dans les assets (INV-5).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';

/// Ouvre la feuille ; renvoie l'exercice et la raison choisis, ou null si elle est fermée sans choix.
Future<ReplaceChoice?> showReplaceSheet(BuildContext context, ReplacementChoices choices) =>
    showModalBottomSheet<ReplaceChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ReplaceSheet(choices: choices),
    );

class ReplaceSheet extends StatefulWidget {
  const ReplaceSheet({super.key, required this.choices});
  final ReplacementChoices choices;

  @override
  State<ReplaceSheet> createState() => _ReplaceSheetState();
}

class _ReplaceSheetState extends State<ReplaceSheet> {
  /// L'exercice touché : la feuille demande alors pourquoi.
  Replacement? _picked;

  ReplacementChoices get choices => widget.choices;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height * 0.85),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: switch (_picked) {
          null => _list(context),
          final picked => _reason(context, picked),
        },
      ),
    );
  }

  Widget _header(BuildContext context, String title, String subtitle) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        Text(subtitle, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 16),
      ],
    );
  }

  // ——— Premier temps : l'exercice

  Widget _list(BuildContext context) {
    final theme = Theme.of(context);
    final wait = TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text(En.waitForMachine));
    if (choices.isEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, En.replaceExerciseTitle, En.replaceSubtitle(choices.exerciseName)),
          Text(En.nothingElseTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(En.nothingElseBody(choices.muscle), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 24),
          wait,
        ],
      );
    }
    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(title, style: theme.textTheme.titleSmall),
    );
    final rows = <Widget>[
      if (choices.sameMovement.isNotEmpty) ...[
        section(En.sameMovementTitle),
        for (final r in choices.sameMovement) _row(context, r),
      ],
      if (choices.sameMuscle.isNotEmpty) ...[
        section(En.otherExercisesFor(choices.muscle)),
        for (final r in choices.sameMuscle) _row(context, r),
      ],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context, En.replaceExerciseTitle, En.replaceSubtitle(choices.exerciseName)),
        Flexible(
          child: ListView(key: const ValueKey('replacements'), shrinkWrap: true, children: rows),
        ),
        const SizedBox(height: 8),
        wait,
      ],
    );
  }

  Widget _row(BuildContext context, Replacement r) {
    final theme = Theme.of(context);
    final detail = [
      En.equipmentName(r.equipment),
      if (r.isFavorite)
        En.favorite
      else if (r.last case final last?)
        En.doneOn(last.date, last.sets, formatLoad(last.weightKg, r.equipment))
      else
        En.neverDone,
    ].join(' · ');
    return Card(
      key: ValueKey('replacement:${r.exerciseId}'),
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 64,
        leading: r.photoAssets.isEmpty ? null : _Thumbnail(path: r.photoAssets.first),
        title: Text.rich(
          TextSpan(
            children: [
              if (r.isFavorite) ...[
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(Icons.star, size: 16, color: theme.colorScheme.primary, semanticLabel: En.favorite),
                ),
                const TextSpan(text: ' '),
              ],
              TextSpan(text: r.name),
            ],
          ),
        ),
        subtitle: Text(detail),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => setState(() => _picked = r),
      ),
    );
  }

  // ——— Second temps : la raison (E02-REQ-15)

  Widget _reason(BuildContext context, Replacement picked) {
    final backToOrigin = picked.exerciseId == choices.originExerciseId;
    // Déjà préféré : il est gardé quelle que soit la raison (E08-REQ-03.2).
    final alreadyPreferred = picked.exerciseId == choices.preferredExerciseId;
    void choose(SwapReason reason) => Navigator.of(context).pop(
      ReplaceChoice(exerciseId: picked.exerciseId, name: picked.name, reason: reason, originName: choices.originName),
    );
    Widget card(Key key, String title, String body, SwapReason reason) => Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        minTileHeight: 64,
        title: Text(title),
        subtitle: Text(body),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => choose(reason),
      ),
    );
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, En.whyTitle, En.whySubtitle(picked.name)),
          card(
            const ValueKey('reason:machine_taken'),
            En.reasonMachineTaken,
            alreadyPreferred
                ? En.reasonPreferredBody(choices.originName, choices.templateName)
                : En.reasonMachineTakenBody,
            SwapReason.machineTaken,
          ),
          card(
            const ValueKey('reason:preferred'),
            En.reasonPreferred,
            backToOrigin
                ? En.reasonPreferredBackBody(choices.templateName)
                : En.reasonPreferredBody(choices.originName, choices.templateName),
            SwapReason.preferred,
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: () => setState(() => _picked = null), child: const Text(En.back)),
        ],
      ),
    );
  }
}

/// Première photo du mouvement, lue dans les assets ; pas de cadre sans photo (E02-REQ-28).
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      width: 64,
      height: 48,
      child: Image(
        key: ValueKey('thumb:$path'),
        image: ExactAssetImage(path),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    ),
  );
}
