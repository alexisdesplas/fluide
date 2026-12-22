// Séances types avec la charge de référence de chaque exercice (accueil et résultat de l'import).
// Sur l'accueil, un exercice du catalogue se touche pour le changer (E01-REQ-13.1).

import 'package:material_ui/material_ui.dart';

import '../../data/models/program_overview.dart';
import '../../l10n/en.dart';
import 'fluide_theme.dart';
import 'formatters.dart';

class TemplateCard extends StatelessWidget {
  const TemplateCard({
    super.key,
    required this.template,
    this.onLaunch,
    this.showLaunch = false,
    this.onItemTap,
    this.highlight,
  });
  final TemplateOverview template;

  /// Séance mise en avant : son titre au-dessus du nom, sa raison, puis le bouton principal.
  final ({String overline, Widget reason})? highlight;

  /// Lance la séance (E02-REQ-01) ; null : bouton inactif (séance déjà en cours).
  final VoidCallback? onLaunch;

  /// Montre le bouton Lancer (accueil) ; pas dans le résultat de l'import.
  final bool showLaunch;

  /// Si donné, chaque exercice du catalogue enregistré en base (pas un circuit) devient touchable.
  final void Function(TemplateItemOverview item)? onItemTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = template.items;
    final launchLabel = Text(En.launch, semanticsLabel: En.launchTemplate(template.name));
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (highlight case final highlight?) ...[
                        Text(
                          highlight.overline,
                          style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
                        ),
                        Text(template.name, style: theme.textTheme.headlineSmall),
                      ] else
                        Text(template.name, style: theme.textTheme.titleMedium),
                      if (template.weekdays.isNotEmpty)
                        Text(formatWeekdays(template.weekdays), style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                if (showLaunch && highlight == null)
                  FilledButton(style: compactFilledButton, onPressed: onLaunch, child: launchLabel),
              ],
            ),
            const SizedBox(height: 8),
            if (highlight case final highlight?) ...[
              highlight.reason,
              const SizedBox(height: 16),
              if (showLaunch) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(onPressed: onLaunch, child: launchLabel),
                ),
                const SizedBox(height: 16),
              ],
            ],
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(En.emptyTemplate, style: theme.textTheme.bodyMedium),
              ),
            for (final (i, item) in items.indexed)
              _ItemRow(
                item: item,
                linkedBefore: item.groupKey != null && i > 0 && items[i - 1].groupKey == item.groupKey,
                linkedAfter: item.groupKey != null && i + 1 < items.length && items[i + 1].groupKey == item.groupKey,
                onTap: switch (onItemTap) {
                  final onTap? when item.id != null && item.exerciseId != null => () => onTap(item),
                  _ => null,
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.linkedBefore, required this.linkedAfter, this.onTap});
  final TemplateItemOverview item;

  /// Lié à l'exercice d'avant, ou à celui d'après, dans un superset.
  final bool linkedBefore;
  final bool linkedAfter;
  final VoidCallback? onTap;

  bool get linked => linkedBefore || linkedAfter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Un superset se détache des exercices voisins : 8 px de plus avant son premier et après son dernier exercice,
    // pour que deux supersets qui se suivent ne se confondent pas.
    final row = Padding(
      padding: EdgeInsets.only(top: linked && !linkedBefore ? 8 : 0, bottom: linked && !linkedAfter ? 16 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (linked)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: Semantics(
                label: En.superset,
                child: Container(width: 4, height: 32, color: theme.colorScheme.primary),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: theme.textTheme.bodyLarge),
                Text(formatPrescription(item), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Text(formatItemLoad(item), style: theme.textTheme.bodyLarge),
        ],
      ),
    );
    if (onTap == null) return row;
    // Cible d'au moins 48 px de haut : la rangée fait deux lignes de texte.
    return Semantics(
      button: true,
      hint: En.changeExerciseHint,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
