// Base locale de l'app (AD-1, INV-6) : SQLite sur le téléphone, rien ailleurs.

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:fluide_engine/fluide_engine.dart';

import 'converters.dart';
import 'tables.dart';

export 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    MuscleSettings,
    WeekSettings,
    Places,
    ExerciseSettings,
    Circuits,
    Programs,
    ProgramWeekDays,
    SessionTemplates,
    TemplateItems,
    Sessions,
    SessionEntries,
    WorkoutSets,
    ActiveWorkouts,
    Profiles,
    PlannedWeeks,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'fluide'));

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, version, to) async {
      // Le numéro 2 a servi deux fois avant la fusion d'E02 et d'E08 : une base « v2 » sans séance en cours
      // vient d'E08 (profil seul, première version de la PR #33) et reprend donc la suite depuis la v1.
      final from = version == 2 && !await _hasTable('active_workouts') ? 1 : version;
      if (from < 2) {
        // v2 (E02) : prescription copiée dans la séance, RPE de référence, séance en cours.
        await m.addColumn(sessionEntries, sessionEntries.plannedSets);
        await m.addColumn(sessionEntries, sessionEntries.repsMin);
        await m.addColumn(sessionEntries, sessionEntries.repsMax);
        await m.addColumn(sessionEntries, sessionEntries.restSeconds);
        await m.addColumn(sessionEntries, sessionEntries.plannedWeightKg);
        await m.addColumn(sessionEntries, sessionEntries.groupKey);
        await m.addColumn(sessionEntries, sessionEntries.rounds);
        await m.addColumn(sessionEntries, sessionEntries.everySeconds);
        await m.addColumn(sessionEntries, sessionEntries.offSeconds);
        await m.addColumn(sessionEntries, sessionEntries.timeSeconds);
        await m.addColumn(templateItems, templateItems.referenceRpe);
        await m.createTable(activeWorkouts);
      }
      if (from < 3) {
        // v3 (E02, story 2.2) : remplacer un exercice, et garder le remplaçant dans sa séance type.
        await m.addColumn(sessionEntries, sessionEntries.templateItemId);
        await m.addColumn(sessionEntries, sessionEntries.swapReason);
        await m.addColumn(sessionEntries, sessionEntries.isKeptInTemplate);
      }
      if (from < 4) {
        // v4 (E03) : reps de la prochaine fois dans la séance type, copiées dans la séance au lancement.
        await m.addColumn(templateItems, templateItems.referenceReps);
        await m.addColumn(sessionEntries, sessionEntries.plannedReps);
      }
      if (from < 5) {
        // v5 (E08) : profil et séances prévues par semaine. Une base « v2 » d'E08 les a déjà : createTable
        // (IF NOT EXISTS) les y laisse telles quelles, données comprises.
        await m.createTable(profiles);
        await m.createTable(plannedWeeks);
      }
      if (from < 6) {
        // v6 (E03, story 3.3) : mouvements à faire progresser, un réglage d'exercice.
        await m.addColumn(exerciseSettings, exerciseSettings.focusedAt);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<bool> _hasTable(String name) async =>
      await customSelect(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
        variables: [Variable.withString(name)],
      ).getSingleOrNull() !=
      null;

  /// Tables de l'utilisateur, des feuilles vers les racines : l'ordre d'effacement qui respecte les clés étrangères.
  List<TableInfo> get userTablesLeavesFirst => [
    activeWorkouts,
    workoutSets,
    sessionEntries,
    sessions,
    programWeekDays,
    templateItems,
    sessionTemplates,
    programs,
    muscleSettings,
    circuits,
    exerciseSettings,
    places,
    weekSettings,
    profiles,
    plannedWeeks,
  ];

  /// L'app contient-elle déjà des données de l'utilisateur ? (confirmation avant un import, E01-REQ-18.1)
  Future<bool> hasUserData() async {
    for (final table in userTablesLeavesFirst) {
      final row = await customSelect('SELECT 1 FROM ${table.actualTableName} LIMIT 1').getSingleOrNull();
      if (row != null) return true;
    }
    return false;
  }
}
