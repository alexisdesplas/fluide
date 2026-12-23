// Chrono d'intervalles de l'EMOM et du Tabata (E07-REQ-06, 07, 08, 18, 19, 29 ; AD-10).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 21, 18);
  Duration s(int seconds) => Duration(seconds: seconds);

  group('IntervalPlan', () {
    test('PWA defaults: EMOM 10 × 60 s, Tabata 8 × 20 s / 10 s; reps 5 and 10', () {
      final emom = IntervalPlan.of(ExerciseFormat.emom)!;
      expect((emom.rounds, emom.everySeconds, emom.totalSeconds, emom.defaultReps), (10, 60, 600, 5));
      final tabata = IntervalPlan.of(ExerciseFormat.tabata)!;
      expect((tabata.rounds, tabata.workSeconds, tabata.offSeconds, tabata.defaultReps), (8, 20, 10, 10));
    });

    test('settings copied from the Séance; missing or invalid ones take the default', () {
      final plan = IntervalPlan.of(ExerciseFormat.tabata, rounds: 10, workSeconds: 30, offSeconds: 0)!;
      expect((plan.rounds, plan.workSeconds, plan.offSeconds), (10, 30, 0));
      final bad = IntervalPlan.of(ExerciseFormat.emom, rounds: 0, everySeconds: -5)!;
      expect((bad.rounds, bad.everySeconds), (10, 60));
      expect(IntervalPlan.of(ExerciseFormat.series), isNull);
      expect(IntervalPlan.of(ExerciseFormat.amrap), isNull);
    });

    test('a Tabata ends at the end of its last effort: no last rest', () {
      expect(const IntervalPlan.tabata().totalSeconds, 8 * 20 + 7 * 10);
      expect(const IntervalPlan.tabata(rounds: 1).totalSeconds, 20);
      final end = t0.add(s(230));
      expect(const IntervalPlan.tabata().startOf(end), t0);
    });
  });

  group('intervalStateAt', () {
    test('E07-REQ-06.1 Tabata 20/10 read 47 s after launch: round 2, 3 s left before the rest, from the end time', () {
      const plan = IntervalPlan.tabata();
      final end = t0.add(s(plan.totalSeconds));
      final st = intervalStateAt(plan, end, t0.add(s(47)));
      expect(
        (st.round, st.phase, st.secondsLeft, st.roundsDone, st.isFinished),
        (2, IntervalPhase.effort, 3, 1, false),
      );
      final rest = intervalStateAt(plan, end, t0.add(s(57)));
      expect((rest.round, rest.phase, rest.secondsLeft, rest.roundsDone), (2, IntervalPhase.rest, 3, 2));
      expect(rest.phaseSeconds, 10);
    });

    test('a locked screen does not skew it: only the end time counts', () {
      const plan = IntervalPlan.tabata();
      final end = t0.add(s(plan.totalSeconds));
      final st = intervalStateAt(plan, end, t0.add(const Duration(seconds: 125, milliseconds: 400)));
      // 125,4 s : round 5 (120 → 140), effort, 14,6 s → 15 s.
      expect((st.round, st.phase, st.secondsLeft), (5, IntervalPhase.effort, 15));
    });

    test('E07-REQ-06.1 end time passed: the clock is finished, every round done', () {
      const plan = IntervalPlan.tabata();
      final end = t0.add(s(plan.totalSeconds));
      for (final now in [end, end.add(const Duration(hours: 2))]) {
        final st = intervalStateAt(plan, end, now);
        expect((st.isFinished, st.roundsDone, st.round, st.secondsLeft), (true, 8, 8, 0));
      }
    });

    test('a clock read before its start reads as the start', () {
      const plan = IntervalPlan.emom();
      final end = t0.add(s(600));
      final st = intervalStateAt(plan, end, t0.subtract(s(5)));
      expect((st.round, st.secondsLeft, st.roundsDone), (1, 60, 0));
    });

    test('EMOM: rounds done are the minutes elapsed', () {
      const plan = IntervalPlan.emom();
      final end = t0.add(s(600));
      expect(intervalStateAt(plan, end, t0).roundsDone, 0);
      final st = intervalStateAt(plan, end, t0.add(s(150)));
      expect((st.round, st.phase, st.secondsLeft, st.roundsDone), (3, IntervalPhase.effort, 30, 2));
      expect(intervalStateAt(plan, end, t0.add(s(599))).roundsDone, 9);
      expect(intervalStateAt(plan, end, t0.add(s(600))).roundsDone, 10);
    });

    test('E07-REQ-29.1 EMOM 60 s killed during round 4, reopened 50 s later: round 4 done, round 5 shown', () {
      const plan = IntervalPlan.emom();
      final end = t0.add(s(600));
      final killed = t0.add(s(200));
      expect(intervalStateAt(plan, end, killed).round, 4);
      final reopened = intervalStateAt(plan, end, killed.add(s(50)));
      expect((reopened.round, reopened.roundsDone, reopened.secondsLeft), (5, 4, 50));
    });

    test('E07-REQ-08.1 a Tabata round is done at the end of its effort', () {
      const plan = IntervalPlan.tabata();
      final end = t0.add(s(plan.totalSeconds));
      expect(intervalStateAt(plan, end, t0.add(const Duration(milliseconds: 19999))).roundsDone, 0);
      expect(intervalStateAt(plan, end, t0.add(s(20))).roundsDone, 1);
      expect(intervalStateAt(plan, end, t0.add(s(229))).roundsDone, 7);
    });
  });

  group('phaseEnds', () {
    test('E07-REQ-07.1 Tabata 8 × 20/10: a beep at each end of effort and of rest, and at the end', () {
      const plan = IntervalPlan.tabata();
      final end = t0.add(s(plan.totalSeconds));
      final ends = plan.phaseEnds(end);
      expect(ends, hasLength(15));
      expect(ends.take(3).map((e) => (e.at.difference(t0).inSeconds, e.round, e.next)), [
        (20, 1, IntervalPhase.rest),
        (30, 1, IntervalPhase.effort),
        (50, 2, IntervalPhase.rest),
      ]);
      expect((ends.last.at, ends.last.round, ends.last.isEnd), (end, 8, true));
      expect(ends.where((e) => e.isEnd), hasLength(1));
    });

    test('EMOM 10 × 60 s: a beep each minute, the last one is the end', () {
      const plan = IntervalPlan.emom();
      final end = t0.add(s(600));
      final ends = plan.phaseEnds(end);
      expect(ends.map((e) => e.at.difference(t0).inSeconds), [60, 120, 180, 240, 300, 360, 420, 480, 540, 600]);
      expect(ends.last.isEnd, isTrue);
      expect(ends.first.next, IntervalPhase.effort);
    });

    test('a Tabata without rest beeps once per round', () {
      const plan = IntervalPlan.tabata(rounds: 3, workSeconds: 30, offSeconds: 0);
      final end = t0.add(s(90));
      expect(plan.phaseEnds(end).map((e) => e.at.difference(t0).inSeconds), [30, 60, 90]);
    });
  });

  group('blocks of the home Tabata', () {
    const plan = IntervalPlan.tabata(rounds: 24, blockRounds: homeTabataBlockRounds);

    test('E07-REQ-35.3 24 rounds: 3 blocks of 8, 1:00 of rest between two, none after the last', () {
      expect((plan.blocks, plan.blockOf(8), plan.blockOf(9), plan.blockOf(24)), (3, 1, 2, 3));
      expect(plan.roundsOf(2), (9, 16));
      // 24 efforts de 20 s, 21 pauses de 10 s, 2 repos de bloc de 60 s.
      expect(plan.totalSeconds, 24 * 20 + 21 * 10 + 2 * 60);
      expect(IntervalPlan.of(ExerciseFormat.tabata, rounds: 24, blockRounds: 8)!.totalSeconds, plan.totalSeconds);
    });

    test('E07-REQ-35.3 rounds not a multiple of 8: the last block is shorter', () {
      const twelve = IntervalPlan.tabata(rounds: 12, blockRounds: homeTabataBlockRounds);
      expect((twelve.blocks, twelve.roundsOf(2)), (2, (9, 12)));
      expect(twelve.totalSeconds, 12 * 20 + 10 * 10 + 60);
    });

    test('E07-REQ-35.3 during the rest between two blocks: block 1 done, time left on the minute', () {
      final end = t0.add(s(plan.totalSeconds));
      // Le 8e effort finit à 7 × 30 + 20 = 230 s ; 18 s plus tard, il reste 42 s de la minute (maquette 11.9).
      final st = intervalStateAt(plan, end, t0.add(s(248)));
      expect(
        (st.round, st.phase, st.isBlockRest, st.secondsLeft, st.phaseSeconds, st.roundsDone, st.block, st.blocks),
        (8, IntervalPhase.rest, true, 42, 60, 8, 1, 3),
      );
      // Le bloc 2 commence après la minute : round 9, en effort.
      final next = intervalStateAt(plan, end, t0.add(s(290)));
      expect((next.round, next.phase, next.isBlockRest, next.block), (9, IntervalPhase.effort, false, 2));
      // Une pause ordinaire n'est pas un repos de bloc.
      final pause = intervalStateAt(plan, end, t0.add(s(25)));
      expect((pause.round, pause.phase, pause.isBlockRest, pause.secondsLeft), (1, IntervalPhase.rest, false, 5));
    });

    test('E07-REQ-35.3 the beeps: the end of the 8th effort opens the rest of the block', () {
      final end = t0.add(s(plan.totalSeconds));
      final ends = plan.phaseEnds(end);
      final blockRests = [for (final e in ends.where((e) => e.isBlockRest)) (e.round, e.at.difference(t0).inSeconds)];
      expect(blockRests, [(8, 230), (16, 230 + 60 + 7 * 30 + 20)]);
      final afterBlock = ends[ends.indexWhere((e) => e.isBlockRest) + 1];
      expect((afterBlock.next, afterBlock.at.difference(t0).inSeconds), (IntervalPhase.effort, 290));
      expect(ends.last.at, end);
    });

    test('without blocks, a Tabata reads as before', () {
      const plain = IntervalPlan.tabata(rounds: 24);
      expect((plain.hasBlocks, plain.blocks, plain.totalSeconds), (false, 1, 24 * 20 + 23 * 10));
      final st = intervalStateAt(plain, t0.add(s(plain.totalSeconds)), t0.add(s(235)));
      expect((st.round, st.phase, st.isBlockRest, st.block), (8, IntervalPhase.rest, false, 1));
    });
  });

  group('nextRoundReps', () {
    test('E07-REQ-19.1 every round at or above 10 reps: 11 next time', () {
      expect(nextRoundReps(List.filled(10, 10), 10, 10), 11);
      expect(nextRoundReps([10, 12, 11, 10, 10, 10, 10, 10, 10, 10], 10, 10), 11);
    });

    test('E07-REQ-18.1 one round under the target, or stopped before the end: same reps', () {
      expect(nextRoundReps([10, 10, 9, 10, 10, 10, 10, 10, 10, 10], 10, 10), 10);
      expect(nextRoundReps(List.filled(5, 12), 10, 10), 10);
      expect(nextRoundReps(const [], 10, 10), 10);
    });
  });
}
