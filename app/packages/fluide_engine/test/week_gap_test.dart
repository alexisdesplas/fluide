// Semaine qui s'adapte (E04, story 1) : volume manquant, séances restantes, séance proposée, mesure de la semaine.
// Décembre 2026 : le 21 est un lundi, le 27 un dimanche.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

DateTime at(int day, [int hour = 18, int minute = 0]) => DateTime(2026, 12, day, hour, minute);

void main() {
  group('missing volume', () {
    test('E04-REQ-01.1, 02.1 Dos 14, 6 séries faites dont un Tabata 8 × 20 s : 8 manquent', () {
      final done = weeklyVolume([
        VolumeItem(muscle: Muscle.back, format: ExerciseFormat.series, sets: 4, at: at(21)),
        VolumeItem(muscle: Muscle.back, format: ExerciseFormat.tabata, sets: 8, workSeconds: 20, at: at(22)),
      ], at(23));
      final gap = muscleGaps(targets: {Muscle.back: 14}, done: done).single;
      expect([gap.done, gap.missing], [6, 8]);
    });

    test('E04-REQ-01.1 a target reached or passed misses nothing; no target, no gap', () {
      final gaps = muscleGaps(targets: {Muscle.chest: 10, Muscle.abs: 0}, done: {Muscle.chest: 12, Muscle.back: 3});
      expect([for (final g in gaps) (g.muscle, g.missing, g.isLate)], [(Muscle.chest, 0, false)]);
    });

    test('E04-REQ-01.2 a Sunday 23:30 session counts in its week; Monday starts from zero', () {
      final items = [VolumeItem(muscle: Muscle.chest, format: ExerciseFormat.series, sets: 5, at: at(27, 23, 30))];
      int missing(DateTime day) =>
          muscleGaps(targets: {Muscle.chest: 12}, done: weeklyVolume(items, day)).single.missing;
      expect(missing(at(27, 23, 59)), 7);
      expect(missing(at(28, 0, 0)), 12);
    });

    test('E04-REQ-04.1 most late first, as a share of the target, not in sets', () {
      final gaps = muscleGaps(
        targets: {Muscle.back: 14, Muscle.quads: 12, Muscle.biceps: 4},
        done: {Muscle.back: 6, Muscle.quads: 0, Muscle.biceps: 1},
      );
      // Quadris 100 %, Biceps 75 % (3 séries), Dos 57 % (8 séries).
      expect([for (final g in gaps) g.muscle], [Muscle.quads, Muscle.biceps, Muscle.back]);
      expect(gaps.first.lag, 1);
    });

    test('E04-REQ-04.1 same lag: more missing sets first, then the order of the matrix', () {
      final gaps = muscleGaps(
        targets: {Muscle.abs: 8, Muscle.triceps: 12, Muscle.chest: 8},
        done: {Muscle.abs: 4, Muscle.triceps: 6, Muscle.chest: 4},
      );
      expect([for (final g in gaps) g.muscle], [Muscle.triceps, Muscle.chest, Muscle.abs]);
    });
  });

  group('E06 the week on Progress', () {
    final gaps = muscleGaps(targets: {Muscle.chest: 12, Muscle.back: 12}, done: {Muscle.chest: 14, Muscle.back: 6});

    test('E06-REQ-11.1 Pecs 14/12, Dos 6/12 : 75 %, les pecs plafonnés à 12', () {
      expect(fluideGoal(gaps), 0.75);
      expect(goalPercent(fluideGoal(gaps)!), 75);
      expect(fluideGoalSets(gaps), (done: 18, target: 24));
    });

    test('E06-REQ-12.1 same week: back before chest', () {
      expect([for (final g in gaps) g.muscle], [Muscle.back, Muscle.chest]);
    });

    test('E06-REQ-12.1 among reached targets, the one that went furthest past is last', () {
      final reached = muscleGaps(
        targets: {Muscle.chest: 10, Muscle.back: 10, Muscle.abs: 4},
        done: {Muscle.chest: 14, Muscle.back: 10, Muscle.abs: 5},
      );
      expect([for (final g in reached) g.muscle], [Muscle.back, Muscle.abs, Muscle.chest]);
    });

    test('a missing set never reads 100 %; a share is rounded down', () {
      expect([goalPercent(1), goalPercent(299 / 300), goalPercent(0.555), goalPercent(0)], [100, 99, 55, 0]);
    });

    test('E06-REQ-39.1, 39.2 one percentage, rounded down: 47/84 is 55, 83/84 is 98, 84/84 is 100', () {
      expect([goalPercentOf(47, 84), goalPercentOf(83, 84), goalPercentOf(84, 84)], [55, 98, 100]);
    });

    test('E06-REQ-39.1 no target: no percentage', () {
      expect(goalPercentOf(0, 0), isNull);
    });

    test('a measure kept as a share before schema 13 reads the same percentage as its sets', () {
      for (var target = 1; target <= 200; target++) {
        for (var done = 0; done <= target; done++) {
          expect(goalPercent(done / target), goalPercentOf(done, target), reason: '$done / $target');
        }
      }
    });
  });

  group('E04-REQ-03.1 remaining sessions', () {
    test('Thursday, 4 planned, 1 done: 3; Saturday, 2 done: 2', () {
      expect(remainingSessions(planned: 4, sessions: [at(21)], day: at(24)), 3);
      expect(remainingSessions(planned: 4, sessions: [at(21), at(23)], day: at(26)), 2);
    });

    test('at most one a day: Sunday, 1 done on 4, only 1 left', () {
      expect(remainingSessions(planned: 4, sessions: [at(21)], day: at(27)), 1);
    });

    test('a session already done today takes the day', () {
      expect(remainingSessions(planned: 4, sessions: [at(21), at(26, 9)], day: at(26, 20)), 1);
      expect(remainingSessions(planned: 4, sessions: [at(27, 9)], day: at(27, 20)), 0);
      expect(trainingDaysLeft(sessions: [at(27, 9)], day: at(27, 20)), 0);
      expect(trainingDaysLeft(sessions: [at(26, 9)], day: at(27, 20)), 1);
    });

    test('never negative; sessions of another week do not count', () {
      expect(remainingSessions(planned: 2, sessions: [at(21), at(22), at(23)], day: at(24)), 0);
      expect(remainingSessions(planned: 4, sessions: [at(20, 23, 30)], day: at(21)), 4);
    });
  });

  test('E04-REQ-05.1 Jambes 0/12, Dos 6/14, 3 séances : 4 séries de Jambes par séance', () {
    expect(setsPerSession(12, 3), 4);
    // 8 sur 3 : 3, puis 5 sur 2 : 3, puis 2. Rien ne reste à la fin.
    expect([setsPerSession(8, 3), setsPerSession(5, 2), setsPerSession(2, 1)], [3, 3, 2]);
    expect([setsPerSession(8, 0), setsPerSession(0, 3)], [0, 0]);
  });

  group('proposed session', () {
    const upper = {Muscle.chest: 6, Muscle.back: 6};
    const legs = {Muscle.quads: 6, Muscle.hamstrings: 6};
    const targets = {Muscle.chest: 6, Muscle.back: 6, Muscle.quads: 6, Muscle.hamstrings: 6};

    test('E04-REQ-06.1, 07.1 Haut done, Jambes missed: Jambes, with the late muscles it works', () {
      final gaps = muscleGaps(targets: targets, done: upper);
      final proposal = proposeSession([
        TemplateVolume(id: 'upper', sets: upper, lastDoneAt: at(21)),
        TemplateVolume(id: 'legs', sets: legs, lastDoneAt: at(16)),
      ], gaps)!;
      expect(proposal.templateId, 'legs');
      expect(proposal.coveredSets, 12);
      expect(
        [for (final g in proposal.lateMuscles) (g.muscle, g.missing)],
        [(Muscle.quads, 6), (Muscle.hamstrings, 6)],
      );
    });

    test('E04-REQ-06.1 sets beyond what is missing cover nothing', () {
      final gaps = muscleGaps(targets: {Muscle.chest: 10, Muscle.back: 10}, done: {Muscle.chest: 8, Muscle.back: 5});
      final proposal = proposeSession(const [
        TemplateVolume(id: 'chest', sets: {Muscle.chest: 12}),
        TemplateVolume(id: 'back', sets: {Muscle.back: 4}),
      ], gaps)!;
      expect((proposal.templateId, proposal.coveredSets), ('back', 4));
    });

    test('E04-REQ-06.2 a tie goes to the least recently done, never done first, then the order given', () {
      final gaps = muscleGaps(targets: targets, done: const {});
      String pick(List<TemplateVolume> t) => proposeSession(t, gaps)!.templateId;
      final recent = TemplateVolume(id: 'a', sets: upper, lastDoneAt: at(23));
      final old = TemplateVolume(id: 'b', sets: legs, lastDoneAt: at(21));
      const never = TemplateVolume(id: 'c', sets: upper);
      const neverToo = TemplateVolume(id: 'd', sets: legs);
      expect(pick([recent, old]), 'b');
      expect(pick([old, recent]), 'b');
      expect(pick([recent, old, never]), 'c');
      expect(pick([never, old, neverToo]), 'c');
    });

    test('every target reached: still a session, the least recent, without a late muscle', () {
      final gaps = muscleGaps(targets: targets, done: targets);
      final proposal = proposeSession([
        TemplateVolume(id: 'upper', sets: upper, lastDoneAt: at(23)),
        TemplateVolume(id: 'legs', sets: legs, lastDoneAt: at(21)),
      ], gaps)!;
      expect((proposal.templateId, proposal.coveredSets, proposal.lateMuscles.length), ('legs', 0, 0));
    });

    test('no template: no proposal', () => expect(proposeSession(const [], const []), isNull));
  });

  group('E04-REQ-19.1 (OKR-2) measured week', () {
    test('Pecs above target count 100 %, not more', () {
      final gaps = muscleGaps(targets: {Muscle.chest: 10, Muscle.back: 10}, done: {Muscle.chest: 15, Muscle.back: 5});
      expect(fluideGoal(gaps), 0.75);
      expect(fluideGoal(muscleGaps(targets: {Muscle.chest: 10}, done: {Muscle.chest: 15})), 1);
      expect(fluideGoal(const []), isNull);
    });

    test('4 sessions on 4: complete; 3 on 4: not', () {
      expect(isWeekComplete(planned: 4, done: 4), isTrue);
      expect(isWeekComplete(planned: 4, done: 5), isTrue);
      expect(isWeekComplete(planned: 4, done: 3), isFalse);
    });
  });
}
