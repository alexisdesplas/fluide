// Semaines de l'export PWA réel rejouées (E04, story 1, risque élevé) : une proposition qui ignore une séance faite
// casse OKR-2. Le fichier n'est jamais dans le dépôt : il est lu par la variable FLUIDE_PWA_EXPORT. Sans elle, le test
// est ignoré.
//
//   FLUIDE_PWA_EXPORT=/chemin/vers/fluide-export.json flutter test test/pwa_import/real_week_replay_test.dart
//
// Séances et séries de chaque semaine sont recomptées dans le JSON brut, avec les règles de la PWA (`weeklySets`,
// `roundsToSets` de js/store.js), sans le traducteur ni le moteur.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/week_overview.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/settings_repository.dart' show plannedWeekKey;
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/pwa_import/legacy_names.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';
import '../fixtures/workout_fixtures.dart' show okValue;

const _muscles = {
  'Pecs': Muscle.chest,
  'Dos': Muscle.back,
  'Épaules': Muscle.shoulders,
  'Biceps': Muscle.biceps, //
  'Triceps': Muscle.triceps,
  'Quadris': Muscle.quads,
  'Ischios': Muscle.hamstrings,
  'Fessiers': Muscle.glutes,
  'Mollets': Muscle.calves, 'Abdos': Muscle.abs,
};

int _pwaSets(Map<String, dynamic> entry) {
  final n = (entry['sets'] as List).length;
  if (n == 0) return 0;
  final work = ((entry['target'] as Map?)?['work'] ?? entry['work'] ?? 20) as num;
  return switch (entry['format']) {
    'tabata' => math.max(1, (n * work / 80).round()),
    'emom' => (n / 3).ceil(),
    _ => n,
  };
}

