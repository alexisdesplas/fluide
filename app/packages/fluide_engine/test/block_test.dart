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

  test('E06-REQ-30.1 deload brought forward to week 3: weeks 1 and 2 done, a new block the next Monday', () {
    final blocks = [TrainingBlock(startWeek: monday(0), deloadWeek: monday(2))];
    final deload = blockAt(blocks, monday(2))!;
    expect((deload.week, deload.weeksDone, deload.isDeload, deload.isDeloadAdvanced), (3, 2, true, true));
    expect((deload.nextStart, deload.nextStartIfAdvanced), (monday(3), monday(3)));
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

  test('before any block: none', () {
    expect(blockAt(const [], monday(0)), isNull);
    expect(blockAt(plain, monday(-1)), isNull);
  });
}
