// Migrations de la base v1 (E01), v2 (E02, story 2.1), v3 (story 2.2), v4 (E03), v5 (E08), v6 (E03, story 3.3) et
// v7 (E07, story 7.1) vers v8 (E04, story 1) : les données gardées, les nouvelles colonnes et tables vides, le même schéma qu'une base neuve
// (AD-12).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/schema_v1.dart';
import '../fixtures/schema_v2.dart';
import '../fixtures/schema_v3.dart';
import '../fixtures/schema_v4.dart';
import '../fixtures/schema_v5.dart';
import '../fixtures/schema_v6.dart';
import '../fixtures/schema_v7.dart';

/// [raw] : la base sqlite3 brute que drift passe à `setup`, avant ses propres migrations.
void _seedV1(dynamic raw) {
  for (final statement in schemaV1) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg) VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, 2000)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format) "
    "VALUES ('e1', 's1', 0, 'traction', 'series')",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute('PRAGMA user_version = 1');
}

/// Une base v2 : une séance terminée et une séance en cours, copiées de la séance type.
void _seedV2(dynamic raw) {
  for (final statement in schemaV2) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe) VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg) VALUES ('e1', 's1', 0, 'traction', 'series', 3, 6, 10, 120, 10)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL)");
  raw.execute('PRAGMA user_version = 2');
}

/// Une base v3 : une séance en cours avec un remplaçant gardé, copiée de la séance type.
void _seedV3(dynamic raw) {
  for (final statement in schemaV3) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe) VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg, template_item_id, swapped_from_exercise_id, swap_reason, is_kept_in_template) "
    "VALUES ('e1', 's1', 0, 'traction-en-supination', 'series', 3, 6, 10, 120, 10, 'i1', 'traction', 'preferred', 1)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL)");
  raw.execute('PRAGMA user_version = 3');
}

/// Une base v4 créée par main (E03) : un programme, une séance terminée, des reps pour la prochaine fois.
void _seedV4(dynamic raw) {
  for (final statement in schemaV4) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO week_settings VALUES (1, 4, 75)");
  raw.execute("INSERT INTO muscle_settings VALUES ('back', 'progress', 16, 'hypertrophy', NULL)");
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute("INSERT INTO program_week_days VALUES ('prog', 0, 't1')");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe, reference_reps) "
    "VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8, 9)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, 2000)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg, template_item_id, planned_reps) "
    "VALUES ('e1', 's1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 'i1', 8)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute('PRAGMA user_version = 4');
}

/// Une base v5 créée par main (E08) : un exercice réglé (favori, poulie), un profil, une semaine prévue, un programme,
/// une séance en cours.
void _seedV5(dynamic raw) {
  for (final statement in schemaV5) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute(
    "INSERT INTO exercise_settings (exercise_id, preference, is_absent_at_gym, pulley_ratio, stack_from_lbs, "
    "stack_step_lbs, equipment) VALUES ('traction', 'favorite', 0, 0.5, 80, 15, NULL)",
  );
  raw.execute(
    "INSERT INTO profiles (id, global_goal, physique_target, updated_at) VALUES (1, 'muscle_gain', 'gymnast', 3000)",
  );
  raw.execute("INSERT INTO planned_weeks (week_start, planned_sessions) VALUES ('2026-12-21', 4)");
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, reference_rpe, reference_reps) "
    "VALUES ('i1', 't1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 8, 9)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, planned_sets, reps_min, reps_max, "
    "rest_seconds, planned_weight_kg, template_item_id, planned_reps) "
    "VALUES ('e1', 's1', 0, 'traction', 'series', 3, 6, 10, 120, 10, 'i1', 9)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 10, NULL, 8, 8.5)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL)");
  raw.execute('PRAGMA user_version = 5');
}

/// Une base v6 créée par main (story 3.3) : un mouvement à faire progresser, une séance en cours en Tabata, avec un
/// round noté et un repos lancé.
void _seedV6(dynamic raw) {
  for (final statement in schemaV6) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute(
    "INSERT INTO exercise_settings (exercise_id, preference, is_absent_at_gym, pulley_ratio, stack_from_lbs, "
    "stack_step_lbs, equipment, focused_at) VALUES ('traction', 'favorite', 0, NULL, NULL, NULL, NULL, 2000)",
  );
  raw.execute("INSERT INTO programs VALUES ('prog', 'Full body', 1, NULL)");
  raw.execute("INSERT INTO session_templates VALUES ('t1', 'prog', 'Full body A', 0)");
  raw.execute(
    "INSERT INTO template_items (id, template_id, position, exercise_id, format, sets, reps_min, reps_max, "
    "rest_seconds, reference_weight_kg, rounds, work_seconds, off_seconds, reference_reps) "
    "VALUES ('i1', 't1', 0, 'traction', 'tabata', NULL, 10, 10, NULL, 0, 8, 20, 10, 10)",
  );
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', 't1', 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, reps_min, reps_max, "
    "planned_weight_kg, rounds, work_seconds, off_seconds, template_item_id, planned_reps) "
    "VALUES ('e1', 's1', 0, 'traction', 'tabata', 10, 10, 0, 8, 20, 10, 'i1', 10)",
  );
  raw.execute("INSERT INTO sets VALUES ('x1', 'e1', 0, 0, NULL, 10, NULL)");
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', 5000, 90)");
  raw.execute('PRAGMA user_version = 6');
}

