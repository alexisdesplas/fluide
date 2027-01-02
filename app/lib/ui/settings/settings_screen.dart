// Réglages (E02-REQ-52.3, maquette 6.1) : quatre tuiles colorées (trois quand les lieux sont éteints), chacune vers son
// écran. Mon programme (violet) mène à la regénération (E01-REQ-14) ; À faire progresser (vert, E03 story 3.3) ; Mes
// lieux (jaune, E05) ; Mes données (export, import refusé pendant une séance). Un onglet : la barre reste dessous. Lieux
// éteints ([placesEnabled]) : pas de tuile Mes lieux, Mes données seule sous « Data » (E05-REQ-26).

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../l10n/en.dart';
import '../../utils/features.dart';
import '../core/fluide_components.dart';
import '../core/fluide_theme.dart';
import 'settings_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel});
  final SettingsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme, accents = FluideAccents.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final program = viewModel.program, focus = viewModel.focus, places = viewModel.places;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const DisplayTitle(En.settingsTitle, size: 48),
                const SizedBox(height: 16),
                const _Section(En.settingsTraining),
                _TileRow(
                  children: [
                    _SettingsTile(
                      key: const ValueKey('settings-program'),
                      label: En.myProgram,
                      color: accents.blockSoft,
                      valueColor: accents.block,
                      // Illisible : la tuile mène quand même à la regénération, sans chiffres.
                      value: program == null ? null : [for (final t in program.templates) t.name].join(' / '),
                      captions: [
                        if (program != null) En.sessionsValue(program.templates.length),
                        if (program != null && program.otherProgramCount > 0) En.otherSaved(program.otherProgramCount),
                      ],
                      onTap: () => context.push(Routes.regenerateWeek),
                    ),
                    _SettingsTile(
                      key: const ValueKey('settings-focus'),
                      label: En.focusSettingsRow,
                      color: accents.doneSoft,
                      valueColor: accents.done,
                      value: focus == null ? null : En.focusCount(focus.length, viewModel.maxFocus),
                      captions: [
                        if (focus != null && focus.isNotEmpty) [for (final m in focus) m.name].join(', '),
                      ],
                      onTap: () => context.push(Routes.focus),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _Section(placesEnabled ? En.settingsEquipmentAndData : En.settingsData),
                _TileRow(
                  children: [
                    if (placesEnabled)
                      _SettingsTile(
                        key: const ValueKey('settings-places'),
                        label: En.myPlaces,
                        color: scheme.tertiaryContainer,
                        valueColor: scheme.tertiary,
                        value: places == null ? null : En.countPlaces(places.length),
                        captions: [
                          if (places != null) [for (final p in places) En.placeName(p)].join(', '),
                        ],
                        onTap: () => context.push(Routes.places),
                      ),
                    _SettingsTile(
                      key: const ValueKey('settings-data'),
                      label: En.myData,
                      color: scheme.surfaceContainerLow,
                      valueColor: scheme.onSurface,
                      value: En.myDataValue,
                      captions: const [En.myDataCaption],
                      onTap: () => context.push(Routes.data),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(
      header: true,
      child: DisplayText(text, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

/// Deux tuiles côte à côte, de la même hauteur ; texte agrandi : l'une sous l'autre.
class _TileRow extends StatelessWidget {
  const _TileRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (usesLargeText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, tile) in children.indexed) ...[if (i > 0) const SizedBox(height: 8), tile],
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, tile) in children.indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: tile)],
        ],
      ),
    );
  }
}

/// Une tuile : son nom, sa valeur en couleur, puis ce qu'elle résume. Toute la tuile se touche.
class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    super.key,
    required this.label,
    required this.color,
    required this.valueColor,
    required this.value,
    required this.captions,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color valueColor;

  /// null : rien de lu, la tuile n'a pas de chiffres.
  final String? value;
  final List<String> captions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      child: FluideTile(
        color: color,
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.titleSmall),
            if (value case final value?) ...[
              const SizedBox(height: 8),
              DisplayText(value, size: 24, color: valueColor, maxLines: 3),
            ],
            for (final caption in captions) ...[
              const SizedBox(height: 4),
              Text(caption, style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ],
        ),
      ),
    );
  }
}
