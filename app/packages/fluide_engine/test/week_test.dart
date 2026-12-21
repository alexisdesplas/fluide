// Horloge de semaine (AD-5) : du lundi 00:00 au dimanche 23:59, heure locale.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  test('a Monday at midnight starts its own week', () {
    expect(weekStart(DateTime(2026, 12, 21)), DateTime(2026, 12, 21));
  });

  test('every day up to Sunday 23:59 belongs to the week of the Monday before', () {
    expect(weekStart(DateTime(2026, 12, 23, 12)), DateTime(2026, 12, 21));
    expect(weekStart(DateTime(2026, 12, 27, 23, 59, 59)), DateTime(2026, 12, 21));
    expect(weekStart(DateTime(2026, 12, 28, 0, 0, 1)), DateTime(2026, 12, 28));
  });

  test('across a month and a year', () {
    expect(weekStart(DateTime(2027, 1, 1, 9)), DateTime(2026, 12, 28));
  });

  test('a daylight saving change does not shift the Monday', () {
    // Changements d'heure européens : 29 mars et 25 octobre 2026, des dimanches.
    expect(weekStart(DateTime(2026, 3, 29, 23)), DateTime(2026, 3, 23));
    expect(weekStart(DateTime(2026, 3, 30, 0, 30)), DateTime(2026, 3, 30));
    expect(weekStart(DateTime(2026, 10, 25, 23)), DateTime(2026, 10, 19));
    expect(weekStart(DateTime(2026, 10, 26, 0, 30)), DateTime(2026, 10, 26));
  });

  test('a UTC instant is read in local time', () {
    final local = DateTime(2026, 12, 27, 23, 58);
    expect(weekStart(local.toUtc()), weekStart(local));
  });

  test('isSameWeek: Sunday 23:58 and Monday 00:01 are two weeks; Monday and Sunday one', () {
    expect(isSameWeek(DateTime(2026, 12, 27, 23, 58), DateTime(2026, 12, 28, 0, 1)), isFalse);
    expect(isSameWeek(DateTime(2026, 12, 21), DateTime(2026, 12, 27, 23, 59)), isTrue);
  });
}
