// Catalogue livré (E01-REQ-15, AD-9).

import 'dart:convert';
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
    expect(fromAssets.version, 3);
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
    expect(catalogue.byId('traction')!.name, 'Pull-up');
    expect(catalogue.byId('traction')!.pwaName, 'Traction');
    expect(catalogue.byId('traction')!.muscle, Muscle.back);
  });

  test('every exercise has its own English name, without French left in it', () {
    final names = [for (final e in catalogue.exercises) e.name.toLowerCase()];
    expect(names.toSet(), hasLength(names.length), reason: 'deux exercices ne se distinguent plus dans une liste');
    final french = RegExp(r"[àâçéèêëîïôûùœ]|\b(avec|à|au|aux|sur|des|du|une?|barre|haltères?|poulie|prise)\b");
    expect(names.where(french.hasMatch), isEmpty);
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
      expect(catalogue.byPwaName(name)?.pwaName, name, reason: name);
    }
    for (final MapEntry(:key, :value) in legacyNames.entries) {
      expect(catalogue.byPwaName(value), isNotNull, reason: '$key → $value');
    }
  });

  test('names that differ only by case keep two ids; exact duplicates are removed', () {
    final lower = catalogue.byPwaName('Développé épaules avec haltères en position demi-agenouillée')!;
    final upper = catalogue.byPwaName('Développé Épaules avec Haltères en Position Demi-Agenouillée')!;
    expect(lower.id, isNot(upper.id));
    expect(upper.id, '${lower.id}-2');
    expect(catalogue.exercises.where((e) => e.pwaName == 'Relevé en V'), hasLength(1));
  });

  test('name lookup ignores case when only one exercise matches', () {
    expect(catalogue.byPwaName('traction')?.id, 'traction');
    expect(catalogue.byPwaName('  Traction ')?.id, 'traction');
    expect(catalogue.byPwaName('Développé licorne'), isNull);
  });

  test('a malformed catalogue file is refused', () {
    expect(() => Catalogue.fromJson('{"format": "other"}'), throwsA(isA<CatalogueFormatException>()));
    expect(() => Catalogue.fromJson('{'), throwsA(isA<CatalogueFormatException>()));
  });

  group('photos (E02-REQ-27, 28)', () {
    final sources = (jsonDecode(File('tool/photo_sources.json').readAsStringSync()) as Map).cast<String, String>();
    bool shipped(String folder) => [0, 1].every((i) => File('assets/photos/$folder-$i.jpg').existsSync());

    test('every photo cited by the catalogue ships in the app assets', () {
      for (final e in catalogue.exercises.where((e) => e.photo != null)) {
        expect(e.photoAssets, hasLength(2), reason: e.id);
        for (final path in e.photoAssets) {
          expect(File(path).existsSync(), isTrue, reason: '${e.id} → $path');
        }
      }
    });

    test('photo sources cite catalogue ids, and every shipped pair is cited', () {
      expect(sources.length, greaterThanOrEqualTo(314));
      for (final MapEntry(key: id, value: folder) in sources.entries) {
        final exercise = catalogue.byId(id);
        expect(exercise, isNotNull, reason: id);
        expect(folder, matches(RegExp(r'^[A-Za-z0-9_-]+$')));
        expect(exercise!.photo, shipped(folder) ? folder : isNull, reason: id);
      }
      expect(sources['rowing-barre-t-buste-penche'], 'T-Bar_Row_with_Handle');
      expect(sources['souleve-de-terre-jambes-tendues-avec-barre'], 'Stiff-Legged_Barbell_Deadlift');
      expect(sources['souleve-de-terre-roumain-sur-une-jambe'], 'Kettlebell_One-Legged_Deadlift');
    });

    test('the photos folder is bundled with the app', () {
      expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/photos/'));
      expect(File('tool/PHOTOS_SOURCE.md').readAsStringSync(), contains('Unlicense'));
      // Le dossier est embarqué en entier : rien d'autre que les photos.
      for (final f in Directory('assets/photos').listSync()) {
        expect(f.path, endsWith('.jpg'), reason: f.path);
      }
    });

    test('an exercise without photo has no photo asset', () {
      final e = catalogue.exercises.firstWhere((e) => !sources.containsKey(e.id));
      expect(e.photo, isNull);
      expect(e.photoAssets, isEmpty);
    });

    test('the photo field is read, and a malformed one refused', () {
      String file(Object? photo) => jsonEncode({
        'format': catalogueFormat,
        'version': 3,
        'exercises': [
          {
            'id': 'traction',
            'name': 'Pull-up',
            'pwaName': 'Traction',
            'muscle': 'back',
            'equipment': 'bodyweight',
            'rank': 0,
            'photo': photo,
          },
        ],
      });
      final read = Catalogue.fromJson(file('Pullups'));
      expect(read.byId('traction')!.photoAssets, ['assets/photos/Pullups-0.jpg', 'assets/photos/Pullups-1.jpg']);
      expect(Catalogue.fromJson(file(null)).byId('traction')!.photoAssets, isEmpty);
      expect(() => Catalogue.fromJson(file('../etc/passwd')), throwsA(isA<CatalogueFormatException>()));
      expect(() => Catalogue.fromJson(file(3)), throwsA(isA<CatalogueFormatException>()));
    });
  });
}
