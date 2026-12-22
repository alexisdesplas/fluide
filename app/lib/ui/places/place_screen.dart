// Écran dédié d'un lieu : matériel, charges d'haltères et de kettlebells, charge maximale de la barre, matériel
// autour. « Enregistrer » écrit et revient avec `true` ; le retour annule et revient avec `false`.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../../utils/result.dart';
import '../core/formatters.dart';
import 'place_view_model.dart';

class PlaceScreen extends StatelessWidget {
  const PlaceScreen({super.key, required this.viewModel});
  final PlaceViewModel viewModel;

  Future<void> _save(BuildContext context) async {
    await viewModel.save.execute();
    if (!context.mounted) return;
    switch (viewModel.save.result) {
      case Ok():
        context.pop(true);
      case Error(error: PlaceIncomplete(:final problem)):
        _tell(context, En.placeProblem(problem));
      case Error():
        _tell(context, En.placeWriteError);
      case null:
        break;
    }
  }

  static void _tell(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.save]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final vm = viewModel;
        final Widget body;
        if (vm.load.error) {
          body = Padding(
            padding: const EdgeInsets.all(24),
            child: Text(En.placeReadError, style: theme.textTheme.bodyLarge),
          );
        } else if (!vm.loaded) {
          body = const Center(child: CircularProgressIndicator());
        } else {
          body = ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _Section(
                title: En.placeEquipment,
                caption: En.placeEquipmentCaption,
                child: _Chips(
                  label: En.placeEquipment,
                  children: [
                    for (final family in EquipmentFamily.values)
                      FilterChip(
                        label: Text(En.familyName(family)),
                        selected: vm.hasFamily(family),
                        onSelected: (_) {
                          if (vm.toggleFamily(family) case final problem?) _tell(context, En.placeProblem(problem));
                        },
                      ),
                  ],
                ),
              ),
              if (vm.hasFamily(EquipmentFamily.dumbbell))
                _Section(
                  title: En.placeDumbbells,
                  caption: En.placeDumbbellsCaption,
                  child: _LoadChips(
                    label: En.placeDumbbells,
                    choices: vm.dumbbellChoices,
                    selected: vm.dumbbells,
                    onAll: vm.toggleAllDumbbells,
                    onToggle: vm.toggleDumbbell,
                  ),
                ),
              if (vm.hasFamily(EquipmentFamily.kettlebell))
                _Section(
                  title: En.placeKettlebells,
                  caption: En.placeKettlebellsCaption,
                  child: _LoadChips(
                    label: En.placeKettlebells,
                    choices: vm.kettlebellChoices,
                    selected: vm.kettlebells,
                    onAll: vm.toggleAllKettlebells,
                    onToggle: vm.toggleKettlebell,
                  ),
                ),
              if (vm.hasFamily(EquipmentFamily.barbell))
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: _BarbellMax(viewModel: vm),
                ),
              _Section(
                title: En.placeAround,
                caption: En.placeAroundCaption,
                child: _Chips(
                  label: En.placeAround,
                  children: [
                    for (final extra in PlaceExtra.values)
                      FilterChip(
                        label: Text(En.extraName(extra)),
                        selected: vm.hasExtra(extra),
                        onSelected: (_) => vm.toggleExtra(extra),
                      ),
                  ],
                ),
              ),
            ],
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(En.placeName(vm.kind))),
          body: SafeArea(bottom: false, child: body),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              // Bouton principal : 64 pt de haut, comme les autres (E02-REQ-84.1).
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(64)),
                onPressed: vm.loaded && !vm.save.running ? () => _save(context) : null,
                child: const Text(En.save),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.caption, required this.child});
  final String title;
  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: theme.textTheme.titleMedium)),
          const SizedBox(height: 4),
          Text(caption, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.label, required this.children});
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: Wrap(spacing: 8, runSpacing: 8, children: children),
  );
}

/// « Toutes » (toute la gamme) ou des charges cochées une à une : l'un exclut l'autre.
class _LoadChips extends StatelessWidget {
  const _LoadChips({
    required this.label,
    required this.choices,
    required this.selected,
    required this.onAll,
    required this.onToggle,
  });

  final String label;
  final List<double> choices;
  final List<double>? selected;
  final VoidCallback onAll;
  final ValueChanged<double> onToggle;

  @override
  Widget build(BuildContext context) => _Chips(
    label: label,
    children: [
      FilterChip(label: const Text(En.allLoads), selected: selected == null, onSelected: (_) => onAll()),
      for (final kg in choices)
        FilterChip(
          label: Text(formatNumber(kg)),
          selected: selected?.contains(kg) ?? false,
          onSelected: (_) => onToggle(kg),
        ),
    ],
  );
}

class _BarbellMax extends StatelessWidget {
  const _BarbellMax({required this.viewModel});
  final PlaceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final choices = viewModel.barbellChoices;
    final index = choices.indexOf(viewModel.barbellMax);
    final max = viewModel.barbellMax;
    final value = max == null ? En.noLimit : '${formatNumber(max)} ${En.kg}';
    return Row(
      children: [
        Expanded(child: Text(En.barbellMax, style: theme.textTheme.titleMedium)),
        IconButton.outlined(
          tooltip: En.lighter,
          icon: const Icon(Icons.remove),
          onPressed: index > 0 ? () => viewModel.setBarbellMax(choices[index - 1]) : null,
        ),
        SizedBox(
          width: 104,
          child: Text(value, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        ),
        IconButton.outlined(
          tooltip: En.heavier,
          icon: const Icon(Icons.add),
          onPressed: index < choices.length - 1 ? () => viewModel.setBarbellMax(choices[index + 1]) : null,
        ),
      ],
    );
  }
}
