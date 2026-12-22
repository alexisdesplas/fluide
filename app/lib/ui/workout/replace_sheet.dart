// Feuille Remplacer (maquettes 2.9 et 2.10) : la seule feuille de choix de l'écran de séance
// (E02-REQ-02.1). Deux temps : l'exercice (même mouvement avec un autre matériel, puis les autres exercices du muscle),
// puis la raison ; rien ne change avant la raison (E02-REQ-15.1). Vignettes lues dans les assets (INV-5).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/workout.dart';
import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';

/// Ouvre la feuille ; renvoie l'exercice et la raison choisis, ou null si elle est fermée sans choix.
Future<ReplaceChoice?> showReplaceSheet(BuildContext context, ReplacementChoices choices) =>
    showFluideSheet<ReplaceChoice>(context, builder: (context) => ReplaceSheet(choices: choices));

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
  Widget build(BuildContext context) => switch (_picked) {
    null => _list(context),
    final picked => _reason(context, picked),
  };

  // ——— Premier temps : l'exercice

  Widget _list(BuildContext context) {
    Widget section(String title, List<Replacement> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        DisplayText(title, size: 20, lineHeight: 24, color: Theme.of(context).colorScheme.onSurfaceVariant),
        for (final r in rows) ...[const SizedBox(height: 8), _row(context, r)],
      ],
    );
    return FluideSheet(
      key: const ValueKey('replace-list'),
      title: En.replaceExerciseTitle,
      listKey: const ValueKey('replacements'),
      actions: [FlatActionButton(label: En.waitForMachine, onPressed: () => Navigator.of(context).pop())],
      children: [
        NoteText(En.replaceSubtitle(choices.exerciseName)),
        if (choices.isEmpty) ...[
          const SizedBox(height: 16),
          Text(En.nothingElseTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          NoteText(En.nothingElseBody(choices.muscle)),
        ],
        if (choices.sameMovement.isNotEmpty) section(En.sameMovementTitle, choices.sameMovement),
        if (choices.sameMuscle.isNotEmpty) section(En.otherExercisesFor(choices.muscle), choices.sameMuscle),
      ],
    );
  }

  Widget _row(BuildContext context, Replacement r) {
    final theme = Theme.of(context), scheme = theme.colorScheme;
    final detail = [
      En.equipmentName(r.equipment),
      if (r.isFavorite)
        En.favorite
      else if (r.last case final last?)
        En.doneOn(last.date, last.sets, formatLoad(last.weightKg, r.equipment))
      else
        En.neverDone,
    ].join(' · ');
    return FluideTile(
      key: ValueKey('replacement:${r.exerciseId}'),
      color: scheme.surfaceContainerHighest,
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      onTap: () => setState(() => _picked = r),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (r.photoAssets.firstOrNull case final path?) ...[
              _Thumbnail(path: path),
              const SizedBox(width: 12),
            ] else
              const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: r.name),
                        if (r.isFavorite) ...[
                          const TextSpan(text: ' '),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: FluideIcon(FluideIcons.star, size: 16, color: scheme.primary, filled: true),
                          ),
                        ],
                      ],
                    ),
                    style: theme.textTheme.titleMedium,
                  ),
                  NoteText(detail),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FluideIcon(FluideIcons.caretRight, color: scheme.onSurfaceVariant),
          ],
        ),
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
    final scheme = Theme.of(context).colorScheme;
    Widget card(Key key, String title, String body, SwapReason reason) => FluideTile(
      key: key,
      color: scheme.surfaceContainerHighest,
      onTap: () => choose(reason),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                NoteText(body),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FluideIcon(FluideIcons.caretRight, color: scheme.onSurfaceVariant),
        ],
      ),
    );
    return FluideSheet(
      key: const ValueKey('replace-reason'),
      title: En.whyTitle,
      actions: [
        FlatActionButton(label: En.back, icon: FluideIcons.caretLeft, onPressed: () => setState(() => _picked = null)),
      ],
      children: [
        NoteText(En.whySubtitle(picked.name)),
        const SizedBox(height: 16),
        card(
          const ValueKey('reason:machine_taken'),
          En.reasonMachineTaken,
          alreadyPreferred
              ? En.reasonPreferredBody(choices.originName, choices.templateName)
              : En.reasonMachineTakenBody,
          SwapReason.machineTaken,
        ),
        const SizedBox(height: 8),
        card(
          const ValueKey('reason:preferred'),
          En.reasonPreferred,
          backToOrigin
              ? En.reasonPreferredBackBody(choices.templateName)
              : En.reasonPreferredBody(choices.originName, choices.templateName),
          SwapReason.preferred,
        ),
      ],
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
