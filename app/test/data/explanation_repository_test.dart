// Explications déjà vues (E04-REQ-20.1) et message de la semaine incomplète, une fois par semaine (E04-REQ-17.3).

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/explanation_repository.dart';
import 'package:fluide/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

void main() {
  late AppDatabase db;
  late TestClock clock;
  late ExplanationRepository explanations;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(25));
    explanations = ExplanationRepository(db, now: clock.now);
  });
  tearDown(() => db.close());

  Future<bool> seenThisWeek() async => okValue(await explanations.isSeenThisWeek(Explanation.weekIncomplete));

  test('E04-REQ-17.3 seen on Friday: seen until Sunday, not on Monday; keyed by its Monday', () async {
    expect(await seenThisWeek(), isFalse);
    expect(await explanations.markSeenThisWeek(Explanation.weekIncomplete), isA<Ok<void>>());
    clock.current = december(27, 23, 59);
    expect(await seenThisWeek(), isTrue);
    clock.current = december(28);
    expect(await seenThisWeek(), isFalse);
    expect([for (final row in await db.select(db.seenExplanations).get()) row.key], ['week_incomplete:2026-12-21']);
  });

  test('marked twice: one row, the first date kept; the one-time sentence is apart', () async {
    await explanations.markSeenThisWeek(Explanation.weekIncomplete);
    clock.current = december(26);
    await explanations.markSeenThisWeek(Explanation.weekIncomplete);
    final rows = await db.select(db.seenExplanations).get();
    expect([for (final r in rows) r.seenAt], [december(25).millisecondsSinceEpoch]);
    expect(okValue(await explanations.isSeen(Explanation.sessionProposal)), isFalse);
  });

  test('unreadable: an error, never « not seen »', () async {
    await db.customStatement('DROP TABLE seen_explanations');
    expect(await explanations.isSeenThisWeek(Explanation.weekIncomplete), isA<Error<bool>>());
    expect(await explanations.markSeenThisWeek(Explanation.weekIncomplete), isA<Error<void>>());
  });
}
