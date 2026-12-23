// L'import PWA reprend deloads, blocs et mouvements choisis, en import neuf et en mode « compléter » (story 6.5,
// E06-REQ-70 à 73, AD-20, W4). Un export fabriqué sur le modèle de celui d'Alexis : un bloc de 6 semaines à partir du
// 26 octobre, son deload la semaine du 7 décembre, puis une semaine « over » le 14 décembre.

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/import_completion.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

const _bench = alexisBench, _row = alexisRow, _curl = alexisCurl;

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  final dec21 = DateTime(2026, 12, 21, 14);
  final dec23 = DateTime(2026, 12, 23, 9);

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  ImportRepository repositoryAt(DateTime now) => ImportRepository(db, catalogue, now: () => now);
  PwaImport translateAt(DateTime now, String json) => translatePwaExport(json, catalogue, now: () => now);
  PwaImportFile fileAt(DateTime now, String json) => PwaImportFile(translateAt(now, json));

  /// La base telle que l'a laissée l'import d'avant la story 6.5, le 21/12 : ni deload, ni bloc PWA, ni mouvement
  /// choisi ; le bloc du 21/12 ouvert par l'import.
  Future<void> importAsBefore(String json) async {
    final data = translateAt(dec21, json).data;
    final legacy = asImportedBefore65(data);
    expect(await repositoryAt(dec21).replaceAll(legacy), isA<Ok<void>>());
  }

  /// Toutes les lignes de toutes les tables, pour comparer deux états de la base.
  Future<Map<String, List<Map<String, Object?>>>> dump() async => {
    for (final table in db.userTablesLeavesFirst)
      table.actualTableName: [
        for (final row in await db.customSelect('SELECT * FROM "${table.actualTableName}" ORDER BY 1, 2').get())
          row.data,
      ],
  };

  Future<List<(String, String?)>> blocks() async => [
    for (final b in await (db.select(db.blocks)..orderBy([(b) => OrderingTerm(expression: b.startWeek)])).get())
      (b.startWeek, b.deloadWeek),
  ];

  Future<List<int>> deloadSessions() async =>
      [for (final s in await (db.select(db.sessions)..where((s) => s.isDeload.equals(true))).get()) s.startedAt]
        ..sort();

  Future<PlannedWeek> plannedWeek(String key) =>
      (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals(key))).getSingle();

  ImportCompletion completionOf(Result<ImportCompletion> result) => (result as Ok<ImportCompletion>).value;

  final deloadStarts = [DateTime(2026, 12, 8, 8), DateTime(2026, 12, 10, 8)].map((d) => d.millisecondsSinceEpoch);

  test('E06-REQ-70.1, 71.1 a fresh import writes the deloads, the block of Oct 26 and a block this week', () async {
    final file = fileAt(dec23, alexisLikeExport());
    expect(await repositoryAt(dec23).replaceWith(file), isA<Ok<void>>());
    expect(await deloadSessions(), deloadStarts.toList());
    expect(await blocks(), [('2026-10-26', '2026-12-07'), ('2026-12-21', null)]);
    final saved = await readTrainingBlocks(db);
    expect(blockAt(saved, DateTime(2026, 12, 9))!.trainingWeeks, 6);
    expect(blockAt(saved, DateTime(2026, 12, 16)), isNull, reason: 'W4 : la semaine du 14/12 est hors bloc');
    expect(blockAt(saved, dec23)!.start, DateTime(2026, 12, 21));
    // E06-REQ-70.2, 08 : la semaine du deload est mesurée aux cibles divisées par deux (12 séries de pecs → 6).
    final deload = await plannedWeek('2026-12-07');
    expect((deload.goalTargetSets, deload.goalDoneSets), (6, 6));
    expect((await plannedWeek('2026-11-30')).goalTargetSets, 12);
  });

  test('a fresh import during the deload week keeps the PWA block, with no other block', () async {
    final now = DateTime(2026, 12, 9, 12);
    expect(await repositoryAt(now).replaceWith(fileAt(now, alexisLikeExport())), isA<Ok<void>>());
    expect(await blocks(), [('2026-10-26', '2026-12-07')]);
    expect(blockAt(await readTrainingBlocks(db), now)!.isDeload, isTrue);
  });

  group('E06-REQ-73 complete an app that already has the workouts', () {
    test('E06-REQ-73.1 to 73.4, 71.4, 71.5 the preview writes nothing; completing adds the deload and the block, '
        'not a single workout', () async {
      await importAsBefore(alexisLikeExport());
      final before = await dump();
      final file = fileAt(dec23, alexisLikeExport());

      final preview = completionOf(await repositoryAt(dec23).previewCompletion(file));
      expect(await dump(), before, reason: 'l\'aperçu n\'écrit rien');

      final done = completionOf(await repositoryAt(dec23).complete(file));
      for (final c in [preview, done]) {
        expect((c.fileSessions, c.foundSessions), (6, 6));
        expect(c.missingSessions, isEmpty);
        expect(c.deloadWeeks, [DateTime(2026, 12, 7)]);
        expect(
          [for (final b in c.addedBlocks) (b.start, b.end, b.trainingWeeks)],
          [(DateTime(2026, 10, 26), DateTime(2026, 12, 13), 6)],
        );
        expect(c.weeksOutsideBlock, [DateTime(2026, 12, 14)]);
        expect(c.remeasuredWeeks, 1, reason: 'seule la semaine du deload change de cible');
        expect((c.fileFocus, c.addedFocus, c.currentBlockStart), (0, 0, DateTime(2026, 12, 21)));
        expect((c.isUnavailable, c.isNothingToAdd), (false, false));
      }

      final after = await dump();
      expect(after['sessions']!.length, before['sessions']!.length);
      expect(after['session_entries'], before['session_entries']);
      expect(after['sets'], before['sets']);
      expect(after['template_items'], before['template_items'], reason: 'INV-1');
      expect(after['muscle_settings'], before['muscle_settings'], reason: 'INV-1');
      expect(await deloadSessions(), deloadStarts.toList());
      expect(await blocks(), [('2026-10-26', '2026-12-07'), ('2026-12-21', null)]);
      expect(blockAt(await readTrainingBlocks(db), DateTime(2026, 12, 16)), isNull);
      final current = blockAt(await readTrainingBlocks(db), dec23)!;
      expect((current.start, current.week), (DateTime(2026, 12, 21), 1));
      expect((await plannedWeek('2026-12-07')).goalTargetSets, 6);
    });

    test(
      'E06-REQ-73.4 the assumed weeks are remeasured on the original targets, else on the targets in place',
      () async {
        await importAsBefore(alexisLikeExport());
        await db.update(db.muscleSettings).write(const MuscleSettingsCompanion(targetSets: Value(40)));
        final file = fileAt(dec23, alexisLikeExport());
        completionOf(await repositoryAt(dec23).previewCompletion(file));
        // La base revient à l'état d'avant, pour essayer ensuite sans cibles d'origine.
        try {
          await db.transaction(() async {
            completionOf(await repositoryAt(dec23).complete(file));
            expect((await plannedWeek('2026-12-07')).goalTargetSets, 6, reason: '12 séries d\'origine, deload : 6');
            throw _Rollback();
          });
        } on _Rollback {
          // Attendu.
        }

        await db.delete(db.originalMuscleTargets).go();
        completionOf(await repositoryAt(dec23).complete(file));
        expect(
          (await plannedWeek('2026-12-07')).goalTargetSets,
          20,
          reason: 'sans cibles d\'origine : 40 en place, deload : 20',
        );
      },
    );

    test('E06-REQ-73.8 an app with no workout (a program, a block) keeps the preview of a fresh import', () async {
      await db.into(db.blocks).insert(BlocksCompanion.insert(startWeek: '2026-12-21'));
      final c = completionOf(await repositoryAt(dec23).previewCompletion(fileAt(dec23, alexisLikeExport())));
      expect((c.appHasSessions, c.isUnavailable), (false, true));
      await importAsBefore(alexisLikeExport());
      expect(
        completionOf(await repositoryAt(dec23).previewCompletion(fileAt(dec23, alexisLikeExport()))).appHasSessions,
        isTrue,
      );
    });

    test(
      'E06-REQ-73.5, 73.10 completing twice leaves the same base, and the second time there is nothing to add',
      () async {
        await importAsBefore(alexisLikeExport());
        final file = fileAt(dec23, alexisLikeExport());
        completionOf(await repositoryAt(dec23).complete(file));
        final once = await dump();
        final again = completionOf(await repositoryAt(dec23).complete(file));
        expect(await dump(), once);
        expect((again.isNothingToAdd, again.foundSessions), (true, 6));
        expect(again.weeksOutsideBlock, isEmpty);
        expect(completionOf(await repositoryAt(dec23).previewCompletion(file)).isNothingToAdd, isTrue);
      },
    );

    test('E06-REQ-73.3 a workout deleted since the first import is counted as not found, and not created', () async {
      await importAsBefore(alexisLikeExport());
      final gone = DateTime(2026, 11, 17, 8).millisecondsSinceEpoch;
      final session = await (db.select(db.sessions)..where((s) => s.startedAt.equals(gone))).getSingle();
      final entries = await (db.select(db.sessionEntries)..where((e) => e.sessionId.equals(session.id))).get();
      await (db.delete(db.workoutSets)..where((x) => x.entryId.isIn([for (final e in entries) e.id]))).go();
      await (db.delete(db.sessionEntries)..where((e) => e.sessionId.equals(session.id))).go();
      await (db.delete(db.sessions)..where((s) => s.id.equals(session.id))).go();

      final c = completionOf(await repositoryAt(dec23).complete(fileAt(dec23, alexisLikeExport())));
      expect(c.foundSessions, 5);
      expect(c.missingSessions, [DateTime(2026, 11, 17, 8)]);
      expect(await db.select(db.sessions).get(), hasLength(5));
    });

    test('E06-REQ-72.1 the focus lifts of the PWA, in their order, when the app has none', () async {
      final json = alexisLikeExport(focus: ['c', 'r', 'b']);
      await importAsBefore(json);
      final c = completionOf(await repositoryAt(dec23).complete(fileAt(dec23, json)));
      expect((c.fileFocus, c.addedFocus), (3, 3));
      final focus =
          await (db.select(db.exerciseSettings)
                ..where((s) => s.focusedAt.isNotNull())
                ..orderBy([(s) => OrderingTerm(expression: s.focusedAt)]))
              .get();
      expect([for (final s in focus) catalogue.byId(s.exerciseId)!.pwaName], [_curl, _row, _bench]);
    });

    test('E06-REQ-72.2 the app already has a focus lift: it is kept alone', () async {
      final json = alexisLikeExport(focus: ['c', 'r', 'b']);
      await importAsBefore(json);
      final bench = catalogue.byPwaName(_bench)!.id;
      await db
          .into(db.exerciseSettings)
          .insertOnConflictUpdate(ExerciseSettingsCompanion.insert(exerciseId: bench, focusedAt: const Value(42)));
      final c = completionOf(await repositoryAt(dec23).complete(fileAt(dec23, json)));
      expect((c.fileFocus, c.addedFocus, c.keptFocus), (3, 0, 1));
      final focus = await (db.select(db.exerciseSettings)..where((s) => s.focusedAt.isNotNull())).get();
      expect([for (final s in focus) (s.exerciseId, s.focusedAt)], [(bench, 42)]);
    });

    test('a file whose workouts are not in the app: nothing to complete (maquette 23.6)', () async {
      await importAsBefore(sampleExport());
      final c = completionOf(await repositoryAt(dec23).previewCompletion(fileAt(dec23, alexisLikeExport())));
      expect((c.foundSessions, c.isUnavailable), (0, true));
    });

    test('a past block that would reach into the current block is left out: the current block does not move', () async {
      // L'app a ouvert son bloc le 30/11, pendant le bloc de la PWA : celui-ci finirait après, il n'est pas ajouté.
      await importAsBefore(alexisLikeExport());
      await db.delete(db.blocks).go();
      await db.into(db.blocks).insert(BlocksCompanion.insert(startWeek: '2026-11-30'));
      final c = completionOf(await repositoryAt(dec23).complete(fileAt(dec23, alexisLikeExport())));
      expect(c.addedBlocks, isEmpty);
      expect(await blocks(), [('2026-11-30', null)]);
    });
  });
}

class _Rollback implements Exception {}
