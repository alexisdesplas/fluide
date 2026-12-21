// Réglages : pour l'instant, Mes lieux.

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/fr.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Fr.settingsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: const Text(Fr.myPlaces),
              subtitle: const Text(Fr.myPlacesSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(Routes.places),
            ),
          ],
        ),
      ),
    );
  }
}
