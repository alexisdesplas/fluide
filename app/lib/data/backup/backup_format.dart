// Format de la sauvegarde v1 (AD-12) : un fichier JSON qui porte son nom de format, le numéro de schéma de la base
// et toutes ses tables, ligne à ligne, en valeurs SQL brutes.
//
//   {"format": "fluide-backup", "schema": 1, "exported_at": 1766300000000,
//    "tables": {"programs": [{"id": "…", "name": "…", "is_active": 1, "created_at": null}], …}}
//
// Le format est générique : une table ou une colonne ajoutée à la base part dans l'export sans code à écrire.
// Chaque migration de la base incrémente le schéma ; une migration de sauvegarde `from → from + 1` relit l'ancien
// numéro. Une migration absente n'a rien à transformer : une colonne ajoutée prend `null` ou sa valeur par défaut
// (`withDefault(Constant(…))`), comme à la migration de la base. Une colonne obligatoire sans défaut, un renommage, une
// table retirée ou des lignes que la migration de la base écrit elle-même demandent une migration de sauvegarde, avec la
// même règle : `migration_test.dart` compare les deux pour chaque schéma.
// Ce fichier est pur : il ne lit ni n'écrit la base.

import 'dart:convert';

/// Nom du format, écrit dans chaque sauvegarde.
const backupFormat = 'fluide-backup';

/// Lignes d'une sauvegarde : nom de table → lignes (nom de colonne → valeur SQL brute).
typedef BackupTables = Map<String, List<Map<String, Object?>>>;

/// Transforme les tables d'un schéma `from` en tables du schéma `from + 1`.
typedef BackupMigration = BackupTables Function(BackupTables tables);

/// Migrations de production, par schéma de départ. Un schéma absent n'a rien à transformer : 14 → 15 ajoute
/// `template_items.reference_session_id` et la référence d'avant (`previous_reference_weight_kg`, `_reps`, `_rpe`),
/// tous vides comme à la migration de la base (W7, E06-REQ-43.5) ; 15 → 16 ajoute `planned_weeks.weak_spot_reached` et
/// `physique_in_band`, vides, et les tables des badges : absentes, l'app garde les siennes (E06-REQ-66.4).
const Map<int, BackupMigration> backupMigrations = {
  8: _addOriginalTargets,
  10: _markReplacedByHand,
  12: _copySessionSnapshots,
  13: _markPerfectWeeks,
};

/// Part de l'objectif à partir de laquelle une semaine mesurée avant le schéma 14 est parfaite (W6, E06-REQ-34) :
/// 90 %, à l'arrondi près (9 séries sur 10 se gardent en 0,8999…). La même pour la base et pour une sauvegarde.
const perfectWeekShare = 0.9 - 1e-9;

/// 8 → 9 : les cibles d'origine de la PWA (E01-REQ-26.3), selon la règle de la migration v9 d'`app_database.dart`. Un
/// programme actif jamais regénéré : les cibles en usage sont celles d'origine. Une regénération écrit le même instant
/// dans le programme et le profil ; les cibles d'origine sont alors perdues.
BackupTables _addOriginalTargets(BackupTables tables) {
  final active = [
    for (final program in tables['programs'] ?? const <Map<String, Object?>>[])
      if (program['is_active'] == 1) program,
  ];
  final isRegenerated = (tables['profiles'] ?? const []).any(
    (profile) => active.any((p) => p['created_at'] != null && p['created_at'] == profile['updated_at']),
  );
  return {
    ...tables,
    'original_muscle_targets': [
      if (active.isNotEmpty && !isRegenerated)
        for (final setting in tables['muscle_settings'] ?? const <Map<String, Object?>>[])
          {'muscle': setting['muscle'], 'target_sets': setting['target_sets']},
    ],
  };
}

/// 10 → 11 : les exercices remplacés à la main (E05-REQ-23), selon la règle de la migration v11 d'`app_database.dart`.
BackupTables _markReplacedByHand(BackupTables tables) => {
  ...tables,
  if (tables['session_entries'] case final entries?)
    'session_entries': [
      for (final entry in entries)
        entry['swapped_from_exercise_id'] == null
            ? entry
            : {...entry, 'is_replaced_by_hand': entry['swap_reason'] == null ? null : 1},
    ],
};

/// 12 → 13 : le programme et le matériel copiés dans chaque séance (AD-15, AD-17), selon la règle de la migration v13
/// d'`app_database.dart` (`copySessionSnapshots`) : le programme de la séance type, le matériel de la PWA, sinon celui
/// réglé sur l'exercice. Les semaines mesurées gardent leur part, sans séries.
BackupTables _copySessionSnapshots(BackupTables tables) {
  final programOf = {
    for (final template in tables['session_templates'] ?? const <Map<String, Object?>>[])
      template['id']: template['program_id'],
  };
  final equipmentOf = {
    for (final setting in tables['exercise_settings'] ?? const <Map<String, Object?>>[])
      setting['exercise_id']: setting['equipment'],
  };
  return {
    ...tables,
    if (tables['sessions'] case final sessions?)
      'sessions': [
        for (final session in sessions)
          session['program_id'] != null ? session : {...session, 'program_id': programOf[session['template_id']]},
      ],
    if (tables['session_entries'] case final entries?)
      'session_entries': [
        for (final entry in entries)
          entry['equipment'] != null
              ? entry
              : {...entry, 'equipment': entry['equipment_override'] ?? equipmentOf[entry['exercise_id']]},
      ],
  };
}

