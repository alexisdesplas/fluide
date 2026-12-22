// Validation du programme proposé : tout en une transaction, relu après réouverture de la base (E01-REQ-10, AD-9).

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late Directory dir;

  setUpAll(() {
    catalogue = loadTestCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() => dir = Directory.systemTemp.createTempSync('fluide_adopt'));
  tearDown(() => dir.deleteSync(recursive: true));

  AppDatabase open() => AppDatabase(NativeDatabase(File('${dir.path}/fluide.sqlite')));

  test('E01-REQ-10.1, 10.2 the validated program is read back after the database is reopened', () async {
    final adoption = adoptionFor(catalogue, sessions: 3, minutes: 60);
    var db = open();
    expect(await ProgramRepository(db, catalogue).adoptProgram(adoption), isA<Ok<void>>());
    await db.close();

    db = open();
    addTearDown(db.close);
    final program = switch (await ProgramRepository(db, catalogue).loadActiveProgram()) {
      Ok(:final value) => value!,
      Error(:final error) => throw StateError('$error'),
    };
    expect(program.name, adoption.programName);
    expect([for (final t in program.templates) t.name], adoption.templateNames);
    expect(
      [for (final t in program.templates) t.weekdays],
      [
        for (final s in adoption.program.sessions) [s.weekday],
      ],
    );
    for (final (i, t) in program.templates.indexed) {
      final generated = adoption.program.sessions[i].items;
      expect([for (final it in t.items) it.name], [for (final it in generated) catalogue.byId(it.exerciseId)!.name]);
      expect(
        [for (final it in t.items) (it.sets, it.repsMin, it.repsMax, it.format)],
        [for (final it in generated) (it.sets, it.repsMin, it.repsMax, ExerciseFormat.series)],
      );
      // E08-REQ-02.2 : un nouvel utilisateur part de la charge courante du matériel, sans charge au poids du corps.
      expect(
        [for (final it in t.items) it.referenceWeightKg],
        [
          for (final it in generated)
            if (catalogue.byId(it.exerciseId) case final e?)
              e.equipment == Equipment.bodyweight ? null : typicalLoad(e.equipment, e.muscle, e.pwaName),
        ],
      );
    }

    final items = await db.select(db.templateItems).get();
    expect(items.map((i) => catalogue.byId(i.exerciseId!)), everyElement(isNotNull), reason: 'AD-9 : id du catalogue');
    final week = await db.select(db.weekSettings).getSingle();
    expect((week.sessionsPerWeek, week.minutesPerSession), (3, 60));
    final muscles = {for (final m in await db.select(db.muscleSettings).get()) m.muscle: m};
    expect(muscles.keys.toSet(), Muscle.tracked.toSet());
    expect((muscles[Muscle.calves]!.status, muscles[Muscle.calves]!.targetSets), (MuscleStatus.maintain, 8));
    expect((muscles[Muscle.shoulders]!.status, muscles[Muscle.shoulders]!.targetSets), (MuscleStatus.weakPoint, 22));
    expect(
      (muscles[Muscle.chest]!.status, muscles[Muscle.chest]!.goal),
      (MuscleStatus.progress, TrainingGoal.hypertrophy),
    );
    final profile = await db.select(db.profiles).getSingle();
    expect((profile.globalGoal, profile.physiqueTarget), (GlobalGoal.muscleGain, PhysiqueTarget.swimmer));
    expect(
      [for (final w in await db.select(db.plannedWeeks).get()) (w.weekStart, w.plannedSessions)],
      [('2026-12-21', 3)],
    );
  });

  test('write failure: an error, the database unchanged (one transaction)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await ImportRepository(db, catalogue).replaceAll(translatePwaExport(sampleExport(), catalogue).data);
    final before = await snapshot(db);
    // La dernière écriture du programme échoue : tout ce qui précède doit être annulé.
    await db.customStatement(
      "CREATE TRIGGER fail_week_day BEFORE INSERT ON program_week_days BEGIN SELECT RAISE(ABORT, 'disque plein'); END",
    );
    expect(await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue)), isA<Error<void>>());
    expect(await snapshot(db), before);
  });

  test('a program already there stays saved, but is no longer the active one', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await ImportRepository(db, catalogue).replaceAll(translatePwaExport(sampleExport(), catalogue).data);
    await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue));
    final programs = await db.select(db.programs).get();
    expect(programs, hasLength(2));
    expect(programs.where((p) => p.isActive), hasLength(1));
    expect(programs.firstWhere((p) => p.isActive).name, isNot('Haut / Bas'));
  });
}
