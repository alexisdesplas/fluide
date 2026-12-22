// Android ne copie pas la base vers Google Drive (E01-REQ-25.1, INV-6). Les manifestes et les règles sont lus dans les
// sources ; avec FLUIDE_MERGED_MANIFEST, la même vérification lit le manifeste fusionné d'un APK (voir README).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _source = 'android/app/src';
const _rulesName = 'data_extraction_rules';

/// Tous les domaines qu'une règle d'extraction peut nommer : la base vit sous `root` (`app_flutter`).
const _domains = {
  'root',
  'file',
  'database',
  'sharedpref',
  'external',
  'device_root',
  'device_file',
  'device_database',
  'device_sharedpref',
};

/// Le XML sans ses commentaires : une valeur commentée ne compte pas.
String _read(File file) => file.readAsStringSync().replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

/// Les valeurs données à un attribut, où qu'il soit nommé dans le manifeste (`tools:remove` compris).
void _expectOnly(String manifest, String attribute, String value, {required String reason}) {
  final mentions = attribute.allMatches(manifest).length;
  final expected = 'android:$attribute="$value"'.allMatches(manifest).length;
  expect(mentions, expected, reason: '$reason : $attribute autre que "$value"');
}

/// La copie est coupée : sur `<application>`, `allowBackup=false` et les règles d'extraction de l'app.
void _expectNoBackup(String manifest, {required String reason}) {
  final application = RegExp(r'<application\b[^>]*>').firstMatch(manifest)?.group(0);
  expect(application, isNotNull, reason: reason);
  expect(application, contains('android:allowBackup="false"'), reason: reason);
  expect(application, contains('android:dataExtractionRules="@xml/$_rulesName"'), reason: reason);
}

void main() {
  test('E01-REQ-25.1 the source manifest turns the Android backup off', () {
    _expectNoBackup(_read(File('$_source/main/AndroidManifest.xml')), reason: 'main');
  });

  test('E01-REQ-25.1 the debug and profile manifests do not turn it back on', () {
    for (final variant in ['debug', 'profile', 'release']) {
      final file = File('$_source/$variant/AndroidManifest.xml');
      if (!file.existsSync()) continue;
      final manifest = _read(file);
      _expectOnly(manifest, 'allowBackup', 'false', reason: variant);
      _expectOnly(manifest, 'dataExtractionRules', '@xml/$_rulesName', reason: variant);
    }
  });

  test('E01-REQ-25.1 the extraction rules exclude everything from the cloud, and leave the direct transfer alone', () {
    // Toutes les versions du fichier (`xml-v31`, variante debug…) : l'une d'elles remplacerait celle de main.
    final files = [
      for (final entity in Directory(_source).listSync(recursive: true))
        if (entity is File && entity.uri.pathSegments.last == '$_rulesName.xml') entity,
    ];
    expect(files.map((f) => f.path), contains('$_source/main/res/xml/$_rulesName.xml'));
    for (final file in files) {
      final rules = _read(file);
      final cloud = RegExp(r'<cloud-backup\b[^>]*>(.*?)</cloud-backup>', dotAll: true).allMatches(rules);
      expect(cloud, hasLength(1), reason: file.path);
      final body = cloud.single.group(1)!;
      expect(body, isNot(contains('<include')), reason: file.path);
      expect(
        {for (final m in RegExp(r'<exclude\s+domain="(\w+)"\s+path="\."\s*/>').allMatches(body)) m.group(1)},
        _domains,
        reason: file.path,
      );
      expect(rules, isNot(contains('<device-transfer')), reason: '${file.path} : le transfert direct reste permis');
    }
  });

  final mergedPath = Platform.environment['FLUIDE_MERGED_MANIFEST'];
  test(
    'E01-REQ-25.1 the merged manifest of a build turns the Android backup off',
    () => _expectNoBackup(_read(File(mergedPath!)), reason: mergedPath),
    skip: mergedPath == null ? 'FLUIDE_MERGED_MANIFEST non défini (voir README)' : false,
  );
}
