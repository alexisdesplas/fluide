// Écran « Mes données » : exporter toutes les données (feuille de partage), ou importer un fichier
// (sauvegarde Fluide ou export de la PWA). L'écran dit où vont les données (INV-6) : sur iPhone, la sauvegarde iCloud du
// téléphone les garde aussi ; sur Android, elles restent sur le téléphone tant que l'utilisateur n'exporte pas.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import 'data_view_model.dart';

class DataScreen extends StatelessWidget {
  const DataScreen({super.key, required this.viewModel});
  final DataViewModel viewModel;

  /// Zone d'un widget à l'écran, en coordonnées globales ; `null` s'il n'est pas encore dessiné.
  static Rect? _areaOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(Fr.myData)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([viewModel, viewModel.exportData]),
          builder: (context, _) {
            final exporting = viewModel.exportData.running;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (viewModel.exportFailed)
                  Card(
                    color: theme.colorScheme.errorContainer,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          Fr.exportError,
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onErrorContainer),
                        ),
                      ),
                    ),
                  ),
                Text(Fr.exportBody, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 8),
                Text(
                  theme.platform == TargetPlatform.iOS ? Fr.storageOnIphone : Fr.storageOnAndroid,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                // Builder : le contexte du bouton donne sa zone, d'où part la feuille de partage sur iPad.
                Builder(
                  builder: (buttonContext) => FilledButton.icon(
                    onPressed: exporting ? null : () => viewModel.exportData.execute(_areaOf(buttonContext)),
                    icon: exporting
                        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.ios_share),
                    label: Text(exporting ? Fr.exporting : Fr.exportData),
                  ),
                ),
                const SizedBox(height: 32),
                // Pendant une séance, pas d'import : il remplacerait tout, séance en cours comprise.
                if (viewModel.importBlocked)
                  Text(Fr.importDuringWorkout, style: theme.textTheme.bodyLarge)
                else ...[
                  Text(Fr.importFileBody, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: exporting ? null : () => context.push(Routes.pwaImportAndPick),
                    icon: const Icon(Icons.file_download_outlined),
                    label: const Text(Fr.importFile),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
