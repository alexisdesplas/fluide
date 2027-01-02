// Sauvegarde et import des données de l'utilisateur (E01-REQ-18, 20 à 23, INV-1, INV-5, INV-6).
// Lire un fichier n'écrit rien ; écrire remplace tout d'un bloc, dans une seule transaction.
// Aucun appel réseau : le fichier exporté ne quitte le téléphone que par la feuille de partage.

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../pwa_import/import_issue.dart';
import '../../pwa_import/pwa_translator.dart';
import '../../utils/result.dart';
import '../backup/backup_format.dart';
import '../backup/backup_format.dart' as format show backupMigrations;
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/import_completion.dart';
import '../models/import_summary.dart';
import '../models/imported_data.dart';
import 'block_repository.dart';
import 'block_review_repository.dart';
import 'explanation_repository.dart' show Explanation;
import 'settings_repository.dart' show plannedWeekKey;
import 'week_repository.dart';

/// Fichier lu en entier et validé, prêt à remplacer les données de l'app.
sealed class ImportFile {
  const ImportFile();

  /// Ce qui sera écrit, compté.
  ImportSummary get summary;

  /// Ce qui ne sera pas repris, avec sa raison (export PWA seulement).
  List<ImportIssue> get issues;
}

/// Export de la PWA, traduit au modèle v1.
final class PwaImportFile extends ImportFile {
  PwaImportFile(this.pwa) : summary = ImportSummary.fromData(pwa.data);
  final PwaImport pwa;

  @override
  final ImportSummary summary;

  @override
  List<ImportIssue> get issues => pwa.issues;
}

/// Sauvegarde v1, migrée au schéma de l'app : ses lignes par table, valeurs SQL exactes.
final class BackupImportFile extends ImportFile {
  const BackupImportFile(this.rows, this.summary);
  final Map<TableInfo, List<Insertable>> rows;

  @override
  final ImportSummary summary;

  @override
  List<ImportIssue> get issues => const [];
}

class ImportRepository {
  ImportRepository(
    this._db,
    this._catalogue, {
    int? backupSchema,
    this._backupMigrations = format.backupMigrations,
    DateTime Function()? now,
  }) : _backupSchema = backupSchema ?? _db.schemaVersion,
       _now = now ?? DateTime.now;

  final AppDatabase _db;
  final Catalogue _catalogue;

  /// Numéro de schéma écrit à l'export et attendu à l'import : celui de la base (AD-12).
  final int _backupSchema;
  final Map<int, BackupMigration> _backupMigrations;
  final DateTime Function() _now;

