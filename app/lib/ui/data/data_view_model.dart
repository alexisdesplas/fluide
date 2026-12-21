// Mes données : exporter toutes les données dans un fichier, ouvert dans la feuille de partage (E01-REQ-20, INV-6).

import 'package:flutter/foundation.dart';

import '../../data/backup/backup_format.dart';
import '../../data/repositories/import_repository.dart';
import '../../data/services/file_sharer.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

class DataViewModel extends ChangeNotifier {
  DataViewModel({required this._importRepository, required this._fileSharer, DateTime Function()? now})
    : _now = now ?? DateTime.now {
    exportData = Command0(_exportData);
  }

  final ImportRepository _importRepository;
  final FileSharer _fileSharer;
  final DateTime Function() _now;

  /// Écrit la sauvegarde et ouvre la feuille de partage. Feuille fermée sans choix : rien n'est envoyé.
  late final Command0<void> exportData;

  /// L'export ou la feuille de partage a échoué : rien n'a été envoyé.
  bool get exportFailed => exportData.error;

  Future<Result<void>> _exportData() async {
    final backup = await _importRepository.exportBackup();
    switch (backup) {
      case Error(:final error):
        return Result.error(error);
      case Ok(value: final content):
        return _fileSharer.shareJson(backupFileName(_now()), content);
    }
  }
}
