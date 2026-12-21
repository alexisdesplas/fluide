// Aperçu d'un import, le même pour un export de la PWA et pour une sauvegarde v1 : ce qui sera écrit, compté.

import 'package:drift/drift.dart' show TableInfo;

import '../database/app_database.dart';
import 'imported_data.dart';

class ImportSummary {
  const ImportSummary({
    this.week,
    this.muscles = 0,
    this.programs = 0,
    this.templates = 0,
    this.templateItems = 0,
    this.sessions = 0,
    this.sets = 0,
    this.places = 0,
    this.exerciseSettings = 0,
    this.circuits = 0,
  });

  /// Ta semaine, si le fichier la règle.
  final WeekSetting? week;
  final int muscles;
  final int programs;
  final int templates;
  final int templateItems;
  final int sessions;
  final int sets;
  final int places;
  final int exerciseSettings;
  final int circuits;

  /// Aperçu d'un export de la PWA traduit.
  factory ImportSummary.fromData(ImportedData data) => ImportSummary(
    week: data.weekSetting,
    muscles: data.muscleSettings.length,
    programs: data.programs.length,
    templates: data.sessionTemplates.length,
    templateItems: data.templateItems.length,
    sessions: data.sessions.length,
    sets: data.sets.length,
    places: data.places.length,
    exerciseSettings: data.exerciseSettings.length,
    circuits: data.circuits.length,
  );

  /// Aperçu d'une sauvegarde : ses lignes validées, par nom de table de [db] (seuls les noms des tables sont lus).
  factory ImportSummary.fromRows(AppDatabase db, Map<String, List<Object>> rows) {
    int count(TableInfo table) => rows[table.actualTableName]?.length ?? 0;
    return ImportSummary(
      week: rows[db.weekSettings.actualTableName]?.whereType<WeekSetting>().firstOrNull,
      muscles: count(db.muscleSettings),
      programs: count(db.programs),
      templates: count(db.sessionTemplates),
      templateItems: count(db.templateItems),
      sessions: count(db.sessions),
      sets: count(db.workoutSets),
      places: count(db.places),
      exerciseSettings: count(db.exerciseSettings),
      circuits: count(db.circuits),
    );
  }
}
