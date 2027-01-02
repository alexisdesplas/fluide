// Story 6.5 sur l'export PWA réel d'Alexis (risque élevé) : deload du 7/12, bloc du 26/10 (6 semaines), semaine du
// 14/12 hors bloc, bloc du 21/12 intact, en import neuf et en mode « compléter » rejoué deux fois ; story 6.7 : une
// séance rouverte, corrigée, supprimée. Le fichier n'est jamais dans le dépôt : il est lu par la variable
// FLUIDE_PWA_EXPORT. Sans elle, le test est ignoré.
//
//   FLUIDE_PWA_EXPORT=/chemin/vers/fluide-export.json flutter test test/pwa_import/real_completion_test.dart

import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/import_completion.dart';
import 'package:fluide/data/repositories/block_repository.dart';
import 'package:fluide/data/models/past_workout.dart';
import 'package:fluide/data/models/progress_overview.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';
import '../fixtures/workout_fixtures.dart' show okValue;

void main() {
  final path = Platform.environment['FLUIDE_PWA_EXPORT'];
  final skip = path == null || path.isEmpty ? 'FLUIDE_PWA_EXPORT non défini : export réel absent' : null;

  late String json;
  late Catalogue catalogue;
  late AppDatabase db;
  // L'import d'avant la story 6.5 a été fait le 21/12 ; la story est livrée le 23/12.
  final dec21 = DateTime(2026, 12, 21, 14);
  final dec23 = DateTime(2026, 12, 23, 9);

  setUpAll(() {
    if (skip != null) return;
    json = File(path!).readAsStringSync();
    catalogue = loadTestCatalogue();
  });
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  ImportRepository at(DateTime now) => ImportRepository(db, catalogue, now: () => now);
  PwaImportFile fileAt(DateTime now) => PwaImportFile(translatePwaExport(json, catalogue, now: () => now));

  Future<List<(String, String?)>> blocks() async => [
    for (final b in await (db.select(db.blocks)..orderBy([(b) => OrderingTerm(expression: b.startWeek)])).get())
      (b.startWeek, b.deloadWeek),
  ];

  /// Lundis des semaines dont les séances sont notées deload.
  Future<Set<DateTime>> deloadWeeks() async => {
    for (final s in await (db.select(db.sessions)..where((s) => s.isDeload.equals(true))).get())
      weekStart(DateTime.fromMillisecondsSinceEpoch(s.startedAt)),
  };

  Future<void> expectAlexisBlocks() async {
    expect(await deloadWeeks(), {DateTime(2026, 12, 7)});
    expect(await blocks(), [('2026-10-26', '2026-12-07'), ('2026-12-21', null)]);
    final saved = await readTrainingBlocks(db);
    final deload = blockAt(saved, DateTime(2026, 12, 9))!;
    expect((deload.isDeload, deload.start, deload.trainingWeeks), (true, DateTime(2026, 10, 26), 6));
    expect(blockAt(saved, DateTime(2026, 12, 16)), isNull, reason: 'semaine du 14/12 hors bloc (W4)');
    final current = blockAt(saved, dec23)!;
    expect((current.start, current.week), (DateTime(2026, 12, 21), 1));
  }

  Future<Map<String, List<Map<String, Object?>>>> dump() async => {
    for (final table in db.userTablesLeavesFirst)
      table.actualTableName: [
        for (final row in await db.customSelect('SELECT * FROM "${table.actualTableName}" ORDER BY 1, 2').get())
          row.data,
      ],
  };

  test('E06-REQ-70.1, 71.1, 72.1 fresh import of the real export on an empty app', () async {
    expect(await at(dec23).replaceWith(fileAt(dec23)), isA<Ok<void>>());
    await expectAlexisBlocks();
    expect(await (db.select(db.exerciseSettings)..where((s) => s.focusedAt.isNotNull())).get(), isEmpty);
  }, skip: skip);

  test('E06-REQ-73 the real export completed on a base imported before 6.5, then replayed', () async {
    final legacy = asImportedBefore65(translatePwaExport(json, catalogue, now: () => dec21).data);
    expect(await at(dec21).replaceAll(legacy), isA<Ok<void>>());
    final sessionsBefore = await db.select(db.sessions).get();
    final setsBefore = await db.select(db.workoutSets).get();
    expect(await blocks(), [('2026-12-21', null)], reason: 'la base de l\'iPhone avant la story');

    final completed = await at(dec23).complete(fileAt(dec23));
    final c = (completed as Ok<ImportCompletion>).value;
    // ignore: avoid_print
    print(
      'Compléter l\'export réel : ${c.foundSessions} séances sur ${c.fileSessions} retrouvées, '
      '${c.missingSessions.length} introuvables ; deloads ${c.deloadWeeks} ; '
      'blocs ${[for (final b in c.addedBlocks) '${b.start} → ${b.end} (${b.trainingWeeks} sem.)']} ; '
      'hors bloc ${c.weeksOutsideBlock} ; ${c.remeasuredWeeks} semaines remesurées ; '
      'mouvements choisis ${c.addedFocus}/${c.fileFocus}',
    );
    expect((c.foundSessions, c.missingSessions.length, c.isUnavailable), (c.fileSessions, 0, false));
    expect(c.weeksOutsideBlock, [DateTime(2026, 12, 14)]);
    expect([for (final b in c.addedBlocks) b.trainingWeeks], [6]);
    await expectAlexisBlocks();
    expect(await db.select(db.sessions).get(), hasLength(sessionsBefore.length), reason: 'aucune séance ajoutée');
    expect(await db.select(db.workoutSets).get(), setsBefore, reason: 'aucune série touchée');

    final once = await dump();
    final again = (await at(dec23).complete(fileAt(dec23)) as Ok<ImportCompletion>).value;
    expect(again.isNothingToAdd, isTrue);
    expect(await dump(), once, reason: 'rejoué, rien ne change (E06-REQ-73.5)');
  }, skip: skip);

  test('E06, story 6 Progress on the real export: streak, deload of 7/12, 14/12 outside a block, block 2', () async {
    final legacy = asImportedBefore65(translatePwaExport(json, catalogue, now: () => dec21).data);
    expect(await at(dec21).replaceAll(legacy), isA<Ok<void>>());
    expect(await at(dec23).complete(fileAt(dec23)), isA<Ok<ImportCompletion>>());
    final progress = ProgressRepository(
      db,
      catalogue,
      WeekRepository(db, catalogue, now: () => dec23),
      now: () => dec23,
    );
    final overview = (await progress.load() as Ok<ProgressOverview>).value;
    final regularity = overview.regularity;
    CalendarWeek weekOf(DateTime monday) => regularity.weeks.firstWhere((w) => w.monday == monday);
    // ignore: avoid_print
    print(
      'Progress sur l\'export réel : série ${regularity.streak}, meilleure ${regularity.best}, '
      '${regularity.workouts} séances depuis ${regularity.since} ; bloc ${overview.blockNumber} ; '
      '${[for (final w in regularity.weeks) '${w.monday.month}/${w.monday.day} ${w.sessions.length}/${w.plannedSessions} ${w.mark.name}${w.isDeload ? ' deload' : ''}${w.hasBlock ? '' : ' hors bloc'}']}',
    );
    expect(regularity.streak, 2);
    expect(weekOf(DateTime(2026, 12, 7)).isDeload, isTrue);
    expect(weekOf(DateTime(2026, 12, 14)).hasBlock, isFalse);
    expect(weekOf(DateTime(2026, 12, 21)).mark, CalendarMark.current);
    expect(overview.blockNumber, 2);
    expect(overview.importedHistory, isNotNull, reason: 'le bandeau de l\'historique repris');
  }, skip: skip);

  test('E06-REQ-76.7 switching over on the real export: PWA blocks and deloads kept, the current block read with the '
      'rule', () async {
    // Le chemin de l'iPhone : import du 21/12, complété le 23/12, puis l'app ouverte le mercredi 6 janvier, la semaine
    // du 28/12 sans séance (l'export s'arrête le 21/12).
    final legacy = asImportedBefore65(translatePwaExport(json, catalogue, now: () => dec21).data);
    expect(await at(dec21).replaceAll(legacy), isA<Ok<void>>());
    expect(await at(dec23).complete(fileAt(dec23)), isA<Ok<ImportCompletion>>());
    final jan6 = DateTime(2027, 1, 6, 9);
    okValue(await SettingsRepository(db).recordPlannedWeeks(jan6));
    okValue(await BlockRepository(db, catalogue, now: () => jan6).ensureStarted());

    final rows = await blocks();
    final overview = okValue(
      await ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: () => jan6), now: () => jan6).load(),
    );
    final dec21Done = overview.regularity.weeks.firstWhere((w) => w.monday == DateTime(2026, 12, 21)).isDone;
    // ignore: avoid_print
    print('Bascule sur l\'export réel, le 6/1 : semaine du 21/12 faite ? $dec21Done ; lignes de bloc $rows');
    expect(rows.first, ('2026-10-26', '2026-12-07'), reason: 'le bloc repris de la PWA et son deload restent');
    expect(await deloadWeeks(), {DateTime(2026, 12, 7)});
    expect(rows.skip(1).toList(), [('2026-12-21', null), if (!dec21Done) ('2026-12-28', null), ('2027-01-04', null)]);
    final saved = await readTrainingBlocks(db);
    expect(blockAt(saved, DateTime(2026, 12, 9))!.isDeload, isTrue);
    expect(blockAt(saved, DateTime(2026, 12, 16)), isNull, reason: 'semaine du 14/12 toujours hors bloc (W4)');
    final current = blockAt(saved, jan6)!;
    expect((current.start, current.week), (DateTime(2027, 1, 4), 1), reason: 'la semaine du 28/12 n\'est pas faite');
    expect(overview.blockNumber, 2, reason: 'un bloc interrompu n\'est pas un bloc (76.6)');
  }, skip: skip);

  test('E06, story 7 the real export: 15/12 opens Full body A; a set corrected, a workout deleted', () async {
    expect(await at(dec23).replaceWith(fileAt(dec23)), isA<Ok<void>>());
    final repository = WorkoutRepository(db, catalogue, now: () => dec23);
    Future<ProgressOverview> overview() async =>
        (await ProgressRepository(
                  db,
                  catalogue,
                  WeekRepository(db, catalogue, now: () => dec23),
                  now: () => dec23,
                ).load()
                as Ok<ProgressOverview>)
            .value;
    CalendarWeek weekOf(ProgressOverview o, DateTime monday) =>
        o.regularity.weeks.firstWhere((w) => w.monday == monday);
    Future<Map<String, (double?, int?, double?, String?)>> references() async => {
      for (final i in await db.select(db.templateItems).get())
        i.id: (i.referenceWeightKg, i.referenceReps, i.referenceRpe, i.referenceSessionId),
    };

    // E06-REQ-40.1, 40.2 : le 15/12, Full body A, à la salle, ses exercices et son Tabata.
    final dec14 = weekOf(await overview(), DateTime(2026, 12, 14));
    expect(dec14.workouts.length, greaterThanOrEqualTo(2), reason: 'la semaine ouvre la feuille (E06-REQ-40.3)');
    final fullBodyA = dec14.workoutsOn(DateTime(2026, 12, 15)).single;
    expect((fullBodyA.name, fullBodyA.place), ('Full body A', PlaceKind.gym));
    expect(fullBodyA.formats, {ExerciseFormat.tabata});
    final PastWorkout? a = okValue(await repository.readPastWorkout(fullBodyA.id));
    expect(a!.seriesSets, fullBodyA.sets);
    expect(a.formatEntries, isNotEmpty);
    // E06-REQ-40.4 : rien de prévu sur les exercices d'une séance importée, donc aucune ligne « Planned » (le Tabata
    // lit les reps et la charge de son circuit, mais sa carte n'a pas cette ligne).
    for (final e in a.seriesEntries) {
      expect((e.plannedWeightKg, e.plannedSets, e.repsMin, e.repsMax), (null, null, null, null), reason: e.name);
    }

    // E06-REQ-41.2, 43.6 : la Smith machine notée à 60 kg au lieu de 28, corrigée ; les charges proposées ne bougent
    // pas, la séance importée n'en a écrit aucune.
    final before = await references();
    expect([for (final r in before.values) r.$4], everyElement(isNull));
    final smith = await (db.select(
      db.sessionEntries,
    )..where((e) => e.exerciseId.equals('developpe-incline-a-la-machine-smith'))).get();
    expect(smith, isNotEmpty, reason: 'Smith machine incline press in the export');
    final at60 = await (db.select(
      db.workoutSets,
    )..where((s) => s.entryId.isIn([for (final e in smith) e.id]) & s.weightKg.equals(60))).get();
    expect(at60, isNotEmpty, reason: 'a Smith machine set noted at 60 kg');
    final smithSet = at60.first;
    final smithSession = await (db.select(
      db.sessions,
    )..where((s) => s.id.equals(smith.firstWhere((e) => e.id == smithSet.entryId).sessionId))).getSingle();
    final smithDay = DateTime.fromMillisecondsSinceEpoch(smithSession.startedAt);
    // E06-REQ-43.1 : la semaine de la séance est remesurée aux cibles d'aujourd'hui ; une mesure factice avant la
    // correction le prouve.
    final weekKey = plannedWeekKey(smithDay);
    PlannedWeeksCompanion sentinel() => const PlannedWeeksCompanion(goalDoneSets: Value(-1), goalTargetSets: Value(-1));
    final measured = await (db.update(db.plannedWeeks)..where((w) => w.weekStart.equals(weekKey))).write(sentinel());
    expect(measured, 1, reason: 'the week of the Smith machine workout has its planned_weeks row');
    okValue(await repository.correctPastSet(smithSet.id, weightKg: 28, reps: smithSet.reps, rpe: smithSet.rpe));
    expect((await (db.select(db.workoutSets)..where((s) => s.id.equals(smithSet.id))).getSingle()).weightKg, 28);
    expect(await references(), before);
    final today = fluideGoalSets((await readWeekProgress(db, catalogue, smithDay)).gaps);
    final week = await (db.select(db.plannedWeeks)..where((w) => w.weekStart.equals(weekKey))).getSingle();
    expect((week.goalDoneSets, week.goalTargetSets), today.target > 0 ? (today.done, today.target) : (null, null));

    // E06-REQ-42.2 : Full body A supprimée ; la semaine du 14/12 a une séance de moins, les charges ne bougent pas.
    okValue(await repository.deletePastWorkout(fullBodyA.id));
    expect(okValue(await repository.readPastWorkout(fullBodyA.id)), isNull);
    final after = weekOf(await overview(), DateTime(2026, 12, 14));
    expect(after.workouts.length, dec14.workouts.length - 1);
    expect(after.workoutsOn(DateTime(2026, 12, 15)), isEmpty);
    expect(await references(), before);
  }, skip: skip);
}
