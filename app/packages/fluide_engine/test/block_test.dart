// Position d'une semaine dans son bloc (E06, story 1). 2026 : le 5 octobre est un lundi, l'heure d'hiver commence le 25.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

/// Le [weeks]-ième lundi après le 5 octobre 2026.
DateTime monday(int weeks) => DateTime(2026, 10, 5 + weeks * 7);

void main() {
  final plain = [TrainingBlock(startWeek: monday(0))];

  test('E06-REQ-02.1, 03.1 set up on a Wednesday: week 1 until Sunday, week 2 on Monday', () {
    final blocks = [TrainingBlock(startWeek: DateTime(2026, 10, 7, 18))];
    final sunday = blockAt(blocks, DateTime(2026, 10, 11, 23, 59))!;
    expect((sunday.week, sunday.isDeload, sunday.start, sunday.monday), (1, false, monday(0), monday(0)));
    expect(sunday.sunday, DateTime(2026, 10, 11));
    expect(blockAt(blocks, DateTime(2026, 10, 12))!.week, 2);
  });

  test('E06-REQ-01.1, 09.1, 10.1 four weeks, a deload, then the next blocks without a gesture, across the clock '
      'change', () {
    final seen = [for (var w = 0; w < 12; w++) blockAt(plain, monday(w).add(const Duration(hours: 30)))!];
    expect([for (final p in seen) p.isDeload ? 'D' : '${p.week}'].join(), '1234D1234D12');
    expect((seen[2].deloadStart, seen[2].nextStart), (monday(4), monday(5)));
    expect((seen[4].weeksDone, seen[4].isDeloadAdvanced, seen[4].nextStart), (4, false, monday(5)));
    expect((seen[11].start, seen[11].deloadStart), (monday(10), monday(14)));
  });

  test('E06-REQ-76.7 a deload brought forward before E06-REQ-77 is kept: weeks 1 and 2 done, a new block the next '
      'Monday', () {
    final blocks = [TrainingBlock(startWeek: monday(0), deloadWeek: monday(2))];
    final deload = blockAt(blocks, monday(2))!;
    expect((deload.week, deload.weeksDone, deload.isDeload, deload.isDeloadAdvanced), (3, 2, true, true));
    expect(deload.nextStart, monday(3));
    expect((blockAt(blocks, monday(1))!.week, blockAt(blocks, monday(1))!.isDeload), (2, false));
    final next = blockAt(blocks, monday(3))!;
    expect((next.week, next.start, next.deloadStart, next.isDeloadAdvanced), (1, monday(3), monday(7), false));
    expect(blockAt(blocks, monday(7))!.isDeload, isTrue);
  });

  test('a deload in the first week is a deload', () {
    final p = blockAt([TrainingBlock(startWeek: monday(0), deloadWeek: monday(0))], monday(0))!;
    expect((p.isDeload, p.weeksDone, p.nextStart), (true, 0, monday(1)));
  });

  test('the last block started counts, whatever their order; one that starts later does not', () {
    final blocks = [
      TrainingBlock(startWeek: monday(9)),
      TrainingBlock(startWeek: monday(5), deloadWeek: monday(6)),
      TrainingBlock(startWeek: monday(0)),
    ];
    expect(blockAt(blocks, monday(4))!.isDeload, isTrue);
    expect(blockAt(blocks, monday(6))!.isDeload, isTrue);
    // Le bloc calculé du lundi 7 serait coupé par celui du lundi 9 avant son deload : ses semaines sont hors bloc (W4).
    expect((blockAt(blocks, monday(7)), blockAt(blocks, monday(8))), (null, null));
    expect(blockAt(blocks, monday(9))!.start, monday(9));
  });

  group('E06-REQ-71 blocks taken over from the PWA', () {
    final pwa = TrainingBlock(startWeek: DateTime(2026, 10, 26), deloadWeek: DateTime(2026, 12, 7));
    final current = TrainingBlock(startWeek: DateTime(2026, 12, 21));

    test('E06-REQ-71.1, 71.3 the block of Oct 26 has 6 training weeks, then its deload on Dec 7', () {
      final deload = blockAt([pwa, current], DateTime(2026, 12, 9))!;
      expect((deload.isDeload, deload.start, deload.week, deload.weeksDone), (true, DateTime(2026, 10, 26), 7, 6));
      expect((deload.trainingWeeks, deload.isDeloadAdvanced), (6, false));
      expect(blockAt([pwa, current], DateTime(2026, 12, 5))!.week, 6);
    });

    test('E06-REQ-71.4, 71.5 the week of Dec 14 is outside any block; the block of Dec 21 is untouched', () {
      expect(blockAt([pwa, current], DateTime(2026, 12, 16)), isNull);
      final now = blockAt([pwa, current], DateTime(2026, 12, 23))!;
      expect(
        (now.start, now.week, now.trainingWeeks, now.deloadStart),
        (DateTime(2026, 12, 21), 1, 4, DateTime(2027, 1, 18)),
      );
    });

    test('alone, the PWA block is followed by computed blocks of 4 weeks', () {
      final next = blockAt([pwa], DateTime(2026, 12, 16))!;
      expect((next.start, next.week, next.trainingWeeks), (DateTime(2026, 12, 14), 1, 4));
    });

    test('a recorded block covers its own weeks, from its start to its deload, not the computed ones', () {
      expect(
        [
          for (final d in [25, 26]) pwa.covers(DateTime(2026, 10, d)),
        ],
        [false, true],
      );
      expect(
        [
          for (final d in [13, 14]) pwa.covers(DateTime(2026, 12, d)),
        ],
        [true, false],
      );
      expect([current.covers(DateTime(2027, 1, 24)), current.covers(DateTime(2027, 1, 25))], [true, false]);
    });
  });

  group('E06-REQ-76 the block moves on only with weeks done', () {
    /// Les lignes après [settleBlocks] à la date [day] : une ligne rendue remplace celle du même lundi.
    List<TrainingBlock> settle(List<TrainingBlock> rows, DateTime day, Set<int> done) {
      final out = {for (final b in rows) weekStart(b.startWeek): b};
      for (final b in settleBlocks(rows, day: day, doneWeeks: {for (final w in done) monday(w)})) {
        out[weekStart(b.startWeek)] = b;
      }
      return out.values.toList();
    }

    /// Ce que Today montre chaque semaine de 0 à [weeks] − 1, l'app ouverte le mercredi de chaque semaine : « 1 » à
    /// « 4 », ou « D » pour le deload.
    String weekly(int weeks, Set<int> done, {List<TrainingBlock>? from}) {
      var rows = from ?? plain;
      final out = StringBuffer();
      for (var w = 0; w < weeks; w++) {
        final wednesday = monday(w).add(const Duration(days: 2, hours: 18));
        rows = settle(rows, wednesday, done);
        final p = blockAt(rows, wednesday)!;
        out.write(p.isDeload ? 'D' : '${p.week}');
      }
      return out.toString();
    }

    test('E06-REQ-76.1 weeks 1 and 2 done: week 3 the next Monday', () {
      expect(weekly(3, {0, 1}), '123');
    });

    test('E06-REQ-76.2 a week without a workout (a gap of 1 week): week 1 the next Monday', () {
      expect(weekly(3, {0}), '121');
    });

    test('E06-REQ-76.2 two weeks without a workout after week 1 (a gap of 2): still week 1, never week 3', () {
      expect(weekly(5, {0, 3}), '12112');
    });

    test('E06-REQ-76.2 week 3 with 1 workout out of 3 (a partial week): week 1 the next Monday', () {
      // Le moteur reçoit les semaines faites : une semaine partielle n'y est pas, comme une semaine sans séance. Le test
      // du dépôt compte les séances (block_repository_test).
      expect(weekly(4, {0, 1}), '1231');
    });

    test('E06-REQ-76.3 four weeks done in a row: the deload on the fifth, written as soon as it begins', () {
      expect(weekly(5, {0, 1, 2, 3}), '1234D');
      final rows = settle(plain, monday(4), {0, 1, 2, 3});
      final deload = blockAt(rows, monday(4))!;
      expect(
        (deload.start, deload.deloadStart, deload.weeksDone, deload.isDeloadAdvanced),
        (monday(0), monday(4), 4, false),
      );
      expect(rows.single.deloadWeek, monday(4), reason: 'le bloc est acquis dès son deload');
    });

    test('E06-REQ-76.3 a missed week in the middle: the deload comes after 4 weeks done in a row', () {
      expect(weekly(11, {0, 1, 3, 4, 5, 6, 8, 9, 10}), '1231234D123');
    });

    test('E06-REQ-76.4 a deload without a workout: the next block in week 1, then on as usual', () {
      expect(weekly(8, {0, 1, 2, 3, 5, 6}), '1234D123');
    });

    test('E06-REQ-76.5 during the week, the week of the block follows the weeks finished before it', () {
      // Mercredi de la semaine 3 : une seule séance faite, la semaine 3 reste la semaine 3 jusqu'à dimanche.
      final rows = settle(plain, monday(2).add(const Duration(days: 2)), {0, 1});
      expect(blockAt(rows, monday(2).add(const Duration(days: 6, hours: 23)))!.week, 3);
      expect(blockAt(settle(rows, monday(3), {0, 1}), monday(3))!.week, 1);
    });

    test('a finished week with a workout still running is not judged yet: nothing written from it', () {
      // Semaines 1 à 3 faites, la dernière séance de la semaine 4 commencée dimanche soir, pas finie lundi.
      expect(
        settleBlocks(plain, day: monday(4), doneWeeks: {monday(0), monday(1), monday(2)}, openWeeks: {monday(3)}),
        isEmpty,
      );
      final rows = settle(plain, monday(4), {0, 1, 2, 3});
      expect(blockAt(rows, monday(4))!.isDeload, isTrue, reason: 'finie, la semaine 4 amène le deload');
      // Une séance du deload encore en cours le lundi d'après : le deload s'écrit, le bloc suivant attend sa fin.
      final pending = settleBlocks(
        plain,
        day: monday(5),
        doneWeeks: {
          for (final w in [0, 1, 2, 3]) monday(w),
        },
        openWeeks: {monday(4)},
      );
      expect([for (final b in pending) (b.startWeek, b.deloadWeek)], [(monday(0), monday(4))]);
    });

    test('opening the app once after weeks away gives the same rows as opening it every week', () {
      const done = {0, 1, 3, 4, 5, 6, 8, 10, 11};
      var weekly = plain;
      for (var w = 0; w <= 12; w++) {
        weekly = settle(weekly, monday(w), done);
      }
      final once = settle(plain, monday(12), done);
      String keyOf(List<TrainingBlock> rows) =>
          ([for (final b in rows) '${b.startWeek}-${b.deloadWeek}']..sort()).join(' ');
      expect(keyOf(once), keyOf(weekly));
    });

    test('E06-REQ-76.6 an interrupted block has no deload and is followed by a new start', () {
      final rows = settle(plain, monday(3), {0, 1});
      expect([for (final b in rows) (b.startWeek, b.deloadWeek)], [(monday(0), null), (monday(3), null)]);
      expect([blockAt(rows, monday(1))!.week, blockAt(rows, monday(2))!.week], [2, 3]);
      expect([blockAt(rows, monday(2))!.isDeload, blockAt(rows, monday(2))!.start], [false, monday(0)]);
    });

    test('E06-REQ-76.8 an acquired block stays acquired: a week undone later changes nothing', () {
      final rows = settle(plain, monday(4), {0, 1, 2, 3});
      expect(settleBlocks(rows, day: monday(4), doneWeeks: {monday(0), monday(2)}), isEmpty);
      final after = settle(rows, monday(5), {0, 2});
      expect(blockAt(after, monday(4))!.isDeload, isTrue);
      expect((blockAt(after, monday(5))!.start, blockAt(after, monday(5))!.week), (monday(5), 1));
    });

    test('E06-REQ-76.8 a week of the current block undone: it is read again from its start', () {
      final rows = settle(plain, monday(2), {0, 1});
      expect(blockAt(rows, monday(2))!.week, 3);
      final corrected = settle(rows, monday(2), {0});
      expect((blockAt(corrected, monday(2))!.start, blockAt(corrected, monday(2))!.week), (monday(2), 1));
    });

    test('E06-REQ-76.7 switching over: PWA blocks and deloads brought forward kept, the current block read again', () {
      final pwa = TrainingBlock(startWeek: DateTime(2026, 10, 26), deloadWeek: DateTime(2026, 12, 7));
      final advanced = TrainingBlock(startWeek: DateTime(2026, 12, 14), deloadWeek: DateTime(2026, 12, 14));
      final current = TrainingBlock(startWeek: DateTime(2026, 12, 21));
      // Le 6 janvier 2027, semaine 3 au calendrier ; la semaine du 28 décembre n'est pas faite.
      final rows = settleBlocks(
        [pwa, advanced, current],
        day: DateTime(2027, 1, 6),
        doneWeeks: {DateTime(2026, 12, 21)},
      );
      expect([for (final b in rows) (b.startWeek, b.deloadWeek)], [(DateTime(2027, 1, 4), null)]);
      expect(earnedBlockFrom([pwa, advanced, current], DateTime(2027, 1, 6)), DateTime(2026, 12, 21));
    });

    test('a recorded block still running, or in its deload, is not read again', () {
      final pwa = TrainingBlock(startWeek: DateTime(2026, 10, 26), deloadWeek: DateTime(2026, 12, 7));
      expect(earnedBlockFrom([pwa], DateTime(2026, 12, 9)), isNull);
      expect(earnedBlockFrom([pwa], DateTime(2026, 11, 18)), isNull);
      expect(settleBlocks([pwa], day: DateTime(2026, 11, 18), doneWeeks: const {}), isEmpty);
      // Après son deload, un bloc part le lundi d'après, et se mérite.
      expect(earnedBlockFrom([pwa], DateTime(2026, 12, 23)), DateTime(2026, 12, 14));
    });

    test('before any block, or with a block that starts later (the clock went back): nothing to write', () {
      expect(settleBlocks(const [], day: monday(3), doneWeeks: const {}), isEmpty);
      expect(settleBlocks(plain, day: monday(-1), doneWeeks: const {}), isEmpty);
      expect(earnedBlockFrom(plain, monday(-1)), isNull);
    });
  });

  test('before any block: none', () {
    expect(blockAt(const [], monday(0)), isNull);
    expect(blockAt(plain, monday(-1)), isNull);
  });
}
