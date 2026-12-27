// Migrations de chaque schéma vers l'actuel, sur les bases d'essai de `schema_seeds.dart` : les données gardées, les
// nouvelles colonnes et tables vides ou reprises, le même schéma qu'une base neuve, et la même chose par une sauvegarde
// restaurée (AD-12, E01-REQ-27.1).

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/backup/backup_format.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';
import '../fixtures/schema_seeds.dart';
import '../fixtures/schema_v10.dart';
import '../fixtures/schema_v12.dart';
import '../fixtures/schema_v13.dart';
import '../fixtures/schema_v14.dart';
import '../fixtures/schema_v9.dart';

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

const _schemaQuery =
    "SELECT name, sql FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name";

/// Les index de la base, par nom (O6.1) : ceux des clés primaires, que SQLite crée seul, n'y sont pas.
Future<Map<String, String>> _indexes(AppDatabase db) async => {
  for (final row
      in await db
          .customSelect("SELECT name, sql FROM sqlite_master WHERE type = 'index' AND sql IS NOT NULL ORDER BY name")
          .get())
    row.read<String>('name'): row.read<String>('sql'),
};

/// Une base d'essai relue en valeurs brutes, juste après l'avoir remplie et avant que drift la migre.
class _RawSeed {
  _RawSeed(this._seed);
  final SchemaSeed _seed;

  late final int version;
  late final List<(String, String)> schema;
  final BackupTables tables = {};

  void call(dynamic raw) {
    _seed(raw);
    version = raw.select('PRAGMA user_version').first['user_version'] as int;
    schema = [for (final row in raw.select(_schemaQuery)) (row['name'] as String, row['sql'] as String)];
    for (final (name, _) in schema) {
      tables[name] = [for (final row in raw.select('SELECT * FROM "$name"')) Map<String, Object?>.from(row as Map)];
    }
  }
}

/// Toutes les lignes de toutes les tables, dans l'ordre de leur clé primaire.
Future<BackupTables> _dump(AppDatabase db) async => {
  for (final table in db.allTables)
    table.actualTableName: [
      for (final row
          in await db
              .customSelect(
                'SELECT * FROM "${table.actualTableName}" '
                'ORDER BY ${table.$primaryKey.map((c) => '"${c.name}"').join(', ')}',
              )
              .get())
        row.data,
    ],
};

