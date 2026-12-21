abstract final class Routes {
  static const home = '/';
  static const pwaImport = '/import';

  /// Mes données : exporter, importer un fichier.
  static const data = '/data';

  /// L'écran de séance : toute la séance en cours s'y mène (E02-REQ-02).
  static const workout = '/workout';

  /// Réglages, puis les mouvements à faire progresser et le choix d'un mouvement (E03, story 3.3).
  static const settings = '/settings';
  static const focus = '/settings/focus';
  static const focusPick = '/settings/focus/pick';

  /// L'import, avec le sélecteur de fichiers ouvert d'entrée.
  static const pwaImportAndPick = '/import?pick=1';
}
