// Catalogue livré (E01-REQ-15, AD-9).

import 'dart:io';

import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/pwa_import/legacy_names.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

/// Noms du catalogue de la PWA, lus dans js/exercices.js (une ligne `["nom", ...]` par exercice).
List<String> pwaCatalogueNames() {
  final source = File('../js/exercices.js').readAsStringSync();
  return [for (final m in RegExp(r'^\["((?:[^"\\]|\\.)*)"', multiLine: true).allMatches(source)) m.group(1)!];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Catalogue catalogue;
  setUpAll(() => catalogue = loadTestCatalogue());

  test('E01-REQ-15.1 the catalogue ships in the app assets, readable offline', () async {
    final fromAssets = await Catalogue.load();
    expect(fromAssets.exercises, hasLength(catalogue.exercises.length));
    expect(fromAssets.version, 1);
  });

  test('E01-REQ-15.2 every exercise has a stable id, a muscle and an equipment', () {
    expect(catalogue.exercises, hasLength(1040));
    final ids = catalogue.exercises.map((e) => e.id).toSet();
    expect(ids, hasLength(catalogue.exercises.length));
    for (final e in catalogue.exercises) {
      expect(e.id, matches(RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$')), reason: e.name);
      expect(Muscle.values, contains(e.muscle));
      expect(Equipment.values, contains(e.equipment));
    }
    expect(catalogue.byId('traction')!.name, 'Traction');
    expect(catalogue.byId('traction')!.muscle, Muscle.back);
  });

  test('E01-REQ-15.3 read only: the list refuses any change', () {
    final first = catalogue.exercises.first;
    expect(() => catalogue.exercises.add(first), throwsUnsupportedError);
    expect(() => catalogue.exercises.removeAt(0), throwsUnsupportedError);
    expect(() => catalogue.exercises[0] = first, throwsUnsupportedError);
    expect(() => catalogue.exercises.clear(), throwsUnsupportedError);
  });

  test('every exercise of the PWA catalogue and every legacy name has its entry', () {
    final names = pwaCatalogueNames();
    expect(names, hasLength(1041));
    for (final name in names) {
      expect(catalogue.byName(name)?.name, name, reason: name);
    }
    for (final MapEntry(:key, :value) in legacyNames.entries) {
      expect(catalogue.byName(value), isNotNull, reason: '$key → $value');
    }
  });

  test('names that differ only by case keep two ids; exact duplicates are removed', () {
    final lower = catalogue.byName('Développé épaules avec haltères en position demi-agenouillée')!;
    final upper = catalogue.byName('Développé Épaules avec Haltères en Position Demi-Agenouillée')!;
    expect(lower.id, isNot(upper.id));
    expect(upper.id, '${lower.id}-2');
    expect(catalogue.exercises.where((e) => e.name == 'Relevé en V'), hasLength(1));
  });

  test('name lookup ignores case when only one exercise matches', () {
    expect(catalogue.byName('traction')?.id, 'traction');
    expect(catalogue.byName('  Traction ')?.id, 'traction');
    expect(catalogue.byName('Développé licorne'), isNull);
  });

  test('a malformed catalogue file is refused', () {
    expect(() => Catalogue.fromJson('{"format": "other"}'), throwsA(isA<CatalogueFormatException>()));
    expect(() => Catalogue.fromJson('{'), throwsA(isA<CatalogueFormatException>()));
  });
}
