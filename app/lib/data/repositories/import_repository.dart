// Écriture d'un import : tout remplacer d'un bloc (E01-REQ-18.3, INV-1, INV-6).

import '../../pwa_import/pwa_translator.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/imported_data.dart';

class ImportRepository {
  ImportRepository(this._db, this._catalogue);
  final AppDatabase _db;
  final Catalogue _catalogue;

  /// Lit tout l'export PWA, sans rien écrire. Erreur : [PwaImportException] si le fichier est illisible.
  Result<PwaImport> readPwaExport(String json) {
    try {
      return Result.ok(translatePwaExport(json, _catalogue));
    } on PwaImportException catch (e) {
      return Result.error(e);
    }
  }

  /// L'app contient-elle déjà des données ? Si oui, l'import demande confirmation (E01-REQ-18.1).
  Future<Result<bool>> hasUserData() async {
    try {
      return Result.ok(await _db.hasUserData());
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Efface toutes les données de l'utilisateur et écrit celles de l'import, dans une seule transaction :
  /// si une écriture échoue, la base reste celle d'avant.
  Future<Result<void>> replaceAll(ImportedData data) async {
    try {
      await _db.transaction(() async {
        for (final table in _db.userTablesLeavesFirst) {
          await _db.delete(table).go();
        }
        await _db.batch((b) {
          if (data.weekSetting case final week?) b.insert(_db.weekSettings, week);
          b.insertAll(_db.places, data.places);
          b.insertAll(_db.circuits, data.circuits);
          b.insertAll(_db.muscleSettings, data.muscleSettings);
          b.insertAll(_db.exerciseSettings, data.exerciseSettings);
          b.insertAll(_db.programs, data.programs);
          b.insertAll(_db.sessionTemplates, data.sessionTemplates);
          b.insertAll(_db.programWeekDays, data.programWeekDays);
          b.insertAll(_db.templateItems, data.templateItems);
          b.insertAll(_db.sessions, data.sessions);
          b.insertAll(_db.sessionEntries, data.sessionEntries);
          b.insertAll(_db.workoutSets, data.sets);
        });
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}
