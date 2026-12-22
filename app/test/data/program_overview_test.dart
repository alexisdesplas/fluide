// Les chiffres d'une séance type enregistrée (E02-REQ-48) : séries prévues, rounds d'un EMOM ou d'un Tabata compris, et
// durée estimée par le moteur, comme pour un programme proposé. Un circuit sans réglage copié reprend les siens, comme
// au lancement de la séance.

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/program_overview.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  TemplateItemOverview item(
    ExerciseFormat format, {
    int? sets,
    int? rest,
    String? group,
    int? rounds,
    int? every,
    int? work,
    int? off,
    int? time,
  }) => TemplateItemOverview(
    name: 'x',
    equipment: Equipment.barbell,
    format: format,
    isCircuit: false,
    sets: sets,
    restSeconds: rest,
    groupKey: group,
    rounds: rounds,
    everySeconds: every,
    workSeconds: work,
    offSeconds: off,
    timeSeconds: time,
  );

  TemplateOverview template(List<TemplateItemOverview> items) =>
      TemplateOverview(id: 't', name: 'T', weekdays: const [], items: items);

  test('E02-REQ-48.1 sets: series and AMRAP sets, EMOM and Tabata rounds (mockup 1.10: 3 + 3 + 8 + 3 = 17)', () {
    final pecs = template([
      item(ExerciseFormat.series, sets: 3, rest: 120, group: 'a'),
      item(ExerciseFormat.series, sets: 3, rest: 60, group: 'a'),
      item(ExerciseFormat.emom, rounds: 8, every: 60, rest: 60),
      item(ExerciseFormat.series, sets: 3, rest: 75),
    ]);
    expect(pecs.plannedSets, 17);
    expect(
      template([
        item(ExerciseFormat.tabata, sets: 4),
        item(ExerciseFormat.emom),
        item(ExerciseFormat.series),
        item(ExerciseFormat.amrap, sets: 2, time: 600),
      ]).plannedSets,
      IntervalPlan.defaultTabataRounds + IntervalPlan.defaultEmomRounds + 3 + 2,
      reason:
          'rounds absents : ceux du format, comme la séance les joue (ses séries n\'y comptent pas) ; séries '
          'absentes : 3',
    );
    // Un Tabata importé avec des séries mais sans rounds : ses chiffres sont ceux de la séance.
    final imported = template([item(ExerciseFormat.tabata, sets: 4, rest: 60)]);
    expect(imported.plannedSets, IntervalPlan.defaultTabataRounds);
    expect(imported.estimatedMinutes, estimateMinutes([_tabata()]));
  });

  test('E02-REQ-48.1 the duration is the engine\'s estimate, formats and supersets included', () {
    final pecs = template([
      item(ExerciseFormat.series, sets: 3, rest: 120, group: 'a'),
      item(ExerciseFormat.series, sets: 3, rest: 60, group: 'a'),
      item(ExerciseFormat.emom, rounds: 8, every: 60, rest: 60),
      item(ExerciseFormat.series, sets: 3, rest: 75),
    ]);
    // 300 + superset 6 × 45 + 3 × 60 + EMOM 8 × 60 + 60 + 3 × (45 + 75) = 1650 s ≈ 28 min.
    expect(pecs.estimatedMinutes, 28);
    GeneratedItem series(int sets, int rest) =>
        GeneratedItem(exerciseId: 'x', muscle: Muscle.chest, sets: sets, repsMin: 8, repsMax: 12, restSeconds: rest);
    expect(
      template([item(ExerciseFormat.series, sets: 4, rest: 150), item(ExerciseFormat.series, sets: 3)])
          .estimatedMinutes,
      estimateMinutes([series(4, 150), series(3, 90)]),
      reason: 'sans repos, celui que la séance prend : 90 s',
    );
    // AMRAP de 10 min, son repos par défaut : 300 + 600 + 90 = 990 s ≈ 17 min.
    expect(template([item(ExerciseFormat.amrap, sets: 3, time: 600)]).estimatedMinutes, 17);
  });

  test('a Tabata circuit set on the circuit only: its rounds, work and rest, as at launch', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedWeek(db);
    await seedWeekFormats(db);
    final program = okValue(await ProgramRepository(db, loadWorkoutCatalogue()).loadActiveProgram())!;
    final formats = program.templates.singleWhere((t) => t.id == weekFormatsId);
    final tabata = formats.items.single;
    expect((tabata.rounds, tabata.workSeconds, tabata.offSeconds), (10, 30, 30));
    expect(formats.plannedSets, 10);
    // 300 + 10 × 30 + 9 × 30 + 90 = 960 s = 16 min.
    expect(formats.estimatedMinutes, 16);
  });
}

/// Le Tabata aux réglages du format, tel que la séance le joue.
GeneratedItem _tabata() => GeneratedItem(
  exerciseId: 'x',
  muscle: Muscle.chest,
  sets: IntervalPlan.defaultTabataRounds,
  repsMin: 8,
  repsMax: 12,
  restSeconds: 60,
  format: ExerciseFormat.tabata,
  rounds: IntervalPlan.defaultTabataRounds,
  workSeconds: defaultTabataWorkSeconds,
  offSeconds: IntervalPlan.defaultTabataOffSeconds,
);