/// Une base v7 : deux semaines prévues, jamais mesurées, et une séance en cours avec un chrono.
void _seedV7(dynamic raw) {
  for (final statement in schemaV7) {
    raw.execute(statement);
  }
  raw.execute('''INSERT INTO places VALUES ('p1', 'gym', '["barbell"]', NULL, NULL, NULL, '[]')''');
  raw.execute("INSERT INTO planned_weeks VALUES ('2026-12-14', 4)");
  raw.execute("INSERT INTO planned_weeks VALUES ('2026-12-21', 3)");
  raw.execute(
    "INSERT INTO sessions (id, template_id, name, place_id, started_at, ended_at) "
    "VALUES ('s1', NULL, 'Full body A', 'p1', 1000, NULL)",
  );
  raw.execute(
    "INSERT INTO session_entries (id, session_id, position, exercise_id, format, rounds) "
    "VALUES ('e1', 's1', 0, 'traction', 'tabata', 8)",
  );
  raw.execute("INSERT INTO active_workouts VALUES (1, 's1', 'e1', NULL, NULL, 'e1', 9000, 5, 10)");
  raw.execute('PRAGMA user_version = 7');
}

Future<Map<String, List<String>>> _columns(AppDatabase db) async {
  final tables = await db
      .customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
      .get();
  return {
    for (final t in tables)
      t.read<String>('name'): [
        for (final c in await db.customSelect('PRAGMA table_info(${t.read<String>('name')})').get())
          '${c.read<String>('name')} ${c.read<String>('type')} ${c.read<int>('notnull')}',
      ]..sort(),
  };
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('v1 → v8 keeps the data and adds the workout columns and table', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV1));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 8);

    final item = await db.select(db.templateItems).getSingle();
    expect(item.referenceWeightKg, 10);
    expect(item.referenceRpe, isNull);
    expect(item.referenceReps, isNull);
    final entry = await db.select(db.sessionEntries).getSingle();
    expect(entry.exerciseId, 'traction');
    expect(entry.format, ExerciseFormat.series);
    expect(
      [entry.plannedSets, entry.repsMin, entry.repsMax, entry.restSeconds, entry.plannedWeightKg, entry.groupKey],
      [null, null, null, null, null, null],
    );
    final set = await db.select(db.workoutSets).getSingle();
    expect([set.weightKg, set.reps, set.rpe], [10, 8, 8.5]);
    expect(await db.select(db.activeWorkouts).get(), isEmpty);
    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await db.select(db.plannedWeeks).get(), isEmpty);
    expect((await db.select(db.sessions).getSingle()).endedAt, 2000);
    expect(
      [entry.templateItemId, entry.swapReason, entry.isKeptInTemplate, entry.plannedReps],
      [null, null, false, null],
    );
  });

  test('v2 → v8 keeps the running Séance and adds the replacement columns, empty', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV2));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 8);
    final entry = await db.select(db.sessionEntries).getSingle();
    expect([entry.exerciseId, entry.plannedSets, entry.plannedWeightKg], ['traction', 3, 10]);
    expect([entry.swappedFromExerciseId, entry.templateItemId, entry.swapReason], [null, null, null]);
    expect(entry.isKeptInTemplate, isFalse);
    final item = await db.select(db.templateItems).getSingle();
    expect([item.referenceWeightKg, item.referenceRpe], [10, 8]);
    final active = await db.select(db.activeWorkouts).getSingle();
    expect([active.sessionId, active.currentEntryId], ['s1', 'e1']);
    expect((await db.select(db.workoutSets).getSingle()).rpe, 8.5);
  });

  test('v3 → v8 keeps the running Séance and its kept replacement; next reps empty until the next finish', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV3));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 8);
    final entry = await db.select(db.sessionEntries).getSingle();
    expect(
      [entry.exerciseId, entry.templateItemId, entry.swapReason, entry.isKeptInTemplate, entry.plannedReps],
      ['traction-en-supination', 'i1', SwapReason.preferred, true, null],
    );
    final item = await db.select(db.templateItems).getSingle();
    expect([item.referenceWeightKg, item.referenceRpe, item.referenceReps], [10, 8, null]);
    expect((await db.select(db.activeWorkouts).getSingle()).currentEntryId, 'e1');
    expect((await db.select(db.workoutSets).getSingle()).reps, 8);

    await (db.update(
      db.templateItems,
    )..where((i) => i.id.equals('i1'))).write(const TemplateItemsCompanion(referenceReps: Value(9)));
    expect((await db.select(db.templateItems).getSingle()).referenceReps, 9);
  });

  test('v4 → v8 keeps everything main recorded and adds an empty profile and planned weeks', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV4));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 8);
    final week = await db.select(db.weekSettings).getSingle();
    expect([week.sessionsPerWeek, week.minutesPerSession], [4, 75]);
    final muscle = await db.select(db.muscleSettings).getSingle();
    expect([muscle.muscle, muscle.targetSets], [Muscle.back, 16]);
    final program = await db.select(db.programs).getSingle();
    expect([program.name, program.isActive], ['Full body', true]);
    expect((await db.select(db.programWeekDays).getSingle()).templateId, 't1');
    final item = await db.select(db.templateItems).getSingle();
    expect([item.referenceWeightKg, item.referenceRpe, item.referenceReps], [10, 8, 9]);
    final entry = await db.select(db.sessionEntries).getSingle();
    expect([entry.templateItemId, entry.plannedReps], ['i1', 8]);
    expect((await db.select(db.sessions).getSingle()).endedAt, 2000);
    expect((await db.select(db.workoutSets).getSingle()).rpe, 8.5);
    expect(await db.select(db.profiles).get(), isEmpty);
    expect(await db.select(db.plannedWeeks).get(), isEmpty);

    await db
        .into(db.profiles)
        .insert(
          ProfilesCompanion.insert(
            id: const Value(1),
            globalGoal: GlobalGoal.muscleGain,
            physiqueTarget: PhysiqueTarget.gymnast,
            updatedAt: 3000,
          ),
        );
    await db.into(db.plannedWeeks).insert(PlannedWeeksCompanion.insert(weekStart: '2026-12-21', plannedSessions: 4));
    expect((await db.select(db.profiles).getSingle()).physiqueTarget, PhysiqueTarget.gymnast);
    expect((await db.select(db.plannedWeeks).getSingle()).plannedSessions, 4);
  });

  test(
    'v5 → v8 keeps the settings, the profile, the planned week and the running Séance; nothing chosen to progress',
    () async {
      final db = AppDatabase(NativeDatabase.memory(setup: _seedV5));
      addTearDown(db.close);

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 8);
      final setting = await db.select(db.exerciseSettings).getSingle();
      expect(
        [setting.exerciseId, setting.preference, setting.pulleyRatio, setting.stackFromLbs, setting.focusedAt],
        ['traction', Preference.favorite, 0.5, 80, null],
      );
      final profile = await db.select(db.profiles).getSingle();
      expect(
        [profile.globalGoal, profile.physiqueTarget, profile.updatedAt],
        [GlobalGoal.muscleGain, PhysiqueTarget.gymnast, 3000],
      );
      expect((await db.select(db.plannedWeeks).getSingle()).plannedSessions, 4);
      final item = await db.select(db.templateItems).getSingle();
      expect([item.referenceWeightKg, item.referenceRpe, item.referenceReps], [10, 8, 9]);
      final entry = await db.select(db.sessionEntries).getSingle();
      expect([entry.templateItemId, entry.plannedReps], ['i1', 9]);
      expect((await db.select(db.workoutSets).getSingle()).rpe, 8.5);
      expect((await db.select(db.activeWorkouts).getSingle()).currentEntryId, 'e1');

      await (db.update(
        db.exerciseSettings,
      )..where((s) => s.exerciseId.equals('traction'))).write(const ExerciseSettingsCompanion(focusedAt: Value(2000)));
      expect((await db.select(db.exerciseSettings).getSingle()).focusedAt, 2000);
    },
  );

  test('v6 → v8 keeps the running Séance, its rest, its round and the focused movement; no clock yet', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV6));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 8);
    final active = await db.select(db.activeWorkouts).getSingle();
    expect([active.sessionId, active.currentEntryId, active.restEndsAt, active.restSeconds], ['s1', 'e1', 5000, 90]);
    expect([active.clockEntryId, active.clockEndsAt, active.clockWeightKg, active.clockReps], [null, null, null, null]);
    expect((await db.select(db.exerciseSettings).getSingle()).focusedAt, 2000);
    final entry = await db.select(db.sessionEntries).getSingle();
    expect(
      [entry.format, entry.rounds, entry.workSeconds, entry.offSeconds, entry.plannedReps],
      [ExerciseFormat.tabata, 8, 20, 10, 10],
    );
    expect((await db.select(db.workoutSets).getSingle()).reps, 10);
    expect((await db.select(db.templateItems).getSingle()).referenceReps, 10);

    await (db.update(db.activeWorkouts)..where((a) => a.id.equals(1))).write(
      const ActiveWorkoutsCompanion(
        clockEntryId: Value('e1'),
        clockEndsAt: Value(9000),
        clockWeightKg: Value(5),
        clockReps: Value(10),
      ),
    );
    final clocked = await db.select(db.activeWorkouts).getSingle();
    expect([clocked.clockEntryId, clocked.clockEndsAt, clocked.clockWeightKg, clocked.clockReps], ['e1', 9000, 5, 10]);
    // La clé étrangère tient : l'entrée retirée efface le chrono, pas la séance en cours.
    await db.delete(db.workoutSets).go();
    await db.delete(db.sessionEntries).go();
    expect((await db.select(db.activeWorkouts).getSingle()).clockEntryId, isNull);
  });

  test('v7 → v8 keeps the planned weeks, not measured yet, and the running clock (E04-REQ-19)', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV7));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 8);
    final weeks = await db.select(db.plannedWeeks).get();
    expect(
      [for (final w in weeks) (w.weekStart, w.plannedSessions, w.fluideGoal, w.isComplete, w.isAssumed)],
      [('2026-12-14', 4, null, null, false), ('2026-12-21', 3, null, null, false)],
    );
    final active = await db.select(db.activeWorkouts).getSingle();
    expect([active.clockEntryId, active.clockEndsAt, active.clockWeightKg, active.clockReps], ['e1', 9000, 5, 10]);

    await (db.update(db.plannedWeeks)..where((w) => w.weekStart.equals('2026-12-14'))).write(
      const PlannedWeeksCompanion(fluideGoal: Value(0.75), isComplete: Value(true)),
    );
    final measured = await (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals('2026-12-14'))).getSingle();
    expect([measured.fluideGoal, measured.isComplete], [0.75, true]);
  });

  test('v3 columns work after the migration: swap reason, kept flag, template item set to null on delete', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV2));
    addTearDown(db.close);
    await (db.update(db.sessionEntries)..where((e) => e.id.equals('e1'))).write(
      const SessionEntriesCompanion(
        templateItemId: Value('i1'),
        swapReason: Value(SwapReason.preferred),
        isKeptInTemplate: Value(true),
      ),
    );
    var entry = await db.select(db.sessionEntries).getSingle();
    expect([entry.templateItemId, entry.swapReason, entry.isKeptInTemplate], ['i1', SwapReason.preferred, true]);
    await db.delete(db.templateItems).go();
    entry = await db.select(db.sessionEntries).getSingle();
    expect(entry.templateItemId, isNull);
  });

  test('a base migrated from v1 to v7 has the same schema as a new one', () async {
    final fromV1 = AppDatabase(NativeDatabase.memory(setup: _seedV1));
    final fromV2 = AppDatabase(NativeDatabase.memory(setup: _seedV2));
    final fromV3 = AppDatabase(NativeDatabase.memory(setup: _seedV3));
    final fromV4 = AppDatabase(NativeDatabase.memory(setup: _seedV4));
    final fromV5 = AppDatabase(NativeDatabase.memory(setup: _seedV5));
    final fromV6 = AppDatabase(NativeDatabase.memory(setup: _seedV6));
    final fromV7 = AppDatabase(NativeDatabase.memory(setup: _seedV7));
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fromV1.close);
    addTearDown(fromV2.close);
    addTearDown(fromV3.close);
    addTearDown(fromV4.close);
    addTearDown(fromV5.close);
    addTearDown(fromV6.close);
    addTearDown(fromV7.close);
    addTearDown(fresh.close);
    final expected = await _columns(fresh);
    expect(await _columns(fromV1), expected);
    expect(await _columns(fromV2), expected);
    expect(await _columns(fromV3), expected);
    expect(await _columns(fromV4), expected);
    expect(await _columns(fromV5), expected);
    expect(await _columns(fromV6), expected);
    expect(await _columns(fromV7), expected);
  });

  test('foreign keys still hold after the migration: deleting a session drops its active row', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV1));
    addTearDown(db.close);
    await db.into(db.activeWorkouts).insert(ActiveWorkoutsCompanion.insert(sessionId: 's1'));
    await (db.delete(db.sessions)..where((s) => s.id.equals('s1'))).go();
    expect(await db.select(db.activeWorkouts).get(), isEmpty);
    expect(await db.select(db.workoutSets).get(), isEmpty);
  });
}
