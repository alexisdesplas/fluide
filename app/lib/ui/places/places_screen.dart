// Réglages › Mes lieux : la salle, chez moi et le street, chacun avec ce qu'on y trouve.
// Une tuile ouvre l'écran du lieu ; la salle, complète, ne s'ouvre pas.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import 'place_summary.dart';
import 'places_view_model.dart';

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key, required this.viewModel});
  final PlacesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final Widget body;
        if (viewModel.loading) {
          body = const Center(child: CircularProgressIndicator());
        } else if (viewModel.failed) {
          body = Padding(
            padding: const EdgeInsets.all(24),
            child: Text(Fr.placesLoadError, style: theme.textTheme.bodyLarge),
          );
        } else {
          body = ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(Fr.placesIntro, style: theme.textTheme.bodyMedium),
              ),
              for (final kind in viewModel.kinds)
                ListTile(
                  key: ValueKey('place-${kind.key}'),
                  title: Text(Fr.placeName(kind), style: theme.textTheme.titleMedium),
                  subtitle: Text(placeSummary(viewModel.place(kind))),
                  trailing: viewModel.isEditable(kind) ? const Icon(Icons.chevron_right) : null,
                  onTap: viewModel.isEditable(kind) ? () => context.push(Routes.place(kind)) : null,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(Fr.placesGymNote, style: theme.textTheme.bodySmall),
              ),
            ],
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text(Fr.myPlaces)),
          body: SafeArea(child: body),
        );
      },
    );
  }
}
