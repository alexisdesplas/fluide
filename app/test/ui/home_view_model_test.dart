// Accueil : à chaque ouverture, les semaines sans séances prévues sont complétées avec Ta semaine (E01-REQ-24.1).

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/ui/home/home_view_model.dart';
import 'package:fluide/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/fakes.dart';
import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  late AppDatabase db;

  setUpAll(() => catalogue = loadTestCatalogue());
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('opening the home screen two weeks after validation records the missing weeks', () async {
    final programs = ProgramRepository(db, catalogue);
    await programs.adoptProgram(adoptionFor(catalogue, sessions: 3, now: DateTime(2026, 12, 23, 18)));
    final vm = HomeViewModel(
      programRepository: programs,
      workoutRepository: WorkoutRepository(db, catalogue),
      restAlarm: FakeRestAlarm(),
      settingsRepository: SettingsRepository(db),
      clock: () => DateTime(2027, 1, 5, 7, 30),
    );
    addTearDown(vm.dispose);
    expect(await vm.plannedWeeksRecorded, isA<Ok<void>>());
    expect(
      [for (final w in await db.select(db.plannedWeeks).get()) (w.weekStart, w.plannedSessions)],
      [('2026-12-21', 3), ('2026-12-28', 3), ('2027-01-04', 3)],
    );
  });
}
