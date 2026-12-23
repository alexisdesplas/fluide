// Données de l'utilisateur au modèle v1, prêtes à écrire d'un bloc dans la base.
// Les lignes sont celles des tables drift : aucun champ du format PWA n'y entre (AD-11).

import '../database/app_database.dart';

class ImportedData {
  const ImportedData({
    this.muscleSettings = const [],
    this.weekSetting,
    this.places = const [],
    this.exerciseSettings = const [],
    this.circuits = const [],
    this.programs = const [],
    this.programWeekDays = const [],
    this.sessionTemplates = const [],
    this.templateItems = const [],
    this.sessions = const [],
    this.sessionEntries = const [],
    this.sets = const [],
    this.blocks = const [],
  });

  final List<MuscleSetting> muscleSettings;
  final WeekSetting? weekSetting;
  final List<Place> places;
  final List<ExerciseSetting> exerciseSettings;
  final List<Circuit> circuits;
  final List<Program> programs;
  final List<ProgramWeekDay> programWeekDays;
  final List<SessionTemplate> sessionTemplates;
  final List<TemplateItem> templateItems;
  final List<Session> sessions;
  final List<SessionEntry> sessionEntries;
  final List<WorkoutSet> sets;

  /// Blocs passés repris de la PWA, avec leur semaine de deload (E06-REQ-71.1).
  final List<Block> blocks;
}
