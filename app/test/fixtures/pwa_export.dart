// Exports PWA réduits, fabriqués pour les tests : seules les clés utiles au cas testé sont posées.

import 'dart:convert';
import 'dart:io';

import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/models/imported_data.dart';

/// Le catalogue livré, lu depuis le fichier de l'app (les tests tournent depuis app/).
Catalogue loadTestCatalogue() => Catalogue.fromJson(File('assets/catalogue/exercises.json').readAsStringSync());

Map<String, Object?> pwaExercise(
  String id,
  String name, {
  String muscle = 'Pecs',
  String equip = 'barre',
  String pref = 'neutre',
  Map<String, Object?> extra = const {},
}) => {'id': id, 'name': name, 'muscle': muscle, 'equip': equip, 'pref': pref, 'note': '', ...extra};

Map<String, Object?> pwaItem(String exerciseId, {Map<String, Object?> extra = const {}}) => {
  'id': 'item-$exerciseId',
  'exerciseId': exerciseId,
  'sets': 3,
  'repsMin': 8,
  'repsMax': 12,
  'weight': 20,
  'rest': 90,
  ...extra,
};

Map<String, Object?> pwaSession(
  String id,
  int startedAt,
  List<Object?> entries, {
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'templateId': null,
  'name': 'Séance $id',
  'startedAt': startedAt,
  'endedAt': startedAt + 3600000,
  'feeling': 'ok',
  'note': '',
  'entries': entries,
  ...extra,
};

Map<String, Object?> pwaEntry(String exerciseId, List<Object?> sets, {Map<String, Object?> extra = const {}}) => {
  'exerciseId': exerciseId,
  'format': 'series',
  'sets': sets,
  ...extra,
};

/// Un export minimal : rien d'autre que ce qui est passé.
String pwaExport({
  List<Object?> exercises = const [],
  List<Object?> templates = const [],
  List<Map<String, Object?>> sessions = const [],
  Map<String, Object?> matrix = const {},
  Map<String, Object?> profile = const {},
  List<Map<String, Object?>>? programs,
  String? programId,
  Map<String, Object?> extra = const {},
}) => jsonEncode({
  'version': 1,
  'profile': profile,
  'matrix': matrix,
  'exercises': exercises,
  'templates': templates,
  'sessions': sessions,
  'programs': ?programs,
  'programId': ?programId,
  ...extra,
});

/// Un export complet mais court : un muscle, deux exercices (dont une poulie ½), une séance type, une séance.
String sampleExport({double load = 60, String templateName = 'Haut A'}) => pwaExport(
  matrix: {
    'Épaules': {'status': 'faible', 'target': 18},
  },
  profile: {'days': 4, 'minutes': 60},
  exercises: [
    pwaExercise('b', 'Développé couché avec barre', pref: 'aime'),
    pwaExercise('r', 'Rowing assis à la poulie', muscle: 'Dos', equip: 'poulie', extra: {'ratio': 0.5}),
  ],
  templates: [
    {
      'id': 'ta',
      'name': templateName,
      'items': [
        pwaItem('b', extra: {'weight': load}),
        pwaItem('r', extra: {'weight': 45.4}),
      ],
    },
  ],
  programs: [
    {
      'id': 'p',
      'name': 'Haut / Bas',
      'templates': [],
      'week': ['ta', null, null, null, null, null, null],
    },
  ],
  programId: 'p',
  sessions: [
    pwaSession(
      's1',
      1793984400000,
      [
        pwaEntry('b', [
          {'weight': load, 'reps': 8, 'rpe': 8},
        ]),
        pwaEntry('r', [
          {'weight': 20, 'reps': 10, 'ratio': 0.5},
        ]),
      ],
      extra: {'templateId': 'ta'},
    ),
  ],
);

/// Un export qui remplit toutes les tables de la base : semaine, muscle avec son circuit, lieux, exercices réglés,
/// circuit (Tabata épaules), deux programmes, séance type avec son jour, items, séances, exercices et séries.
String fullExport() => pwaExport(
  matrix: {
    'Épaules': {'status': 'faible', 'target': 18},
    'Dos': {'status': 'maintien', 'target': 10, 'goal': 'force'},
  },
  profile: {
    'days': 4,
    'minutes': 60,
    'circuits': {'Épaules': 'tab'},
  },
  exercises: [
    pwaExercise(
      'tab',
      'Tabata épaules',
      muscle: 'Épaules',
      equip: 'halteres',
      extra: {
        'circuit': true,
        'moves': ['Push press', 'Développé Arnold', 'Oiseau penché'],
        'tabata': {'rounds': 10, 'work': 30, 'off': 30, 'reps': 12, 'weight': 5},
      },
    ),
    pwaExercise('b', 'Développé couché avec barre', pref: 'aime'),
    pwaExercise('r', 'Rowing assis à la poulie', muscle: 'Dos', equip: 'poulie', extra: {'ratio': 0.5}),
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
        pwaItem('b', extra: {'weight': 62.5, 'group': 'g1'}),
        pwaItem('r', extra: {'weight': 45.4, 'group': 'g1'}),
      ],
    },
  ],
  programs: [
    {
      'id': 'old',
      'name': 'Ancien',
      'templates': [
        {
          'id': 'to',
          'name': 'Full body',
          'items': [pwaItem('b')],
        },
      ],
      'week': [null, 'to', null, null, null, null, null],
    },
    {
      'id': 'p',
      'name': 'Haut / Bas',
      'templates': [],
      'week': ['ta', null, null, 'ta', null, null, null],
    },
  ],
  programId: 'p',
  sessions: [
    pwaSession(
      's1',
      1793984400000,
      [
        pwaEntry(
          'tab',
          [
            for (var i = 0; i < 3; i++) {'weight': 5, 'reps': 12},
          ],
          extra: {'format': 'tabata', 'work': 30},
        ),
        pwaEntry('b', [
          {'weight': 62.5, 'reps': 8, 'rpe': 8},
          {'weight': 62.5, 'reps': 7},
        ]),
        pwaEntry('r', [
          {'weight': 20, 'reps': 10, 'ratio': 0.5},
        ]),
      ],
      extra: {'templateId': 'ta', 'feeling': 'top', 'note': 'Bonne séance'},
    ),
    pwaSession(
      's2',
      1794589200000,
      [
        pwaEntry('b', [
          {'weight': 65, 'reps': 6},
        ]),
      ],
      extra: {'place': 'home', 'feeling': null},
    ),
  ],
);

