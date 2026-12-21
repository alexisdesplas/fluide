// Mes données : exporter toutes les données dans un fichier, ouvert dans la feuille de partage (E01-REQ-20, INV-6).
// L'import est fermé pendant une séance en cours : il remplacerait tout, séance comprise (décision d'Alexis).

import 'dart:async';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../../data/backup/backup_format.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/import_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/file_sharer.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

class DataViewModel extends ChangeNotifier {
  DataViewModel({
    required this._importRepository,
    required this._fileSharer,
    required WorkoutRepository workoutRepository,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    exportData = Command1(_exportData);
    _workoutSubscription = workoutRepository.watchActive().listen((result) {
      if (result case Ok(:final value)) {
        _activeWorkout = value;
        notifyListeners();
      }
    });
  }

  late final StreamSubscription<Result<CurrentWorkout?>> _workoutSubscription;
  CurrentWorkout? _activeWorkout;

  /// Une séance est en cours : pas d'import, qui la remplacerait. L'export reste possible.
  bool get importBlocked => _activeWorkout != null;

  final ImportRepository _importRepository;
  final FileSharer _fileSharer;
  final DateTime Function() _now;

  /// Écrit la sauvegarde et ouvre la feuille de partage, ancrée sur la zone du bouton (iPad).
  /// Feuille fermée sans choix : rien n'est envoyé.
  late final Command1<void, Rect?> exportData;

  /// L'export ou la feuille de partage a échoué : rien n'a été envoyé.
  bool get exportFailed => exportData.error;

  Future<Result<void>> _exportData(Rect? origin) async {
    final backup = await _importRepository.exportBackup();
    switch (backup) {
      case Error(:final error):
        return Result.error(error);
      case Ok(value: final content):
        return _fileSharer.shareJson(backupFileName(_now()), content, origin: origin);
    }
  }

  @override
  void dispose() {
    _workoutSubscription.cancel();
    super.dispose();
  }
}
