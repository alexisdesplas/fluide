abstract final class Routes {
  static const home = '/';
  static const pwaImport = '/import';

  /// L'écran de séance : toute la séance en cours s'y mène (E02-REQ-02).
  static const workout = '/workout';

  /// L'import, avec le sélecteur de fichiers ouvert d'entrée.
  static const pwaImportAndPick = '/import?pick=1';
}
