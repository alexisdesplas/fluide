// Réglages : Mes lieux (E05) et les mouvements à faire progresser (E03, story 3.3).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';
import 'focus_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel});
  final FocusViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Fr.settingsTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              ListTile(
                leading: const Icon(Icons.place_outlined),
                title: const Text(Fr.myPlaces),
                subtitle: const Text(Fr.myPlacesSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(Routes.places),
              ),
              ListTile(
                leading: const Icon(Icons.trending_up),
                title: const Text(Fr.focusSettingsRow),
                subtitle: viewModel.loading || viewModel.failed
                    ? null
                    : Text(Fr.focusCount(viewModel.count, viewModel.max)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(Routes.focus),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
