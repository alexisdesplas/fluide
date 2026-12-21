// Repos ancré sur son heure de fin (AD-10, E02-REQ-10.2, 12.1).

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 21, 18);

  group('remainingSeconds', () {
    test('counts down from the end time, rounded up', () {
      final end = t0.add(const Duration(seconds: 90));
      expect(remainingSeconds(end, t0), 90);
      expect(remainingSeconds(end, t0.add(const Duration(milliseconds: 500))), 90);
      expect(remainingSeconds(end, t0.add(const Duration(seconds: 89, milliseconds: 1))), 1);
    });

    test('a locked screen does not skew it: only the end time counts', () {
      final end = t0.add(const Duration(seconds: 90));
      expect(remainingSeconds(end, t0.add(const Duration(seconds: 60))), 30);
    });

    test('zero once the end has passed', () {
      final end = t0.add(const Duration(seconds: 90));
      expect(remainingSeconds(end, end), 0);
      expect(remainingSeconds(end, end.add(const Duration(minutes: 5))), 0);
    });
  });

  group('adjustRest', () {
    test('+15 s and −15 s move the end time', () {
      final end = t0.add(const Duration(seconds: 90));
      expect(adjustRest(end, 15, t0), t0.add(const Duration(seconds: 105)));
      expect(adjustRest(end, -15, t0), t0.add(const Duration(seconds: 75)));
    });

    test('never before now', () {
      final end = t0.add(const Duration(seconds: 10));
      expect(adjustRest(end, -15, t0), t0);
    });
  });
}