  /// Écrit toutes les tables de la base dans une sauvegarde (E01-REQ-20.1, 20.2). N'envoie rien.
  Future<Result<String>> exportBackup() async {
    try {
      final BackupTables tables = {};
      // Une transaction : toutes les tables lues dans le même état.
      await _db.transaction(() async {
        for (final table in [..._db.userTablesLeavesFirst.reversed, ..._db.badgeTables]) {
          final keys = [for (final c in table.$primaryKey) c.escapedNameFor(SqlDialect.sqlite)];
          final order = keys.isEmpty ? '' : ' ORDER BY ${keys.join(', ')}';
          final rows = await _db
              .customSelect('SELECT * FROM "${table.actualTableName}"$order', readsFrom: {table})
              .get();
          tables[table.actualTableName] = [for (final row in rows) row.data];
        }
      });
      return Result.ok(encodeBackup(schema: _backupSchema, exportedAt: _now(), tables: tables));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Lit tout le fichier choisi, sans rien écrire : sauvegarde v1 ou export de la PWA.
  /// Erreur : [BackupException] avec la raison du refus (illisible, inconnu, schéma plus récent).
  Result<ImportFile> readFile(String content) {
    try {
      final root = decodeImportJson(content);
      if (isBackup(root)) return Result.ok(_readBackup(root));
      try {
        return Result.ok(PwaImportFile(translatePwaRoot(root, _catalogue, now: _now)));
      } on PwaImportException catch (e) {
        throw BackupException(switch (e.failure) {
          PwaImportFailure.notPwaExport => BackupFailure.notFluideFile,
          PwaImportFailure.unreadableFile => BackupFailure.unreadable,
        }, e.detail);
      }
    } on BackupException catch (e) {
      return Result.error(e);
    }
  }

  BackupImportFile _readBackup(Object? root) {
    final BackupTables tables;
    try {
      tables = decodeBackup(root, schema: _backupSchema, migrations: _backupMigrations);
    } on BackupException {
      rethrow;
    } on Object catch (e) {
      // Une migration qui ne retrouve pas ce qu'elle attend : le fichier est abîmé.
      throw BackupException(BackupFailure.unreadable, '$e');
    }
    final byName = {for (final t in _db.backupTables) t.actualTableName: t};
    final rows = <TableInfo, List<Insertable>>{};
    final dataRows = <String, List<Object>>{};
    for (final MapEntry(key: name, value: tableRows) in tables.entries) {
      final table = byName[name];
      if (table == null) throw BackupException(BackupFailure.unreadable, 'table inconnue : $name');
      final inserts = rows[table] = [];
      final data = dataRows[name] = [];
      for (final row in tableRows) {
        final Object mapped;
        try {
          final full = _withDefaults(table, row);
          _checkTypes(table, full);
          mapped = table.map(full) as Object;
          // Valeurs relues telles que la base les écrira, `null` compris : `toCompanion(false)` garde chaque colonne
          // présente. Appel dynamique : drift génère `toCompanion` sur chaque ligne sans le déclarer dans DataClass,
          // et l'insertion exige le type exact de la table (un RawValuesInsertable non typé est refusé).
          inserts.add((mapped as dynamic).toCompanion(false) as Insertable);
        } on Object catch (e) {
          throw BackupException(BackupFailure.unreadable, '$name : $e');
        }
        data.add(mapped);
      }
    }
    return BackupImportFile(rows, ImportSummary.fromRows(_db, dataRows));
  }

  /// Chaque valeur a le type SQL de sa colonne : pas de nombre à virgule tronqué dans un entier.
  /// Colonne absente d'une sauvegarde plus ancienne : sa valeur par défaut, comme la migration de la base
  /// (`addColumn`) la donne aux lignes déjà là. Une colonne obligatoire sans défaut reste absente : refusée.
  static Map<String, Object?> _withDefaults(TableInfo table, Map<String, Object?> row) {
    final full = Map.of(row);
    for (final column in table.$columns) {
      if (full.containsKey(column.name)) continue;
      if (column.defaultValue case Constant(:final value)) full[column.name] = value is bool ? (value ? 1 : 0) : value;
    }
    return full;
  }

  /// Une colonne que la table n'a pas : fichier abîmé (une colonne retirée se traite dans une migration).
  static void _checkTypes(TableInfo table, Map<String, Object?> row) {
    final names = {for (final c in table.$columns) c.name};
    for (final key in row.keys) {
      if (!names.contains(key)) throw FormatException('colonne inconnue : $key');
    }
    for (final column in table.$columns) {
      final value = row[column.name];
      if (value == null) continue;
      final ok = switch (column.type) {
        DriftSqlType.string => value is String,
        DriftSqlType.int || DriftSqlType.bigInt || DriftSqlType.dateTime => value is int,
        DriftSqlType.double => value is num,
        DriftSqlType.bool => value == 0 || value == 1,
        _ => true,
      };
      if (!ok) throw FormatException('${column.name} : $value');
    }
  }

  /// L'app contient-elle déjà des données ? Si oui, l'import demande confirmation (E01-REQ-18.1).
  Future<Result<bool>> hasUserData() async {
    try {
      return Result.ok(await _db.hasUserData());
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Remplace toutes les données par celles d'un fichier lu par [readFile] (E01-REQ-21.1), d'un bloc.
  Future<Result<void>> replaceWith(ImportFile file) => switch (file) {
    PwaImportFile(:final pwa) => replaceAll(pwa.data),
    BackupImportFile(:final rows) => _replaceInTransaction((b) {
      for (final table in _db.userTablesLeavesFirst.reversed) {
        if (rows[table] case final tableRows? when tableRows.isNotEmpty) {
          b.insertAll(table, tableRows, mode: table == _db.seenExplanations ? InsertMode.insertOrIgnore : null);
        }
      }
      // Niveaux annoncés : ceux de l'app restent annoncés. Début du décompte : le plus ancien des deux, pour que
      // restaurer une sauvegarde après un réimport garde la même date (E06-REQ-66.4).
      if (rows[_db.badgeAnnouncements] case final announced?) {
        b.insertAll(_db.badgeAnnouncements, announced, mode: InsertMode.insertOrIgnore);
      }
      for (final row in (rows[_db.badgeSettings] ?? const []).whereType<BadgeSettingsCompanion>()) {
        b.customStatement(
          'INSERT INTO badge_settings (id, since_week) VALUES (1, ?) '
          'ON CONFLICT (id) DO UPDATE SET since_week = MIN(since_week, excluded.since_week)',
          [row.sinceWeek.value],
        );
      }
    }),
  };

  /// Efface toutes les données de l'utilisateur et écrit celles de l'import, dans une seule transaction :
  /// si une écriture échoue, la base reste celle d'avant. Les semaines passées de la PWA sont mesurées aussitôt, avec Ta
  /// semaine et les cibles du fichier (E04-REQ-19.2). Ces cibles sont aussi gardées comme cibles d'origine
  /// (E01-REQ-26.1). Chaque séance reprise reçoit son programme et le matériel de ses exercices, comme au lancement
  /// (E06-REQ-51.2, 57.1). Les deloads, les blocs passés et les mouvements choisis de la PWA sont écrits aussi
  /// (E06-REQ-70 à 72).
  Future<Result<void>> replaceAll(ImportedData data) => _replaceInTransaction(
    (b) {
      if (data.weekSetting case final week?) b.insert(_db.weekSettings, week);
      b.insertAll(_db.places, data.places);
      b.insertAll(_db.circuits, data.circuits);
      b.insertAll(_db.muscleSettings, data.muscleSettings);
      b.insertAll(_db.originalMuscleTargets, [
        for (final m in data.muscleSettings) OriginalMuscleTarget(muscle: m.muscle, targetSets: m.targetSets),
      ]);
      b.insertAll(_db.exerciseSettings, data.exerciseSettings);
      b.insertAll(_db.programs, data.programs);
      b.insertAll(_db.sessionTemplates, data.sessionTemplates);
      b.insertAll(_db.programWeekDays, data.programWeekDays);
      b.insertAll(_db.templateItems, data.templateItems);
      b.insertAll(_db.sessions, data.sessions);
      b.insertAll(_db.sessionEntries, data.sessionEntries);
      b.insertAll(_db.workoutSets, data.sets);
      b.insertAll(_db.blocks, data.blocks);
    },
    then: () async {
      // Les blocs repris de la PWA s'arrêtent à leur deload : un bloc commence cette semaine si aucun ne la couvre.
      await ensureImportedBlockStarted(_db, _now());
      await _db.copySessionSnapshots();
      await recordDueMeasures(_db, _catalogue, _now());
      await _showHistoryIn();
    },
  );

  /// Progress montre de nouveau « Your history is in » (E06-REQ-32.7) : un import neuf ou complété l'a changé.
  Future<void> _showHistoryIn() =>
      (_db.delete(_db.seenExplanations)..where((e) => e.key.equals(Explanation.historyIn.key))).go();

  // ——— Compléter une base déjà importée (AD-20, E06-REQ-73)

  /// Ce que le mode « compléter » ajouterait, sans rien écrire : le même calcul que [complete], annulé.
  Future<Result<ImportCompletion>> previewCompletion(PwaImportFile file) => _complete(file.pwa, dryRun: true);

  /// Complète la base avec ce que l'export apporte de plus, dans une seule transaction : deloads, blocs passés,
  /// mouvements choisis, puis la remesure des semaines supposées. Aucune séance ni série n'est créée, effacée ou
  /// modifiée, hormis `is_deload` qui passe de faux à vrai ; rejoué, il laisse la base dans le même état.
  Future<Result<ImportCompletion>> complete(PwaImportFile file) => _complete(file.pwa, dryRun: false);

  Future<Result<ImportCompletion>> _complete(PwaImport pwa, {required bool dryRun}) async {
    try {
      final completion = await _db.transaction(() async {
        final completion = await _writeCompletion(pwa, _now());
        // L'aperçu annule la transaction : l'exception la fait revenir en arrière et porte le bilan.
        if (dryRun) throw _DryRun(completion);
        return completion;
      });
      return Result.ok(completion);
    } on _DryRun catch (dry) {
      return Result.ok(dry.completion);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  Future<ImportCompletion> _writeCompletion(PwaImport pwa, DateTime now) async {
    final completion = pwa.completion;

    // Séances retrouvées par leur instant de début exact (E06-REQ-73.1) ; les autres sont laissées de côté (73.3).
    final fileStarts = {for (final s in pwa.data.sessions) s.startedAt};
    final appSessions = await (_db.select(_db.sessions)..where((s) => s.startedAt.isIn(fileStarts))).get();
    final foundStarts = {for (final s in appSessions) s.startedAt};
    final missing = [
      for (final at in fileStarts)
        if (!foundStarts.contains(at)) DateTime.fromMillisecondsSinceEpoch(at),
    ]..sort();

    // Deloads : seulement de faux à vrai (E06-REQ-70.1).
    final newDeloads = [
      for (final s in appSessions)
        if (!s.isDeload && completion.deloadStartedAts.contains(s.startedAt)) s,
    ];
    if (newDeloads.isNotEmpty) {
      await (_db.update(_db.sessions)..where((s) => s.id.isIn([for (final s in newDeloads) s.id]))).write(
        const SessionsCompanion(isDeload: Value(true)),
      );
    }

    // Blocs passés : ceux qui finissent avant le premier bloc de l'app, qui ne change pas (E06-REQ-71.5, W4). Le bloc en
    // cours ne suffit plus : chaque semaine manquée le fait repartir plus tard (E06-REQ-76.2).
    final before = await readTrainingBlocks(_db);
    final current = blockAt(before, now);
    final fromFile = {for (final b in completion.blocks) b.startWeek};
    final known = {for (final b in await _db.select(_db.blocks).get()) b.startWeek};
    final appStarts = [
      for (final b in before)
        if (!fromFile.contains(plannedWeekKey(b.startWeek))) weekStart(b.startWeek),
    ];
    final firstApp = appStarts.isEmpty ? current?.start : appStarts.reduce((a, b) => a.isBefore(b) ? a : b);
    final added = [
      for (final b in completion.blocks)
        if (!known.contains(b.startWeek) &&
            b.deloadWeek != null &&
            (firstApp == null || DateTime.parse(b.deloadWeek!).isBefore(firstApp)))
          b,
    ];
    for (final b in added) {
      await _db.into(_db.blocks).insert(b, mode: InsertMode.insertOrIgnore);
    }
    final after = await readTrainingBlocks(_db);

    // Mouvements choisis : seulement si l'app n'en a aucun (E06-REQ-72.2).
    final appFocus = await (_db.select(_db.exerciseSettings)..where((s) => s.focusedAt.isNotNull())).get();
    var addedFocus = 0;
    if (appFocus.isEmpty) {
      for (final (rank, id) in completion.focus.indexed) {
        final focusedAt = Value<int?>(now.millisecondsSinceEpoch + rank);
        final updated = await (_db.update(
          _db.exerciseSettings,
        )..where((s) => s.exerciseId.equals(id))).write(ExerciseSettingsCompanion(focusedAt: focusedAt));
        if (updated == 0) {
          await _db
              .into(_db.exerciseSettings)
              .insert(ExerciseSettingsCompanion.insert(exerciseId: id, focusedAt: focusedAt));
        }
        addedFocus++;
      }
    }

    // Semaines supposées remesurées aux cibles d'origine, divisées en deload (E06-REQ-73.4).
    final original = {for (final t in await _db.select(_db.originalMuscleTargets).get()) t.muscle: t.targetSets};
    var remeasured = 0;
    for (final week in await (_db.select(_db.plannedWeeks)..where((w) => w.isAssumed.equals(true))).get()) {
      await recordWeekMeasure(
        _db,
        _catalogue,
        DateTime.parse(week.weekStart),
        targets: original.isEmpty ? null : original,
      );
      final measured = await (_db.select(
        _db.plannedWeeks,
      )..where((w) => w.weekStart.equals(week.weekStart))).getSingle();
      if ((measured.fluideGoal, measured.goalDoneSets, measured.goalTargetSets, measured.isComplete) !=
          (week.fluideGoal, week.goalDoneSets, week.goalTargetSets, week.isComplete)) {
        remeasured++;
      }
    }

    // L'aperçu annule la transaction : seul le mode « compléter » remet le bandeau de Progress.
    await _showHistoryIn();

    final addedBlocks = [
      for (final b in added)
        CompletedBlock(
          start: DateTime.parse(b.startWeek),
          deloadWeek: DateTime.parse(b.deloadWeek!),
          trainingWeeks: blockAt(after, DateTime.parse(b.deloadWeek!))!.trainingWeeks,
        ),
    ];
    final deloadWeeks = {
      for (final s in newDeloads) weekStart(DateTime.fromMillisecondsSinceEpoch(s.startedAt)),
      for (final b in addedBlocks) b.deloadWeek,
    }.toList()..sort();

    // Semaines avec une séance que les blocs ajoutés laissent hors bloc (W4) : entre deux blocs.
    final outside = <DateTime>[];
    if (addedBlocks.isNotEmpty) {
      final from = addedBlocks.first.start.millisecondsSinceEpoch;
      final trained = {
        for (final s in await (_db.select(_db.sessions)..where((s) => s.startedAt.isBiggerOrEqualValue(from))).get())
          weekStart(DateTime.fromMillisecondsSinceEpoch(s.startedAt)),
      };
      outside.addAll(trained.where((monday) => monday.isBefore(weekStart(now)) && blockAt(after, monday) == null));
      outside.sort();
    }

    return ImportCompletion(
      fileSessions: fileStarts.length,
      foundSessions: foundStarts.length,
      missingSessions: missing,
      deloadWeeks: deloadWeeks,
      addedBlocks: addedBlocks,
      weeksOutsideBlock: outside,
      remeasuredWeeks: remeasured,
      fileFocus: completion.focus.length,
      addedFocus: addedFocus,
      keptFocus: completion.focus.isEmpty ? 0 : appFocus.length,
      currentBlockStart: blockAt(after, now)?.start,
      appHasSessions: foundStarts.isNotEmpty || (await (_db.select(_db.sessions)..limit(1)).get()).isNotEmpty,
    );
  }

  /// [insert] écrit les données, [then] les mesure. Un programme repris sans bloc en commence un entre les deux
  /// (E06-REQ-02) : la PWA, une sauvegarde d'avant le schéma 10. Une sauvegarde faite entre un bilan et le lundi suivant
  /// applique les ajustements acceptés dès qu'ils sont dus (E06-REQ-28).
  Future<Result<void>> _replaceInTransaction(void Function(Batch batch) insert, {Future<void> Function()? then}) async {
    try {
      await _db.transaction(() async {
        for (final table in _db.userTablesLeavesFirst) {
          // Une explication déjà vue le reste : elle ne revient pas après un import (E04-REQ-20.1).
          if (table == _db.seenExplanations) continue;
          await _db.delete(table).go();
        }
        await _db.batch(insert);
        await ensureBlockStarted(_db, _now());
        await applyDueAdjustments(_db, _catalogue, _now());
        await then?.call();
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}

/// Fin d'un aperçu du mode « compléter » : annule sa transaction en portant le bilan.
class _DryRun implements Exception {
  const _DryRun(this.completion);
  final ImportCompletion completion;
}
