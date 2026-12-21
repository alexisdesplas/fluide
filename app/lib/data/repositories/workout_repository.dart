// Séance en cours et séries (propriétaire : E02). Chaque série est écrite dès qu'elle est notée (INV-3) ;
// la ligne `active_workouts` marque la séance pas encore terminée, son exercice à faire et son repos (AD-10).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart' hide adjustRest;
import 'package:fluide_engine/fluide_engine.dart' as engine show adjustRest;
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/workout.dart';

/// Ce qui empêche une action de séance, hors panne d'écriture.
enum WorkoutFailure { alreadyRunning, templateNotFound, emptyTemplate, noActiveWorkout, setNotFound }

class WorkoutException implements Exception {
  const WorkoutException(this.failure);
  final WorkoutFailure failure;

  @override
  String toString() => 'WorkoutException(${failure.name})';
}

class WorkoutRepository {
  WorkoutRepository(this._db, this._catalogue, {Now? now}) : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final Catalogue _catalogue;
  final Now _now;
  static const _uuid = Uuid();

  /// Appelé à la fin de chaque transaction, avant qu'elle soit validée : un test y lève une erreur
  /// pour prouver que rien n'est écrit (« launch », « noteSet », « finish »).
  @visibleForTesting
  Future<void> Function(String operation)? beforeCommit;

  static const _activeId = 1;

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  Future<void> _commitPoint(String operation) async {
    if (beforeCommit case final hook?) await hook(operation);
  }

  Future<ActiveWorkoutRow?> _activeRow() =>
      (_db.select(_db.activeWorkouts)..where((a) => a.id.equals(_activeId))).getSingleOrNull();

  Future<ActiveWorkoutRow> _requireActive() async =>
      await _activeRow() ?? (throw const WorkoutException(WorkoutFailure.noActiveWorkout));

  Future<void> _updateActive(ActiveWorkoutsCompanion changes) =>
      (_db.update(_db.activeWorkouts)..where((a) => a.id.equals(_activeId))).write(changes);

  // ——— Lancer (AD-7)

  /// Crée la Séance qui copie la séance type [templateId] et la marque en cours, en une transaction.
  /// Renvoie l'id de la Séance.
  Future<Result<String>> launch(String templateId) => _guard(
    () => _db.transaction(() async {
      if (await _activeRow() != null) throw const WorkoutException(WorkoutFailure.alreadyRunning);
      final template = await (_db.select(
        _db.sessionTemplates,
      )..where((t) => t.id.equals(templateId))).getSingleOrNull();
      if (template == null) throw const WorkoutException(WorkoutFailure.templateNotFound);
      final items =
          await (_db.select(_db.templateItems)
                ..where((i) => i.templateId.equals(templateId))
                ..orderBy([(i) => OrderingTerm(expression: i.position)]))
              .get();
      if (items.isEmpty) throw const WorkoutException(WorkoutFailure.emptyTemplate);

      final sessionId = _uuid.v4();
      await _db
          .into(_db.sessions)
          .insert(
            SessionsCompanion.insert(
              id: sessionId,
              templateId: Value(template.id),
              name: template.name,
              placeId: await _gymPlaceId(),
              startedAt: _now().millisecondsSinceEpoch,
            ),
          );
      final entryIds = <String>[];
      for (final (position, item) in items.indexed) {
        final id = _uuid.v4();
        entryIds.add(id);
        await _db
            .into(_db.sessionEntries)
            .insert(
              SessionEntriesCompanion.insert(
                id: id,
                sessionId: sessionId,
                position: position,
                exerciseId: Value(item.exerciseId),
                circuitId: Value(item.circuitId),
                format: item.format,
                workSeconds: Value(item.workSeconds),
                plannedSets: Value(item.sets),
                repsMin: Value(item.repsMin),
                repsMax: Value(item.repsMax),
                restSeconds: Value(item.restSeconds),
                plannedWeightKg: Value(item.referenceWeightKg),
                groupKey: Value(item.groupKey),
                rounds: Value(item.rounds),
                everySeconds: Value(item.everySeconds),
                offSeconds: Value(item.offSeconds),
                timeSeconds: Value(item.timeSeconds),
              ),
            );
      }
      await _db
          .into(_db.activeWorkouts)
          .insert(
            ActiveWorkoutsCompanion.insert(
              id: const Value(_activeId),
              sessionId: sessionId,
              currentEntryId: Value(entryIds.first),
            ),
          );
      await _commitPoint('launch');
      return sessionId;
    }),
  );

