// L'adaptation n'a pas pu être calculée (maquette 8.7) : l'erreur, puis « As planned » et « Try again » à la place de
// « Start ». Les mêmes sur Aujourd'hui, « Change » et « ce qui change ».

import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';

class PlanFailureTile extends StatelessWidget {
  const PlanFailureTile({super.key});

  @override
  Widget build(BuildContext context) =>
      const ErrorTile(En.planError, key: ValueKey('plan-error'), icon: FluideIcons.warning);
}

class PlanFailureActions extends StatelessWidget {
  const PlanFailureActions({super.key, required this.onAsPlanned, required this.onTryAgain});

  /// Lance la séance telle quelle.
  final VoidCallback? onAsPlanned;

  /// Recalcule l'adaptation.
  final VoidCallback? onTryAgain;

  @override
  Widget build(BuildContext context) {
    final asPlanned = OutlineActionButton(
      key: const ValueKey('as-planned'),
      label: En.asPlanned,
      height: 64,
      radius: 16,
      onPressed: onAsPlanned,
    );
    final tryAgain = PrimaryButton(key: const ValueKey('try-again'), label: En.tryAgain, onPressed: onTryAgain);
    // Texte agrandi : l'un sous l'autre, l'action principale d'abord.
    if (usesLargeText(context)) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [tryAgain, const SizedBox(height: 8), asPlanned],
      );
    }
    return Row(
      children: [
        Expanded(flex: 5, child: asPlanned),
        const SizedBox(width: 8),
        Expanded(flex: 8, child: tryAgain),
      ],
    );
  }
}

/// Actions fixées en bas d'un écran sans barre d'onglets.
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );
}
