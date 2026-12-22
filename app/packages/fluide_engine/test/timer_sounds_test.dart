// Sons d'une fin de chrono (E02-REQ-54 à 57) : instants des clics, départ et contenu de la notification.

import 'package:fluide_engine/fluide_engine.dart';
import 'package:test/test.dart';

void main() {
  final end = DateTime.utc(2026, 12, 22, 18);
  DateTime before(num seconds) => end.subtract(Duration(milliseconds: (seconds * 1000).round()));

  group('clickTimes', () {
    test('E02-REQ-54.1 one click per second, 5 to 1 s before the end', () {
      expect(clickTimes(end), [before(5), before(4), before(3), before(2), before(1)]);
      expect(clickTimes(end, previousEnd: before(10)), hasLength(countdownClicks));
    });

    test('a phase shorter than the clicks keeps only its own, clear of the previous sound', () {
      expect(clickTimes(end, previousEnd: before(3)), [before(2), before(1)]);
      expect(clickTimes(end, previousEnd: before(5)), [before(4), before(3), before(2), before(1)]);
      expect(clickTimes(end, previousEnd: before(1)), isEmpty);
    });
  });

  group('endNotification', () {
    (DateTime, bool)? of(DateTime now, {DateTime? previousEnd}) =>
        switch (endNotification(end, now, previousEnd: previousEnd)) {
          final n? => (n.at, n.withCountdown),
          null => null,
        };

    test('E02-REQ-55.2 leaves 5 s before the end, clicks included', () {
      expect(of(before(90)), (before(5), true));
      expect(of(before(5.501)), (before(5), true));
    });

    test('too late for the clicks: at the end, its sound alone', () {
      expect(of(before(5.5)), (end, false));
      expect(of(before(3)), (end, false));
    });

    test('the previous end is too close: at the end, its sound alone', () {
      expect(of(before(90), previousEnd: before(5)), (end, false));
      expect(of(before(90), previousEnd: before(5.5)), (end, false));
      expect(of(before(90), previousEnd: before(6)), (before(5), true));
    });

    test('a past end has none', () {
      expect(of(end), isNull);
      expect(of(end.add(const Duration(seconds: 1))), isNull);
    });
  });
}
