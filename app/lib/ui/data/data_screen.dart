// Écran « Mes données » : exporter toutes les données (feuille de partage), ou importer un fichier
// (sauvegarde Fluide ou export de la PWA). Rien ne quitte le téléphone sans le choix de l'utilisateur (INV-6).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import 'data_view_model.dart';

class DataScreen extends StatelessWidget {
  const DataScreen({super.key, required this.viewModel});
  final DataViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(Fr.myData)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel.exportData,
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
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: exporting ? null : viewModel.exportData.execute,
                  icon: exporting
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.ios_share),
                  label: Text(exporting ? Fr.exporting : Fr.exportData),
                ),
                const SizedBox(height: 32),
                Text(Fr.importFileBody, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: exporting ? null : () => context.push(Routes.pwaImportAndPick),
                  icon: const Icon(Icons.file_download_outlined),
                  label: const Text(Fr.importFile),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
