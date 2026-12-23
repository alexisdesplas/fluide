// Les semaines d'un muscle (E06, story 9) : séries brutes par semaine sur tout l'historique, deload marqué, semaines
// vides à 0, aucune cible. Novembre et décembre 2026 : les 9, 16, 23 et 30 novembre et les 7, 14 et 21 décembre sont
// des lundis ; le mercredi 23 décembre est « aujourd'hui ».

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

DateTime nov(int day, [int hour = 18]) => DateTime(2026, 11, day, hour);
DateTime dec(int day, [int hour = 18]) => DateTime(2026, 12, day, hour);

VolumeItem sets(Muscle muscle, int n, DateTime at, {ExerciseFormat format = ExerciseFormat.series}) =>
    VolumeItem(muscle: muscle, format: format, sets: n, at: at);

void main() {
  final today = dec(23);

  group('E06-REQ-53.3 the past weeks', () {
    test('one entry per Monday, from the first week with a set to this week, oldest first; no target', () {
      final weeks = muscleWeeks([
        sets(Muscle.shoulders, 6, nov(10)),
        sets(Muscle.shoulders, 4, nov(17)),
        sets(Muscle.shoulders, 6, nov(19)),
        sets(Muscle.shoulders, 10, dec(1)),
        sets(Muscle.shoulders, 20, dec(15)),
        sets(Muscle.shoulders, 7, dec(22)),
      ], day: today)[Muscle.shoulders]!;
      expect(
        [for (final w in weeks) (w.monday, w.sets, w.isCurrent)],
        [
          (DateTime(2026, 11, 9), 6, false),
          (DateTime(2026, 11, 16), 10, false),
          (DateTime(2026, 11, 23), 0, false),
          (DateTime(2026, 11, 30), 10, false),
          (DateTime(2026, 12, 7), 0, false),
          (DateTime(2026, 12, 14), 20, false),
          (DateTime(2026, 12, 21), 7, true),
        ],
      );
    });

    test('a muscle never trained: no week; a muscle first trained this week: this week alone', () {
      final weeks = muscleWeeks([sets(Muscle.abs, 3, dec(22))], day: today);
      expect(weeks.keys, unorderedEquals(Muscle.tracked));
      expect(weeks[Muscle.calves], isEmpty);
      expect([for (final w in weeks[Muscle.abs]!) (w.sets, w.isCurrent)], [(3, true)]);
    });

    test('sets after the week of the day, or without a time, are left out', () {
      final weeks = muscleWeeks([
        sets(Muscle.chest, 4, dec(15)),
        sets(Muscle.chest, 9, dec(28)),
        const VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 5),
      ], day: today)[Muscle.chest]!;
      expect([for (final w in weeks) w.sets], [4, 0]);
    });

    test('the day is any time of its week: Sunday 23:59 and Monday 00:00 are two weeks (AD-5)', () {
      final weeks = muscleWeeks([
        sets(Muscle.back, 2, DateTime(2026, 12, 20, 23, 59)),
        sets(Muscle.back, 3, DateTime(2026, 12, 21, 0, 0)),
      ], day: today)[Muscle.back]!;
      expect([for (final w in weeks) (w.monday, w.sets)], [(DateTime(2026, 12, 14), 2), (DateTime(2026, 12, 21), 3)]);
    });
  });

  group('E06-REQ-48.6 the marks', () {
    test('a deload week is marked; a week without sets counts 0', () {
      final weeks = muscleWeeks(
        [sets(Muscle.shoulders, 10, dec(1)), sets(Muscle.shoulders, 15, dec(8)), sets(Muscle.shoulders, 18, dec(22))],
        day: today,
        deloadWeeks: {DateTime(2026, 12, 7), DateTime(2026, 11, 2)},
      )[Muscle.shoulders]!;
      expect([for (final w in weeks) (w.sets, w.isDeload)], [(10, false), (15, true), (0, false), (18, false)]);
    });

    test('deload weeks are matched by their Monday, whatever the time given', () {
      final weeks = muscleWeeks([sets(Muscle.abs, 6, dec(9))], day: today, deloadWeeks: {dec(10, 12)})[Muscle.abs]!;
      expect(weeks.first.isDeload, isTrue);
    });
  });

  group('AD-4 the one volume counter', () {
    test('formats count as the counter says: Tabata 8 × 20 s = 2 sets, EMOM 10 rounds = 4', () {
      final weeks = muscleWeeks([
        sets(Muscle.shoulders, 8, dec(22), format: ExerciseFormat.tabata),
        sets(Muscle.shoulders, 10, dec(23), format: ExerciseFormat.emom),
        sets(Muscle.shoulders, 3, dec(23)),
      ], day: today)[Muscle.shoulders]!;
      expect(weeks.single.sets, 2 + 4 + 3);
    });

    test('a secondary muscle does not count: bench sets are chest sets only, never triceps', () {
      final weeks = muscleWeeks([sets(Muscle.chest, 8, dec(22))], day: today);
      expect(weeks[Muscle.chest]!.single.sets, 8);
      expect(weeks[Muscle.triceps], isEmpty);
    });

    test('an untracked muscle has no weeks', () {
      final weeks = muscleWeeks([sets(Muscle.warmup, 4, dec(22))], day: today);
      expect(weeks.containsKey(Muscle.warmup), isFalse);
      expect(weeks.values.every((w) => w.isEmpty), isTrue);
    });
  });

  test('E06-REQ-57.4 every session counts in its week, whatever its program or origin', () {
    // Le moteur ne voit pas le programme : deux séances le même jour, l'une sous un programme, l'autre reprise de la
    // PWA, comptent ensemble.
    final weeks = muscleWeeks([
      sets(Muscle.back, 5, dec(15, 9)),
      sets(Muscle.back, 4, dec(15, 18)),
      sets(Muscle.back, 3, nov(30)),
    ], day: today)[Muscle.back]!;
    expect([for (final w in weeks) w.sets], [3, 0, 9, 0]);
  });
}
