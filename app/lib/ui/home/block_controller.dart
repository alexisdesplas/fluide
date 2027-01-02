// Ce dont la feuille du bloc a besoin : Aujourd'hui et Progress l'ouvrent tous les deux (E06).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

abstract interface class BlockController implements Listenable {
  /// La semaine dans son bloc ; null avant tout bloc, ou semaine illisible.
  BlockPosition? get block;

  /// Le bilan de bloc s'ouvre depuis cette feuille : Aujourd'hui ne l'ouvre pas une seconde fois.
  void reviewOpened();
}
