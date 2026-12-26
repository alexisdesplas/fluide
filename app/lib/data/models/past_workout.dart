// Une séance passée, rouverte depuis le calendrier (E06, story 7 ; E06-REQ-40) : ses exercices et ses séries, son lieu,
// son format et ses records. Chaque entrée porte le matériel copié dans la séance (E06-REQ-51.2), jamais le réglage
// d'aujourd'hui.

import 'package:fluide_engine/fluide_engine.dart';

import 'workout.dart';

class PastWorkout {
  const PastWorkout({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.place,
    required this.isDeload,
    required this.entries,
    this.records = const {},
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final PlaceKind place;
  final bool isDeload;

  /// Les entrées de la séance, dans l'ordre, avec leurs séries notées ; une séance importée de la PWA n'a ni séries
  /// prévues, ni fourchette, ni charge prévue (E06-REQ-40.4).
  final List<WorkoutEntry> entries;

  /// Les records que chaque série a battus, par id de série (E06-REQ-40.6), jugés contre les séances d'avant elle ; une
  /// série sans record n'y est pas.
  final Map<String, List<LiftRecordKind>> records;

  /// Les exercices faits en séries, avec au moins une série, un circuit en séries de la PWA compris : leurs séries se
  /// corrigent (E06-REQ-41.1), et le calendrier les compte en séries.
  List<WorkoutEntry> get seriesEntries => [
    for (final e in entries)
      if (e.format == ExerciseFormat.series && e.sets.isNotEmpty) e,
  ];

  /// Les formats faits (Tabata, EMOM, AMRAP), avec au moins un round : ils ne se corrigent pas ici.
  List<WorkoutEntry> get formatEntries => [
    for (final e in entries)
      if (e.format != ExerciseFormat.series && e.sets.isNotEmpty) e,
  ];

  /// Les séries des exercices faits en séries, sans les rounds des formats.
  int get seriesSets => seriesEntries.fold(0, (n, e) => n + e.sets.length);

  /// La série [setId] et son exercice ; null si elle n'est pas dans la séance.
  ({WorkoutEntry entry, NotedSet set, int number})? setOf(String setId) {
    for (final entry in entries) {
      for (final (i, set) in entry.sets.indexed) {
        if (set.id == setId) return (entry: entry, set: set, number: i + 1);
      }
    }
    return null;
  }
}
