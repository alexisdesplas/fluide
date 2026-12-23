// Import d'un fichier : sauvegarde v1 ou export de la PWA. Choisir le fichier, voir ce qui sera repris et rejeté,
// confirmer, voir le résultat. Le nom date de la story 1 (reprise PWA) ; il lit désormais les deux formats.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/backup/backup_format.dart';
import '../../data/models/import_completion.dart';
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

/// Ce que fait l'import quand l'app a déjà les séances du fichier (E06-REQ-73.8).
enum ImportChoice { complete, replace }

class PwaImportViewModel extends ChangeNotifier {
  PwaImportViewModel({required this._importRepository, required this._programRepository, required this._filePicker}) {
    pickFile = Command0(_pickFile);
    confirmImport = Command0(_confirmImport);
    completeImport = Command0(_completeImport);
  }

  final ImportRepository _importRepository;
  final ProgramRepository _programRepository;
  final JsonFilePicker _filePicker;
  StreamSubscription<Result<ProgramOverview?>>? _resultSubscription;

  /// Ouvre le sélecteur de fichiers, lit tout le fichier et prépare l'aperçu. N'écrit rien.
  late final Command0<void> pickFile;

  /// Remplace les données de l'app par celles de l'aperçu, d'un bloc.
  late final Command0<void> confirmImport;

  /// Complète la base avec ce que l'export de la PWA apporte de plus, sans créer de séance (AD-20).
  late final Command0<void> completeImport;

  ImportFile? _preview;
  String? _fileName;
  ImportCompletion? _completion;
  ImportChoice _choice = ImportChoice.complete;
  ImportCompletion? _completed;
  bool _hasExistingData = false;
  PwaImportError? _error;
  ProgramOverview? _result;
  bool _imported = false;

  /// Fichier lu et validé, en attente de confirmation.
  ImportFile? get preview => _preview;

  /// Ce qui sera écrit, compté.
  ImportSummary? get summary => _preview?.summary;
  List<ImportIssue> get issues => _preview?.issues ?? const [];

  /// Nom du fichier choisi, s'il est connu.
  String? get fileName => _fileName;

  /// Séances de l'export de la PWA : leur nombre, la première et la dernière (maquette 23.1) ; null pour une sauvegarde.
  ({int count, DateTime? first, DateTime? last})? get pwaSessions {
    if (_preview case PwaImportFile(:final pwa)) {
      final starts = [for (final s in pwa.data.sessions) s.startedAt]..sort();
      DateTime? at(int? ms) => ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
      return (count: starts.length, first: at(starts.firstOrNull), last: at(starts.lastOrNull));
    }
    return null;
  }

  /// Ce que le mode « compléter » ajouterait : seulement pour un export de la PWA quand l'app a déjà des données
  /// (E06-REQ-73.8). null : l'import remplace, comme avant.
  ImportCompletion? get completion => _completion;

  /// Choix entre compléter et remplacer ; « compléter » par défaut, sauf s'il est indisponible (maquette 23.6).
  ImportChoice get choice => _choice;
  void choose(ImportChoice choice) {
    if (choice == ImportChoice.complete && (_completion?.isUnavailable ?? true)) return;
    _choice = choice;
    notifyListeners();
  }

  /// La PWA de l'aperçu : blocs et deloads du fichier, pour dire ce que l'app a déjà (maquette 23.5).
  PwaImportFile? get pwaFile => _preview is PwaImportFile ? _preview as PwaImportFile : null;

  /// Bilan du mode « compléter », une fois écrit (E06-REQ-73.6).
  ImportCompletion? get completed => _completed;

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
      case Ok(value: final picked?):
        _preview = null;
        _completion = null;
        _completed = null;
        _error = null;
        _imported = false;
        _result = null;
        _fileName = picked.name;
        switch (_importRepository.readFile(picked.content)) {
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
        // Un export de la PWA sur une app qui a déjà des données : l'aperçu propose de compléter (E06-REQ-73.8). Un
        // aperçu impossible à calculer laisse le remplacement seul, comme avant.
        if (_preview case final PwaImportFile file when _hasExistingData) {
          // Une app sans séance (un programme seul) garde l'aperçu d'un import neuf.
          if (await _importRepository.previewCompletion(file) case Ok(:final value) when value.appHasSessions) {
            _completion = value;
          }
        }
        _choice = _completion == null || _completion!.isUnavailable ? ImportChoice.replace : ImportChoice.complete;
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

  Future<Result<void>> _completeImport() async {
    final file = pwaFile;
    if (file == null) return const Result.ok(null);
    switch (await _importRepository.complete(file)) {
      case Error(:final error):
        return _fail(PwaImportError.writeFailed, error);
      case Ok(:final value):
        _completed = value;
        notifyListeners();
        return const Result.ok(null);
    }
  }

  Result<void> _fail(PwaImportError error, Object cause) {
    _error = error;
    // Seul un fichier refusé efface l'aperçu ; un sélecteur ou une écriture en échec garde l'aperçu valide.
    if (error case PwaImportError.unreadableFile || PwaImportError.notFluideFile || PwaImportError.newerBackup) {
      _preview = null;
      _completion = null;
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
