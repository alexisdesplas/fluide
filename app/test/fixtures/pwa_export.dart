// Exports PWA réduits, fabriqués pour les tests : seules les clés utiles au cas testé sont posées.

import 'dart:convert';
import 'dart:io';

import 'package:fluide/data/catalogue/catalogue.dart';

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