/// Exercices de [alexisLikeExport], par leur nom dans la PWA.
const alexisBench = 'Développé couché avec barre',
    alexisRow = 'Rowing assis à la poulie',
    alexisCurl = 'Curl à la barre';

/// Un export sur le modèle de celui d'Alexis (story 6.5) : un bloc de 6 semaines à partir du 26 octobre 2026, son deload
/// la semaine du 7 décembre (2 séances), puis une semaine « over » le 14 décembre ; 6 séances en tout.
String alexisLikeExport({List<String> focus = const []}) {
  Map<String, Object?> session(String id, DateTime at, Map<String, Object?> block) => pwaSession(
    id,
    at.millisecondsSinceEpoch,
    [
      pwaEntry('b', [
        for (var i = 0; i < 4; i++) {'weight': 60, 'reps': 8},
      ]),
    ],
    extra: {'templateId': 'ta', 'cycle': 'volume', ...block},
  );
  return pwaExport(
    matrix: {
      'Pecs': {'status': 'focus', 'target': 12},
    },
    profile: {'days': 3, 'minutes': 60, 'focus': focus},
    exercises: [
      pwaExercise('b', alexisBench),
      pwaExercise('r', alexisRow, muscle: 'Dos', equip: 'poulie'),
      pwaExercise('c', alexisCurl, muscle: 'Biceps', equip: 'barre'),
    ],
    templates: [
      {
        'id': 'ta',
        'name': 'Haut',
        'items': [pwaItem('b'), pwaItem('r'), pwaItem('c')],
      },
    ],
    programs: [
      {
        'id': 'p',
        'name': 'Haut',
        'templates': [],
        'week': ['ta', null, null, null, null, null, null],
      },
    ],
    programId: 'p',
    sessions: [
      session('w4', DateTime(2026, 11, 17, 8), {'week': 4, 'deload': false}),
      session('w6', DateTime(2026, 12, 5, 15), {'week': 6, 'deload': false}),
      session('d1', DateTime(2026, 12, 8, 8), {'week': 7, 'deload': true}),
      session('d2', DateTime(2026, 12, 10, 8), {'week': 7, 'deload': true}),
      session('o1', DateTime(2026, 12, 15, 8), {'week': 8, 'deload': false}),
      session('o2', DateTime(2026, 12, 17, 9), {'week': 8, 'deload': false}),
    ],
    extra: {
      'cycle': {'type': 'volume', 'start': DateTime(2026, 10, 26).millisecondsSinceEpoch, 'weeks': 6},
      'cycles': [],
    },
  );
}

/// [data] tel que l'écrivait l'import d'avant la story 6.5 : ni deload, ni bloc de la PWA, ni mouvement choisi.
ImportedData asImportedBefore65(ImportedData data) => ImportedData(
  muscleSettings: data.muscleSettings,
  weekSetting: data.weekSetting,
  places: data.places,
  exerciseSettings: [
    for (final s in data.exerciseSettings)
      if (s.focusedAt == null) s,
  ],
  circuits: data.circuits,
  programs: data.programs,
  programWeekDays: data.programWeekDays,
  sessionTemplates: data.sessionTemplates,
  templateItems: data.templateItems,
  sessions: [for (final s in data.sessions) s.copyWith(isDeload: false)],
  sessionEntries: data.sessionEntries,
  sets: data.sets,
);
