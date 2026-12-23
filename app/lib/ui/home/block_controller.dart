// Ce dont la feuille du bloc a besoin : Aujourd'hui et Progress l'ouvrent tous les deux (E06).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../utils/command.dart';

abstract interface class BlockController implements Listenable {
  /// La semaine dans son bloc ; null avant tout bloc, ou semaine illisible.
  BlockPosition? get block;

  /// Dimanche, séance faite : plus rien à alléger cette semaine.
  bool get isWeekFinished;

  /// Séances faites cette semaine : avancer le deload ne les change pas.
  int get doneSessions;

  /// Fait de cette semaine le deload du bloc.
  Command0<void> get advanceDeload;

  /// Le bilan de bloc s'ouvre depuis cette feuille : Aujourd'hui ne l'ouvre pas une seconde fois.
  void reviewOpened();
}
