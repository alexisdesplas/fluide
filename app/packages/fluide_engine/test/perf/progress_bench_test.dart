// Banc de mesure du moteur (O6.2) : tout le calcul de Progress sur 2 ans générés, en moins de 50 ms sur Mac, médiane de
// 5 passes après une passe de chauffe. Tagué `perf` : `dart test -x perf` l'écarte.
@Tags(['perf'])
library;

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

import '../support/two_year_history.dart';

/// Budget du moteur sur Mac ; l'iPhone a 300 ms pour tout Progress, base comprise.
const _budget = Duration(milliseconds: 50);

void main() {
  final today = DateTime(2026, 12, 23, 20);
  final sessions = twoYearHistory(today);
  final targets = {for (final m in Muscle.tracked) m: 12};
  final blocks = [TrainingBlock(startWeek: weekStart(sessions.first.startedAt))];

  /// Ce que Progress calcule : chaque exercice, sa tendance et ses barres, et chaque semaine face à ses cibles.
  int progress() {
    final programs = programBoundaries([for (final s in sessions) (startedAt: s.startedAt, programId: null)]);
    final block = blockAt(blocks, today);
    var weeks = 0;
    for (final sets in liftSetsOf(sessions).values) {
      final lift = liftProgress(sets, day: today, block: block);
      if (lift == null) continue;
      liftBars(lift, day: today, blocks: blocks, programStarts: programs);
      (lift.trend, lift.delta, lift.periodState, lift.blockTrend);
      weeks += lift.weeks.length;
    }
    // Chaque semaine face à ses cibles, ses séries rangées par semaine d'abord, comme `readWeeksProgress` : bien plus
    // que Progress, dont les semaines passées lisent leur mesure.
    final byWeek = <DateTime, List<VolumeItem>>{};
    for (final s in sessions) {
      final items = byWeek.putIfAbsent(weekStart(s.startedAt), () => []);
      for (final e in s.entries) {
        items.add(VolumeItem(muscle: e.exercise.muscle, format: e.format, sets: e.sets.length, at: s.startedAt));
      }
    }
    for (final MapEntry(key: monday, value: items) in byWeek.entries) {
      final goal = fluideGoalSets(muscleGaps(targets: targets, done: weeklyVolume(items, monday)));
      goalPercentOf(goal.done, goal.target);
      isPerfectWeek(fluideGoalSets(muscleGaps(targets: targets, done: guardedWeeklyVolume(items, monday))));
    }
    // La régularité sur tout l'historique (E06, story 6) : chaque semaine du calendrier, la série et la meilleure.
    final calendar = weekRecords(
      sessions: [for (final s in sessions) s.startedAt],
      day: today,
      plannedSessions: {for (final monday in byWeek.keys) monday: 3},
      deloadWeeks: {
        for (final monday in byWeek.keys)
          if (blockAt(blocks, monday)?.isDeload ?? false) monday,
      },
    );
    currentStreak(calendar);
    longestStreak(calendar);
    // Les semaines de chaque muscle sur tout l'historique (E06, story 9).
    muscleWeeks(
      [for (final items in byWeek.values) ...items],
      day: today,
      deloadWeeks: {
        for (final w in calendar)
          if (w.isDeload) w.monday,
      },
    );
    blockNumber(blocks, firstWeek: calendar.first.monday, day: today);
    return weeks;
  }

  test('the generator: 2 years, 3 workouts a week, about 6 500 sets', () {
    final sets = sessions.fold(0, (n, s) => n + s.entries.fold(0, (m, e) => m + e.sets.length));
    expect(sessions.length, inInclusiveRange(305, 312));
    expect(sets, inInclusiveRange(6000, 8000));
    expect({for (final s in sessions) s.program}, {0, 1, 2});
    expect(sessions.where((s) => s.isDeload), isNotEmpty);
  });

  test('O6.2 every lift and every week of Progress in less than 50 ms (median of 5)', () {
    expect(progress(), greaterThan(100));
    final runs = <Duration>[];
    for (var i = 0; i < 5; i++) {
      final watch = Stopwatch()..start();
      progress();
      runs.add(watch.elapsed);
    }
    runs.sort();
    final median = runs[2];
    // ignore: avoid_print
    print('Moteur de Progress, 2 ans : médiane ${median.inMicroseconds / 1000} ms ($runs)');
    expect(median, lessThan(_budget));
  });
}
