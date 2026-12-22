// Format de la sauvegarde v1 (AD-12) : nom de format, schéma, migrations, refus avec leur raison.

import 'dart:convert';

import 'package:fluide/data/backup/backup_format.dart';
import 'package:flutter_test/flutter_test.dart';

Matcher _refused(BackupFailure failure) => throwsA(isA<BackupException>().having((e) => e.failure, 'failure', failure));

Map<String, Object?> _backup({Object? schema = 1, Object? tables = const <String, Object?>{}}) => {
  'format': backupFormat,
  'schema': schema,
  'exported_at': 0,
  'tables': tables,
};

void main() {
  test('E01-REQ-20.2 the file carries its format name, schema and export instant', () {
    final root = jsonDecode(
      encodeBackup(
        schema: 3,
        exportedAt: DateTime.utc(2026, 12, 21, 8),
        tables: {
          'programs': [
            {'id': 'p', 'is_active': 1, 'created_at': null},
          ],
        },
      ),
    ) as Map<String, Object?>;
    expect(root['format'], 'fluide-backup');
    expect(root['schema'], 3);
    expect(root['exported_at'], DateTime.utc(2026, 12, 21, 8).millisecondsSinceEpoch);
    expect(root['tables'], {
      'programs': [
        {'id': 'p', 'is_active': 1, 'created_at': null},
      ],
    });
  });

  test('E01-REQ-20.3 file name is fluide-backup-AAAA-MM-JJ.json', () {
    expect(backupFileName(DateTime(2026, 3, 7, 23, 59)), 'fluide-backup-2026-03-07.json');
  });

  group('decodeImportJson', () {
    test('a cut JSON object is unreadable', () {
      expect(() => decodeImportJson('{"format": "fluide-backup", "sch'), _refused(BackupFailure.unreadable));
      expect(() => decodeImportJson('  \n{"a": '), _refused(BackupFailure.unreadable));
    });

    test('E01-REQ-23.1 a photo (binary bytes) is not a Fluide file', () {
      final jpeg = utf8.decode([
        0xFF,
        0xD8,
        0xFF,
        0xE0,
        0x00,
        0x10,
        0x4A,
        0x46,
        0x49,
        0x46,
        0x00,
      ], allowMalformed: true);
      expect(() => decodeImportJson(jpeg), _refused(BackupFailure.notFluideFile));
      expect(() => decodeImportJson('Liste de courses'), _refused(BackupFailure.notFluideFile));
    });

    test('a valid JSON file that is not UTF-8 (backup re-saved as Latin-1) is not a Fluide file', () {
      final latin1Backup = latin1.encode(
        jsonEncode({
          'format': backupFormat,
          'schema': 1,
          'exported_at': 0,
          'tables': {
            'muscle_settings': [
              {'muscle': 'shoulders', 'note': 'Épaules'},
            ],
          },
        }),
      );
      // Lecture du sélecteur : UTF-8 tolérant, l'octet É devient U+FFFD.
      final read = utf8.decode(latin1Backup, allowMalformed: true);
      expect(read, contains('\uFFFD'));
      expect(() => decodeImportJson(read), _refused(BackupFailure.notFluideFile));
    });

    test('a byte order mark is skipped', () {
      expect(decodeImportJson('\uFEFF{"a": 1}'), {'a': 1});
    });
  });

  group('decodeBackup', () {
    test('E05-REQ-23.1 schema 10 → 11: replaced with a reason, by hand; without one, from the PWA, unknown', () {
      final tables = decodeBackup(
        _backup(
          schema: 10,
          tables: {
            'session_entries': [
              {'id': 'e1', 'swapped_from_exercise_id': null, 'swap_reason': null},
              {'id': 'e2', 'swapped_from_exercise_id': 'crunch', 'swap_reason': 'machine_taken'},
              {'id': 'e3', 'swapped_from_exercise_id': 'crunch', 'swap_reason': null},
            ],
          },
        ),
        schema: 11,
      );
      final entries = tables['session_entries']!;
      expect(entries.first.containsKey('is_replaced_by_hand'), isFalse, reason: 'la valeur par défaut : non');
      expect([for (final e in entries.skip(1)) e['is_replaced_by_hand']], [1, null]);
    });

    test('rows come back by table', () {
      final tables = decodeBackup(
        _backup(
          tables: {
            'programs': [
              {'id': 'p'},
            ],
            'sets': [],
          },
        ),
        schema: 1,
      );
      expect(tables, {
        'programs': [
          {'id': 'p'},
        ],
        'sets': [],
      });
    });

    test('E01-REQ-23.1 another format is not a Fluide file', () {
      expect(() => decodeBackup({'format': 'autre', 'schema': 1}, schema: 1), _refused(BackupFailure.notFluideFile));
      expect(() => decodeBackup([1, 2], schema: 1), _refused(BackupFailure.notFluideFile));
    });

    test('E01-REQ-23.2 a newer schema is refused', () {
      expect(() => decodeBackup(_backup(schema: 2), schema: 1), _refused(BackupFailure.newerSchema));
    });

    test('E01-REQ-23.4 a missing or invalid schema is unreadable', () {
      for (final schema in [null, 0, -1, '1', 1.5]) {
        expect(() => decodeBackup(_backup(schema: schema), schema: 1), _refused(BackupFailure.unreadable));
      }
    });

    test('E01-REQ-23.4 tables that are not lists of rows are unreadable', () {
      for (final tables in <Object?>[
        null,
        [],
        {'programs': 'x'},
        {
          'programs': [1],
        },
      ]) {
        expect(() => decodeBackup(_backup(tables: tables), schema: 1), _refused(BackupFailure.unreadable));
      }
    });

    test('E01-REQ-22.1 an older schema runs every migration from its number, in order', () {
      final ran = <int>[];
      BackupMigration step(int from) => (tables) {
        ran.add(from);
        return {
          for (final MapEntry(:key, :value) in tables.entries)
            key: [
              for (final row in value)
                {
                  ...row,
                  'steps': [...(row['steps'] as List? ?? const []), from],
                },
            ],
        };
      };
      final tables = decodeBackup(
        _backup(
          schema: 1,
          tables: {
            'programs': [
              {'id': 'p'},
            ],
          },
        ),
        schema: 4,
        // Pas de migration 2 → 3 : rien à transformer (colonne ajoutée nullable).
        migrations: {1: step(1), 3: step(3), 4: step(4)},
      );
      expect(ran, [1, 3]);
      expect(tables['programs']!.single['steps'], [1, 3]);
    });
  });
}