/// 13 → 14 : la semaine parfaite (E06-REQ-34), selon la règle de la migration v14 d'`app_database.dart` : une semaine
/// déjà mesurée l'est si sa part atteint [perfectWeekShare] ; pas mesurée, elle reste vide.
BackupTables _markPerfectWeeks(BackupTables tables) => {
  ...tables,
  if (tables['planned_weeks'] case final weeks?)
    'planned_weeks': [
      for (final week in weeks)
        switch ((week['is_perfect'], week['fluide_goal'])) {
          (null, final num goal) => {...week, 'is_perfect': goal >= perfectWeekShare ? 1 : 0},
          _ => week,
        },
    ],
};

/// Pourquoi un fichier n'est pas importé.
enum BackupFailure {
  /// Coupé ou abîmé : JSON invalide, table inconnue, ligne invalide.
  unreadable,

  /// Ni une sauvegarde Fluide ni un export de la PWA.
  notFluideFile,

  /// Sauvegarde d'une version plus récente de l'app.
  newerSchema,
}

/// Le fichier est refusé : rien n'est importé.
class BackupException implements Exception {
  const BackupException(this.failure, [this.detail]);
  final BackupFailure failure;
  final String? detail;

  @override
  String toString() => 'BackupException(${failure.name}${detail == null ? '' : ': $detail'})';
}

/// Nom du fichier partagé : `fluide-backup-AAAA-MM-JJ.json`, à la date locale de l'export.
String backupFileName(DateTime localDate) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'fluide-backup-${localDate.year}-${two(localDate.month)}-${two(localDate.day)}.json';
}

/// Écrit une sauvegarde : format, schéma, instant de l'export (ms UTC) et tables dans l'ordre donné.
String encodeBackup({required int schema, required DateTime exportedAt, required BackupTables tables}) => jsonEncode({
  'format': backupFormat,
  'schema': schema,
  'exported_at': exportedAt.millisecondsSinceEpoch,
  'tables': tables,
});

/// Décode le contenu d'un fichier choisi. Un JSON invalide est « illisible » s'il commence par `{` (fichier coupé),
/// « inconnu » sinon (une photo, un texte). Un caractère de remplacement U+FFFD, laissé par une lecture UTF-8
/// tolérante, signale un fichier qui n'est pas en UTF-8 : la sauvegarde et la PWA écrivent toujours en UTF-8, et
/// l'importer abîmerait les noms ; il est « inconnu ». Lève [BackupException].
Object? decodeImportJson(String content) {
  if (content.contains('\uFFFD')) {
    throw const BackupException(BackupFailure.notFluideFile, 'fichier hors UTF-8');
  }
  final text = content.startsWith('\uFEFF') ? content.substring(1) : content;
  try {
    return jsonDecode(text);
  } on FormatException catch (e) {
    final failure = text.trimLeft().startsWith('{') ? BackupFailure.unreadable : BackupFailure.notFluideFile;
    throw BackupException(failure, e.message);
  }
}

/// Le JSON décodé est-il une sauvegarde v1 ?
bool isBackup(Object? root) => root is Map<String, Object?> && root['format'] == backupFormat;

/// Lit une sauvegarde décodée au [schema] de l'app : vérifie le format et le schéma, applique les [migrations]
/// du schéma du fichier jusqu'à celui de l'app, et rend les lignes par table. Lève [BackupException].
BackupTables decodeBackup(
  Object? root, {
  required int schema,
  Map<int, BackupMigration> migrations = backupMigrations,
}) {
  if (!isBackup(root)) throw const BackupException(BackupFailure.notFluideFile);
  root as Map<String, Object?>;
  final fileSchema = root['schema'];
  if (fileSchema is! int || fileSchema < 1) {
    throw BackupException(BackupFailure.unreadable, 'schema: $fileSchema');
  }
  if (fileSchema > schema) throw BackupException(BackupFailure.newerSchema, 'schema $fileSchema > $schema');
  final rawTables = root['tables'];
  if (rawTables is! Map<String, Object?>) throw const BackupException(BackupFailure.unreadable, 'tables');
  BackupTables tables = {};
  for (final MapEntry(key: name, value: rows) in rawTables.entries) {
    if (rows is! List) throw BackupException(BackupFailure.unreadable, 'table $name');
    tables[name] = [
      for (final row in rows)
        if (row is Map<String, Object?>)
          Map.of(row)
        else
          throw BackupException(BackupFailure.unreadable, 'ligne de $name'),
    ];
  }
  for (var from = fileSchema; from < schema; from++) {
    if (migrations[from] case final migrate?) tables = migrate(tables);
  }
  return tables;
}
