// Import d'un fichier : sauvegarde v1 ou export de la PWA. Choisir le fichier, voir ce qui sera repris et rejeté,
// confirmer, voir le résultat. Le nom date de la story 1 (reprise PWA) ; il lit désormais les deux formats.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/backup/backup_format.dart';
import '../../data/models/import_summary.dart';
import '../../data/models/program_overview.dart';
import '../../data/repositories/import_repository.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/services/json_file_picker.dart';
import '../../pwa_import/import_issue.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

/// Pourquoi le fichier n'est pas importé. Les données de l'app ne changent pas.
enum PwaImportError {
  pickerFailed,
  unreadableFile,

  /// Ni une sauvegarde Fluide ni un export de la PWA (E01-REQ-23.1).
  notFluideFile,

  /// Sauvegarde d'une version plus récente de l'app (E01-REQ-23.2).
  newerBackup,
  writeFailed,
}

class PwaImportViewModel extends ChangeNotifier {
  PwaImportViewModel({required this._importRepository, required this._programRepository, required this._filePicker}) {
    pickFile = Command0(_pickFile);
    confirmImport = Command0(_confirmImport);
  }

  final ImportRepository _importRepository;
  final ProgramRepository _programRepository;
  final JsonFilePicker _filePicker;
  StreamSubscription<Result<ProgramOverview?>>? _resultSubscription;

  /// Ouvre le sélecteur de fichiers, lit tout le fichier et prépare l'aperçu. N'écrit rien.
  late final Command0<void> pickFile;

  /// Remplace les données de l'app par celles de l'aperçu, d'un bloc.
  late final Command0<void> confirmImport;

  ImportFile? _preview;
  bool _hasExistingData = false;
  PwaImportError? _error;
  ProgramOverview? _result;
  bool _imported = false;

  /// Fichier lu et validé, en attente de confirmation.
  ImportFile? get preview => _preview;

  /// Ce qui sera écrit, compté.
  ImportSummary? get summary => _preview?.summary;
  List<ImportIssue> get issues => _preview?.issues ?? const [];

  /// L'app a déjà des données : « Importer » demande confirmation (INV-1).
  bool get hasExistingData => _hasExistingData;
  PwaImportError? get error => _error;

  /// Import écrit en base.
  bool get imported => _imported;

  /// Programme en cours relu dans la base après l'import.
  ProgramOverview? get result => _result;

  Future<Result<void>> _pickFile() async {
    final picked = await _filePicker.pickJson();
    switch (picked) {
      case Error(:final error):
        return _fail(PwaImportError.pickerFailed, error);
      case Ok(value: null):
        return const Result.ok(null);
      case Ok(value: final String json):
        _preview = null;
        _error = null;
        _imported = false;
        _result = null;
        switch (_importRepository.readFile(json)) {
          case Error(error: BackupException(failure: BackupFailure.notFluideFile) && final error):
            return _fail(PwaImportError.notFluideFile, error);
          case Error(error: BackupException(failure: BackupFailure.newerSchema) && final error):
            return _fail(PwaImportError.newerBackup, error);
          case Error(:final error):
            return _fail(PwaImportError.unreadableFile, error);
          case Ok(:final value):
            _preview = value;
        }
        final existing = await _importRepository.hasUserData();
        _hasExistingData = switch (existing) {
          Ok(:final value) => value,
          // Dans le doute, on demande confirmation.
          Error() => true,
        };
        notifyListeners();
        return const Result.ok(null);
    }
  }

  Future<Result<void>> _confirmImport() async {
    final file = _preview;
    if (file == null) return const Result.ok(null);
    final written = await _importRepository.replaceWith(file);
    if (written case Error(:final error)) return _fail(PwaImportError.writeFailed, error);
    _imported = true;
    _hasExistingData = true;
    // Le résultat suit la base, comme l'accueil (AD-1) : on attend sa première lecture avant de l'afficher.
    final first = Completer<void>();
    await _resultSubscription?.cancel();
    _resultSubscription = _programRepository.watchActiveProgram().listen((program) {
      if (program case Ok(:final value)) _result = value;
      if (first.isCompleted) {
        notifyListeners();
      } else {
        first.complete();
      }
    });
    await first.future;
    notifyListeners();
    return const Result.ok(null);
  }

  Result<void> _fail(PwaImportError error, Object cause) {
    _error = error;
    // Seul un fichier refusé efface l'aperçu ; un sélecteur ou une écriture en échec garde l'aperçu valide.
    if (error case PwaImportError.unreadableFile || PwaImportError.notFluideFile || PwaImportError.newerBackup) {
      _preview = null;
    }
    notifyListeners();
    return Result.error(cause);
  }

  @override
  void dispose() {
    _resultSubscription?.cancel();
    super.dispose();
  }
}
