// Import de l'export PWA réel d'Alexis, rejoué avant chaque livraison (arch-spine, risque élevé).
// Le fichier n'est jamais dans le dépôt : il est lu par la variable FLUIDE_PWA_EXPORT. Sans elle, le test est ignoré.
//
//   FLUIDE_PWA_EXPORT=/chemin/vers/fluide-export.json flutter test test/pwa_import/real_export_test.dart
//
// Les comptes et les échantillons sont relus dans le JSON brut, indépendamment du traducteur.

import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/l10n/en.dart';
import 'package:fluide/pwa_import/import_issue.dart';
import 'package:fluide/pwa_import/legacy_names.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

const _statuses = {'maintien': 'maintain', 'focus': 'progress', 'faible': 'weak_point'};

void main() {
  final path = Platform.environment['FLUIDE_PWA_EXPORT'];
  final skip = path == null || path.isEmpty ? 'FLUIDE_PWA_EXPORT non défini : export réel absent' : null;

  late String json;
  late Map<String, dynamic> raw;
  late Catalogue catalogue;
  late PwaImport result;

  // Exercices de l'export : id → nom ; circuits ; exercices sans fiche dans le catalogue.
  late Map<String, String> names;
  late Set<String> circuitIds;
  late Set<String> unknownIds;

  // Ancien nom renommé seulement si l'export n'a pas déjà un exercice du nouveau nom (`migrate()`, js/store.js).
  String resolved(String name) {
    final renamed = legacyNames[name];
    return renamed != null && !names.containsValue(renamed) ? renamed : name;
  }

  setUpAll(() {
    if (skip != null) return;
    json = File(path!).readAsStringSync();
    raw = jsonDecode(json) as Map<String, dynamic>;
    catalogue = loadTestCatalogue();
    result = translatePwaExport(json, catalogue);
    final exercises = (raw['exercises'] as List).cast<Map<String, dynamic>>();
    names = {for (final e in exercises) e['id'] as String: (e['name'] as String? ?? '').trim()};
    circuitIds = {
      for (final e in exercises)
        if (e['circuit'] == true || e['mix'] == true) e['id'] as String,
    };
    unknownIds = {
      for (final MapEntry(:key, :value) in names.entries)
        if (!circuitIds.contains(key) && catalogue.byPwaName(resolved(value)) == null) key,
    };
    // Rapport lisible : ce qui n'est pas repris, avec sa raison.
    // ignore: avoid_print
    print(
      'Rejets de l\'export réel (${result.issues.length}) :\n${result.issues.map((i) => '  - ${En.issue(i)}').join('\n')}',
    );
  });

  bool isKnown(Object? exerciseId) => names.containsKey(exerciseId) && !unknownIds.contains(exerciseId);

  List<Map<String, dynamic>> rawTemplates() {
    final programs = ((raw['programs'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final activeId = programs.any((p) => p['id'] == raw['programId']) ? raw['programId'] : programs.firstOrNull?['id'];
    List<Map<String, dynamic>> list(Object? v) => ((v as List?) ?? const []).cast<Map<String, dynamic>>();
    // Ordre des programmes enregistrés ; le programme en cours garde ses séances dans `templates`, à sa place.
    if (programs.isEmpty) return list(raw['templates']);
    return [for (final p in programs) ...(p['id'] == activeId ? list(raw['templates']) : list(p['templates']))];
  }

  List<Map<String, dynamic>> rawSessions() => ((raw['sessions'] as List?) ?? const [])
      .cast<Map<String, dynamic>>()
      .where((s) => s['startedAt'] is num)
      .toList();

  test('E01-REQ-15.4 no unknown-exercise issue for a catalogue exercise', () {
    // Relu sans le traducteur : noms du fichier du catalogue et anciens noms, sans tenir compte de la casse.
    final file = jsonDecode(File('assets/catalogue/exercises.json').readAsStringSync()) as Map<String, dynamic>;
    final known = {
      for (final e in (file['exercises'] as List).cast<Map<String, dynamic>>()) (e['name'] as String).toLowerCase(),
      for (final name in legacyNames.keys)
        if (resolved(name) != name) name.toLowerCase(),
    };
    for (final issue in result.issues.where((i) => i.kind == ImportIssueKind.unknownExercise)) {
      expect(known, isNot(contains(issue.subject.trim().toLowerCase())), reason: issue.subject);
    }
  }, skip: skip);

  test('only expected issues: nothing unreadable', () {
    final unreadable = result.issues.where((i) => i.kind == ImportIssueKind.unreadable).map(En.issue).toList();
    expect(unreadable, isEmpty);
  }, skip: skip);

  test('E01-REQ-16.2, 19.2 status, target and goal of each muscle', () {
    final matrix = (raw['matrix'] as Map).cast<String, Map<String, dynamic>>();
    expect(result.data.muscleSettings, hasLength(matrix.length));
    final byKey = {for (final m in result.data.muscleSettings) m.muscle.key: m};
    const muscles = {
      'Pecs': 'chest', 'Dos': 'back', 'Épaules': 'shoulders', 'Biceps': 'biceps', 'Triceps': 'triceps', //
      'Quadris': 'quads', 'Ischios': 'hamstrings', 'Fessiers': 'glutes', 'Mollets': 'calves', 'Abdos': 'abs',
    };
    for (final MapEntry(:key, :value) in matrix.entries) {
      final setting = byKey[muscles[key]]!;
      expect(setting.status.key, _statuses[value['status']], reason: key);
      expect(setting.targetSets, value['target'], reason: key);
    }
  }, skip: skip);

  test('E01-REQ-16.3 sessions per week and minutes', () {
    final profile = raw['profile'] as Map<String, dynamic>;
    expect(result.data.weekSetting!.sessionsPerWeek, profile['days'] ?? 4);
    expect(result.data.weekSetting!.minutesPerSession, profile['minutes'] ?? 60);
  }, skip: skip);

  test('E01-REQ-16.4, 16.5 programs, templates, items and reference loads', () {
    final programs = (raw['programs'] as List?) ?? const [];
    expect(result.data.programs, hasLength(programs.isEmpty ? 1 : programs.length));
    expect(result.data.programs.where((p) => p.isActive), hasLength(1));
    final templates = rawTemplates();
    expect(result.data.sessionTemplates.map((t) => t.name), templates.map((t) => t['name']));

    // Échantillon complet : chaque exercice gardé, dans l'ordre, avec sa charge.
    final expected = [
      for (final t in templates)
        for (final it in (t['items'] as List).cast<Map<String, dynamic>>())
          if (isKnown(it['exerciseId'])) (t['name'], names[it['exerciseId']], (it['weight'] as num?)?.toDouble()),
    ];
    final templateNames = {for (final t in result.data.sessionTemplates) t.id: t.name};
    final circuitNames = {for (final c in result.data.circuits) c.id: c.name};
    final actual = [
      for (final i in result.data.templateItems)
        (
          templateNames[i.templateId],
          i.circuitId != null ? circuitNames[i.circuitId] : catalogue.byId(i.exerciseId!)!.pwaName,
          i.referenceWeightKg,
        ),
    ];
    expect(actual.length, expected.length);
    for (var k = 0; k < expected.length; k++) {
      final (template, name, weight) = expected[k];
      expect(actual[k].$1, template);
      expect(actual[k].$3, weight, reason: '$template · $name');
      final pwaName = name!;
      expect(actual[k].$2, resolved(pwaName), reason: '$template · $name');
    }
  }, skip: skip);

  test('E01-REQ-16.6, 16.7, 19.1 every session with its date, every set with its load and pulley ratio', () {
    final sessions = rawSessions();
    expect(result.data.sessions.map((s) => s.startedAt), sessions.map((s) => (s['startedAt'] as num).round()));
    final expected = [
      for (final s in sessions)
        for (final e in (s['entries'] as List).cast<Map<String, dynamic>>())
          if (isKnown(e['exerciseId']))
            for (final x in (e['sets'] as List).cast<Map<String, dynamic>>())
              if (x['weight'] is num && x['reps'] is num)
                ((s['startedAt'] as num).round(), (x['weight'] as num).toDouble(), x['reps'], x['ratio']),
    ];
    final startedAt = {for (final s in result.data.sessions) s.id: s.startedAt};
    final sessionOf = {for (final e in result.data.sessionEntries) e.id: e.sessionId};
    final actual = [
      for (final x in result.data.sets) (startedAt[sessionOf[x.entryId]], x.weightKg, x.reps, x.pulleyRatio),
    ];
    expect(actual.length, expected.length);
    for (var k = 0; k < expected.length; k++) {
      expect(actual[k].$1, expected[k].$1);
      expect(actual[k].$2, expected[k].$2);
      expect(actual[k].$3, expected[k].$3);
      final ratio = expected[k].$4;
      expect(actual[k].$4, ratio == null || ratio == 1 ? isNull : ratio);
    }
  }, skip: skip);

  test('E01-REQ-18.3 the whole export is written in one transaction', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await ImportRepository(db, catalogue).replaceAll(result.data), isA<Ok<void>>());
    expect(await db.select(db.sessions).get(), hasLength(result.data.sessions.length));
    expect(await db.select(db.workoutSets).get(), hasLength(result.data.sets.length));
    expect(await db.select(db.templateItems).get(), hasLength(result.data.templateItems.length));
  }, skip: skip);

  test('E05-REQ-05.1 Mes lieux reads home and street as described, with their loads and extras', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await ImportRepository(db, catalogue).replaceAll(result.data);
    final places = ((await PlacesRepository(db).loadAll()) as Ok<Map<PlaceKind, PlaceDescription?>>).value;
    expect(places[PlaceKind.gym], PlaceDescription.gym);
    final rawPlaces = (raw['profile'] as Map<String, dynamic>?)?['places'] as Map<String, dynamic>?;
    for (final kind in [PlaceKind.home, PlaceKind.street]) {
      final place = places[kind];
      expect(place, isNotNull, reason: '${kind.key} décrit sans rien demander');
      final rawPlace = rawPlaces?[kind.key] as Map<String, dynamic>?;
      if (rawPlace == null) continue;
      expect(place!.extras.map((x) => x.key).toSet(), (rawPlace['extras'] as List).toSet(), reason: kind.key);
      final dumbbells = rawPlace['dumbbells'] as List?;
      if ((rawPlace['gear'] as List).contains('halteres')) {
        expect(place.has(EquipmentFamily.dumbbell), isTrue, reason: kind.key);
        expect(
          place.dumbbellsKg,
          dumbbells == null ? isNull : ([for (final w in dumbbells) (w as num).toDouble()]..sort()),
        );
      }
    }
  }, skip: skip);
}
