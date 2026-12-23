// Rappel du tempo lent sur l'écran de série (E05-REQ-20.1, maquette 12.2) : une pastille orange entre la charge et les
// reps, « 3 s down on every rep ». Seulement pour une entrée en tempo lent, sur aucun autre écran.

import 'package:material_ui/material_ui.dart';

import '../../l10n/en.dart';
import '../core/fluide_components.dart';
import '../core/fluide_icon.dart';
import '../core/fluide_theme.dart';

class TempoReminder extends StatelessWidget {
  const TempoReminder({super.key});

  /// Hauteur de la pastille : le bloc fixé de l'écran de série la compte.
  static const height = 40.0;

  @override
  Widget build(BuildContext context) {
    final accents = FluideAccents.of(context);
    return Semantics(
      container: true,
      label: '${En.tempoDown} ${En.tempoOnEveryRep}',
      excludeSemantics: true,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: accents.effortSoft, borderRadius: BorderRadius.circular(12)),
        // Texte agrandi : la ligne rétrécit plutôt que de déborder, la pastille garde sa hauteur.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FluideIcon(FluideIcons.timer, size: 20, color: accents.effort),
              const SizedBox(width: 8),
              DisplayText(En.tempoDown, size: 20, color: accents.effort, maxLines: 1),
              const SizedBox(width: 8),
              const NoteText(En.tempoOnEveryRep),
            ],
          ),
        ),
      ),
    );
  }
}
