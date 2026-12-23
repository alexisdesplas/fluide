// Traducteur PWA → v1, sur des exports réduits fabriqués (matrice I/O de la story E01).

import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/pwa_import/import_issue.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

void main() {
  late Catalogue catalogue;
  setUpAll(() => catalogue = loadTestCatalogue());

  PwaImport translate(String json) => translatePwaExport(json, catalogue);
  String idOf(String name) => catalogue.byPwaName(name)!.id;

  const bench = 'Développé couché avec barre';
  const row = 'Rowing assis à la poulie';
  const t0 = 1793984400000; // 2026-11-03

  group('E01-REQ-16.2 muscles', () {
    test('status, target and goal of each muscle', () {
      final data = translate(
        pwaExport(
          matrix: {
            'Pecs': {'status': 'focus', 'target': 12},
            'Épaules': {'status': 'faible', 'target': 20, 'goal': 'force'},
            'Mollets': {'status': 'maintien', 'target': 4, 'goal': 'endurance'},
          },
        ),
      ).data;
      final byMuscle = {for (final m in data.muscleSettings) m.muscle: m};
      expect(byMuscle.keys, unorderedEquals([Muscle.chest, Muscle.shoulders, Muscle.calves]));
      expect(byMuscle[Muscle.chest]!.status, MuscleStatus.progress);
      expect(byMuscle[Muscle.chest]!.targetSets, 12);
      expect(byMuscle[Muscle.shoulders]!.status, MuscleStatus.weakPoint);
      expect(byMuscle[Muscle.shoulders]!.targetSets, 20);
      expect(byMuscle[Muscle.shoulders]!.goal, TrainingGoal.strength);
      expect(byMuscle[Muscle.calves]!.status, MuscleStatus.maintain);
      expect(byMuscle[Muscle.calves]!.goal, TrainingGoal.endurance);
    });
  });

  group('E01-REQ-16.3 week', () {
    test('sessions per week and minutes per session', () {
      final week = translate(pwaExport(profile: {'days': 3, 'minutes': 45})).data.weekSetting!;
      expect(week.sessionsPerWeek, 3);
      expect(week.minutesPerSession, 45);
    });

    test('minutes never set: 60, as in the PWA', () {
      expect(translate(pwaExport(profile: {'days': 4})).data.weekSetting!.minutesPerSession, 60);
    });
  });

  group('E01-REQ-16.4, 16.5 programs and templates', () {
    final exercises = [pwaExercise('b', bench), pwaExercise('r', row, muscle: 'Dos', equip: 'poulie')];
    final json = pwaExport(
      exercises: exercises,
      templates: [
        {
          'id': 'ta',
          'name': 'Haut A',
          'items': [
            pwaItem('b', extra: {'sets': 4, 'repsMin': 6, 'repsMax': 10, 'weight': 62.5, 'rest': 150}),
            pwaItem('r', extra: {'weight': 45.4}),
          ],
        },
        {'id': 'tb', 'name': 'Haut B', 'items': []},
      ],
      programs: [
        {
          'id': 'p1',
          'name': 'Haut / Bas',
          'templates': [],
          'week': ['ta', null, 'tb', null, 'ta', null, null],
        },
        {
          'id': 'p2',
          'name': 'Full body',
          'templates': [
            {
              'id': 'tc',
              'name': 'Full body',
              'items': [
                pwaItem('b', extra: {'weight': 50}),
              ],
            },
          ],
          'week': ['tc', null, null, null, null, null, null],
        },
      ],
      programId: 'p1',
    );

    test('all programs with their templates; the current one is active', () {
      final data = translate(json).data;
      expect(data.programs.map((p) => p.name), ['Haut / Bas', 'Full body']);
      expect(data.programs.map((p) => p.isActive), [true, false]);
      final active = data.programs.first;
      final templates = data.sessionTemplates.where((t) => t.programId == active.id).toList();
      expect(templates.map((t) => t.name), ['Haut A', 'Haut B']);
      expect(data.sessionTemplates.where((t) => t.programId == data.programs.last.id).map((t) => t.name), [
        'Full body',
      ]);
    });

    test('items keep sets, reps, rest and reference load in kg as displayed', () {
      final data = translate(json).data;
      final hautA = data.sessionTemplates.firstWhere((t) => t.name == 'Haut A');
      final items = data.templateItems.where((i) => i.templateId == hautA.id).toList();
      expect(items.map((i) => i.exerciseId), [idOf(bench), idOf(row)]);
      expect(items.first.format, ExerciseFormat.series);
      expect([items.first.sets, items.first.repsMin, items.first.repsMax], [4, 6, 10]);
      expect(items.first.restSeconds, 150);
      expect(items.first.referenceWeightKg, 62.5);
      expect(items.last.referenceWeightKg, 45.4);
      expect(items.map((i) => i.position), [0, 1]);
    });

    test('weekday of each template is kept', () {
      final data = translate(json).data;
      final active = data.programs.first;
      final names = {for (final t in data.sessionTemplates) t.id: t.name};
      final days = {
        for (final d in data.programWeekDays.where((d) => d.programId == active.id)) d.weekday: names[d.templateId],
      };
      expect(days, {0: 'Haut A', 2: 'Haut B', 4: 'Haut A'});
      final other = data.programWeekDays.where((d) => d.programId == data.programs.last.id).toList();
      expect(other.map((d) => (d.weekday, names[d.templateId])), [(0, 'Full body')]);
    });

    test('export from before saved programs: one active program from templates', () {
      final data = translate(
        pwaExport(
          exercises: exercises,
          templates: [
            {
              'id': 'ta',
              'name': 'Haut A',
              'items': [pwaItem('b')],
            },
          ],
        ),
      ).data;
      expect(data.programs, hasLength(1));
      expect(data.programs.single.isActive, isTrue);
      expect(data.sessionTemplates.single.name, 'Haut A');
      expect(data.templateItems, hasLength(1));
    });
  });

  group('E01-REQ-16.6, 19.1 history', () {
    test('each session keeps its date and its sets', () {
      final data = translate(
        pwaExport(
          exercises: [pwaExercise('b', bench)],
          templates: [
            {'id': 'ta', 'name': 'Haut A', 'items': []},
          ],
          sessions: [
            pwaSession(
              's1',
              t0,
              [
                pwaEntry('b', [
                  {'weight': 60, 'reps': 8, 'rpe': 8},
                  {'weight': 60, 'reps': 7, 'rpe': null},
                ]),
              ],
              extra: {'templateId': 'ta', 'feeling': 'top', 'note': 'Bonne séance'},
            ),
            pwaSession('s2', t0 + 2 * 86400000, [
              pwaEntry('b', [
                {'weight': 62.5, 'reps': 6},
              ]),
            ]),
          ],
        ),
      ).data;
      expect(data.sessions.map((s) => s.startedAt), [t0, t0 + 2 * 86400000]);
      final first = data.sessions.first;
      expect(first.endedAt, t0 + 3600000);
      expect(first.templateId, data.sessionTemplates.single.id);
      expect(first.feeling, Feeling.great);
      expect(first.note, 'Bonne séance');
      expect(data.sessions.last.templateId, isNull);
      expect(data.sessionEntries, hasLength(2));
      expect(data.sessionEntries.first.exerciseId, idOf(bench));
      final sets = data.sets.where((s) => s.entryId == data.sessionEntries.first.id).toList();
      expect(sets.map((s) => (s.weightKg, s.reps, s.rpe)), [(60.0, 8, 8.0), (60.0, 7, null)]);
      expect(data.sets, hasLength(3));
    });
  });

  test('E01-REQ-16.7 pulley ½: displayed load and ratio kept, real load not stored', () {
    final data = translate(
      pwaExport(
        exercises: [
          pwaExercise('r', row, muscle: 'Dos', equip: 'poulie', extra: {'ratio': 0.5}),
        ],
        sessions: [
          pwaSession('s1', t0, [
            pwaEntry('r', [
              {'weight': 20, 'reps': 10, 'ratio': 0.5},
              {'weight': 20, 'reps': 10},
            ]),
          ]),
        ],
      ),
    ).data;
    expect(data.sets.first.weightKg, 20);
    expect(data.sets.first.pulleyRatio, 0.5);
    expect(data.sets.last.pulleyRatio, isNull);
    expect(data.exerciseSettings.single.pulleyRatio, 0.5);
  });

  group('E01-REQ-16.8 legacy names', () {
    test('« Tractions » is linked to the id of « Traction »', () {
      final data = translate(
        pwaExport(
          exercises: [pwaExercise('old', 'Tractions', muscle: 'Dos', equip: 'pdc')],
          templates: [
            {
              'id': 'ta',
              'name': 'Haut B',
              'items': [pwaItem('old')],
            },
          ],
        ),
      );
      expect(data.data.templateItems.single.exerciseId, 'traction');
      expect(data.issues, isEmpty);
    });

    test('« Squat » (body weight) next to « Squat avec barre » stays its own exercise, as in migrate()', () {
      final data = translate(
        pwaExport(
          exercises: [
            pwaExercise('sq', 'Squat', muscle: 'Quadris', equip: 'pdc'),
            pwaExercise('sb', 'Squat avec barre', muscle: 'Quadris'),
            pwaExercise('old', 'Tractions', muscle: 'Dos', equip: 'pdc'),
          ],
          templates: [
            {
              'id': 'ta',
              'name': 'Jambes',
              'items': [
                pwaItem('sq', extra: {'weight': 0}),
                pwaItem('sb', extra: {'weight': 80}),
                pwaItem('old', extra: {'weight': 0}),
              ],
            },
          ],
          sessions: [
            pwaSession('s1', t0, [
              pwaEntry('sq', [
                {'weight': 0, 'reps': 20},
              ]),
              pwaEntry('sb', [
                {'weight': 80, 'reps': 8},
              ]),
            ]),
          ],
        ),
      );
      final imported = data.data;
      expect(data.issues, isEmpty);
      expect(imported.templateItems.map((i) => (i.exerciseId, i.referenceWeightKg)), [
        ('squat', 0.0),
        ('squat-avec-barre', 80.0),
        ('traction', 0.0),
      ]);
      expect(imported.sessionEntries.map((e) => e.exerciseId), ['squat', 'squat-avec-barre']);
      expect(imported.sets.map((s) => s.weightKg), [0.0, 80.0]);
      expect(
        imported.exerciseSettings,
        isEmpty,
        reason: 'chaque matériel est celui de sa fiche : aucun matériel remplacé',
      );
    });

    test('« Tractions » next to « Traction » is not renamed, as in migrate()', () {
      final result = translate(
        pwaExport(
          exercises: [
            pwaExercise('old', 'Tractions', muscle: 'Dos', equip: 'pdc'),
            pwaExercise('new', 'Traction', muscle: 'Dos', equip: 'pdc'),
          ],
          sessions: [
            pwaSession('s1', t0, [
              pwaEntry('new', [
                {'weight': 5, 'reps': 6},
              ]),
            ]),
          ],
        ),
      );
      expect(result.data.sessionEntries.map((e) => e.exerciseId), ['traction']);
      expect(result.issues.single.kind, ImportIssueKind.unknownExercise);
      expect(result.issues.single.subject, 'Tractions');
    });
  });

  group('E01-REQ-16.9 PWA defaults', () {
    test('no goal, no format, no place, no places: hypertrophy, series, gym, default places', () {
      final data = translate(
        pwaExport(
          matrix: {
            'Dos': {'status': 'focus', 'target': 12},
          },
          exercises: [pwaExercise('b', bench)],
          templates: [
            {
              'id': 'ta',
              'name': 'Haut A',
              'items': [
                {'id': 'i', 'exerciseId': 'b', 'sets': 3, 'repsMin': 8, 'repsMax': 12, 'weight': 40, 'rest': 90},
              ],
            },
          ],
          sessions: [
            {
              'id': 's',
              'name': 'Haut A',
              'startedAt': t0,
              'entries': [
                {
                  'exerciseId': 'b',
                  'sets': [
                    {'weight': 40, 'reps': 10},
                  ],
                },
              ],
            },
          ],
        ),
      ).data;
      expect(data.muscleSettings.single.goal, TrainingGoal.hypertrophy);
      expect(data.templateItems.single.format, ExerciseFormat.series);
      expect(data.sessionEntries.single.format, ExerciseFormat.series);
      final places = {for (final p in data.places) p.kind: p};
      expect(data.sessions.single.placeId, places[PlaceKind.gym]!.id);
      expect(places[PlaceKind.gym]!.equipmentFamilies, [
        Equipment.machine,
        Equipment.cable,
        Equipment.smith,
        Equipment.barbell,
        Equipment.dumbbell,
        Equipment.kettlebell,
        Equipment.band,
        Equipment.bodyweight,
      ]);
      expect(places[PlaceKind.gym]!.dumbbellsKg, isNull);
      expect(places[PlaceKind.gym]!.extras, hasLength(6));
      expect(places[PlaceKind.home]!.equipmentFamilies, [Equipment.dumbbell, Equipment.bodyweight]);
      expect(places[PlaceKind.home]!.dumbbellsKg, [5.0]);
      expect(places[PlaceKind.home]!.extras, ['chair']);
      expect(places[PlaceKind.street]!.equipmentFamilies, [Equipment.bodyweight]);
      expect(places[PlaceKind.street]!.extras, ['pullup', 'dips']);
    });

    test('a muscle without a target takes the default of its status', () {
      final data = translate(
        pwaExport(
          matrix: {
            'Abdos': {'status': 'faible'},
          },
        ),
      ).data;
      expect(data.muscleSettings.single.targetSets, 18);
    });
  });

  group('E01-REQ-16.11 formats', () {
    final tabata = pwaExercise(
      'tab',
      'Tabata épaules',
      muscle: 'Épaules',
      equip: 'halteres',
      extra: {
        'circuit': true,
        'moves': ['Push press', 'Développé Arnold', 'Oiseau penché'],
        'tabata': {'rounds': 10, 'work': 30, 'off': 30, 'reps': 12, 'weight': 5},
      },
    );
    final json = pwaExport(
      profile: {
        'circuits': {'Épaules': 'tab'},
      },
      matrix: {
        'Épaules': {'status': 'faible', 'target': 18},
      },
      exercises: [
        tabata,
        pwaExercise('b', bench),
        pwaExercise('r', row, muscle: 'Dos', equip: 'poulie'),
        pwaExercise('p', 'Planche', muscle: 'Abdos', equip: 'pdc'),
        pwaExercise('k', 'Rowing penché avec kettlebell', muscle: 'Dos', equip: 'kettlebell'),
      ],
      templates: [
        {
          'id': 'ta',
          'name': 'Haut A',
          'items': [
            {
              'id': 'i1',
              'exerciseId': 'tab',
              'format': 'tabata',
              'rounds': 10,
              'work': 30,
              'off': 30,
              'repsMin': 12,
              'repsMax': 12,
              'weight': 5,
            },
            pwaItem('b', extra: {'group': 'g1'}),
            pwaItem('r', extra: {'group': 'g1'}),
            {
              'id': 'i4',
              'exerciseId': 'p',
              'format': 'emom',
              'rounds': 10,
              'every': 60,
              'repsMin': 5,
              'repsMax': 5,
              'weight': 0,
            },
            pwaItem('k', extra: {'format': 'amrap', 'time': 600, 'group': 'g2'}),
          ],
        },
      ],
      sessions: [
        pwaSession('s', t0, [
          pwaEntry(
            'tab',
            [
              for (var i = 0; i < 10; i++) {'weight': 5, 'reps': 12},
            ],
            extra: {'format': 'tabata', 'work': 30},
          ),
          pwaEntry(
            'k',
            [
              {'weight': 16, 'reps': 10},
            ],
            extra: {'format': 'amrap', 'equip': 'kettlebell'},
          ),
        ]),
      ],
    );

    test('shoulder Tabata becomes a circuit with its moves in text, and the circuit of the muscle', () {
      final data = translate(json).data;
      final circuit = data.circuits.single;
      expect(circuit.name, 'Tabata épaules');
      expect(circuit.muscle, Muscle.shoulders);
      expect(circuit.equipment, Equipment.dumbbell);
      expect(circuit.moves, ['Push press', 'Développé Arnold', 'Oiseau penché']);
      expect([circuit.rounds, circuit.workSeconds, circuit.restSeconds, circuit.reps], [10, 30, 30, 12]);
      expect(circuit.weightKg, 5);
      expect(data.muscleSettings.single.circuitId, circuit.id);
    });

    test('Tabata, superset, EMOM and AMRAP keep format, rounds, effort, rest, interval, group and time', () {
      final data = translate(json).data;
      final items = data.templateItems;
      final tab = items[0];
      expect(tab.circuitId, data.circuits.single.id);
      expect(tab.exerciseId, isNull);
      expect(tab.format, ExerciseFormat.tabata);
      expect([tab.rounds, tab.workSeconds, tab.offSeconds, tab.repsMin, tab.repsMax], [10, 30, 30, 12, 12]);
      expect(tab.referenceWeightKg, 5);

      expect(items[1].groupKey, isNotNull);
      expect(items[1].groupKey, items[2].groupKey);
      expect(items[1].groupKey, isNot('g1'));

      final emom = items[3];
      expect(emom.format, ExerciseFormat.emom);
      expect([emom.rounds, emom.everySeconds, emom.repsMin], [10, 60, 5]);

      final amrap = items[4];
      expect(amrap.format, ExerciseFormat.amrap);
      expect(amrap.timeSeconds, 600);
      expect(amrap.groupKey, isNotNull);
      expect(amrap.groupKey, isNot(items[1].groupKey));
    });

    test('1.9.1 two Tabatas sharing a group, even named like the home Tabata: never its reserved key', () {
      Map<String, Object?> tabataItem(String exercise) =>
          pwaItem(exercise, extra: {'format': 'tabata', 'rounds': 8, 'work': 20, 'off': 10, 'group': homeTabataKey(1)});
      final items = translate(
        pwaExport(
          exercises: [
            pwaExercise('b', bench),
            pwaExercise('r', row, muscle: 'Dos', equip: 'poulie'),
          ],
          templates: [
            {
              'id': 'th',
              'name': 'Maison',
              'items': [tabataItem('b'), tabataItem('r')],
            },
          ],
        ),
      ).data.templateItems;
      expect(items.map((i) => i.format), everyElement(ExerciseFormat.tabata));
      expect(items.first.groupKey, isNotNull);
      expect(items.first.groupKey, items.last.groupKey);
      expect(items.map((i) => isHomeTabataKey(i.groupKey)), everyElement(isFalse));
    });

    test('session entries keep their format, effort time and equipment', () {
      final data = translate(json).data;
      final tab = data.sessionEntries.first;
      expect(tab.circuitId, data.circuits.single.id);
      expect(tab.format, ExerciseFormat.tabata);
      expect(tab.workSeconds, 30);
      expect(data.sets.where((s) => s.entryId == tab.id), hasLength(10));
      final amrap = data.sessionEntries.last;
      expect(amrap.format, ExerciseFormat.amrap);
      expect(amrap.equipmentOverride, Equipment.kettlebell);
    });

    test('melting pot becomes a circuit of its muscle', () {
      final data = translate(
        pwaExport(
          exercises: [
            pwaExercise('mix', 'Melting pot', muscle: 'Abdos', equip: 'pdc', extra: {'mix': true}),
          ],
          sessions: [
            pwaSession('s', t0, [
              pwaEntry(
                'mix',
                [
                  {'weight': 0, 'reps': 10},
                ],
                extra: {'format': 'emom'},
              ),
            ]),
          ],
        ),
      );
      expect(data.issues, isEmpty);
      expect(data.data.circuits.single.muscle, Muscle.abs);
      expect(data.data.sessionEntries.single.circuitId, data.data.circuits.single.id);
    });
  });

  group('E07-REQ-17.1 three exercises at most in a superset', () {
    PwaImport withGroup(Map<String, Object?> extra) => translate(
      pwaExport(
        exercises: [pwaExercise('b', bench)],
        templates: [
          {
            'id': 'ta',
            'name': 'Haut A',
            'items': [
              for (var i = 0; i < 4; i++) pwaItem('b', extra: {'group': 'g1', ...extra}),
            ],
          },
        ],
      ),
    );

    test('the fourth is kept, out of the superset, and reported', () {
      final result = withGroup(const {});
      final keys = [for (final i in result.data.templateItems) i.groupKey];
      expect(keys, hasLength(4));
      expect(keys.take(3).toSet(), {isNotNull});
      expect(keys.last, isNull);
      final issue = result.issues.singleWhere((i) => i.field == UnreadableField.supersetSize);
      expect((issue.subject, issue.count), ('Haut A', 1));
      expect(En.issue(issue), contains('1 exercise taken out of the superset'));
    });

    test('an AMRAP circuit of four stays whole', () {
      final result = withGroup(const {'format': 'amrap', 'time': 600});
      expect({for (final i in result.data.templateItems) i.groupKey}, hasLength(1));
      expect(result.issues.where((i) => i.field == UnreadableField.supersetSize), isEmpty);
    });
  });

  group('E01-REQ-16.12, 16.13 places and preferences', () {
    test('each place keeps its equipment and its loads', () {
      final data = translate(
        pwaExport(
          profile: {
            'places': {
              'gym': {
                'gear': ['machine', 'barre', 'halteres', 'pdc'],
                'dumbbells': null,
                'kettlebells': null,
                'barbellMax': null,
                'extras': ['bench', 'pullup'],
              },
              'home': {
                'gear': ['halteres', 'pdc', 'kettlebell'],
                'dumbbells': [5, 10],
                'kettlebells': [16],
                'barbellMax': null,
                'extras': ['chair', 'bench'],
              },
              'street': {
                'gear': ['pdc', 'barre'],
                'dumbbells': [],
                'kettlebells': [],
                'barbellMax': 60,
                'extras': ['pullup', 'dips'],
              },
            },
          },
        ),
      );
      final places = {for (final p in data.data.places) p.kind: p};
      expect(places[PlaceKind.gym]!.equipmentFamilies, [
        Equipment.machine,
        Equipment.cable,
        Equipment.smith,
        Equipment.barbell,
        Equipment.dumbbell,
        Equipment.bodyweight,
      ]);
      expect(places[PlaceKind.gym]!.extras, ['bench', 'pullup']);
      expect(places[PlaceKind.home]!.dumbbellsKg, [5.0, 10.0]);
      expect(places[PlaceKind.home]!.kettlebellsKg, [16.0]);
      expect(places[PlaceKind.home]!.equipmentFamilies, [
        Equipment.dumbbell,
        Equipment.bodyweight,
        Equipment.kettlebell,
      ]);
      expect(places[PlaceKind.street]!.dumbbellsKg, isEmpty);
      expect(places[PlaceKind.street]!.barbellMaxKg, 60);
      expect(data.issues, isEmpty);
    });

    test('favorite, pain, dislike, absent and machine stack kept; neutral exercises store nothing', () {
      final data = translate(
        pwaExport(
          exercises: [
            pwaExercise('b', bench, pref: 'aime'),
            pwaExercise('s', 'Squat avec barre', muscle: 'Quadris', pref: 'douleur'),
            pwaExercise('c', 'Curl à la barre', muscle: 'Biceps', pref: 'evite'),
            pwaExercise('m', 'Presse à mollets', muscle: 'Mollets', equip: 'machine', extra: {'absent': true}),
            pwaExercise(
              'e',
              'Extension des jambes',
              muscle: 'Quadris',
              equip: 'machine',
              extra: {
                'stack': {'from': 80, 'step': 15},
              },
            ),
            pwaExercise('n', 'Planche', muscle: 'Abdos', equip: 'pdc'),
          ],
        ),
      ).data;
      final settings = {for (final s in data.exerciseSettings) s.exerciseId: s};
      expect(settings[idOf(bench)]!.preference, Preference.favorite);
      expect(settings[idOf('Squat avec barre')]!.preference, Preference.pain);
      expect(settings[idOf('Curl à la barre')]!.preference, Preference.dislike);
      expect(settings[idOf('Presse à mollets')]!.isAbsentAtGym, isTrue);
      expect(settings[idOf('Extension des jambes')]!.stackFromLbs, 80);
      expect(settings[idOf('Extension des jambes')]!.stackStepLbs, 15);
      expect(settings.containsKey(idOf('Planche')), isFalse);
    });
  });

  group('E01-REQ-17 issues', () {
    test('invented exercise, load « abc », habits: three lines with their reason; valid elements pass', () {
      final result = translate(
        pwaExport(
          exercises: [pwaExercise('b', bench), pwaExercise('x', 'Développé licorne')],
          templates: [
            {
              'id': 'ta',
              'name': 'Haut A',
              'items': [pwaItem('b'), pwaItem('x')],
            },
          ],
          sessions: [
            pwaSession('s1', t0, [
              pwaEntry('b', [
                {'weight': 60, 'reps': 8},
                {'weight': 'abc', 'reps': 8},
                {'weight': 60, 'reps': 7},
              ]),
              pwaEntry('x', [
                {'weight': 10, 'reps': 10},
              ]),
            ]),
          ],
          extra: {
            'habits': {
              '2026-11-03': {'steps': 9000, 'session': true},
              '2026-11-04': {'steps': 7000},
            },
          },
        ),
      );
      expect(result.issues, hasLength(3));
      final [unknown, unreadable, outOfScope] = result.issues;
      expect(unknown.kind, ImportIssueKind.unknownExercise);
      expect(unknown.subject, 'Développé licorne');
      expect(unknown.templateItemCount, 1);
      expect(unknown.sessionCount, 1);
      expect(unreadable.kind, ImportIssueKind.unreadable);
      expect(unreadable.field, UnreadableField.setWeight);
      expect(unreadable.subject, bench);
      expect(unreadable.count, 1);
      expect(outOfScope.kind, ImportIssueKind.notImported);
      expect(outOfScope.category, NotImportedCategory.dailyHabits);
      expect(outOfScope.count, 2);
      for (final issue in result.issues) {
        expect(En.issue(issue), isNotEmpty);
      }
      expect(En.issue(unknown), contains('Développé licorne'));

      final data = result.data;
      expect(data.templateItems.single.exerciseId, idOf(bench));
      expect(data.sessionEntries.single.exerciseId, idOf(bench));
      expect(data.sets.map((s) => s.reps), [8, 7]);
      expect(data.sets.map((s) => s.position), [0, 1]);
    });

    test('unreadable reference load: item kept without load', () {
      final result = translate(
        pwaExport(
          exercises: [pwaExercise('b', bench)],
          templates: [
            {
              'id': 'ta',
              'name': 'Haut A',
              'items': [
                pwaItem('b', extra: {'weight': 'lourd'}),
              ],
            },
          ],
        ),
      );
      expect(result.data.templateItems.single.referenceWeightKg, isNull);
      expect(result.issues.single.field, UnreadableField.itemWeight);
    });

    test('session without a readable date is rejected whole', () {
      final result = translate(
        pwaExport(
          exercises: [pwaExercise('b', bench)],
          sessions: [
            pwaSession(
              's1',
              t0,
              [
                pwaEntry('b', [
                  {'weight': 60, 'reps': 8},
                ]),
              ],
              extra: {'startedAt': 'hier', 'name': 'Haut A'},
            ),
            pwaSession('s2', t0, [
              pwaEntry('b', [
                {'weight': 60, 'reps': 8},
              ]),
            ]),
          ],
        ),
      );
      expect(result.data.sessions, hasLength(1));
      expect(result.data.sets, hasLength(1));
      expect(result.issues.single.field, UnreadableField.sessionDate);
      expect(result.issues.single.subject, 'Haut A');
    });

    test('out-of-scope data gives one line per category', () {
      final result = translate(
        pwaExport(
          profile: {
            'firstName': 'A',
            'age': 30,
            'height': 180,
            'bodyWeight': 75,
            'goal': 'Prise de muscle',
            'level': 'Intermédiaire',
            'warmup': 'Corde',
            'stepsTarget': 8000,
            'endurance': 'corde',
            'focus': ['b'],
            'place': 'gym',
            'split': 'hautbas',
          },
          exercises: [
            pwaExercise('b', bench, extra: {'note': 'siège 4'}),
          ],
          programs: [
            {'id': 'p1', 'name': 'Haut / Bas', 'split': 'hautbas', 'templates': [], 'week': null},
          ],
          programId: 'p1',
          sessions: [
            pwaSession(
              's1',
              t0,
              [
                pwaEntry(
                  'b',
                  [
                    {'weight': 60, 'reps': 8},
                  ],
                  extra: {
                    'next': {'weight': 62.5, 'reps': 8, 'hint': 'charge'},
                  },
                ),
              ],
              extra: {'cycle': 'volume', 'week': 1, 'deload': false, 'reprise': true},
            ),
          ],
          extra: {
            'cycle': {'type': 'volume', 'start': t0, 'weeks': 6},
            'cycles': [],
            'reprise': {'start': t0, 'end': t0},
            'active': {'id': 'x', 'entries': []},
            'recentExercises': ['b'],
            'corde': {
              'done': {'2026-11-03': true},
            },
          },
        ),
      );
      expect(result.issues.map((i) => i.category), NotImportedCategory.values);
      expect(result.issues.every((i) => i.kind == ImportIssueKind.notImported), isTrue);
      expect(result.issues.firstWhere((i) => i.category == NotImportedCategory.profile).count, 7);
      expect(result.issues.firstWhere((i) => i.category == NotImportedCategory.programOrigin).count, 2);
      expect(result.issues.firstWhere((i) => i.category == NotImportedCategory.lastPlace).count, 1);
      expect(result.data.sessions, hasLength(1));
      for (final issue in result.issues) {
        expect(En.issue(issue), isNotEmpty);
      }
    });
  });

  test('equipment chosen in the PWA is kept: loads stay in its unit', () {
    final data = translate(
      pwaExport(
        exercises: [
          // Développé couché passé aux haltères (setEquip) : la charge de la séance type est par haltère.
          pwaExercise('b', bench, equip: 'halteres'),
          pwaExercise('r', row, muscle: 'Dos', equip: 'poulie'),
        ],
        templates: [
          {
            'id': 'ta',
            'name': 'Haut A',
            'items': [
              pwaItem('b', extra: {'weight': 24}),
            ],
          },
        ],
      ),
    );
    expect(data.issues, isEmpty);
    final settings = {for (final s in data.data.exerciseSettings) s.exerciseId: s};
    expect(settings[idOf(bench)]!.equipment, Equipment.dumbbell);
    expect(settings.containsKey(idOf(row)), isFalse, reason: 'même matériel que le catalogue : rien à garder');
    expect(data.data.templateItems.single.referenceWeightKg, 24);
  });

  group('INV-4 nothing defaulted or dropped silently', () {
    test('circuit with unknown muscle or equipment: default kept, issue listed', () {
      final result = translate(
        pwaExport(
          exercises: [
            pwaExercise('c', 'Circuit maison', muscle: 'Nuque', equip: 'corde', extra: {'circuit': true}),
          ],
        ),
      );
      expect(result.data.circuits.single.muscle, Muscle.shoulders);
      expect(result.data.circuits.single.equipment, Equipment.barbell);
      expect(result.issues.single.field, UnreadableField.circuitSetting);
      expect(result.issues.single.subject, 'Circuit maison');
    });

    test('unknown exercise equipment: catalogue equipment kept, issue listed', () {
      final result = translate(pwaExport(exercises: [pwaExercise('b', bench, equip: 'trampoline')]));
      expect(result.data.exerciseSettings, isEmpty);
      expect(result.issues.single.field, UnreadableField.equipment);
    });

    test('session with unknown place or feeling: gym and no feeling, issues listed', () {
      final result = translate(
        pwaExport(
          exercises: [pwaExercise('b', bench)],
          sessions: [
            pwaSession(
              's',
              t0,
              [
                pwaEntry('b', [
                  {'weight': 60, 'reps': 8},
                ]),
              ],
              extra: {'place': 'plage', 'feeling': 'bof', 'name': 'Haut A'},
            ),
          ],
        ),
      );
      final gym = result.data.places.firstWhere((p) => p.kind == PlaceKind.gym);
      expect(result.data.sessions.single.placeId, gym.id);
      expect(result.data.sessions.single.feeling, isNull);
      expect(result.issues.map((i) => i.field), [UnreadableField.sessionPlace, UnreadableField.sessionFeeling]);
      expect(result.issues.map((i) => i.subject), ['Haut A', 'Haut A']);
    });

    test('exercises, templates, items, entries and sets that are not objects are listed', () {
      final result = translate(
        pwaExport(
          exercises: [pwaExercise('b', bench), 'abîmé'],
          templates: [
            {
              'id': 'ta',
              'name': 'Haut A',
              'items': [pwaItem('b'), 42],
            },
            'abîmée',
          ],
          sessions: [
            pwaSession(
              's',
              t0,
              [
                pwaEntry('b', [
                  {'weight': 60, 'reps': 8},
                  null,
                ]),
                'abîmé',
              ],
              extra: {'name': 'Haut A'},
            ),
          ],
        ),
      );
      expect(result.data.templateItems, hasLength(1));
      expect(result.data.sets, hasLength(1));
      expect(
        result.issues.map((i) => (i.field, i.subject)),
        unorderedEquals([
          (UnreadableField.exercise, ''),
          (UnreadableField.templateItem, 'Haut A'),
          (UnreadableField.template, 'My program'),
          (UnreadableField.workoutSet, bench),
          (UnreadableField.sessionEntry, 'Haut A'),
        ]),
      );
      for (final issue in result.issues) {
        expect(En.issue(issue), isNotEmpty);
      }
    });
  });

  group('E01-REQ-18.3 unreadable file', () {
    test('truncated JSON', () {
      final json = pwaExport(exercises: [pwaExercise('b', bench)]);
      expect(
        () => translate(json.substring(0, json.length ~/ 2)),
        throwsA(isA<PwaImportException>().having((e) => e.failure, 'failure', PwaImportFailure.unreadableFile)),
      );
    });

    test('JSON that is not a PWA export', () {
      for (final json in ['[]', '{"hello": 1}', '"fluid"']) {
        expect(
          () => translate(json),
          throwsA(isA<PwaImportException>().having((e) => e.failure, 'failure', PwaImportFailure.notPwaExport)),
        );
      }
    });
  });

  group('E06-REQ-70 to 72 deloads, blocks and focus lifts', () {
    // Lundi 26 octobre 2026, 00:00 : le départ du bloc PWA d'Alexis.
    final oct26 = DateTime(2026, 10, 26).millisecondsSinceEpoch;
    final dec23 = DateTime(2026, 12, 23, 9);
    PwaImport at(DateTime now, String json) => translatePwaExport(json, catalogue, now: () => now);
    final exercises = [pwaExercise('b', bench), pwaExercise('r', row, muscle: 'Dos', equip: 'poulie')];
    Map<String, Object?> session(String id, DateTime day, Map<String, Object?> extra) =>
        pwaSession(id, day.millisecondsSinceEpoch, [
          pwaEntry('b', [
            {'weight': 60, 'reps': 8},
          ]),
        ], extra: extra);

    test('E06-REQ-70.1 a deload session is a deload; a return after a break, also light, is not', () {
      final result = at(
        dec23,
        pwaExport(
          exercises: exercises,
          sessions: [
            session('d', DateTime(2026, 12, 8, 8), {'cycle': 'volume', 'week': 7, 'deload': true}),
            session('r', DateTime(2026, 12, 10, 8), {'deload': true, 'reprise': true}),
            session('n', DateTime(2026, 12, 15, 8), {'week': 8, 'deload': false}),
          ],
        ),
      );
      final byName = {for (final s in result.data.sessions) s.name: s};
      expect(
        [byName['Séance d']!.isDeload, byName['Séance r']!.isDeload, byName['Séance n']!.isDeload],
        [true, false, false],
      );
      expect(result.completion.deloadStartedAts, {DateTime(2026, 12, 8, 8).millisecondsSinceEpoch});
    });

    test('E06-REQ-71.1, 71.3 the current block whose deload week has begun: from Oct 26 to its deload on Dec 7', () {
      final json = pwaExport(
        exercises: exercises,
        extra: {
          'cycle': {'type': 'volume', 'start': oct26, 'weeks': 6},
          'cycles': [],
        },
      );
      for (final now in [DateTime(2026, 12, 7), dec23]) {
        final result = at(now, json);
        expect([for (final b in result.data.blocks) (b.startWeek, b.deloadWeek)], [('2026-10-26', '2026-12-07')]);
        expect(result.completion.blocks, result.data.blocks);
      }
      // La semaine d'avant le deload : le bloc n'est pas fini, il n'est pas écrit et pas listé (il est en cours).
      final running = at(DateTime(2026, 12, 6, 23), json);
      expect(running.data.blocks, isEmpty);
      expect(running.completion.stoppedBlocks, isEmpty);
    });

    test('E06-REQ-71.1 a pause shifts the block: its start and its deload move with `shift`', () {
      final result = at(
        dec23,
        pwaExport(
          exercises: exercises,
          extra: {
            'cycle': {'type': 'volume', 'start': oct26, 'weeks': 4, 'shift': 2},
          },
        ),
      );
      expect([for (final b in result.data.blocks) (b.startWeek, b.deloadWeek)], [('2026-11-09', '2026-12-07')]);
    });

    test('E06-REQ-71.2 a past block stopped before its deload is not written, and is listed', () {
      final result = at(
        dec23,
        pwaExport(
          exercises: exercises,
          extra: {
            'cycles': [
              {'type': 'volume', 'start': DateTime(2026, 8, 3).millisecondsSinceEpoch, 'weeks': 4, 'reached': 5},
              {'type': 'force', 'start': DateTime(2026, 9, 7).millisecondsSinceEpoch, 'weeks': 6, 'reached': 6},
            ],
          },
        ),
      );
      expect([for (final b in result.data.blocks) (b.startWeek, b.deloadWeek)], [('2026-08-03', '2026-08-31')]);
      expect(result.completion.stoppedBlocks, [DateTime(2026, 9, 7)]);
      final stopped = result.issues.singleWhere((i) => i.kind == ImportIssueKind.stoppedBlock);
      expect(En.issue(stopped), 'Block of Sep 7: it was stopped before its deload, so it isn\'t a past block.');
    });

    test(
      'E06-REQ-72.1 focus lifts in the PWA order, oldest first; an exercise without a catalogue entry is left out',
      () {
        final result = at(
          dec23,
          pwaExport(
            exercises: [...exercises, pwaExercise('x', 'Mouvement inventé')],
            profile: {
              'focus': ['r', 'x', 'b'],
            },
          ),
        );
        expect(result.completion.focus, [idOf(row), idOf(bench)]);
        final focused = {
          for (final s in result.data.exerciseSettings)
            if (s.focusedAt != null) s.exerciseId: s.focusedAt!,
        };
        expect(focused, {idOf(row): dec23.millisecondsSinceEpoch, idOf(bench): dec23.millisecondsSinceEpoch + 1});
      },
    );

    test('E06-REQ-73.7 blocks and focus lifts are no longer listed as not imported', () {
      final result = at(
        dec23,
        pwaExport(
          exercises: exercises,
          profile: {
            'focus': ['b'],
          },
          sessions: [
            session('d', DateTime(2026, 12, 8, 8), {'cycle': 'volume', 'week': 7, 'deload': true}),
          ],
          extra: {
            'cycle': {'type': 'volume', 'start': oct26, 'weeks': 6},
            'cycles': [],
          },
        ),
      );
      expect(result.issues, isEmpty);
    });
  });
}
