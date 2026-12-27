// Badges (E06, story 12 : E06-REQ-61 à 63, 65, 66) : 9 familles, 6 niveaux aux seuils W5, depuis la mise en service, avec
// les garde-fous de W2. Les lundis : 21 et 28 décembre 2026, puis 4, 11, 18, 25 janvier 2027.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

/// Le lundi qui suit de [n] semaines celui du 21 décembre 2026, la mise en service.
DateTime monday(int n) => DateTime(2026, 12, 21 + 7 * n);
final since = monday(0);

/// Une semaine faite (3 séances sur 3), sauf [done] ; la dernière de la liste est la semaine en cours si [isCurrent].
WeekRecord week(
  int n, {
  bool done = true,
  bool isCurrent = false,
  bool isPerfect = false,
  bool? weakSpot,
  Set<MuscleGroup>? physique,
}) => WeekRecord(
  monday: monday(n),
  sessions: [for (var i = 0; i < (done ? 3 : 1); i++) DateTime(2026, 12, 21 + 7 * n + i, 18)],
  plannedSessions: 3,
  isCurrent: isCurrent,
  isPerfect: isPerfect,
  weakSpotReached: weakSpot,
  physiqueInBand: physique,
);

BadgeLevel levelOf(BadgeFamily family, BadgeInputs inputs) => badgeLevels(inputs).firstWhere((l) => l.family == family);

BadgeSession session(
  DateTime at, {
  PlaceKind place = PlaceKind.gym,
  bool hasSets = true,
  Set<ExerciseFormat>? formats,
}) => (at: at, place: place, hasSets: hasSets, formats: formats ?? const {});

LiftSet lift(
  DateTime at,
  double kg,
  int reps, {
  String exerciseId = 'bench',
  double? rpe,
  bool isDeload = false,
  Equipment equipment = Equipment.barbell,
}) => LiftSet(
  performedAt: at,
  set: DoneSet(weightKg: kg, reps: reps, rpe: rpe),
  exerciseId: exerciseId,
  equipment: equipment,
  isDeload: isDeload,
  sessionId: '$exerciseId-${at.toIso8601String()}',
);

