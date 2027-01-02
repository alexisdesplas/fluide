// Les badges dans Progress, la collection et le détail d'un badge (E06, story 12 ; maquettes 15.1, 19.1, 19.2), avec
// les vraies polices, et les contrastes de chaque couleur de niveau (E06-REQ-74). Décembre 2026 : le 21 est un lundi ;
// on lit le mercredi 23.

import 'dart:math';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:fluide/app/app.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/ui/core/fluide_theme.dart';
import 'package:fluide/ui/progress/badge_widgets.dart';
import 'package:fluide/utils/features.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fixtures/fakes.dart';
import '../fixtures/fonts.dart';
import '../fixtures/progress_fixtures.dart';
import '../fixtures/week_fixtures.dart';
import '../fixtures/workout_fixtures.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

void main() {
  // Écrit avant la salle seule : les lieux rallumés, comme en 1.19.0 (E05-REQ-28).
  setUp(() => placesEnabled = true);
  late Catalogue catalogue;
  late AppDatabase db;
  late TestClock clock;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadAppFonts();
    catalogue = loadWorkoutCatalogue();
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = TestClock(december(23));
  });
  tearDown(() => db.close());

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder inside(String parent, Finder finder) => find.descendant(of: key(parent), matching: finder);
  Finder list() => find.descendant(of: key('progress-list'), matching: find.byType(Scrollable)).first;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Un entraînement chaque jour de [days] (décembre), le décompte commencé le lundi [since].
  Future<void> pumpProgress(
    WidgetTester tester, {
    required String since,
    required List<int> days,
    Size size = const Size(390, 844),
    double text = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = size * 3;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.runAsync(() async {
      await seedWeek(db);
      await db
          .into(db.profiles)
          .insert(
            ProfilesCompanion.insert(
              id: const Value(1),
              globalGoal: GlobalGoal.muscleGain,
              physiqueTarget: PhysiqueTarget.gymnast,
              updatedAt: 0,
            ),
          );
      await db.into(db.badgeSettings).insert(BadgeSettingsCompanion.insert(id: const Value(1), sinceWeek: since));
      for (final day in days) {
        await insertLifts(db, december(day, 7), [
          DoneLift(bench, const [(40, 8)]),
        ]);
      }
    });
    await tester.pumpWidget(FluideApp(database: db, catalogue: catalogue, restAlarm: FakeRestAlarm(), now: clock.now));
    await tester.pumpAndSettle();
    await tap(tester, key('tab-progress'));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  testWidgets('15.1 Progress shows the three badges closest to their next level, Not yet, and See all 9', (
    tester,
  ) async {
    await pumpProgress(tester, since: '2026-12-21', days: [14, 21]);
    await tester.scrollUntilVisible(key('all-badges'), 300, scrollable: list());
    expect(find.text(En.seeAllBadges(9)), findsOneWidget, reason: 'lieux rallumés : Variety revient (E05-REQ-28)');
    expect(inside('badges-section', find.text(En.badgesSinceNote(DateTime(2026, 12, 21)))), findsOneWidget);
    // Workouts : 1 sur 5 (la séance du 14 est d'avant le décompte) ; les autres à 0.
    final tiles = inside('badges-section', find.byType(BadgeTile));
    expect(tiles, findsNWidgets(3));
    expect(inside('badges-section', key('badge-workouts')), findsOneWidget);
    expect(inside('badges-section', find.text('1 of 5 workouts')), findsOneWidget);
    expect(inside('badges-section', find.text(En.notYet)), findsNWidgets(3));
    expect(find.bySemanticsLabel(RegExp(r'^Workouts, not yet\. 1 of 5 workouts$')), findsOneWidget);

    await tap(tester, key('all-badges'));
    expect(find.byType(BadgeTile), findsNWidgets(9));
    expect(find.text(En.levelsEarned(0)), findsOneWidget);
    expect(find.text(En.badgesSince(DateTime(2026, 12, 21))), findsOneWidget);
    expect(find.text('Next closest: Perfect Weeks, Blocks and Maintain, 1 step to the next level'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('62.3, 62.4, 63.4 five workouts: Workouts level 1 in green, 1 mark of 6; its detail and its levels', (
    tester,
  ) async {
    await pumpProgress(tester, since: '2026-12-14', days: [14, 15, 16, 17, 18]);
    await tester.scrollUntilVisible(key('all-badges'), 300, scrollable: list());
    await tap(tester, key('all-badges'));

    final workouts = key('badge-workouts');
    expect(find.descendant(of: workouts, matching: find.text(En.badgeLevel(1))), findsOneWidget);
    expect(find.descendant(of: workouts, matching: find.text('5 of 15 workouts')), findsOneWidget);
    expect(find.descendant(of: workouts, matching: key('badge-mark-0-on')), findsOneWidget);
    expect(find.descendant(of: workouts, matching: key('badge-mark-1-off')), findsOneWidget);
    final level = tester.widget<Text>(find.descendant(of: workouts, matching: find.text(En.badgeLevel(1))));
    expect(level.style?.color, FluideColors.green);
    expect(find.text(En.levelsEarned(1)), findsOneWidget);

    await tap(tester, workouts);
    expect(find.text(En.badgeDescription(BadgeFamily.workouts)), findsOneWidget);
    expect(find.text(En.badgeSinceValue(BadgeFamily.workouts, 5, DateTime(2026, 12, 14))), findsOneWidget);
    expect(inside('badge-level-1', find.text(En.levelDone)), findsOneWidget);
    expect(inside('badge-level-2', find.text('5 of 15 · 10 to go')), findsOneWidget);
    expect(inside('badge-level-2', find.byType(LinearProgressIndicator)), findsOneWidget);
    for (final (n, threshold) in [(3, '40 workouts'), (6, '365 workouts')]) {
      expect(inside('badge-level-$n', find.text(threshold)), findsOneWidget);
      expect(inside('badge-level-$n', find.text(En.levelDone)), findsNothing);
    }
    await tester.scrollUntilVisible(find.text(En.badgeGuard), 200, scrollable: list());
    expect(find.text(En.badgeGuard), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('large text on a narrow phone: the collection and a detail lay out without overflow', (tester) async {
    await pumpProgress(tester, since: '2026-12-21', days: [21, 22], size: const Size(320, 640), text: 2);
    await tester.scrollUntilVisible(key('all-badges'), 300, scrollable: list());
    await tap(tester, key('all-badges'));
    expect(tester.takeException(), isNull);
    await tap(tester, key('badge-perfectWeeks'));
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  test('E06-REQ-74 each level colour: text 4.5:1 and marks 3:1 on the page and on a card; the medal icon 3:1', () {
    for (final (i, (:color, :soft)) in badgeLevelColors.indexed) {
      for (final background in [FluideColors.page, FluideColors.card, soft]) {
        expect(_contrast(color, background), greaterThanOrEqualTo(4.5), reason: 'level ${i + 1} on $background');
      }
      expect(_contrast(FluideColors.page, color), greaterThanOrEqualTo(3), reason: 'icon on level ${i + 1}');
    }
    for (final background in [FluideColors.page, FluideColors.card]) {
      expect(_contrast(FluideColors.textMuted, background), greaterThanOrEqualTo(4.5), reason: 'Not yet');
      expect(_contrast(FluideColors.fieldBorder, background), greaterThanOrEqualTo(3), reason: 'locked outline, marks');
    }
  });
}
