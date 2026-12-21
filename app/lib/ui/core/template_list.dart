// Séances types avec la charge de référence de chaque exercice (accueil et résultat de l'import).

import 'package:material_ui/material_ui.dart';

import '../../data/models/program_overview.dart';
import '../../l10n/fr.dart';
import 'formatters.dart';

class TemplateCard extends StatelessWidget {
  const TemplateCard({super.key, required this.template, this.onLaunch, this.showLaunch = false});
  final TemplateOverview template;

  /// Lance la séance (E02-REQ-01) ; null : bouton inactif (séance déjà en cours).
  final VoidCallback? onLaunch;

  /// Montre le bouton Lancer (accueil) ; pas dans le résultat de l'import.
  final bool showLaunch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = template.items;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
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
                      Text(template.name, style: theme.textTheme.titleMedium),
                      if (template.weekdays.isNotEmpty)
                        Text(formatWeekdays(template.weekdays), style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                if (showLaunch)
                  FilledButton.tonal(
                    onPressed: onLaunch,
                    child: Text(Fr.launch, semanticsLabel: Fr.launchTemplate(template.name)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(Fr.emptyTemplate, style: theme.textTheme.bodyMedium),
              ),
            for (final (i, item) in items.indexed)
              _ItemRow(
                item: item,
                linked:
                    item.groupKey != null &&
                    ((i > 0 && items[i - 1].groupKey == item.groupKey) ||
                        (i + 1 < items.length && items[i + 1].groupKey == item.groupKey)),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, required this.linked});
  final TemplateItemOverview item;
  final bool linked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (linked)
            Padding(
              padding: const EdgeInsets.only(right: 8, top: 4),
              child: Semantics(
                label: Fr.superset,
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
  }
}
