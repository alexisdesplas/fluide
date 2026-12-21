import 'package:fluide_engine/fluide_engine.dart';

abstract final class Routes {
  static const home = '/';
  static const pwaImport = '/import';

  /// Mes données : exporter, importer un fichier.
  static const data = '/data';

  /// L'écran de séance : toute la séance en cours s'y mène (E02-REQ-02).
  static const workout = '/workout';

  /// L'import, avec le sélecteur de fichiers ouvert d'entrée.
  static const pwaImportAndPick = '/import?pick=1';

  static const settings = '/settings';
  static const places = '/settings/places';

  /// Écran dédié d'un lieu (chez moi ou street : la salle ne se décrit pas).
  static String place(PlaceKind kind) => '$places/${kind.key}';
}