void main() {
  final path = Platform.environment['FLUIDE_PWA_EXPORT'];
  final skip = path == null || path.isEmpty ? 'FLUIDE_PWA_EXPORT non défini : export réel absent' : null;

  late Catalogue catalogue;
  late AppDatabase db;
  late WeekRepository weeks;
  late DateTime now;
  late List<Map<String, dynamic>> raw;
  late Map<String, Map<String, dynamic>> exercises;

  bool isKnown(Object? id) {
    final e = exercises[id];
    if (e == null) return false;
    if (e['circuit'] == true || e['mix'] == true) return true;
    final name = (e['name'] as String? ?? '').trim();
    return catalogue.byPwaName(name) != null || catalogue.byPwaName(legacyNames[name] ?? name) != null;
  }

  Iterable<Map<String, dynamic>> knownEntries(Map<String, dynamic> session) =>
      (session['entries'] as List).cast<Map<String, dynamic>>().where((e) => isKnown(e['exerciseId']));

  DateTime startOf(Map<String, dynamic> s) => DateTime.fromMillisecondsSinceEpoch((s['startedAt'] as num).round());

  setUp(() async {
    if (skip != null) return;
    catalogue = loadTestCatalogue();
    final json = File(path!).readAsStringSync();
    final root = jsonDecode(json) as Map<String, dynamic>;
    exercises = {for (final e in (root['exercises'] as List).cast<Map<String, dynamic>>()) e['id'] as String: e};
    raw = [
      for (final s in (root['sessions'] as List).cast<Map<String, dynamic>>())
        if (s['startedAt'] is num && knownEntries(s).any((e) => (e['sets'] as List).isNotEmpty)) s,
    ];
    db = AppDatabase(NativeDatabase.memory());
    okValue(await ImportRepository(db, catalogue).replaceAll(translatePwaExport(json, catalogue).data));
    weeks = WeekRepository(db, catalogue, now: () => now);
  });
  tearDown(() async {
    if (skip == null) await db.close();
  });

  test('E04-REQ-01, 02 every past week counts the same sessions and sets as the PWA', () async {
    expect(raw, isNotEmpty);
    final mondays = {for (final s in raw) weekStart(startOf(s))};
    for (final monday in mondays) {
      now = DateTime(monday.year, monday.month, monday.day + 6, 23, 59);
      final sessions = raw.where((s) => isSameWeek(startOf(s), monday));
      final sets = <Muscle, int>{};
      for (final e in sessions.expand(knownEntries)) {
        final muscle = _muscles[exercises[e['exerciseId']]!['muscle']];
        if (muscle != null) sets[muscle] = (sets[muscle] ?? 0) + _pwaSets(e);
      }
      final week = okValue(await weeks.load());
      expect(week.doneSessions, sessions.length, reason: '$monday');
      expect({for (final g in week.gaps) g.muscle: g.done}, {for (final g in week.gaps) g.muscle: sets[g.muscle] ?? 0});
    }
  }, skip: skip);

  test('E04-REQ-19.2, 19.3 the import measured every past week with a session, once, as assumed', () async {
    final perWeek = (await db.select(db.weekSettings).getSingle()).sessionsPerWeek;
    final targets = {for (final m in await db.select(db.muscleSettings).get()) m.muscle: m.targetSets};
    final current = weekStart(DateTime.now());
    final mondays = {for (final s in raw) weekStart(startOf(s))}.where((m) => m.isBefore(current)).toList()..sort();
    final measured = await (db.select(db.plannedWeeks)..orderBy([(w) => .asc(w.weekStart)])).get();
    expect([for (final w in measured) w.weekStart], [for (final m in mondays) plannedWeekKey(m)]);
    for (final (i, monday) in mondays.indexed) {
      final sessions = raw.where((s) => isSameWeek(startOf(s), monday));
      final sets = <Muscle, int>{};
      for (final e in sessions.expand(knownEntries)) {
        final muscle = _muscles[exercises[e['exerciseId']]!['muscle']];
        if (muscle != null) sets[muscle] = (sets[muscle] ?? 0) + _pwaSets(e);
      }
      // Semaine de deload (story 6.5) : cibles divisées par deux (E06-REQ-73.4).
      final deload = sessions.any((s) => s['deload'] == true && s['reprise'] != true);
      final aimed = [
        for (final m in Muscle.tracked)
          if ((targets[m] ?? 0) > 0)
            (
              math.min(sets[m] ?? 0, deload ? deloadTarget(targets[m]!) : targets[m]!),
              deload ? deloadTarget(targets[m]!) : targets[m]!,
            ),
      ];
      final goal = aimed.fold(0, (sum, a) => sum + a.$1) / aimed.fold(0, (sum, a) => sum + a.$2);
      expect(measured[i].fluideGoal, closeTo(goal, 1e-9));
      expect((measured[i].plannedSessions, measured[i].isComplete), (perWeek, sessions.length >= perWeek));
      expect(measured[i].isAssumed, isTrue);
    }
  }, skip: skip);

  test('E04-REQ-06 replayed from the last session to the first: what Fluide proposes, what was done', () async {
    final sessions = await (db.select(db.sessions)..orderBy([(s) => .desc(s.startedAt)])).get();
    var compared = 0, same = 0, covering = 0;
    for (final s in sessions) {
      // L'état juste avant la séance : elle et celles d'après n'existent pas encore.
      await (db.delete(db.sessions)..where((x) => x.id.equals(s.id))).go();
      now = DateTime.fromMillisecondsSinceEpoch(s.startedAt);
      final WeekOverview week = okValue(await weeks.load());
      expect(week.doneSessions, raw.where((r) => startOf(r).isBefore(now) && isSameWeek(startOf(r), now)).length);
      final proposal = week.proposal;
      // Dimanche, une séance déjà faite : rien à proposer avant lundi.
      if (proposal == null) continue;
      final late = week.gaps.where((g) => g.isLate).map((g) => g.muscle);
      expect(late, containsAll(proposal.lateMuscles.map((g) => g.muscle)));
      if (proposal.coveredSets > 0) covering++;
      if (s.templateId == null) continue;
      compared++;
      if (s.templateId == proposal.templateId) same++;
    }
    // Affiché ici seulement : ces chiffres ne quittent pas l'ordinateur.
    // ignore: avoid_print
    print(
      'Séances rejouées : ${sessions.length} ; propositions qui rattrapent un retard : $covering ; '
      'même séance type que celle faite : $same sur $compared',
    );
  }, skip: skip);
}
