abstract final class Routes {
  static const home = '/';
  static const pwaImport = '/import';

  /// Mes données : exporter, importer un fichier.
  static const data = '/data';

  /// L'import, avec le sélecteur de fichiers ouvert d'entrée.
  static const pwaImportAndPick = '/import?pick=1';
}
