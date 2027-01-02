// Régularité (E06, story 6) : semaines faites et parfaites, série de semaines d'affilée, numéro du bloc.
// Décembre 2026 : le 7, le 14 et le 21 sont des lundis, le 27 un dimanche ; le 23 est « aujourd'hui ».

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

DateTime at(int month, int day, [int hour = 18, int minute = 0]) => DateTime(2026, month, day, hour, minute);
DateTime dec(int day, [int hour = 18, int minute = 0]) => at(12, day, hour, minute);

/// Une semaine finie : [done] séances faites sur [planned] prévues ; [planned] null : pas de ligne.
WeekRecord week(DateTime monday, int done, int? planned, {bool isDeload = false, bool isCurrent = false}) => WeekRecord(
  monday: weekStart(monday),
  sessions: [for (var i = 0; i < done; i++) DateTime(monday.year, monday.month, monday.day + i, 18)],
  plannedSessions: planned,
  isDeload: isDeload,
  isCurrent: isCurrent,
);

void main() {
  group('E06-REQ-32.2 days', () {
    test('a session started Sunday 23:50 is on the Sunday of its week; Monday 00:00 starts the next one', () {
      final weeks = weekRecords(sessions: [dec(13, 23, 50), dec(14, 0, 0)], day: dec(15));
      expect(
        [for (final w in weeks) (w.monday, w.trainedDays.single)],
        [(dec(7, 0), DateTime.sunday), (dec(14, 0), DateTime.monday)],
      );
    });

    test('every week from the first session to today, the empty ones too; without sessions, this week alone', () {
      final weeks = weekRecords(
        sessions: [dec(1), dec(16)],
        day: dec(23),
        plannedSessions: {dec(14, 0): 3},
        perfectWeeks: {dec(14, 0)},
        deloadWeeks: {dec(7, 0)},
      );
      expect([for (final w in weeks) w.monday], [at(11, 30, 0), dec(7, 0), dec(14, 0), dec(21, 0)]);
      expect(
        [for (final w in weeks) (w.sessionsDone, w.plannedSessions, w.isDeload, w.isPerfect, w.isCurrent)],
        [
          (1, null, false, false, false),
          (0, null, true, false, false),
          (1, 3, false, true, false),
          (0, null, false, false, true),
        ],
      );
      expect(
        [for (final w in weekRecords(sessions: const [], day: dec(23))) (w.monday, w.isCurrent)],
        [(dec(21, 0), true)],
      );
    });

    test('a session after this week is left out', () {
      expect(weekRecords(sessions: [dec(29)], day: dec(23)).single.sessions, isEmpty);
    });
  });

  group('E06-REQ-33 a week done', () {
    test('33.1 3 of 3 done; 2 of 3 not; 33.3 no planned sessions recorded: not done', () {
      expect(week(dec(7), 3, 3).isDone, isTrue);
      expect(week(dec(7), 4, 3).isDone, isTrue);
      expect(week(dec(7), 2, 3).isDone, isFalse);
      expect(week(dec(7), 3, null).isDone, isFalse);
    });

    test('33.2 a running session is not among the sessions given: 2 of 3 plus one running is not done', () {
      // Le dépôt ne passe que les séances faites (`readDoneSessionStarts`) : la séance en cours n'y est pas.
      final weeks = weekRecords(sessions: [dec(14), dec(15)], day: dec(23), plannedSessions: {dec(14, 0): 3});
      expect(weeks.first.isDone, isFalse);
    });

    test('36.1 a deload week counts as done when its lighter workouts are logged', () {
      expect(week(dec(7), 3, 3, isDeload: true).isDone, isTrue);
    });
  });

  group('E06-REQ-34 a perfect week', () {
    test('34.1 74 of 82 is perfect, 73 of 82 is not; no target, never', () {
      expect(isPerfectWeek((done: 74, target: 82)), isTrue);
      expect(isPerfectWeek((done: 73, target: 82)), isFalse);
      expect(isPerfectWeek((done: 9, target: 10)), isTrue);
      expect(isPerfectWeek((done: 0, target: 0)), isFalse);
    });

    test('34.2 12 shoulder sets in one workout count for 10; in two workouts, all of them', () {
      VolumeItem shoulders(int sets, DateTime when) =>
          VolumeItem(muscle: Muscle.shoulders, format: ExerciseFormat.series, sets: sets, at: when);
      expect(guardedWeeklyVolume([shoulders(12, dec(21))], dec(23))[Muscle.shoulders], 10);
      expect(guardedWeeklyVolume([shoulders(6, dec(21)), shoulders(6, dec(21))], dec(23))[Muscle.shoulders], 10);
      expect(guardedWeeklyVolume([shoulders(6, dec(21)), shoulders(6, dec(22))], dec(23))[Muscle.shoulders], 12);
      expect(guardedWeeklyVolume([shoulders(6, dec(14))], dec(23))[Muscle.shoulders], 0, reason: 'une autre semaine');
    });

    test('34.2 then capped at the target: guarded, the week can fall below 90 % where the goal does not', () {
      final items = [
        VolumeItem(muscle: Muscle.shoulders, format: ExerciseFormat.series, sets: 12, at: dec(21)),
        VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 8, at: dec(22)),
      ];
      const targets = {Muscle.shoulders: 12, Muscle.chest: 8};
      final goal = fluideGoalSets(muscleGaps(targets: targets, done: weeklyVolume(items, dec(23))));
      final guarded = fluideGoalSets(muscleGaps(targets: targets, done: guardedWeeklyVolume(items, dec(23))));
      expect(goal, (done: 20, target: 20));
      expect(guarded, (done: 18, target: 20));
      expect(isPerfectWeek(guarded), isTrue);
      final more = [...items, VolumeItem(muscle: Muscle.back, format: ExerciseFormat.series, sets: 0, at: dec(22))];
      final strict = fluideGoalSets(
        muscleGaps(targets: {...targets, Muscle.back: 4}, done: guardedWeeklyVolume(more, dec(23))),
      );
      expect(isPerfectWeek(strict), isFalse, reason: '18 sur 24');
    });

    test('formats count through the volume counter: a Tabata 8 × 20 s is 2 sets', () {
      final volume = guardedWeeklyVolume([
        VolumeItem(muscle: Muscle.quads, format: ExerciseFormat.tabata, sets: 8, workSeconds: 20, at: dec(21)),
      ], dec(23));
      expect(volume[Muscle.quads], 2);
    });
  });

  group('E06-REQ-35, 37, 38 the streak', () {
    test('35.1 two weeks done up to the last finished week; 37.2 this week not done yet leaves it alone', () {
      final weeks = [week(dec(7), 3, 3), week(dec(14), 3, 3), week(dec(21), 1, 3, isCurrent: true)];
      expect(currentStreak(weeks), 2);
      expect(longestStreak(weeks), 2);
    });

    test('35.2 this week done: it joins the streak', () {
      final weeks = [week(dec(7), 3, 3), week(dec(14), 3, 3), week(dec(21), 3, 3, isCurrent: true)];
      expect(currentStreak(weeks), 3);
      expect(longestStreak(weeks), 3);
    });

    test('38.1 a finished week not done brings it back to 0; this week done starts it again at 1', () {
      final weeks = [week(dec(7), 3, 3), week(dec(14), 2, 3), week(dec(21), 0, 3, isCurrent: true)];
      expect(currentStreak(weeks), 0);
      expect(longestStreak(weeks), 1);
      expect(currentStreak([...weeks.take(2), week(dec(21), 3, 3, isCurrent: true)]), 1);
    });

    test('33.3, 38.1 a finished empty week without a row, between two weeks done: 0', () {
      final weeks = [week(dec(1), 3, 3), week(dec(7), 0, null), week(dec(14), 3, 3)];
      expect(currentStreak([...weeks, week(dec(21), 0, 3, isCurrent: true)]), 1);
      // La même semaine absente de la liste : l'écart de plus de 7 jours casse aussi la course (AD-19).
      final sparse = [week(dec(1), 3, 3), week(dec(14), 3, 3)];
      expect(currentStreak([...sparse, week(dec(21), 0, 3, isCurrent: true)]), 1);
      expect(longestStreak(sparse), 1);
      expect(currentStreak([week(dec(7), 3, 3), week(dec(21), 0, 3, isCurrent: true)]), 0);
    });

    test('36.1, 36.2 a deload 3 of 3: done, the streak goes on through it', () {
      final weeks = [
        week(dec(1), 3, 3),
        week(dec(7), 3, 3, isDeload: true),
        week(dec(14), 3, 3),
        week(dec(21), 0, 3, isCurrent: true),
      ];
      expect(currentStreak(weeks), 3);
    });

    test('W3 the whole history counts; nothing done ever: 0 and 0', () {
      final weeks = [for (var i = 0; i < 10; i++) week(at(10, 12 + 7 * i), 3, 3), week(dec(21), 0, 3, isCurrent: true)];
      expect(currentStreak(weeks), 10);
      expect(currentStreak([week(dec(21), 0, 3, isCurrent: true)]), 0);
      expect(longestStreak([week(dec(21), 0, 3, isCurrent: true)]), 0);
    });

    test('the best streak keeps the longest run, even an old one', () {
      final weeks = [
        week(at(11, 9), 3, 3),
        week(at(11, 16), 3, 3),
        week(at(11, 23), 3, 3),
        week(at(11, 30), 1, 3),
        week(dec(7), 3, 3),
        week(dec(14), 3, 3),
        week(dec(21), 0, 3, isCurrent: true),
      ];
      expect((currentStreak(weeks), longestStreak(weeks)), (2, 3));
    });

    test('over a change of time: weeks still follow each other', () {
      // Le dimanche 25 octobre 2026, l'heure d'hiver : la semaine du 19 dure une heure de plus en Europe.
      final weeks = [week(at(10, 19), 3, 3), week(at(10, 26), 3, 3), week(at(11, 2), 0, 3, isCurrent: true)];
      expect(currentStreak(weeks), 2);
    });

    test('real export completed, on December 23: the PWA weeks, 7/12 deload and 14/12 done', () {
      // Les séances de l'export d'Alexis et celle du 22/12 ; Ta semaine à 3, supposée pour chaque semaine avec une séance
      // (la semaine vide du 23/11 n'a pas de ligne). Seules 7/12 (deload) et 14/12 sont faites.
      final weeks = weekRecords(
        sessions: [
          at(11, 15),
          at(11, 17),
          at(11, 19),
          at(12, 5),
          dec(8),
          dec(10),
          dec(12),
          dec(15),
          dec(17),
          dec(20),
          dec(22),
        ],
        day: dec(23),
        plannedSessions: {
          for (final monday in [at(11, 9, 0), at(11, 16, 0), at(11, 30, 0), dec(7, 0), dec(14, 0), dec(21, 0)])
            monday: 3,
        },
        deloadWeeks: {dec(7, 0)},
      );
      expect(currentStreak(weeks), 2);
      final finished = [
        for (final w in weeks)
          if (w.monday != dec(21, 0)) w,
      ];
      final done = WeekRecord(
        monday: dec(21, 0),
        sessions: [dec(22), dec(24), dec(26)],
        plannedSessions: 3,
        isCurrent: true,
      );
      expect(currentStreak([...finished, done]), 3);
    });
  });

  group('E06-REQ-32.5 the block number', () {
    final pwa = TrainingBlock(startWeek: at(10, 26), deloadWeek: dec(7));
    final app = TrainingBlock(startWeek: dec(21));

    test('the PWA block, then a week out of any block, then the block of the app: block 2', () {
      expect(blockNumber([pwa, app], firstWeek: at(11, 9), day: dec(23)), 2);
      expect(
        blockNumber([pwa, app], firstWeek: at(11, 9), day: dec(16)),
        isNull,
        reason: '14/12 hors bloc',
      );
      expect(blockNumber([pwa, app], firstWeek: at(11, 9), day: dec(9)), 1);
    });

    test('computed blocks after a recorded one count as new blocks', () {
      final only = [TrainingBlock(startWeek: at(11, 2))];
      // 2/11 à 30/11 (deload) : bloc 1 ; 7/12 : bloc 2.
      expect(blockNumber(only, firstWeek: at(11, 2), day: dec(9)), 2);
      expect(blockNumber(only, firstWeek: at(11, 2), day: at(11, 30)), 1);
    });

    test('E06-REQ-76.6 a block interrupted in week 3, then a full block: block 1, then block 2 after its deload', () {
      // Bloc du 2/11 interrompu (semaine du 16/11 pas faite), bloc du 23/11 complet : deload le 21/12.
      final rows = [TrainingBlock(startWeek: at(11, 2)), TrainingBlock(startWeek: at(11, 23), deloadWeek: dec(21))];
      expect(blockNumber(rows, firstWeek: at(11, 2), day: at(11, 18)), 1);
      expect(blockNumber(rows, firstWeek: at(11, 2), day: dec(2)), 1);
      expect(blockNumber(rows, firstWeek: at(11, 2), day: dec(23)), 1);
      expect(blockNumber(rows, firstWeek: at(11, 2), day: dec(30)), 2);
    });

    test('before any block: none', () {
      expect(blockNumber(const [], firstWeek: dec(7), day: dec(23)), isNull);
    });
  });
}