void main() {
  group('E06-REQ-61, 62 families and levels', () {
    test('61.1 nine families, in the order of the collection, none earned on the first day (63.1, 63.2)', () {
      final levels = badgeLevels(BadgeInputs(since: since, weeks: [week(0, done: false, isCurrent: true)]));
      expect([for (final l in levels) l.family], BadgeFamily.values);
      expect([for (final l in levels) l.level], everyElement(0));
      expect([for (final l in levels) l.value], everyElement(0));
      expect(levelOf(BadgeFamily.workouts, BadgeInputs(since: since)).next, 5);
    });

    test('62.1 every W5 threshold: the level is reached at the threshold, not one before', () {
      for (final MapEntry(key: family, value: thresholds) in badgeThresholds.entries) {
        for (final (i, t) in thresholds.indexed) {
          expect(badgeLevelOf(t, thresholds), i + 1, reason: '${family.name} at $t');
          expect(badgeLevelOf(t - 1, thresholds), i, reason: '${family.name} at ${t - 1}');
        }
      }
      expect(badgeThresholds[BadgeFamily.workouts], [5, 15, 40, 100, 200, 365]);
      expect(badgeThresholds[BadgeFamily.records], [5, 12, 25, 45, 70, 100]);
      expect(badgeThresholds[BadgeFamily.variety], [3, 4, 5, 6, 8, 10]);
      expect(badgeThresholds[BadgeFamily.perfectWeeks], [1, 3, 6, 12, 24, 48]);
      expect(badgeThresholds[BadgeFamily.streak], [2, 4, 8, 12, 26, 52]);
      expect(badgeThresholds[BadgeFamily.weakSpots], [2, 4, 8, 12, 20, 30]);
      expect(badgeThresholds[BadgeFamily.blocks], [1, 2, 4, 6, 9, 12]);
      expect(badgeThresholds[BadgeFamily.maintain], [1, 2, 3, 4, 6, 8]);
    });

    test('62.1 workouts: 4 sessions not yet, the 5th gives Rookie, 3 to go is "3 of 5"', () {
      List<BadgeSession> n(int count) => [for (var i = 0; i < count; i++) session(DateTime(2026, 12, 21 + i, 18))];
      expect(levelOf(BadgeFamily.workouts, BadgeInputs(since: since, sessions: n(4))).level, 0);
      final three = levelOf(BadgeFamily.workouts, BadgeInputs(since: since, sessions: n(3)));
      expect((three.value, three.next, three.toGo), (3, 5, 2));
      final five = levelOf(BadgeFamily.workouts, BadgeInputs(since: since, sessions: n(5)));
      expect((five.level, five.value, five.next), (1, 5, 15));
    });

    test('62.2 the highest value reached: a streak of 4, broken, then 1, keeps Regular (D11)', () {
      final weeks = [
        week(0),
        week(1),
        week(2),
        week(3),
        week(4, done: false),
        week(5),
        week(6, isCurrent: true, done: false),
      ];
      final streak = levelOf(BadgeFamily.streak, BadgeInputs(since: since, weeks: weeks));
      expect((streak.level, streak.value, streak.next), (2, 4, 8));
      expect(currentStreak(weeks), 1, reason: 'la série affichée repart, le niveau reste');
    });

    test('a streak counts this week once it is done; a week not done does not', () {
      final done = levelOf(BadgeFamily.streak, BadgeInputs(since: since, weeks: [week(0), week(1, isCurrent: true)]));
      expect(done.value, 2);
      final notYet = levelOf(
        BadgeFamily.streak,
        BadgeInputs(since: since, weeks: [week(0), week(1, isCurrent: true, done: false)]),
      );
      expect(notYet.value, 1);
    });

    test('61.2 perfect weeks and weak spots count finished weeks only', () {
      final weeks = [
        week(0, isPerfect: true, weakSpot: true),
        week(1, isPerfect: false, weakSpot: true),
        week(2, isPerfect: true, weakSpot: true, isCurrent: true),
      ];
      final inputs = BadgeInputs(since: since, weeks: weeks);
      expect(levelOf(BadgeFamily.perfectWeeks, inputs).value, 1);
      expect(levelOf(BadgeFamily.perfectWeeks, inputs).level, 1);
      expect(levelOf(BadgeFamily.weakSpots, inputs).value, 2);
      expect(levelOf(BadgeFamily.weakSpots, inputs).level, 1);
    });

    test('61.2 physique: one group held 2 weeks gives level 1; three groups held 4 weeks give level 4', () {
      final one = levelOf(
        BadgeFamily.physique,
        BadgeInputs(
          since: since,
          weeks: [
            week(0, physique: {MuscleGroup.back}),
            week(1, physique: {MuscleGroup.back, MuscleGroup.arms}),
            week(2, isCurrent: true, physique: {MuscleGroup.back, MuscleGroup.arms}),
          ],
        ),
      );
      expect((one.level, one.value, one.next, one.nextGroups), (1, 1, 2, 2));
      const all = {MuscleGroup.back, MuscleGroup.arms, MuscleGroup.legs};
      final four = levelOf(
        BadgeFamily.physique,
        BadgeInputs(
          since: since,
          weeks: [
            week(0, physique: all),
            week(1, physique: all),
            week(2, physique: all),
            week(3, physique: all),
          ],
        ),
      );
      expect((four.level, four.value, four.next, four.nextGroups), (4, 4, 12, 3));
    });

    test('physique: a week without a measure, or groups taking turns, do not make a run', () {
      final level = levelOf(
        BadgeFamily.physique,
        BadgeInputs(
          since: since,
          weeks: [
            week(0, physique: {MuscleGroup.back}),
            week(1),
            week(2, physique: {MuscleGroup.back}),
            week(3, physique: {MuscleGroup.arms}),
          ],
        ),
      );
      expect(level.level, 0);
    });

    test('61.2 variety: gym × sets, gym × Tabata, home × Tabata give 3, level 1', () {
      final variety = levelOf(
        BadgeFamily.variety,
        BadgeInputs(
          since: since,
          sessions: [
            session(DateTime(2026, 12, 21, 18), formats: {ExerciseFormat.tabata}),
            session(
              DateTime(2026, 12, 23, 18),
              place: PlaceKind.home,
              hasSets: false,
              formats: {ExerciseFormat.tabata},
            ),
            session(DateTime(2026, 12, 24, 18)),
          ],
        ),
      );
      expect((variety.value, variety.level), (3, 1));
    });

    test('61.2 blocks count a done deload that ended; maintain counts the held ones only', () {
      final weeks = [week(0), week(1), week(2, done: false), week(3), week(4, isCurrent: true)];
      final blocks = <BadgeBlock>[
        (deloadWeek: monday(1), isMaintainHeld: true),
        (deloadWeek: monday(2), isMaintainHeld: null),
        (deloadWeek: monday(3), isMaintainHeld: false),
        (deloadWeek: monday(4), isMaintainHeld: true),
      ];
      final inputs = BadgeInputs(since: since, weeks: weeks, blocks: blocks);
      expect(
        levelOf(BadgeFamily.blocks, inputs).value,
        2,
        reason: 'deload du 28/12 et du 11/01 faits ; celui en cours pas fini',
      );
      expect(levelOf(BadgeFamily.maintain, inputs).value, 1);
    });

    test('records: the count given, with its levels', () {
      final records = levelOf(BadgeFamily.records, BadgeInputs(since: since, recordSessions: 7));
      expect((records.level, records.value, records.next, records.toGo), (1, 7, 12, 5));
    });

    test('level 6: no next level', () {
      final legend = levelOf(BadgeFamily.records, BadgeInputs(since: since, recordSessions: 120));
      expect((legend.level, legend.next, legend.toGo), (6, null, 0));
    });
  });

  group('E06-REQ-66 counting from the start date', () {
    test('66.2 sessions and weeks before the Monday of the start are ignored; those of that Monday count', () {
      final inputs = BadgeInputs(
        since: DateTime(2026, 12, 23, 9),
        weeks: [
          WeekRecord(
            monday: DateTime(2026, 12, 7),
            sessions: [DateTime(2026, 12, 8)],
            plannedSessions: 1,
            isPerfect: true,
          ),
          WeekRecord(
            monday: DateTime(2026, 12, 14),
            sessions: [DateTime(2026, 12, 15)],
            plannedSessions: 1,
            isPerfect: true,
          ),
          week(0),
          week(1, isCurrent: true, done: false),
        ],
        sessions: [
          session(DateTime(2026, 12, 20, 18)),
          session(DateTime(2026, 12, 21, 0, 30)),
          session(DateTime(2026, 12, 22, 18), place: PlaceKind.home),
        ],
      );
      expect(levelOf(BadgeFamily.workouts, inputs).value, 2);
      expect(levelOf(BadgeFamily.perfectWeeks, inputs).value, 0);
      expect(levelOf(BadgeFamily.streak, inputs).value, 1, reason: 'les semaines du 7 et du 14 sont avant');
      expect(levelOf(BadgeFamily.variety, inputs).value, 2);
    });
  });

  group('E06-REQ-65 guard rails', () {
    test('65.3 a record beaten only at RPE 10 is not counted; another set of the same session that beats it is', () {
      final first = DateTime(2026, 12, 21, 18), second = DateTime(2026, 12, 23, 18), third = DateTime(2026, 12, 25, 18);
      expect(recordSessionCount([lift(first, 80, 10), lift(second, 85, 8, rpe: 10)], since: since), 0);
      expect(
        recordSessionCount([
          lift(first, 80, 10),
          lift(second, 85, 8, rpe: 10),
          lift(second, 82.5, 10, rpe: 9),
        ], since: since),
        1,
      );
      // Le record à RPE 10 reste celui à battre : 82,5 × 10 ensuite ne le bat pas.
      expect(
        recordSessionCount([lift(first, 80, 10), lift(second, 85, 10, rpe: 10), lift(third, 82.5, 10)], since: since),
        0,
      );
    });

    test('records are judged against the whole history but counted from the start date, once per lift and session', () {
      final pwa = DateTime(2026, 12, 1, 18), before = DateTime(2026, 12, 15, 18), after = DateTime(2026, 12, 22, 18);
      expect(recordSessionCount([lift(pwa, 80, 10), lift(before, 82.5, 10), lift(after, 82.5, 9)], since: since), 0);
      expect(
        recordSessionCount([
          lift(pwa, 80, 10),
          lift(after, 85, 10),
          lift(pwa, 60, 10, exerciseId: 'row'),
          lift(after, 65, 10, exerciseId: 'row'),
        ], since: since),
        2,
        reason: 'best set et heaviest du même exercice : une fois ; deux exercices : deux',
      );
    });

    test('65.1, 65.2 sets past the target or past 10 sets of a muscle in one workout make no counter go up', () {
      final monday = DateTime(2026, 12, 21);
      // 12 séries d'épaules dans une séance, cible 10 : le volume gardé s'arrête à 10 séries.
      final items = [
        VolumeItem(muscle: Muscle.shoulders, format: ExerciseFormat.series, sets: 12, at: DateTime(2026, 12, 21, 18)),
      ];
      final guarded = muscleGaps(targets: {Muscle.shoulders: 12}, done: guardedWeeklyVolume(items, monday));
      expect(guarded.single.done, 10);
      expect(weakSpotReached(guarded, {Muscle.shoulders: MuscleStatus.weakPoint}), isFalse);
      expect(isPerfectWeek(fluideGoalSets(guarded)), isFalse);
      // Au-delà de la cible : 18 séries sur 9 font la même chose que 9 sur 9.
      final over = muscleGaps(targets: {Muscle.shoulders: 9}, done: {Muscle.shoulders: 18});
      final at = muscleGaps(targets: {Muscle.shoulders: 9}, done: {Muscle.shoulders: 9});
      expect(fluideGoalSets(over), fluideGoalSets(at));
      expect(weakSpotReached(over, {Muscle.shoulders: MuscleStatus.weakPoint}), isTrue);
      // Workouts, Streak, Variety : seules les séances comptent, quel que soit leur nombre de séries.
      final one = badgeLevels(BadgeInputs(since: since, sessions: [session(DateTime(2026, 12, 21, 18))]));
      expect([for (final l in one) l.value], [0, 0, 1, 0, 0, 0, 0, 0, 1]);
    });

    test('43.7 a weak point at 90 % of its target is reached; at 89 % it is not; a progress muscle never counts', () {
      MuscleGap gap(Muscle m, int done, int target) => MuscleGap(muscle: m, target: target, done: done);
      final statuses = {Muscle.shoulders: MuscleStatus.weakPoint, Muscle.chest: MuscleStatus.progress};
      expect(weakSpotReached([gap(Muscle.shoulders, 9, 10)], statuses), isTrue);
      expect(weakSpotReached([gap(Muscle.shoulders, 16, 18)], statuses), isFalse, reason: '16/18 = 88,9 %');
      expect(weakSpotReached([gap(Muscle.chest, 10, 10)], statuses), isFalse);
    });
  });

  group('E06-REQ-43.8, 43.16, 43.17 maintain held', () {
    final start = DateTime(2026, 12, 21), deload = DateTime(2027, 1, 18);
    DateTime w(int n) => DateTime(2026, 12, 22 + 7 * n, 18);

    test('a supinated row holding through the block: held', () {
      expect(
        isMaintainHeld(
          {
            'row': [lift(w(0), 60, 10, exerciseId: 'row'), lift(w(3), 60, 10, exerciseId: 'row')],
          },
          start: start,
          deloadWeek: deload,
        ),
        isTrue,
      );
    });

    test('a lift going down: not held; the deload week and the weeks after are not read', () {
      expect(
        isMaintainHeld(
          {
            'row': [lift(w(0), 60, 10, exerciseId: 'row'), lift(w(3), 50, 10, exerciseId: 'row')],
          },
          start: start,
          deloadWeek: deload,
        ),
        isFalse,
      );
      expect(
        isMaintainHeld(
          {
            'row': [
              lift(w(0), 60, 10, exerciseId: 'row'),
              lift(w(3), 60, 10, exerciseId: 'row'),
              lift(w(4), 30, 10, exerciseId: 'row', isDeload: true),
              lift(w(5), 30, 10, exerciseId: 'row'),
            ],
          },
          start: start,
          deloadWeek: deload,
        ),
        isTrue,
      );
    });

    test('no lift measured twice in the block: null, the block does not count', () {
      expect(
        isMaintainHeld(
          {
            'row': [lift(w(0), 60, 10, exerciseId: 'row')],
          },
          start: start,
          deloadWeek: deload,
        ),
        isNull,
      );
      expect(isMaintainHeld({}, start: start, deloadWeek: deload), isNull);
    });
  });

  test('physiqueInBand: groups within their target; null without a ratio to compute', () {
    expect(
      physiqueInBand([
        const GroupRatio(
          group: MuscleGroup.back,
          state: PhysiqueState.ratio,
          ratio: 0.85,
          target: 0.85,
          band: RatioBand.within,
        ),
        const GroupRatio(
          group: MuscleGroup.arms,
          state: PhysiqueState.ratio,
          ratio: 0.3,
          target: 0.45,
          band: RatioBand.below,
        ),
        const GroupRatio(group: MuscleGroup.legs, state: PhysiqueState.noGroup, target: 1),
      ]),
      {MuscleGroup.back},
    );
    expect(
      physiqueInBand([const GroupRatio(group: MuscleGroup.back, state: PhysiqueState.noChest, target: 1)]),
      isNull,
    );
  });
}
