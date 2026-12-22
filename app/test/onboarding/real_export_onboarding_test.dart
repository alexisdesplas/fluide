// Mise en route avec l'export PWA réel d'Alexis (risque élevé), lu par la variable FLUIDE_PWA_EXPORT ; sans elle,
// le test est ignoré. Le fichier n'est jamais dans le dépôt.
//
//   FLUIDE_PWA_EXPORT=/chemin/vers/fluide-export.json flutter test test/onboarding
//
// 1. E01-REQ-03.2 : après l'import, seul le profil s'écrit ; programme et Réglages Fluide ne changent pas (INV-1).
// 2. Le générateur reçoit les réglages réels ; le programme obtenu est imprimé pour le comparer au programme
//    recommandé de la PWA (`recommend` dans js/store.js).

import 'dart:io';

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/onboarding.dart';
import '../fixtures/pwa_export.dart';

void main() {
  final path = Platform.environment['FLUIDE_PWA_EXPORT'];
  final skip = path == null || path.isEmpty ? 'FLUIDE_PWA_EXPORT non défini : export réel absent' : null;

  late Catalogue catalogue;
  late PwaImport imported;

  setUpAll(() {
    if (skip != null) return;
    catalogue = loadTestCatalogue();
    imported = translatePwaExport(File(path!).readAsStringSync(), catalogue);
  });

  test('E01-REQ-03.2 after the real import: profile asked, then saved alone', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final settings = SettingsRepository(db);
    expect(await ImportRepository(db, catalogue).replaceAll(imported.data), isA<Ok<void>>());
    expect(await settings.startState(), isA<Ok<StartState>>().having((r) => r.value, 'state', StartState.needsProfile));
    final before = await snapshot(db);
    await settings.saveProfile(
      goal: GlobalGoal.muscleGain,
      physique: PhysiqueTarget.swimmer,
      now: DateTime(2026, 12, 21, 9),
    );
    final after = await snapshot(db);
    for (final table in before.keys.where((t) => t != 'profiles')) {
      expect(after[table], before[table], reason: '$table inchangée');
    }
    expect(await settings.startState(), isA<Ok<StartState>>().having((r) => r.value, 'state', StartState.ready));
  }, skip: skip);

  test('the generator with the real settings: one program within Ta semaine', () {
    final data = imported.data;
    final week = data.weekSetting!;
    final muscles = {
      for (final s in data.muscleSettings)
        if (s.muscle.isTracked) s.muscle: MuscleTarget(status: s.status, targetSets: s.targetSets, goal: s.goal),
    };
    final preferences = {for (final s in data.exerciseSettings) s.exerciseId: s.preference};
    final input = ProgramInput(
      sessionsPerWeek: week.sessionsPerWeek.clamp(minSessionsPerWeek, maxSessionsPerWeek),
      minutesPerSession: week.minutesPerSession.clamp(minMinutesPerSession, maxMinutesPerSession),
      muscles: muscles,
      exercises: [
        for (final e in catalogueOptions(catalogue))
          ExerciseOption(
            id: e.id,
            muscle: e.muscle,
            equipment: e.equipment,
            rank: e.rank,
            preference: preferences[e.id] ?? Preference.neutral,
            isIsolation: e.isIsolation,
          ),
      ],
    );
    final program = generateProgram(input);
    expect(program.sessions, hasLength(input.sessionsPerWeek));
    for (final s in program.sessions) {
      expect(s.estimatedMinutes, lessThanOrEqualTo(input.minutesPerSession));
    }

    String muscleLine(Muscle m) => '${En.muscleName(m)} ${program.planned[m]}/${program.targets[m]}';
    // ignore: avoid_print
    print(
      [
        'Programme v1 pour les réglages réels (${input.sessionsPerWeek} × ${input.minutesPerSession} min) : '
            '${En.programName(program.split)}, score ${program.score}',
        for (final s in program.sessions) ...[
          '  ${En.sessionName(s.kind, s.letter)} (${En.weekdays[s.weekday]}, ${s.estimatedMinutes} min)',
          for (final it in s.items)
            '    ${catalogue.byId(it.exerciseId)!.name} ${it.sets} × ${it.repsMin}-${it.repsMax}, ${it.restSeconds} s',
        ],
        '  Volume prévu / cible : ${program.targets.keys.map(muscleLine).join(', ')}',
        '  Descendus : ${program.lowered.map(En.muscleName).join(', ')}',
        '  Sous leur fourchette : ${program.belowRange.map(En.muscleName).join(', ')}',
      ].join('\n'),
    );
  }, skip: skip);
}
