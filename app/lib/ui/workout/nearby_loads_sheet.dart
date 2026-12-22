// Choix rapide des charges proches (E02-REQ-70.1) : au tap sur la charge de la série, une feuille montre les charges
// voisines sur l'échelle du matériel, celle en cours marquée. Un tap choisit et ferme ; fermer sans choisir garde la
// charge. Pas de clavier, pas de nouvel écran : une feuille de choix rapide. Rien n'est lu ailleurs que dans le moteur
// (INV-5).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/formatters.dart';
import 'workout_view_model.dart';
import 'workout_widgets.dart';

/// Ouvre la feuille des charges proches de la série à faire ; la charge choisie passe au ViewModel.
Future<void> showNearbyLoads(BuildContext context, WorkoutViewModel vm) async {
  final entry = vm.entry, draft = vm.draft, mode = vm.mode;
  if (entry == null || draft == null) return;
  final weights = vm.nearbyWeights;
  if (weights.isEmpty) return;
  final current = nearestWeight(entry.equipment, draft.weightKg, stack: entry.stack);
  final chosen = await showFluideSheet<double>(
    context,
    builder: (context) => _NearbyLoadsSheet(weights: weights, current: current, equipment: entry.equipment),
  );
  // Seulement sur la série d'où la feuille est partie : un écran qui a changé entre-temps garde sa charge.
  if (chosen != null && vm.entry?.id == entry.id && vm.mode == mode) vm.setWeight(chosen);
}

class _NearbyLoadsSheet extends StatelessWidget {
  const _NearbyLoadsSheet({required this.weights, required this.current, required this.equipment});
  final List<double> weights;
  final double current;
  final Equipment equipment;

  static const _columns = 4, _cellHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme, unit = formatLoadUnit(equipment, null);
    return FluideSheet(
      title: En.pickWeight(unit),
      listKey: const ValueKey('nearby-loads'),
      children: [
        ChipGrid(
          columns: _columns,
          chips: [
            for (final kg in weights)
              () {
                final shown = formatLoadValue(kg, equipment), isCurrent = (kg - current).abs() < 0.001;
                void pick() => Navigator.of(context).pop(kg);
                return Semantics(
                  container: true,
                  button: true,
                  selected: isCurrent,
                  label: '$shown $unit',
                  excludeSemantics: true,
                  onTap: pick,
                  child: SizedBox(
                    height: _cellHeight,
                    child: ValueChip(
                      key: ValueKey('load:$shown'),
                      text: shown,
                      color: isCurrent ? scheme.primary : scheme.surfaceContainerHighest,
                      textColor: isCurrent ? scheme.onPrimary : scheme.onSurface,
                      onTap: pick,
                    ),
                  ),
                );
              }(),
          ],
        ),
      ],
    );
  }
}
