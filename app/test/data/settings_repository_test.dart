// Profil, état de départ et séances prévues par semaine (E01-REQ-03.2, 24.1, INV-1).

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;
  late SettingsRepository settings;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
  });
  tearDown(() => db.close());

  T ok<T>(Result<T> r) => switch (r) {
    Ok(:final value) => value,
    Error(:final error) => throw StateError('$error'),
  };

  Future<List<(String, int)>> weeks() async => [
    for (final w in ok(await settings.plannedWeeks())) (w.weekStart, w.plannedSessions),
  ];

  test('plannedWeekKey: the local Monday, AAAA-MM-JJ', () {
    expect(plannedWeekKey(DateTime(2026, 12, 27, 23, 58)), '2026-12-21');
    expect(plannedWeekKey(DateTime(2026, 12, 28, 0, 1)), '2026-12-28');
    expect(plannedWeekKey(DateTime(2027, 1, 1)), '2026-12-28');
  });

  group('startState', () {
    test('empty app → empty', () async {
      expect(ok(await settings.startState()), StartState.empty);
    });

    test('PWA import without profile → needsProfile; once the profile is saved → ready', () async {
      await ImportRepository(db, catalogue).replaceAll(translatePwaExport(sampleExport(), catalogue).data);
      expect(ok(await settings.startState()), StartState.needsProfile);
      await settings.saveProfile(goal: GlobalGoal.weightLoss, physique: PhysiqueTarget.boxer, now: DateTime(2026));
      expect(ok(await settings.startState()), StartState.ready);
    });

    test('a validated program → ready', () async {
      await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue));
      expect(ok(await settings.startState()), StartState.ready);
    });
  });

  test('E01-REQ-03.2, INV-1 after an import, saving the profile changes nothing else', () async {
    await ImportRepository(db, catalogue).replaceAll(translatePwaExport(sampleExport(), catalogue).data);
    final before = await snapshot(db);
    expect(
      await settings.saveProfile(
        goal: GlobalGoal.muscleGain,
        physique: PhysiqueTarget.classicBodybuilder,
        now: DateTime(2026, 12, 21, 9),
      ),
      isA<Ok<void>>(),
    );
    final after = await snapshot(db);
    for (final table in before.keys.where((t) => t != 'profiles')) {
      expect(after[table], before[table], reason: table);
    }
    final profile = await db.select(db.profiles).getSingle();
    expect((profile.globalGoal, profile.physiqueTarget), (GlobalGoal.muscleGain, PhysiqueTarget.classicBodybuilder));
    final raw = await db.customSelect('SELECT global_goal, physique_target FROM profiles').getSingle();
    expect(raw.data, {'global_goal': 'muscle_gain', 'physique_target': 'classic_bodybuilder'});
  });

  test('saveProfile replaces the single profile row', () async {
    await settings.saveProfile(goal: GlobalGoal.weightLoss, physique: PhysiqueTarget.boxer, now: DateTime(2026));
    await settings.saveProfile(goal: GlobalGoal.muscleGain, physique: PhysiqueTarget.climber, now: DateTime(2026));
    final rows = await db.select(db.profiles).get();
    expect(rows, hasLength(1));
    expect(rows.single.physiqueTarget, PhysiqueTarget.climber);
  });

  test('saveProfile failure: an error, the profile unchanged', () async {
    await settings.saveProfile(goal: GlobalGoal.weightLoss, physique: PhysiqueTarget.boxer, now: DateTime(2026));
    await db.customStatement(
      "CREATE TRIGGER fail_profile BEFORE UPDATE ON profiles BEGIN SELECT RAISE(ABORT, 'disque plein'); END",
    );
    expect(
      await settings.saveProfile(goal: GlobalGoal.muscleGain, physique: PhysiqueTarget.climber, now: DateTime(2026)),
      isA<Error<void>>(),
    );
    expect((await db.select(db.profiles).getSingle()).physiqueTarget, PhysiqueTarget.boxer);
  });

  group('E01-REQ-24.1 planned sessions per week', () {
    test('no Ta semaine: nothing written', () async {
      expect(await settings.recordPlannedWeeks(DateTime(2026, 12, 23)), isA<Ok<void>>());
      expect(await weeks(), isEmpty);
    });

    test('validation with 3 sessions: the current week plans 3', () async {
      await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue, now: DateTime(2026, 12, 23, 18)));
      expect(await weeks(), [('2026-12-21', 3)]);
    });

    test('at each opening, missing weeks are filled with Ta semaine; recorded weeks never change', () async {
      await ProgramRepository(db, catalogue).adoptProgram(adoptionFor(catalogue, now: DateTime(2026, 12, 23, 18)));
      await settings.recordPlannedWeeks(DateTime(2026, 12, 27, 23, 58));
      expect(await weeks(), [('2026-12-21', 3)]);
      // Ta semaine passe à 4 séances : seules les semaines nouvelles le prennent.
      await (db.update(db.weekSettings)).write(const WeekSettingsCompanion(sessionsPerWeek: Value(4)));
      await settings.recordPlannedWeeks(DateTime(2027, 1, 12, 7));
      expect(await weeks(), [('2026-12-21', 3), ('2026-12-28', 4), ('2027-01-04', 4), ('2027-01-11', 4)]);
      await settings.recordPlannedWeeks(DateTime(2027, 1, 12, 20));
      expect(await weeks(), hasLength(4), reason: 'deux ouvertures la même semaine : une seule ligne');
    });

    test('after an import (Ta semaine, no planned week): the current week is recorded at opening', () async {
      await ImportRepository(db, catalogue).replaceAll(translatePwaExport(sampleExport(), catalogue).data);
      await settings.recordPlannedWeeks(DateTime(2026, 12, 23));
      // La séance de l'export est d'une semaine passée : supposée dès l'import (E04-REQ-19.2), sans remplir le trou.
      expect(await weeks(), [('2026-11-02', 4), ('2026-12-21', 4)]);
    });
  });
}
