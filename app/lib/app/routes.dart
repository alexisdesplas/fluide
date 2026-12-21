import 'package:fluide_engine/fluide_engine.dart';

abstract final class Routes {
  static const home = '/';
  static const pwaImport = '/import';

  /// L'import, avec le sélecteur de fichiers ouvert d'entrée.
  static const pwaImportAndPick = '/import?pick=1';

  static const settings = '/settings';
  static const places = '/settings/places';

  /// Écran dédié d'un lieu (chez moi ou street : la salle ne se décrit pas).
  static String place(PlaceKind kind) => '$places/${kind.key}';
}
