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
    Profiles,
    PlannedWeeks,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'fluide'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // v2 (E08) : profil et séances prévues par semaine.
      if (from < 2) {
        await m.createTable(profiles);
        await m.createTable(plannedWeeks);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Tables de l'utilisateur, des feuilles vers les racines : l'ordre d'effacement qui respecte les clés étrangères.
  List<TableInfo> get userTablesLeavesFirst => [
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
