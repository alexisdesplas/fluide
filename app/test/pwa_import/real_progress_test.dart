// Progress sur l'export PWA réel (E06, story 4) : Today et Progress affichent le même pourcentage chaque semaine, et
// changer le matériel d'un exercice ne change rien à ses séances passées. Le fichier n'est jamais dans le dépôt : il est
// lu par la variable FLUIDE_PWA_EXPORT. Sans elle, le test est ignoré.
//
//   FLUIDE_PWA_EXPORT=/chemin/vers/fluide-export.json flutter test test/pwa_import/real_progress_test.dart

import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/progress_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';
import '../fixtures/workout_fixtures.dart' show okValue;

void main() {
  final path = Platform.environment['FLUIDE_PWA_EXPORT'];
  final skip = path == null || path.isEmpty ? 'FLUIDE_PWA_EXPORT non défini : export réel absent' : null;

  late Catalogue catalogue;
  late AppDatabase db;
  late DateTime now;
  late List<DateTime> mondays;

  setUp(() async {
    if (skip != null) return;
    catalogue = loadTestCatalogue();
    db = AppDatabase(NativeDatabase.memory());
    okValue(
      await ImportRepository(
        db,
        catalogue,
      ).replaceAll(translatePwaExport(File(path!).readAsStringSync(), catalogue).data),
    );
    mondays = {
      for (final s in await db.select(db.sessions).get()) weekStart(DateTime.fromMillisecondsSinceEpoch(s.startedAt)),
    }.toList()..sort();
  });
  tearDown(() async {
    if (skip == null) await db.close();
  });

  ProgressRepository progressAt() =>
      ProgressRepository(db, catalogue, WeekRepository(db, catalogue, now: () => now), now: () => now);

  test('E06-REQ-39.3 every week: Today and Progress show the same percentage', () async {
    expect(mondays, isNotEmpty);
    for (final monday in mondays) {
      now = DateTime(monday.year, monday.month, monday.day + 3, 20);
      final today = okValue(await WeekRepository(db, catalogue, now: () => now).load()).goal;
      final progress = okValue(await progressAt().load());
      expect(progress.week.goal, today, reason: '$monday');
      final current = [
        for (final w in progress.blockWeeks)
          if (w.stage.name == 'current') w,
      ];
      if (today != null && current.isNotEmpty) {
        expect(current.single.percent, goalPercentOf(today.done, today.target), reason: '$monday');
      }
    }
  }, skip: skip);

  test('AD-16 every measured week: its sets and its share give the same percentage', () async {
    final measured = [
      for (final w in await db.select(db.plannedWeeks).get())
        if (w.goalDoneSets != null) w,
    ];
    expect(measured, isNotEmpty, reason: 'l\'import mesure les semaines de la PWA');
    for (final w in measured) {
      expect(goalPercentOf(w.goalDoneSets!, w.goalTargetSets!), goalPercent(w.fluideGoal!), reason: w.weekStart);
    }
  }, skip: skip);

  test('E06-REQ-51.3 the equipment of every lift changed: its past sessions keep theirs', () async {
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 6, 20);
    final before = okValue(await progressAt().load());
    final lifts = [...before.focusLifts, ...before.otherLifts].where((l) => l.progress != null).toList();
    expect(lifts, isNotEmpty);
    for (final l in lifts) {
      final other = l.equipment == Equipment.machine ? Equipment.dumbbell : Equipment.machine;
      await db
          .into(db.exerciseSettings)
          .insertOnConflictUpdate(ExerciseSettingsCompanion.insert(exerciseId: l.exerciseId, equipment: Value(other)));
    }
    final after = okValue(await progressAt().load());
    for (final l in lifts) {
      final again = after.liftOf(l.exerciseId)!;
      expect(again.equipment, l.equipment, reason: l.exerciseId);
      expect(
        [for (final w in again.progress!.weeks) (w.monday, w.best.weightKg, w.best.reps)],
        [for (final w in l.progress!.weeks) (w.monday, w.best.weightKg, w.best.reps)],
        reason: l.exerciseId,
      );
    }
  }, skip: skip);

  test('O6.2 Progress on the real history: read and computed in less than 150 ms (median of 5)', () async {
    now = DateTime(mondays.last.year, mondays.last.month, mondays.last.day + 6, 20);
    final progress = progressAt();
    okValue(await progress.load());
    final runs = <Duration>[];
    for (var i = 0; i < 5; i++) {
      final watch = Stopwatch()..start();
      okValue(await progress.load());
      runs.add(watch.elapsed);
    }
    runs.sort();
    // ignore: avoid_print
    print('Progress, export réel : médiane ${runs[2].inMicroseconds / 1000} ms');
    expect(runs[2], lessThan(const Duration(milliseconds: 150)));
  }, skip: skip);
}
