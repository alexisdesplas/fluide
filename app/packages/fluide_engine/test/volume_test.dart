// Compteur de volume (AD-4, E08-REQ-01) : séries classiques par muscle et par semaine, lundi-dimanche heure locale.
// Cas repris de test/weekly-volume.test.js (PWA) ; équivalences de l'EMOM, du Tabata et de l'AMRAP (E07-REQ-01 à 04).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  test('countedSets: classic sets count one each', () {
    expect(countedSets(ExerciseFormat.series, 3), 3);
    expect(countedSets(ExerciseFormat.series, 0), 0);
    expect(countedSets(ExerciseFormat.series, -1), 0);
  });

  test('E07-REQ-04.1 AMRAP: 5 rounds of chest, back and legs = 5 sets for each', () {
    expect(countedSets(ExerciseFormat.amrap, 5), 5);
    expect(countedSets(ExerciseFormat.amrap, 0), 0);
    final monday = DateTime(2026, 12, 21, 18);
    final week = weeklyVolume([
      for (final muscle in [Muscle.chest, Muscle.back, Muscle.quads])
        VolumeItem(muscle: muscle, format: ExerciseFormat.amrap, sets: 5, at: monday),
    ], monday);
    expect((week[Muscle.chest], week[Muscle.back], week[Muscle.quads]), (5, 5, 5));
    expect(week.values.fold(0, (a, b) => a + b), 15);
  });

  test('E07-REQ-01.1, 02.1 Tabata counted on effort time, 80 s = 1 set, at least 1', () {
    expect(countedSets(ExerciseFormat.tabata, 8, workSeconds: 20), 2);
    expect(countedSets(ExerciseFormat.tabata, 10, workSeconds: 30), 4);
    expect(countedSets(ExerciseFormat.tabata, 1, workSeconds: 20), 1);
    expect(countedSets(ExerciseFormat.tabata, 8), 2, reason: 'no effort time: 20 s');
    expect(countedSets(ExerciseFormat.tabata, 0, workSeconds: 20), 0);
  });

  test('E07-REQ-03.1 EMOM: one set per 3 rounds, rounded up', () {
    expect(countedSets(ExerciseFormat.emom, 10), 4);
    expect(countedSets(ExerciseFormat.emom, 4), 2);
    expect(countedSets(ExerciseFormat.emom, 1), 1);
    expect(countedSets(ExerciseFormat.emom, 0), 0);
  });

  test('E08-REQ-01.1 sets per tracked muscle, forearms and warm-up ignored', () {
    final volume = volumeOf(const [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 2),
      VolumeItem(muscle: Muscle.back, format: ExerciseFormat.amrap, sets: 8),
      VolumeItem(muscle: Muscle.forearms, format: ExerciseFormat.series, sets: 4),
      VolumeItem(muscle: Muscle.warmup, format: ExerciseFormat.series, sets: 1),
    ]);
    expect(volume.keys, Muscle.tracked);
    expect(volume[Muscle.chest], 5);
    expect(volume[Muscle.back], 8);
    expect(volume.values.fold(0, (a, b) => a + b), 13);
  });

  test('E08-REQ-01.2 Sunday 23:58 and Monday 00:01, local time, fall in two weeks', () {
    final sunday = DateTime(2026, 12, 27, 23, 58), monday = DateTime(2026, 12, 28, 0, 1);
    final items = [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3, at: sunday),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 2, at: monday),
    ];
    expect(weeklyVolume(items, sunday)[Muscle.chest], 3);
    expect(weeklyVolume(items, monday)[Muscle.chest], 2);
  });

  test('week from Monday to Sunday: the Sunday before is not counted (PWA case)', () {
    final monday = DateTime(2026, 12, 21, 1);
    final items = [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3, at: monday),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 2, at: DateTime(2026, 12, 20, 23)),
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.emom, sets: 9, at: DateTime(2026, 12, 20, 23)),
      const VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 4), // sans heure : prévu, pas noté
    ];
    expect(weeklyVolume(items, DateTime(2026, 12, 24, 18))[Muscle.chest], 3);
  });

  test('E07-REQ-01.1 the week adds a Tabata and an EMOM done through countedSets, nothing else', () {
    final monday = DateTime(2026, 12, 21, 18);
    final items = [
      // Tabata épaules : circuit de 10 mouvements, 10 × 30 s.
      VolumeItem(muscle: Muscle.shoulders, format: ExerciseFormat.tabata, sets: 10, workSeconds: 30, at: monday),
      VolumeItem(muscle: Muscle.shoulders, format: ExerciseFormat.series, sets: 3, at: monday),
      VolumeItem(muscle: Muscle.abs, format: ExerciseFormat.emom, sets: 10, at: monday),
      VolumeItem(muscle: Muscle.back, format: ExerciseFormat.tabata, sets: 0, workSeconds: 20, at: monday),
    ];
    final week = weeklyVolume(items, DateTime(2026, 12, 23));
    expect(week[Muscle.shoulders], 4 + 3);
    expect(week[Muscle.abs], 4);
    expect(week[Muscle.back], 0);
  });

  test('a UTC instant is placed in its local week', () {
    final sunday = DateTime(2026, 12, 27, 23, 58);
    final items = [VolumeItem(muscle: Muscle.abs, format: ExerciseFormat.series, sets: 1, at: sunday.toUtc())];
    expect(weeklyVolume(items, DateTime(2026, 12, 21))[Muscle.abs], 1);
    expect(weeklyVolume(items, DateTime(2026, 12, 28))[Muscle.abs], 0);
  });

  test('E07-REQ-05.1 a superset bench + row, 3 rounds: chest 3 and back 3, as classic sets', () {
    // Un superset ne convertit rien : chaque série de chaque membre compte une série (AD-4).
    final day = DateTime(2026, 12, 21, 18, 30);
    final items = [
      VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 3, at: day),
      VolumeItem(muscle: Muscle.back, format: ExerciseFormat.series, sets: 3, at: day),
    ];
    final volume = weeklyVolume(items, day);
    expect(volume[Muscle.chest], 3);
    expect(volume[Muscle.back], 3);
  });

  test('E07-REQ-36.1 8 rounds of burpees in the home Tabata: quads +2 ; burpees as a warm-up count for no muscle', () {
    final day = DateTime(2026, 12, 23, 18);
    final items = [
      for (final (format, sets) in [(ExerciseFormat.tabata, 8), (ExerciseFormat.series, 3)])
        VolumeItem(
          muscle: countedMuscle(burpeeExerciseId, Muscle.warmup, format)!,
          format: format,
          sets: sets,
          at: day,
          workSeconds: 20,
        ),
    ];
    expect(weeklyVolume(items, day)[Muscle.quads], 2);
    expect(countedMuscle(burpeeExerciseId, Muscle.warmup, ExerciseFormat.amrap), Muscle.quads);
    expect(countedMuscle('push_up', Muscle.chest, ExerciseFormat.tabata), Muscle.chest);
  });

  test('E07-REQ-35.4 12 rounds of push-ups and 12 of rows done in the home Tabata: chest +3, back +3', () {
    final day = DateTime(2026, 12, 23, 18);
    final items = [
      for (final muscle in [Muscle.chest, Muscle.back])
        VolumeItem(muscle: muscle, format: ExerciseFormat.tabata, sets: 12, at: day, workSeconds: 20),
    ];
    final volume = weeklyVolume(items, day);
    expect((volume[Muscle.chest], volume[Muscle.back]), (3, 3));
  });
}
