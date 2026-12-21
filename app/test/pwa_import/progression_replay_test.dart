// Rejeu de la progression (E03) sur l'historique réel d'Alexis : l'export PWA est importé, puis chaque séance faite
// passe, dans l'ordre, par le calcul de la fin de séance (moteur, `nextLoadFor`) pour chaque élément de séance type
// qui fait l'exercice en séries. Une ligne CSV par calcul, à comparer avec `progressFrom` de la PWA par un script
// hors dépôt.
//
// Ni l'export ni le CSV ne sont dans le dépôt : l'export est lu par FLUIDE_PWA_EXPORT (sans elle, le test est ignoré),
// le CSV est écrit dans FLUIDE_REPLAY_DIR (à défaut, le dossier temporaire du système).
//
//   FLUIDE_PWA_EXPORT=/chemin/vers/fluide-export.json FLUIDE_REPLAY_DIR=/hors/du/depot \
//     flutter test test/pwa_import/progression_replay_test.dart

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/models/workout.dart';
import 'package:fluide/data/repositories/import_repository.dart';
import 'package:fluide/data/repositories/load_measures_repository.dart';
import 'package:fluide/data/repositories/workout_repository.dart';
import 'package:fluide/pwa_import/pwa_translator.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/pwa_export.dart';

String _csv(Object? value) {
  final text = value?.toString() ?? '';
  return text.contains(RegExp('[",\n]')) ? '"${text.replaceAll('"', '""')}"' : text;
}

void main() {
  final path = Platform.environment['FLUIDE_PWA_EXPORT'];
  final skip = path == null || path.isEmpty ? 'FLUIDE_PWA_EXPORT non défini : export réel absent' : null;

  test('replays the real history session by session and writes the CSV', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final Catalogue catalogue = loadTestCatalogue();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final imported = translatePwaExport(File(path!).readAsStringSync(), catalogue);
    expect(await ImportRepository(db, catalogue).replaceAll(imported.data), isA<Ok<void>>());

    final settings = {for (final s in await db.select(db.exerciseSettings).get()) s.exerciseId: s};
    final templateNames = {for (final t in await db.select(db.sessionTemplates).get()) t.id: t.name};
    final items = await (db.select(
      db.templateItems,
    )..where((i) => i.format.equalsValue(ExerciseFormat.series) & i.exerciseId.isNotNull())).get();
    final sessions = await (db.select(db.sessions)..orderBy([(s) => OrderingTerm(expression: s.startedAt)])).get();

    final rows = <List<Object?>>[];
    for (final session in sessions) {
      final entries =
          await (db.select(db.sessionEntries)
                ..where((e) => e.sessionId.equals(session.id))
                ..orderBy([(e) => OrderingTerm(expression: e.position)]))
              .get();
      // Comme la fin de séance : séries par exercice, entrées en séries hors tempo ; matériel de la dernière entrée.
      final done = <String, List<NotedSet>>{};
      final equipmentOf = <String, Equipment>{};
      for (final e in entries) {
        final exerciseId = e.exerciseId;
        if (exerciseId == null || e.format != ExerciseFormat.series || e.isTempo) continue;
        final sets =
            await (db.select(db.workoutSets)
                  ..where((s) => s.entryId.equals(e.id))
                  ..orderBy([(s) => OrderingTerm(expression: s.position)]))
                .get();
        if (sets.isEmpty) continue;
        done.putIfAbsent(exerciseId, () => []).addAll([
          for (final s in sets)
            NotedSet(
              id: s.id,
              position: s.position,
              weightKg: s.weightKg,
              reps: s.reps,
              pulleyRatio: s.pulleyRatio,
              rpe: s.rpe,
            ),
        ]);
        equipmentOf[exerciseId] =
            e.equipmentOverride ??
            settings[exerciseId]?.equipment ??
            catalogue.byId(exerciseId)?.equipment ??
            Equipment.barbell;
      }
      for (final MapEntry(key: exerciseId, value: sets) in done.entries) {
        final setting = settings[exerciseId];
        final from = setting?.stackFromLbs, step = setting?.stackStepLbs;
        final stack = from != null && step != null ? StackSetting(fromLbs: from, stepLbs: step) : null;
        final equipment = equipmentOf[exerciseId]!;
        for (final item in items.where((i) => i.exerciseId == exerciseId)) {
          final next = nextLoadFor(
            sets,
            plannedSets: item.sets,
            repsMin: item.repsMin,
            repsMax: item.repsMax,
            equipment: equipment,
            stack: stack,
            pulleyRatio: setting?.pulleyRatio,
          );
          expect(
            weightScale(equipment, stack: stack).any((w) => (w - next.weightKg).abs() < 0.001),
            isTrue,
            reason: '${catalogue.byId(exerciseId)?.name} : ${next.weightKg} kg hors des pas du matériel',
          );
          rows.add([
            session.startedAt,
            DateTime.fromMillisecondsSinceEpoch(session.startedAt).toIso8601String(),
            session.name,
            templateNames[item.templateId],
            item.position,
            exerciseId,
            catalogue.byId(exerciseId)?.name ?? exerciseId,
            equipment.key,
            setting?.pulleyRatio ?? 1,
            sets.map((s) => '${s.weightKg}x${s.reps}${s.rpe == null ? '' : '@${s.rpe}'}').join(' '),
            item.sets,
            item.repsMin,
            item.repsMax,
            next.weightKg,
            next.reps,
            next.hint.name,
          ]);
        }
      }
    }
    expect(rows, isNotEmpty, reason: 'at least one exercise of the history is in a template');

    final dir = Directory(Platform.environment['FLUIDE_REPLAY_DIR'] ?? '${Directory.systemTemp.path}/fluide-replay');
    dir.createSync(recursive: true);
    final file = File('${dir.path}/progression-replay.csv');
    const header = [
      'started_at_ms',
      'started_at',
      'session',
      'template',
      'item_position',
      'exercise_id',
      'exercise',
      'equipment',
      'pulley_ratio',
      'sets',
      'planned_sets',
      'reps_min',
      'reps_max',
      'next_weight_kg',
      'next_reps',
      'hint',
    ];
    file.writeAsStringSync([header, ...rows].map((r) => r.map(_csv).join(',')).join('\n'));

    // Mesures sur l'historique importé : pas de charge proposée (hors du taux), RPE 10 par semaine.
    final measures = LoadMeasuresRepository(db);
    final acceptance = switch (await measures.weightAcceptance()) {
      Ok(:final value) => value,
      Error(:final error) => throw StateError('$error'),
    };
    expect(acceptance.proposed, 0, reason: 'imported Séances have no proposed load');
    final rpe10 = switch (await measures.rpe10ByWeek()) {
      Ok(:final value) => value,
      Error(:final error) => throw StateError('$error'),
    };
    // ignore: avoid_print
    print(
      'Rejeu : ${rows.length} calculs sur ${sessions.length} séances → ${file.path}\n'
      'Séries RPE 10 par semaine : ${rpe10.entries.map((e) => '${e.key.toIso8601String().substring(0, 10)} : ${e.value}').join(', ')}',
    );
  }, skip: skip);
}
