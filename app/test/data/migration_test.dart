// Migration de la base v1 (E01) vers v2 (E02) : les données gardées, les nouvelles colonnes vides,
// le même schéma qu'une base neuve (AD-12).

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/schema_v1.dart';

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

  test('v1 → v2 keeps the data and adds the workout columns and table', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: _seedV1));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 2);

    final item = await db.select(db.templateItems).getSingle();
    expect(item.referenceWeightKg, 10);
    expect(item.referenceRpe, isNull);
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
    expect((await db.select(db.sessions).getSingle()).endedAt, 2000);
  });

  test('a migrated base has the same schema as a new one', () async {
    final migrated = AppDatabase(NativeDatabase.memory(setup: _seedV1));
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(migrated.close);
    addTearDown(fresh.close);
    expect(await _columns(migrated), await _columns(fresh));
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
