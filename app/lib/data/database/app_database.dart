// Base locale de l'app (AD-1, INV-6) : SQLite, dans les documents de l'app. L'app ne l'envoie nulle part. Sur iPhone, la
// sauvegarde iCloud du téléphone, si elle est active, la copie aussi ; sur Android, `AndroidManifest.xml` coupe la copie
// vers Google Drive (E01-REQ-25).

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
// La table s'appelle comme la règle du moteur.
import 'package:fluide_engine/fluide_engine.dart' hide blockAdjustments;

import '../backup/backup_format.dart' show perfectWeekShare;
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
    SeenExplanations,
    OriginalMuscleTargets,
    Blocks,
    BlockReviews,
    BlockAdjustments,
    BadgeSettings,
    BadgeAnnouncements,
    BlockResults,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'fluide'));

  @override
  int get schemaVersion => 16;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      // ALTER TABLE n'a pas de IF NOT EXISTS : une étape rejouée après une coupure n'ajoute que ce qui manque.
      Future<void> addOnce(TableInfo table, GeneratedColumn column) async {
        final added = await customSelect(
          'SELECT 1 FROM pragma_table_info(?) WHERE name = ?',
          variables: [Variable(table.actualTableName), Variable(column.name)],
        ).get();
        if (added.isEmpty) await m.addColumn(table, column);
      }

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
        // v5 (E08) : profil et séances prévues par semaine.
        await m.createTable(profiles);
        await m.createTable(plannedWeeks);
      }
      if (from < 6) {
        // v6 (E03, story 3.3) : mouvements à faire progresser, un réglage d'exercice.
        await m.addColumn(exerciseSettings, exerciseSettings.focusedAt);
      }
      if (from < 7 && from >= 2) {
        // v7 (E07, story 7.1) : chrono d'un EMOM ou d'un Tabata dans la séance en cours. Avant v2, `active_workouts`
        // vient d'être créée plus haut avec toutes ses colonnes.
        await m.addColumn(activeWorkouts, activeWorkouts.clockEntryId);
        await m.addColumn(activeWorkouts, activeWorkouts.clockEndsAt);
        await m.addColumn(activeWorkouts, activeWorkouts.clockWeightKg);
        await m.addColumn(activeWorkouts, activeWorkouts.clockReps);
      }
      if (from < 8 && from >= 5) {
        // v8 (E04, story 1) : la semaine mesurée, et les explications déjà montrées. Avant v5, `planned_weeks` vient d'être créée plus haut avec toutes ses
        // colonnes.
        await m.addColumn(plannedWeeks, plannedWeeks.fluideGoal);
        await m.addColumn(plannedWeeks, plannedWeeks.isComplete);
        await m.addColumn(plannedWeeks, plannedWeeks.isAssumed);
      }
      if (from < 8) await m.createTable(seenExplanations);
      if (from < 9) {
        // v9 (E01, story 3) : les cibles d'origine de la PWA. Celles en usage le sont encore si le programme actif n'a pas
        // été regénéré : `adoptProgram` écrit le même instant dans le programme et le profil, l'import PWA jamais.
        // Même règle pour une sauvegarde : `_addOriginalTargets` dans `backup_format.dart`. OR IGNORE : si l'app est coupée
        // avant que drift note la v9, l'étape rejouée n'échoue pas.
        await m.createTable(originalMuscleTargets);
        await customStatement('''
          INSERT OR IGNORE INTO original_muscle_targets (muscle, target_sets)
          SELECT muscle, target_sets FROM muscle_settings
          WHERE EXISTS (SELECT 1 FROM programs WHERE is_active = 1)
            AND NOT EXISTS (
              SELECT 1 FROM programs JOIN profiles ON profiles.updated_at = programs.created_at
              WHERE programs.is_active = 1
            )
        ''');
      }
      if (from < 10) {
        // v10 (E06, story 1) : les blocs, et les séances de deload. Le premier bloc d'un programme déjà là commence à
        // l'ouverture de l'app, qui connaît la date (`ensureBlockStarted`).
        await m.createTable(blocks);
        // Comme en v9, une étape rejouée après une coupure n'échoue pas : ALTER TABLE n'a pas de IF NOT EXISTS.
        final added = await customSelect("SELECT 1 FROM pragma_table_info('sessions') WHERE name = 'is_deload'").get();
        if (added.isEmpty) await m.addColumn(sessions, sessions.isDeload);
      }
      if (from < 11) {
        // v11 (E05, story 2) : le dernier lieu choisi, et ce qui est remplacé à la main pendant la séance. Rejouée
        // après une coupure, l'étape n'échoue pas non plus.
        await addOnce(places, places.lastChosenAt);
        await addOnce(sessionEntries, sessionEntries.isReplacedByHand);
        // Avant le lieu du jour, tout remplacement fait dans l'app l'était à la main, et porte sa raison ; sans raison,
        // il vient de la PWA : on ne sait pas. Même règle pour une sauvegarde : `_markReplacedByHand`.
        await customStatement('''
          UPDATE session_entries SET is_replaced_by_hand = CASE WHEN swap_reason IS NULL THEN NULL ELSE 1 END
          WHERE swapped_from_exercise_id IS NOT NULL
        ''');
      }
      if (from < 12) {
        // v12 (E06, story 3) : le bilan de bloc et les ajustements décidés.
        await m.createTable(blockReviews);
        await m.createTable(blockAdjustments);
      }
      if (from < 13) {
        // v13 (E06, story 4) : la séance copie son programme et le matériel de ses exercices (AD-15, AD-17), la mesure
        // de la semaine garde ses séries (AD-16), et 4 index pour lire tout l'historique d'un coup (O6). Les séances
        // déjà là reçoivent leur copie ; les semaines déjà mesurées gardent leur part. Même règle pour une sauvegarde :
        // `_copySessionSnapshots`. Rejouée après une coupure, l'étape ne remplit que ce qui est vide.
        await addOnce(sessions, sessions.programId);
        await addOnce(sessionEntries, sessionEntries.equipment);
        await addOnce(plannedWeeks, plannedWeeks.goalDoneSets);
        await addOnce(plannedWeeks, plannedWeeks.goalTargetSets);
        await copySessionSnapshots();
        for (final index in [setsEntryId, sessionEntriesSessionId, sessionEntriesExerciseId, sessionsStartedAt]) {
          await m.createIndex(index);
        }
      }
      if (from < 14) {
        // v14 (E06, story 6) : la semaine parfaite. Les semaines déjà mesurées la tirent de leur part : leur volume gardé
        // n'est pas connu. Même règle pour une sauvegarde : `_markPerfectWeeks`. Rejouée après une coupure, l'étape ne
        // remplit que ce qui est vide.
        await addOnce(plannedWeeks, plannedWeeks.isPerfect);
        await customStatement('''
          UPDATE planned_weeks SET is_perfect = CASE WHEN fluide_goal >= $perfectWeekShare THEN 1 ELSE 0 END
          WHERE is_perfect IS NULL AND fluide_goal IS NOT NULL
        ''');
      }
      if (from < 15) {
        // v15 (E06, story 7) : la séance qui a écrit la charge de référence de chaque élément, et la référence d'avant
        // elle (W7, E06-REQ-43.5). Vides pour les charges déjà écrites : aucune réparation possible pour les séances
        // d'avant. Une sauvegarde 14 restaurée les laisse vides de même, sans migration de sauvegarde. Rejouée après une
        // coupure, l'étape n'échoue pas.
        await addOnce(templateItems, templateItems.referenceSessionId);
        await addOnce(templateItems, templateItems.previousReferenceWeightKg);
        await addOnce(templateItems, templateItems.previousReferenceReps);
        await addOnce(templateItems, templateItems.previousReferenceRpe);
      }
      if (from < 16) {
        // v16 (E06, story 12) : les badges. Rien de rétroactif (D18) : les colonnes restent vides avant `since_week`,
        // écrite à la première ouverture (`ensureBadgesStarted`). Rejouée après une coupure, l'étape ne crée que ce qui
        // manque.
        await addOnce(plannedWeeks, plannedWeeks.weakSpotReached);
        await addOnce(plannedWeeks, plannedWeeks.physiqueInBand);
        for (final table in <TableInfo>[badgeSettings, badgeAnnouncements, blockResults]) {
          await m.createTable(table);
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Le programme et le matériel des séances qui ne les ont pas copiés (AD-15) : celles d'avant le schéma 13, et celles
  /// d'un import de la PWA. Le programme est celui de la séance type ; le matériel, celui de la PWA
  /// (`equipment_override`), sinon celui réglé sur l'exercice, sinon celui du catalogue (`null`). À appeler une seule
  /// fois sur ces séances : relancée plus tard, elle prendrait un matériel réglé après elles.
  Future<void> copySessionSnapshots() async {
    await customStatement('''
      UPDATE sessions SET program_id = (SELECT program_id FROM session_templates WHERE id = sessions.template_id)
      WHERE program_id IS NULL
    ''');
    await customStatement('''
      UPDATE session_entries SET equipment = COALESCE(
        equipment_override,
        (SELECT equipment FROM exercise_settings WHERE exercise_id = session_entries.exercise_id)
      )
      WHERE equipment IS NULL
    ''');
  }

  /// Tables de l'utilisateur, des feuilles vers les racines : l'ordre d'effacement qui respecte les clés étrangères.
  List<TableInfo> get userTablesLeavesFirst => [
    activeWorkouts,
    workoutSets,
    sessionEntries,
    sessions,
    programWeekDays,
    blockAdjustments,
    templateItems,
    sessionTemplates,
    programs,
    muscleSettings,
    originalMuscleTargets,
    circuits,
    exerciseSettings,
    places,
    weekSettings,
    profiles,
    plannedWeeks,
    blocks,
    blockReviews,
    blockResults,
    seenExplanations,
  ];

  /// Tables des badges (E06-REQ-66.4) : exportées et relues, mais jamais effacées par un import ni comptées comme
  /// données de l'utilisateur, comme les explications vues. Un réimport complet garde le début du décompte.
  List<TableInfo> get badgeTables => <TableInfo>[badgeSettings, badgeAnnouncements];

  /// Toutes les tables d'une sauvegarde.
  List<TableInfo> get backupTables => [...userTablesLeavesFirst, ...badgeTables];

  /// L'app contient-elle déjà des données de l'utilisateur ? (confirmation avant un import, E01-REQ-18.1)
  Future<bool> hasUserData() async {
    for (final table in userTablesLeavesFirst) {
      final row = await customSelect('SELECT 1 FROM ${table.actualTableName} LIMIT 1').getSingleOrNull();
      if (row != null) return true;
    }
    return false;
  }
}