Future<Map<String, int>> _originalTargets(AppDatabase db) async => {
  for (final row in await db.customSelect('SELECT muscle, target_sets FROM original_muscle_targets').get())
    row.read<String>('muscle'): row.read<int>('target_sets'),
};

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('v1 → current keeps the data and adds the workout columns and table', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[1]));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);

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

  test('v2 → current keeps the running Séance and adds the replacement columns, empty', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[2]));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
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

  test(
    'v3 → current keeps the running Séance and its kept replacement; next reps empty until the next finish',
    () async {
      final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[3]));
      addTearDown(db.close);

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), db.schemaVersion);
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
    },
  );

  test('v4 → current keeps everything main recorded and adds an empty profile and planned weeks', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[4]));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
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
    'v5 → current keeps the settings, the profile, the planned week and the running Séance; nothing chosen to progress',
    () async {
      final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[5]));
      addTearDown(db.close);

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), db.schemaVersion);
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

  test('v6 → current keeps the running Séance, its rest, its round and the focused movement; no clock yet', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[6]));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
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

  test('v7 → current keeps the planned weeks, not measured yet, and the running clock (E04-REQ-19)', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[7]));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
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
    final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[2]));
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

  test('E01-REQ-27.1 every schema, from 1 to the current one, has its seed base', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(schemaSeeds.keys.toList()..sort(), [
      for (var schema = 1; schema <= db.schemaVersion; schema++) schema,
    ], reason: 'le schéma a changé : ajoute sa base d\'essai dans test/fixtures/schema_seeds.dart');
  });

  test('E01-REQ-27.1 the seed base of the current schema is exactly a new base', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final seeded = _RawSeed(schemaSeeds[fresh.schemaVersion]!);
    final db = AppDatabase(NativeDatabase.memory(setup: seeded.call));
    addTearDown(db.close);
    final expected = [
      for (final row in await fresh.customSelect(_schemaQuery).get())
        (row.read<String>('name'), row.read<String>('sql')),
    ];
    await db.customSelect('SELECT 1').get();
    expect(seeded.schema, expected);
  });

  for (final MapEntry(key: schema, value: seed) in schemaSeeds.entries) {
    test('a base migrated from v$schema has the same schema as a new one', () async {
      final migrated = AppDatabase(NativeDatabase.memory(setup: seed));
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(migrated.close);
      addTearDown(fresh.close);
      expect(await _columns(migrated), await _columns(fresh));
      expect(await _indexes(migrated), await _indexes(fresh));
    });
  }

  for (final (name, schema, seed) in <(String, int, SchemaSeed)>[
    for (final MapEntry(key: schema, value: seed) in schemaSeeds.entries) ('v$schema', schema, seed),
    ('v8 regenerated', 8, seedV8Regenerated),
    ('v8 without the PWA', 8, seedV8WithoutPwa),
    ('v8 without an active program', 8, seedV8WithoutProgram),
  ]) {
    test('E01-REQ-27.1 $name: a restored backup equals the migrated base', () async {
      // Les valeurs brutes de la base d'essai, lues avant sa migration : la sauvegarde que l'app d'alors écrivait.
      final raw = _RawSeed(seed);
      final migrated = AppDatabase(NativeDatabase.memory(setup: raw.call));
      addTearDown(migrated.close);
      // La migration ne connaît pas la date : le premier bloc d'une base d'avant le schéma 10 commence à l'ouverture de
      // l'app, celui d'une sauvegarde à sa restauration (E06-REQ-02).
      final now = DateTime(2026, 12, 23, 18);
      await ensureBlockStarted(migrated, now);
      final expected = await _dump(migrated);
      expect(raw.version, schema);
      expect(raw.tables.values.expand((rows) => rows), isNotEmpty);

      final restored = AppDatabase(NativeDatabase.memory());
      addTearDown(restored.close);
      final repository = ImportRepository(restored, loadTestCatalogue(), now: () => now);
      final file = repository.readFile(
        encodeBackup(schema: schema, exportedAt: DateTime.utc(2026), tables: raw.tables),
      );
      expect(file, isA<Ok<ImportFile>>());
      expect(await repository.replaceWith((file as Ok<ImportFile>).value), isA<Ok<void>>());
      expect(await _dump(restored), expected);
    });
  }

  group('E01-REQ-26.3 v8 → v9: the original targets of the PWA', () {
    Future<Map<String, int>> originalsOf(SchemaSeed seed) async {
      final db = AppDatabase(NativeDatabase.memory(setup: seed));
      addTearDown(db.close);
      return _originalTargets(db);
    }

    test('never regenerated: the targets in use are the original ones', () async {
      expect(await originalsOf(seedV8), {'shoulders': 14, 'back': 10});
    });

    test('never regenerated, before the profile existed or without a program date', () async {
      expect(await originalsOf(schemaSeeds[4]!), {'back': 16});
      expect(
        await originalsOf((raw) {
          seedV8(raw);
          raw.execute('UPDATE programs SET created_at = NULL');
        }),
        {'shoulders': 14, 'back': 10},
      );
      expect(
        await originalsOf((raw) {
          seedV8(raw);
          raw.execute('DELETE FROM profiles');
        }),
        {'shoulders': 14, 'back': 10},
      );
    });

    test('cut right after the targets were written: the next opening runs the step again and opens', () async {
      expect(
        await originalsOf((raw) {
          seedV8(raw);
          raw.execute(schemaV9.singleWhere((sql) => sql.contains('"original_muscle_targets"')));
          raw.execute('INSERT INTO original_muscle_targets SELECT muscle, target_sets FROM muscle_settings');
        }),
        {'shoulders': 14, 'back': 10},
      );
    });

    test('regenerated: the original targets are lost, none is invented', () async {
      expect(await originalsOf(seedV8Regenerated), isEmpty);
    });

    test('without the PWA, or without an active program: none', () async {
      expect(await originalsOf(seedV8WithoutPwa), isEmpty);
      expect(await originalsOf(seedV8WithoutProgram), isEmpty);
    });
  });

  test(
    'INV-6 v8 → current keeps the finished Séance, the measured week, the seen explanation and the targets in use',
    () async {
      final db = AppDatabase(NativeDatabase.memory(setup: seedV8));
      addTearDown(db.close);
      final session = await db.select(db.sessions).getSingle();
      expect([session.name, session.startedAt, session.endedAt], ['Haut A', 1000, 2000]);
      final set = await db.select(db.workoutSets).getSingle();
      expect([set.weightKg, set.reps, set.rpe], [10, 8, 8.5]);
      final week = await db.select(db.plannedWeeks).getSingle();
      expect([week.fluideGoal, week.isComplete, week.isAssumed], [0.75, false, true]);
      expect((await db.select(db.seenExplanations).getSingle()).key, 'session_proposal');
      expect(
        {for (final m in await db.select(db.muscleSettings).get()) m.muscle: m.targetSets},
        {Muscle.shoulders: 14, Muscle.back: 10},
      );
    },
  );

  test(
    'v10 → v11 (E05-REQ-06, 23): no place chosen yet, nothing replaced by hand; both columns can be written',
    () async {
      final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[10]));
      addTearDown(db.close);
      final place = await db.select(db.places).getSingle();
      expect([place.kind, place.extras, place.lastChosenAt], [PlaceKind.gym, isEmpty, null]);
      final entry = await db.select(db.sessionEntries).getSingle();
      expect([entry.exerciseId, entry.plannedReps, entry.isReplacedByHand], ['traction', 8, false]);
      await db.update(db.places).write(const PlacesCompanion(lastChosenAt: Value(6000)));
      await db
          .update(db.sessionEntries)
          .write(const SessionEntriesCompanion(isReplacedByHand: Value(true), swapReason: Value(SwapReason.place)));
      expect((await db.select(db.places).getSingle()).lastChosenAt, 6000);
      final changed = await db.select(db.sessionEntries).getSingle();
      expect([changed.isReplacedByHand, changed.swapReason], [true, SwapReason.place]);
    },
  );

  test('v10 → v11 (E05-REQ-23): replaced with a reason, by hand; without one, from the PWA, unknown', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          schemaSeeds[10]!(raw);
          for (final (id, from, reason) in [('h1', "'crunch'", "'machine_taken'"), ('h2', "'crunch'", 'NULL')]) {
            raw.execute(
              'INSERT INTO session_entries (id, session_id, position, exercise_id, format, swapped_from_exercise_id, '
              "swap_reason) VALUES ('$id', 's1', 5, 'traction', 'series', $from, $reason)",
            );
          }
        },
      ),
    );
    addTearDown(db.close);
    expect(
      {for (final e in await db.select(db.sessionEntries).get()) e.id: e.isReplacedByHand},
      {'e1': false, 'h1': true, 'h2': null},
    );
  });

  test(
    'INV-1, INV-6 v9 → current keeps the program and the finished Séance; its first block starts at the opening',
    () async {
      final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[9]));
      addTearDown(db.close);
      final session = await db.select(db.sessions).getSingle();
      expect([session.name, session.endedAt, session.isDeload], ['Haut A', 2000, false]);
      expect(await db.select(db.workoutSets).get(), hasLength(1));
      expect(await db.select(db.blocks).get(), isEmpty);

      await ensureBlockStarted(db, DateTime(2026, 12, 23, 18));
      final block = await db.select(db.blocks).getSingle();
      expect([block.startWeek, block.deloadWeek], ['2026-12-21', null]);
    },
  );

  test('v9 cut in the middle of the step: the next opening runs it again and opens', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          schemaSeeds[9]!(raw);
          raw.execute(schemaV10.singleWhere((sql) => sql.startsWith('CREATE TABLE "blocks"')));
          raw.execute(
            'ALTER TABLE sessions ADD COLUMN is_deload INTEGER NOT NULL DEFAULT 0 CHECK (is_deload IN (0, 1))',
          );
        },
      ),
    );
    addTearDown(db.close);
    expect((await db.select(db.sessions).getSingle()).isDeload, isFalse);
  });

  test('v10 keeps its block, its advanced deload and its deload Séance', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: seedV10));
    addTearDown(db.close);
    final block = await db.select(db.blocks).getSingle();
    expect([block.startWeek, block.deloadWeek], ['2026-12-07', '2026-12-21']);
    expect({for (final s in await db.select(db.sessions).get()) s.id: s.isDeload}, {'s1': false, 's2': true});
    expect((await readBlock(db, DateTime(2026, 12, 23)))!.isDeload, isTrue);
  });

  test('v11 → v12 (E06, story 3): no review opened, nothing decided; both can be written, the rest is kept', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: seedV11));
    addTearDown(db.close);
    expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
    expect(await db.select(db.blockReviews).get(), isEmpty);
    expect(await db.select(db.blockAdjustments).get(), isEmpty);
    expect((await db.select(db.blocks).getSingle()).deloadWeek, '2026-12-21');
    expect(
      {for (final p in await db.select(db.places).get()) p.id: p.lastChosenAt},
      {'p1': null, 'p2': 6000},
      reason: 'ce que la v11 a ajouté reste',
    );
    expect({
      for (final e in await db.select(db.sessionEntries).get()) e.id: e.isReplacedByHand,
    }, containsPair('e3', true));

    await db.into(db.blockReviews).insert(BlockReviewsCompanion.insert(startWeek: '2026-12-07', openedAt: 1));
    await db
        .into(db.blockAdjustments)
        .insert(
          BlockAdjustmentsCompanion.insert(
            startWeek: '2026-12-07',
            templateItemId: 'i1',
            exerciseId: 'traction',
            muscle: Muscle.back,
            setsFrom: 3,
            setsTo: 5,
            isAccepted: true,
            appliesOn: '2026-12-28',
          ),
        );
    // Le programme supprimé emporte ses ajustements.
    await db.delete(db.templateItems).go();
    expect(await db.select(db.blockAdjustments).get(), isEmpty);
  });

  test('v11 cut in the middle of the step to v12: the next opening runs it again and opens', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          seedV11(raw);
          raw.execute(schemaV12.singleWhere((sql) => sql.startsWith('CREATE TABLE "block_reviews"')));
        },
      ),
    );
    addTearDown(db.close);
    expect(await db.select(db.blockReviews).get(), isEmpty);
    expect(await db.select(db.blockAdjustments).get(), isEmpty);
  });

  test('v12 keeps its opened review and the adjustment waiting for Monday', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: seedV12));
    addTearDown(db.close);
    expect((await db.select(db.blockReviews).getSingle()).startWeek, '2026-12-07');
    final waiting = await db.select(db.blockAdjustments).getSingle();
    expect([waiting.templateItemId, waiting.setsTo, waiting.isAccepted, waiting.appliedAt], ['i1', 5, true, null]);
    expect(waiting.droppedAt, isNull);
  });

  group('v12 → v13 (E06, story 4)', () {
    /// La v12, avec un matériel réglé sur la traction et un crunch noté à la machine par la PWA.
    void seedV12WithEquipment(dynamic raw) {
      seedV12(raw);
      raw.execute(
        "INSERT INTO exercise_settings (exercise_id, preference, is_absent_at_gym, equipment) "
        "VALUES ('traction', 'neutral', 0, 'machine')",
      );
      raw.execute("UPDATE session_entries SET equipment_override = 'dumbbell' WHERE id = 'e3'");
      raw.execute("INSERT INTO sessions (id, name, place_id, started_at) VALUES ('s9', 'Libre', 'p1', 9000)");
    }

    Future<void> expectFilled(AppDatabase db) async {
      expect(
        {for (final s in await db.select(db.sessions).get()) s.id: s.programId},
        {'s1': 'prog', 's2': 'prog', 's9': null},
        reason: 'le programme de la séance type ; sans séance type, aucun',
      );
      expect(
        {for (final e in await db.select(db.sessionEntries).get()) e.id: e.equipment},
        {'e1': Equipment.machine, 'e2': null, 'e3': Equipment.dumbbell},
        reason: 'le matériel de la PWA, sinon celui réglé, sinon le catalogue (null)',
      );
      final week = await db.select(db.plannedWeeks).getSingle();
      expect(
        (week.fluideGoal, week.goalDoneSets, week.goalTargetSets),
        (0.75, null, null),
        reason: 'mesurée avant : sa part reste, sans séries',
      );
      expect((await _indexes(db)).keys, [
        'session_entries_exercise_id',
        'session_entries_session_id',
        'sessions_started_at',
        'sets_entry_id',
      ]);
    }

    test('E06-REQ-51.2, 57.1 the program and the equipment of each session are copied, the measures kept', () async {
      final db = AppDatabase(NativeDatabase.memory(setup: seedV12WithEquipment));
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
      await expectFilled(db);
    });

    test('cut in the middle of the step: the next opening runs it again and fills the rest', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            seedV12WithEquipment(raw);
            // Coupée après deux colonnes et un index : la base est restée en v12.
            raw.execute('ALTER TABLE sessions ADD COLUMN program_id TEXT NULL');
            raw.execute('ALTER TABLE session_entries ADD COLUMN equipment TEXT NULL');
            raw.execute(schemaV13.singleWhere((sql) => sql.contains('sets_entry_id')));
            raw.execute("UPDATE sessions SET program_id = 'prog' WHERE id = 's1'");
          },
        ),
      );
      addTearDown(db.close);
      await expectFilled(db);
    });

    test('a v12 backup restored gets the same copies as the migrated base (AD-12)', () async {
      final raw = _RawSeed(seedV12WithEquipment);
      final migrated = AppDatabase(NativeDatabase.memory(setup: raw.call));
      addTearDown(migrated.close);
      final now = DateTime(2026, 12, 23, 18);
      await ensureBlockStarted(migrated, now);
      final restored = AppDatabase(NativeDatabase.memory());
      addTearDown(restored.close);
      final repository = ImportRepository(restored, loadTestCatalogue(), now: () => now);
      final file = repository.readFile(encodeBackup(schema: 12, exportedAt: DateTime.utc(2026), tables: raw.tables));
      expect(await repository.replaceWith((file as Ok<ImportFile>).value), isA<Ok<void>>());
      expect(await _dump(restored), await _dump(migrated));
      await expectFilled(restored);
    });
  });

  test('v13 keeps the copies of its sessions and the sets of its measured week', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: seedV13));
    addTearDown(db.close);
    final session = await (db.select(db.sessions)..where((s) => s.id.equals('s3'))).getSingle();
    final entry = await (db.select(db.sessionEntries)..where((e) => e.id.equals('e4'))).getSingle();
    expect((session.programId, entry.equipment), ('prog', Equipment.machine));
    final week = await (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals('2026-12-21'))).getSingle();
    expect((week.goalDoneSets, week.goalTargetSets), (47, 84));
  });

  group('v13 → v14 (E06, story 6)', () {
    /// La v13, avec une semaine à 90 % pile, une à 89 %, et une jamais mesurée ; celles de la v13 sont à 75 % et 56 %.
    void seedV13WithWeeks(dynamic raw) {
      seedV13(raw);
      raw.execute(
        "INSERT INTO planned_weeks (week_start, planned_sessions, fluide_goal, is_complete) "
        "VALUES ('2026-12-07', 3, ${9 / 10}, 1), ('2026-11-30', 3, ${73 / 82}, 1), ('2026-12-28', 3, NULL, NULL)",
      );
    }

    Future<void> expectPerfect(AppDatabase db) async {
      expect(
        {for (final w in await db.select(db.plannedWeeks).get()) w.weekStart: w.isPerfect},
        {'2026-11-30': false, '2026-12-07': true, '2026-12-14': false, '2026-12-21': false, '2026-12-28': null},
        reason: 'parfaite dès 90 % de sa part ; pas mesurée, rien',
      );
    }

    test('E06-REQ-34 each measured week is perfect from 90 % of its share; the others stay empty', () async {
      final db = AppDatabase(NativeDatabase.memory(setup: seedV13WithWeeks));
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
      await expectPerfect(db);
      final week = await (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals('2026-12-21'))).getSingle();
      expect((week.goalDoneSets, week.goalTargetSets), (47, 84), reason: 'la mesure écrite ne change pas');
    });

    test('cut right after the column was added: the next opening runs the step again and fills it', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            seedV13WithWeeks(raw);
            raw.execute('ALTER TABLE planned_weeks ADD COLUMN is_perfect INTEGER NULL CHECK ("is_perfect" IN (0, 1))');
          },
        ),
      );
      addTearDown(db.close);
      await expectPerfect(db);
    });

    test('a v13 backup restored gets the same perfect weeks as the migrated base (AD-12)', () async {
      final raw = _RawSeed(seedV13WithWeeks);
      final migrated = AppDatabase(NativeDatabase.memory(setup: raw.call));
      addTearDown(migrated.close);
      final now = DateTime(2026, 12, 23, 18);
      await ensureBlockStarted(migrated, now);
      final restored = AppDatabase(NativeDatabase.memory());
      addTearDown(restored.close);
      final repository = ImportRepository(restored, loadTestCatalogue(), now: () => now);
      final file = repository.readFile(encodeBackup(schema: 13, exportedAt: DateTime.utc(2026), tables: raw.tables));
      expect(await repository.replaceWith((file as Ok<ImportFile>).value), isA<Ok<void>>());
      expect(await _dump(restored), await _dump(migrated));
      await expectPerfect(restored);
    });
  });

  test('v14 keeps its perfect week, its week not measured yet and the banner already read', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: seedV14));
    addTearDown(db.close);
    expect(
      {for (final w in await db.select(db.plannedWeeks).get()) w.weekStart: w.isPerfect},
      {'2026-12-14': false, '2026-12-21': true, '2026-12-28': null},
    );
    expect([for (final e in await db.select(db.seenExplanations).get()) e.key], contains('history_in'));
  });

  group('v14 → v15 (E06, story 7)', () {
    Future<void> expectNoReference(AppDatabase db) async {
      final items = await db.select(db.templateItems).get();
      expect(items, isNotEmpty);
      expect(
        [
          for (final i in items)
            (i.referenceSessionId, i.previousReferenceWeightKg, i.previousReferenceReps, i.previousReferenceRpe),
        ],
        everyElement((null, null, null, null)),
        reason: 'aucune réparation possible pour une charge écrite avant le schéma 15 (W7, E06-REQ-43.5)',
      );
      expect(
        (await (db.select(db.templateItems)..where((i) => i.id.equals('i1'))).getSingle()).referenceWeightKg,
        10,
        reason: 'la charge de référence ne change pas',
      );
    }

    test('E06-REQ-43.3 a v14 base gets the reference session column, empty', () async {
      final db = AppDatabase(NativeDatabase.memory(setup: seedV14));
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
      await expectNoReference(db);
    });

    test('cut right after the column was added: the next opening runs the step again without failing', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            seedV14(raw);
            raw.execute('ALTER TABLE template_items ADD COLUMN reference_session_id TEXT NULL');
            raw.execute('ALTER TABLE template_items ADD COLUMN previous_reference_weight_kg REAL NULL');
          },
        ),
      );
      addTearDown(db.close);
      expect((await db.customSelect('PRAGMA user_version').getSingle()).read<int>('user_version'), db.schemaVersion);
      await expectNoReference(db);
    });

    test('AD-12 a v14 backup restored has the column, empty, like the migrated base', () async {
      final raw = _RawSeed(seedV14);
      final migrated = AppDatabase(NativeDatabase.memory(setup: raw.call));
      addTearDown(migrated.close);
      final now = DateTime(2026, 12, 23, 18);
      await ensureBlockStarted(migrated, now);
      final restored = AppDatabase(NativeDatabase.memory());
      addTearDown(restored.close);
      final repository = ImportRepository(restored, loadTestCatalogue(), now: () => now);
      final file = repository.readFile(encodeBackup(schema: 14, exportedAt: DateTime.utc(2026), tables: raw.tables));
      expect(await repository.replaceWith((file as Ok<ImportFile>).value), isA<Ok<void>>());
      expect(await _dump(restored), await _dump(migrated));
      await expectNoReference(restored);
      for (final column in [
        'reference_session_id',
        'previous_reference_weight_kg',
        'previous_reference_reps',
        'previous_reference_rpe',
      ]) {
        expect(schemaV14.join().contains(column), isFalse, reason: 'la sauvegarde 14 n\'a pas $column');
      }
    });
  });

  test('v15 keeps the session that wrote the reference load, and the reference before it', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: seedV15));
    addTearDown(db.close);
    final item = await (db.select(db.templateItems)..where((i) => i.id.equals('i1'))).getSingle();
    expect((item.referenceWeightKg, item.referenceSessionId), (22.5, 's3'));
    expect((item.previousReferenceWeightKg, item.previousReferenceReps, item.previousReferenceRpe), (20, 10, 8));
  });

  test('foreign keys still hold after the migration: deleting a session drops its active row', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: schemaSeeds[1]));
    addTearDown(db.close);
    await db.into(db.activeWorkouts).insert(ActiveWorkoutsCompanion.insert(sessionId: 's1'));
    await (db.delete(db.sessions)..where((s) => s.id.equals('s1'))).go();
    expect(await db.select(db.activeWorkouts).get(), isEmpty);
    expect(await db.select(db.workoutSets).get(), isEmpty);
  });
}