  /// Le lieu de la séance : la salle tant que les lieux n'existent pas (E05). Créée si elle manque.
  Future<String> _gymPlaceId() async {
    final gym = await (_db.select(_db.places)..where((p) => p.kind.equalsValue(PlaceKind.gym))).getSingleOrNull();
    if (gym != null) return gym.id;
    final id = _uuid.v4();
    await _db
        .into(_db.places)
        .insert(
          PlacesCompanion.insert(
            id: id,
            kind: PlaceKind.gym,
            equipmentFamilies: Equipment.values,
            extras: const ['bench', 'incline', 'pullup', 'dips'],
          ),
        );
    return id;
  }

  // ——— Lire

  /// La séance en cours, ou null.
  Future<Result<CurrentWorkout?>> loadActive() => _guard(_readActive);

  /// La séance en cours, relue à chaque changement des tables qui la composent (AD-1).
  Stream<Result<CurrentWorkout?>> watchActive() async* {
    yield await loadActive();
    final updates = _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.activeWorkouts,
        _db.sessions,
        _db.sessionEntries,
        _db.workoutSets,
        _db.exerciseSettings,
      ]),
    );
    await for (final _ in updates) {
      yield await loadActive();
    }
  }

  /// Une séance est-elle en cours ? (ouverture directe sur l'écran de séance au démarrage, E02-REQ-25)
  Future<Result<bool>> hasActive() => _guard(() async => await _activeRow() != null);

  Future<CurrentWorkout?> _readActive() async {
    final active = await _activeRow();
    if (active == null) return null;
    final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(active.sessionId))).getSingle();
    return CurrentWorkout(
      sessionId: session.id,
      name: session.name,
      startedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
      entries: await _readEntries(session.id),
      currentEntryId: active.currentEntryId,
      restEndsAt: active.restEndsAt == null ? null : DateTime.fromMillisecondsSinceEpoch(active.restEndsAt!),
      restSeconds: active.restSeconds,
    );
  }

  Future<List<WorkoutEntry>> _readEntries(String sessionId) async {
    final entries =
        await (_db.select(_db.sessionEntries)
              ..where((e) => e.sessionId.equals(sessionId))
              ..orderBy([(e) => OrderingTerm(expression: e.position)]))
            .get();
    final entryIds = [for (final e in entries) e.id];
    final sets =
        await (_db.select(_db.workoutSets)
              ..where((s) => s.entryId.isIn(entryIds))
              ..orderBy([(s) => OrderingTerm(expression: s.position)]))
            .get();
    final circuits = {for (final c in await _db.select(_db.circuits).get()) c.id: c};
    final settings = {for (final s in await _db.select(_db.exerciseSettings).get()) s.exerciseId: s};

    WorkoutEntry entryOf(SessionEntry e) {
      final exercise = e.exerciseId == null ? null : _catalogue.byId(e.exerciseId!);
      final circuit = e.circuitId == null ? null : circuits[e.circuitId!];
      final setting = settings[e.exerciseId];
      final from = setting?.stackFromLbs, step = setting?.stackStepLbs;
      return WorkoutEntry(
        id: e.id,
        position: e.position,
        exerciseId: e.exerciseId,
        // Un id absent du catalogue s'affiche tel quel, sans planter.
        name: exercise?.name ?? circuit?.name ?? e.exerciseId ?? '',
        equipment:
            e.equipmentOverride ?? setting?.equipment ?? exercise?.equipment ?? circuit?.equipment ?? Equipment.barbell,
        format: e.format,
        isCircuit: e.circuitId != null,
        plannedSets: e.plannedSets,
        repsMin: e.repsMin,
        repsMax: e.repsMax,
        restSeconds: e.restSeconds,
        plannedWeightKg: e.plannedWeightKg,
        groupKey: e.groupKey,
        pulleyRatio: setting?.pulleyRatio,
        stack: from != null && step != null ? StackSetting(fromLbs: from, stepLbs: step) : null,
        photoAssets: exercise?.photoAssets ?? const [],
        sets: [
          for (final s in sets)
            if (s.entryId == e.id)
              NotedSet(
                id: s.id,
                position: s.position,
                weightKg: s.weightKg,
                pulleyRatio: s.pulleyRatio,
                reps: s.reps,
                rpe: s.rpe,
              ),
        ],
      );
    }

    return [for (final e in entries) entryOf(e)];
  }

  // ——— Séries (AD-6, INV-3)

  /// Écrit la série dès qu'elle est notée. Quand l'exercice a toutes ses séries, l'exercice suivant devient
  /// celui à faire, dans la même transaction : une fermeture de l'app reprend au bon endroit.
  Future<Result<NoteOutcome>> noteSet({
    required String entryId,
    required double weightKg,
    required int reps,
    double? pulleyRatio,
    double? rpe,
  }) => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      final before = await _readEntries(active.sessionId);
      final index = before.indexWhere((e) => e.id == entryId);
      if (index < 0) throw const WorkoutException(WorkoutFailure.setNotFound);
      final entry = before[index];
      final setId = _uuid.v4();
      await _db
          .into(_db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              id: setId,
              entryId: entryId,
              position: entry.sets.isEmpty ? 0 : entry.sets.last.position + 1,
              weightKg: weightKg,
              pulleyRatio: Value(pulleyRatio),
              reps: reps,
              rpe: Value(rpe),
            ),
          );
      final entries = await _readEntries(active.sessionId);
      final noted = entries[index];
      final String? next = noted.isComplete ? _nextAfter(entries, index)?.id : noted.id;
      if (next != active.currentEntryId) {
        await _updateActive(ActiveWorkoutsCompanion(currentEntryId: Value(next)));
      }
      await _commitPoint('noteSet');
      return NoteOutcome(setId: setId, nextEntryId: next, restSeconds: next == null ? null : noted.rest);
    }),
  );

  /// L'exercice qui suit [index] : le suivant qui reste à faire (un format chronométré s'affiche avec Suivant),
  /// sinon un exercice resté incomplet plus haut ; null quand tout est fait.
  WorkoutEntry? _nextAfter(List<WorkoutEntry> entries, int index) {
    for (final e in entries.skip(index + 1)) {
      if (e.isTimed || !e.isComplete) return e;
    }
    for (final e in entries.take(index)) {
      if (!e.isTimed && !e.isComplete) return e;
    }
    return null;
  }

  /// L'exercice à faire après [entryId] quand on passe un format chronométré (Suivant).
  Future<Result<String?>> nextEntryAfter(String entryId) => _guard(() async {
    final active = await _requireActive();
    final entries = await _readEntries(active.sessionId);
    final index = entries.indexWhere((e) => e.id == entryId);
    return index < 0 ? null : _nextAfter(entries, index)?.id;
  });

  /// Corrige une série notée (E02-REQ-08).
  Future<Result<void>> updateSet(String setId, {required double weightKg, required int reps, double? rpe}) =>
      _guard(() async {
        final changed = await (_db.update(_db.workoutSets)..where((s) => s.id.equals(setId))).write(
          WorkoutSetsCompanion(weightKg: Value(weightKg), reps: Value(reps), rpe: Value(rpe)),
        );
        if (changed == 0) throw const WorkoutException(WorkoutFailure.setNotFound);
      });

  /// Retire une série notée (E02-REQ-08).
  Future<Result<void>> removeSet(String setId) => _guard(() async {
    final removed = await (_db.delete(_db.workoutSets)..where((s) => s.id.equals(setId))).go();
    if (removed == 0) throw const WorkoutException(WorkoutFailure.setNotFound);
  });

  /// Change l'exercice à faire (flèches, Suivant) ; null : plus rien à faire.
  Future<Result<void>> moveCursor(String? entryId) => _guard(() async {
    await _requireActive();
    await _updateActive(ActiveWorkoutsCompanion(currentEntryId: Value(entryId)));
  });

  // ——— Repos (AD-10)

  /// Lance un repos de [seconds] à partir de maintenant ; renvoie son heure de fin.
  Future<Result<DateTime>> startRest(int seconds) => _guard(() async {
    await _requireActive();
    final endsAt = _now().add(Duration(seconds: seconds));
    await _updateActive(
      ActiveWorkoutsCompanion(restEndsAt: Value(endsAt.millisecondsSinceEpoch), restSeconds: Value(seconds)),
    );
    return endsAt;
  });

  /// Allonge ou raccourcit le repos en cours ; renvoie sa nouvelle heure de fin (jamais avant maintenant).
  Future<Result<DateTime>> adjustRest(int deltaSeconds) => _guard(() async {
    final active = await _requireActive();
    final current = active.restEndsAt;
    if (current == null) throw const WorkoutException(WorkoutFailure.noActiveWorkout);
    final now = _now();
    final endsAt = engine.adjustRest(DateTime.fromMillisecondsSinceEpoch(current), deltaSeconds, now);
    final total = (active.restSeconds ?? 0) + deltaSeconds;
    await _updateActive(
      ActiveWorkoutsCompanion(
        restEndsAt: Value(endsAt.millisecondsSinceEpoch),
        restSeconds: Value(total < 0 ? 0 : total),
      ),
    );
    return endsAt;
  });

  /// Termine le repos (Passer, Lancer la série).
  Future<Result<void>> clearRest() => _guard(() async {
    await _requireActive();
    await _updateActive(const ActiveWorkoutsCompanion(restEndsAt: Value(null), restSeconds: Value(null)));
  });

  // ——— Fin (AD-8)

  /// Termine la Séance en une transaction : date de fin, plus en cours, et dernière charge notée de chaque exercice
  /// (avec son RPE) retenue comme charge de référence dans toutes les séances types qui le font en séries.
  Future<Result<FinishedWorkout>> finish() => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      final endedAt = _now();
      await (_db.update(_db.sessions)..where((s) => s.id.equals(active.sessionId))).write(
        SessionsCompanion(endedAt: Value(endedAt.millisecondsSinceEpoch)),
      );
      await (_db.delete(_db.activeWorkouts)..where((a) => a.id.equals(_activeId))).go();
      final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(active.sessionId))).getSingle();
      final entries = await _readEntries(session.id);
      final lastByExercise = <String, NotedSet>{};
      for (final e in entries) {
        if (e.exerciseId != null && !e.isTimed && e.lastSet != null) lastByExercise[e.exerciseId!] = e.lastSet!;
      }
      for (final MapEntry(key: exerciseId, value: last) in lastByExercise.entries) {
        await (_db.update(_db.templateItems)
              ..where((i) => i.exerciseId.equals(exerciseId) & i.format.equalsValue(ExerciseFormat.series)))
            .write(TemplateItemsCompanion(referenceWeightKg: Value(last.weightKg), referenceRpe: Value(last.rpe)));
      }
      await _commitPoint('finish');
      return FinishedWorkout(
        name: session.name,
        startedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
        endedAt: endedAt,
        entries: [
          for (final e in entries)
            if (e.sets.isNotEmpty) e,
        ],
      );
    }),
  );

  /// Supprime la séance en cours et ses séries ; séances types et charges ne bougent pas (E02-REQ-24).
  Future<Result<void>> abandon() => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      await (_db.delete(_db.sessions)..where((s) => s.id.equals(active.sessionId))).go();
    }),
  );
}
