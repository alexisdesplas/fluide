// Séance en cours et séries (propriétaire : E02). Chaque série est écrite dès qu'elle est notée (INV-3) ;
// la ligne `active_workouts` marque la séance pas encore terminée, son exercice à faire et son repos (AD-10).

import 'dart:math' show min;

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart' hide adjustRest;
import 'package:fluide_engine/fluide_engine.dart' as engine show adjustRest;
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../catalogue/replacements.dart';
import '../database/app_database.dart';
import '../models/past_workout.dart';
import '../models/program_overview.dart';
import '../models/workout.dart';
import 'badge_repository.dart';
import 'block_repository.dart';
import 'focus_repository.dart';
import 'physique_reader.dart';
import 'places_repository.dart';
import 'program_repository.dart';
import 'progress_repository.dart' show readLiftSets;
import 'week_repository.dart';

/// Ce qui empêche une action de séance, hors panne d'écriture.
enum WorkoutFailure {
  alreadyRunning,
  templateNotFound,
  emptyTemplate,
  noActiveWorkout,
  setNotFound,

  /// Circuit ou format chronométré : il ne se remplace pas (E07).
  notReplaceable,

  /// Exercice absent du catalogue.
  exerciseNotFound,

  /// Ni EMOM ni Tabata : pas de chrono d'intervalles (E07).
  notInterval,

  /// Pas un AMRAP (E07).
  notAmrap,

  /// Des rounds sont déjà notés : le chrono ne se relance pas (E07).
  roundsAlreadyNoted,

  /// Le chrono d'un autre exercice tourne encore (E07).
  clockRunning,

  /// Séance passée introuvable : supprimée entre-temps (E06-REQ-40).
  workoutNotFound,

  /// La séance est encore en cours : elle ne se corrige ni ne se supprime depuis le calendrier (E06-REQ-41.4).
  stillRunning,
}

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

  /// Appelé avant de lire les records d'une séance, terminée ou passée : un test y lève une erreur pour prouver que le
  /// bilan s'affiche sans carte, la séance enregistrée (E06-REQ-59), et que la séance passée s'ouvre sans étiquette.
  @visibleForTesting
  Future<void> Function()? beforeRecords;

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

  /// Crée la Séance qui copie la séance type [templateId] et la marque en cours, en une transaction. Les mouvements à
  /// faire progresser y passent en tête, avec leur superset, dans l'ordre de la séance type ; la séance type ne change
  /// pas (E03-REQ-17). Un exercice sans charge de référence part de sa charge de départ (E08-REQ-02). Pendant un deload,
  /// la copie a la moitié des séries et des formats, aux mêmes charges (E06-REQ-05, 06). Renvoie l'id de la Séance.
  ///
  /// [place] : où la séance se fait. [adapted] : la séance adaptée du jour (INV-2), entière : le deload la divise ici,
  /// une seule fois. Seule la copie prend ses exercices, leur ordre, leurs séries, leur superset, leurs charges, repos,
  /// durée et tempo lent (`is_tempo`, E05-REQ-10) ; le reste est relu dans la ligne de séance type de chacun, celle
  /// d'une autre séance type pour un exercice ajouté. Un exercice changé garde celui de la séance type dans
  /// `swapped_from_exercise_id`, pour la raison « lieu » (E05-REQ-17). Un exercice que le format du jour transforme
  /// (E07-REQ-27.1) prend aussi son format, son chrono et ses reps par round. Une ligne disparue : rien n'est créé.
  ///
  /// [keep] : le format proposé, gardé dans la séance type (E07-REQ-28.1, INV-1), dans la même transaction : seulement
  /// son format et l'ordre de ses exercices, jamais les séries de la semaine (E07-REQ-31.2).
  Future<Result<String>> launch(
    String templateId, {
    TemplateOverview? adapted,
    PlaceKind place = PlaceKind.gym,
    FormatProposal? keep,
  }) => _guard(
    () => _db.transaction(() async {
      if (await _activeRow() != null) throw const WorkoutException(WorkoutFailure.alreadyRunning);
      final template = await (_db.select(
        _db.sessionTemplates,
      )..where((t) => t.id.equals(templateId))).getSingleOrNull();
      if (template == null) throw const WorkoutException(WorkoutFailure.templateNotFound);
      // Un format de lieu, maison ou street, ne se garde jamais (INV-1, E07-REQ-37.6) : ni lui, ni la clé de son Tabata,
      // dans la séance type.
      if (keep != null && !keep.reason.isPlace) await _keepFormat(templateId, keep);
      final focus = await _focusIds();
      // Les mouvements à faire progresser se lisent sur l'exercice prévu : son remplaçant passe à sa place.
      var items = focusFirst(
        adapted == null
            ? await (_db.select(_db.templateItems)
                    ..where((i) => i.templateId.equals(templateId))
                    ..orderBy([(i) => OrderingTerm(expression: i.position)]))
                  .get()
            : await _adaptedItems(adapted),
        groupKeyOf: (i) => i.groupKey,
        isFocus: (i) => focus.contains(i.exerciseId),
      );
      if (items.isEmpty) throw const WorkoutException(WorkoutFailure.emptyTemplate);
      final now = _now();
      // Le deload passe en dernier : il divise la copie telle que la séance la fera. L'app restée ouverte depuis
      // dimanche n'a pas encore relu son bloc : il suit d'abord les semaines faites (E06-REQ-76).
      await settleEarnedBlocks(_db, now);
      final isDeload = (await readBlock(_db, now))?.isDeload ?? false;
      if (isDeload) {
        items = deloadItems(items, {for (final c in await _db.select(_db.circuits).get()) c.id: c});
      }
      final today = {for (final i in adapted?.items ?? const <TemplateItemOverview>[]) i.id: i};
      // Le matériel en vigueur de chaque exercice est copié dans la séance (E06-REQ-51.2) : le changer ensuite ne
      // réinterprète pas ce qui a été fait. Sans réglage, celui du catalogue (null).
      final equipment = {for (final s in await _db.select(_db.exerciseSettings).get()) s.exerciseId: s.equipment};

      final sessionId = _uuid.v4();
      await _db
          .into(_db.sessions)
          .insert(
            SessionsCompanion.insert(
              id: sessionId,
              templateId: Value(template.id),
              // Copié lui aussi : il reste si la séance type est supprimée (E06-REQ-57.1, 57.3).
              programId: Value(template.programId),
              name: template.name,
              placeId: await placeIdOf(_db, place, newId: _uuid.v4),
              startedAt: now.millisecondsSinceEpoch,
              isDeload: Value(isDeload),
            ),
          );
      final entryIds = <String>[];
      for (final (position, item) in items.indexed) {
        final id = _uuid.v4(), exerciseId = today[item.id]?.exerciseId ?? item.exerciseId;
        final isSwapped = exerciseId != item.exerciseId;
        entryIds.add(id);
        await _db
            .into(_db.sessionEntries)
            .insert(
              SessionEntriesCompanion.insert(
                id: id,
                sessionId: sessionId,
                position: position,
                exerciseId: Value(exerciseId),
                circuitId: Value(item.circuitId),
                format: item.format,
                equipment: Value(equipment[exerciseId]),
                workSeconds: Value(item.workSeconds),
                plannedSets: Value(item.sets),
                repsMin: Value(item.repsMin),
                repsMax: Value(item.repsMax),
                restSeconds: Value(item.restSeconds),
                plannedWeightKg: Value(
                  exerciseId == null
                      ? item.referenceWeightKg
                      : await referenceOrStartingWeight(_db, _catalogue, exerciseId, item.referenceWeightKg),
                ),
                // Les reps visées sont celles de l'exercice de la séance type : un remplaçant ne les reprend pas.
                plannedReps: Value(isSwapped ? null : item.referenceReps),
                groupKey: Value(item.groupKey),
                rounds: Value(item.rounds),
                everySeconds: Value(item.everySeconds),
                offSeconds: Value(item.offSeconds),
                timeSeconds: Value(item.timeSeconds),
                templateItemId: Value(item.id),
                swappedFromExerciseId: Value(isSwapped ? item.exerciseId : null),
                swapReason: Value(isSwapped ? SwapReason.place : null),
                // Le tempo lent ne vaut que pour l'exercice prévu, en séries (E05-REQ-10.1).
                isTempo: Value(
                  !isSwapped && item.format == ExerciseFormat.series && (today[item.id]?.isTempo ?? false),
                ),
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

  /// Les lignes de séance type d'une séance adaptée, avec ses séries, supersets, charges, repos et durées, et les reps
  /// d'un tempo lent (INV-2 : rien n'est écrit). L'exercice reste celui de la séance type : le lancement lit son
  /// remplaçant dans [adapted].
  Future<List<TemplateItem>> _adaptedItems(TemplateOverview adapted) async {
    final rows = {
      for (final row in await (_db.select(
        _db.templateItems,
      )..where((i) => i.id.isIn([for (final item in adapted.items) ?item.id]))).get())
        row.id: row,
    };
    return [
      for (final item in adapted.items)
        if (rows[item.id] case final row?)
          // Un format du jour : la copie prend aussi son chrono et ses reps ; les reps visées des séries n'y valent rien.
          item.format == row.format
              ? row.copyWith(
                  sets: Value(item.sets),
                  groupKey: Value(item.groupKey),
                  referenceWeightKg: Value(item.referenceWeightKg),
                  // Seul le tempo lent change les reps des séries (E05-REQ-19) : les autres restent celles de la ligne.
                  repsMin: item.isTempo ? Value(item.repsMin) : const Value.absent(),
                  repsMax: item.isTempo ? Value(item.repsMax) : const Value.absent(),
                  referenceReps: item.isTempo ? Value(item.referenceReps) : const Value.absent(),
                  restSeconds: Value(item.restSeconds),
                  timeSeconds: Value(item.timeSeconds),
                )
              : row.copyWith(
                  format: item.format,
                  sets: Value(item.sets),
                  groupKey: Value(item.groupKey),
                  referenceWeightKg: Value(item.referenceWeightKg),
                  restSeconds: Value(item.restSeconds),
                  timeSeconds: Value(item.timeSeconds),
                  repsMin: Value(item.repsMin),
                  repsMax: Value(item.repsMax),
                  referenceReps: Value(item.referenceReps),
                  rounds: Value(item.rounds),
                  everySeconds: Value(item.everySeconds),
                  workSeconds: Value(item.workSeconds),
                  offSeconds: Value(item.offSeconds),
                )
        else
          throw const WorkoutException(WorkoutFailure.templateNotFound),
    ];
  }

  /// Écrit le format [proposal] dans la séance type [templateId] (E07-REQ-28.1) : le format de chaque exercice transformé,
  /// puis l'ordre de ses exercices. Séries, charges et repos ne changent pas. Un exercice d'une autre séance type : rien
  /// n'est écrit, le format ne se garde que dans celle-ci.
  Future<void> _keepFormat(String templateId, FormatProposal proposal) async {
    final rows =
        await (_db.select(_db.templateItems)
              ..where((i) => i.templateId.equals(templateId))
              ..orderBy([(i) => OrderingTerm(expression: i.position)]))
            .get();
    final own = {for (final r in rows) r.id: r};
    for (final change in proposal.changed) {
      if (!own.containsKey(change.id)) throw const WorkoutException(WorkoutFailure.templateNotFound);
      final timed = change.isTimed;
      await (_db.update(_db.templateItems)..where((i) => i.id.equals(change.id))).write(
        TemplateItemsCompanion(
          format: Value(change.format),
          groupKey: Value(change.groupKey),
          // Un EMOM ou un Tabata prévoit ses rounds, pas des séries (E08-REQ-05.16).
          sets: timed ? const Value(null) : const Value.absent(),
          repsMin: change.reps == null ? const Value.absent() : Value(change.reps),
          repsMax: change.reps == null ? const Value.absent() : Value(change.reps),
          referenceReps: timed ? const Value(null) : const Value.absent(),
          rounds: timed ? Value(change.rounds) : const Value.absent(),
          everySeconds: timed ? Value(change.everySeconds) : const Value.absent(),
          workSeconds: timed ? Value(change.workSeconds) : const Value.absent(),
          offSeconds: timed ? Value(change.offSeconds) : const Value.absent(),
          // Un autre format : la charge écrite par une séance passée en séries ne se répare plus (W7).
          referenceSessionId: const Value(null),
          previousReferenceWeightKg: const Value(null),
          previousReferenceReps: const Value(null),
          previousReferenceRpe: const Value(null),
        ),
      );
    }
    final order = [
      for (final id in proposal.order)
        if (own.containsKey(id)) id,
    ];
    final rest = [
      for (final r in rows)
        if (!order.contains(r.id)) r.id,
    ];
    for (final (position, id) in [...order, ...rest].indexed) {
      if (own[id]!.position == position) continue;
      await (_db.update(
        _db.templateItems,
      )..where((i) => i.id.equals(id))).write(TemplateItemsCompanion(position: Value(position)));
    }
  }

  /// Les mouvements à faire progresser (story 3.3) : les exercices dont le réglage porte un instant de choix.
  Future<Set<String>> _focusIds() async => {
    for (final s in await (_db.select(_db.exerciseSettings)..where((s) => s.focusedAt.isNotNull())).get()) s.exerciseId,
  };

  Future<PlaceKind> _placeKindOf(String sessionId) async {
    final query =
        _db.selectOnly(_db.sessions).join([
            innerJoin(_db.places, _db.places.id.equalsExp(_db.sessions.placeId), useColumns: false),
          ])
          ..addColumns([_db.places.kind])
          ..where(_db.sessions.id.equals(sessionId));
    final row = await query.getSingleOrNull();
    return row?.readWithConverter<PlaceKind?, String>(_db.places.kind) ?? PlaceKind.gym;
  }

  /// Le lieu de la séance [sessionId]. Description illisible : le poids du corps seul, une séance se finit toujours.
  Future<PlaceDescription> _placeOf(String sessionId) async {
    final kind = await _placeKindOf(sessionId);
    if (kind == PlaceKind.gym) return PlaceDescription.gym;
    final place = await PlacesRepository(_db).load(kind);
    return (place is Ok<PlaceDescription?> ? place.value : null) ?? PlaceDescription.undescribed(kind);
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
    final entries = await _readEntries(session.id);
    return CurrentWorkout(
      sessionId: session.id,
      name: session.name,
      startedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
      // Un Tabata de la maison se mène comme un seul exercice, sous l'id de son premier (E07-REQ-35).
      entries: withTabataGroups(entries),
      currentEntryId: shownEntryIdOf(entries, active.currentEntryId),
      restEndsAt: active.restEndsAt == null ? null : DateTime.fromMillisecondsSinceEpoch(active.restEndsAt!),
      restSeconds: active.restSeconds,
      clockEntryId: active.clockEntryId,
      clockEndsAt: active.clockEndsAt == null ? null : DateTime.fromMillisecondsSinceEpoch(active.clockEndsAt!),
      clockWeightKg: active.clockWeightKg,
      clockReps: active.clockReps,
      ledFormats: await _ledFormats(),
    );
  }

  /// Les formats qui ont au moins une série notée, dans la séance en cours ou une autre, reprises de la PWA comprises
  /// (E07-REQ-30.3).
  Future<Set<ExerciseFormat>> _ledFormats() async {
    final format = _db.sessionEntries.format;
    final rows =
        await (_db.selectOnly(_db.sessionEntries, distinct: true)
              ..addColumns([format])
              ..join([
                innerJoin(_db.workoutSets, _db.workoutSets.entryId.equalsExp(_db.sessionEntries.id), useColumns: false),
              ])
              ..where(format.equalsValue(ExerciseFormat.series).not()))
            .get();
    return {for (final row in rows) ?row.readWithConverter<ExerciseFormat?, String>(format)};
  }

  /// Parmi [exerciseIds], ceux qui ont au moins une série notée dans une autre séance que [sessionId], de n'importe quel
  /// format, séances reprises de la PWA comprises (E02-REQ-66.2).
  Future<Set<String>> _doneElsewhere(String sessionId, Set<String> exerciseIds) async {
    if (exerciseIds.isEmpty) return const {};
    final exerciseId = _db.sessionEntries.exerciseId;
    final rows =
        await (_db.selectOnly(_db.sessionEntries, distinct: true)
              ..addColumns([exerciseId])
              ..join([
                innerJoin(_db.workoutSets, _db.workoutSets.entryId.equalsExp(_db.sessionEntries.id), useColumns: false),
              ])
              ..where(_db.sessionEntries.sessionId.equals(sessionId).not() & exerciseId.isIn(exerciseIds)))
            .get();
    return {for (final row in rows) ?row.read(exerciseId)};
  }

  /// [isPast] : le matériel est celui copié dans la séance (E06-REQ-51.2), pour relire une séance passée telle qu'elle a
  /// été faite ; sinon celui réglé aujourd'hui, qui fixe les pas de la séance en cours.
  Future<List<WorkoutEntry>> _readEntries(String sessionId, {bool isPast = false}) async {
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
    final itemIds = {for (final e in entries) ?e.templateItemId};
    final templateItems = await (_db.select(_db.templateItems)..where((i) => i.id.isIn(itemIds))).get();
    final origins = {for (final i in templateItems) i.id: i.exerciseId};
    final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(sessionId))).getSingleOrNull();
    final otherTemplates = {
      for (final t in await (_db.select(
        _db.sessionTemplates,
      )..where((t) => t.id.isIn([for (final i in templateItems) i.templateId]))).get())
        if (t.id != session?.templateId) t.id: t.name,
    };
    final originTemplates = {for (final i in templateItems) i.id: otherTemplates[i.templateId]};
    final doneBefore = await _doneElsewhere(sessionId, {for (final e in entries) ?e.exerciseId});

    final isAtGym = await _placeKindOf(sessionId) == PlaceKind.gym;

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
            (isPast ? e.equipment ?? e.equipmentOverride : e.equipmentOverride ?? setting?.equipment) ??
            exercise?.equipment ??
            circuit?.equipment ??
            Equipment.barbell,
        format: e.format,
        isCircuit: e.circuitId != null,
        plannedSets: e.plannedSets,
        // Un circuit sans réglage copié reprend les siens (Tabata épaules repris de la PWA).
        repsMin: e.repsMin ?? circuit?.reps,
        repsMax: e.repsMax,
        restSeconds: e.restSeconds,
        plannedWeightKg: e.plannedWeightKg ?? circuit?.weightKg,
        plannedReps: e.plannedReps,
        groupKey: e.groupKey,
        pulleyRatio: setting?.pulleyRatio,
        stack: from != null && step != null ? StackSetting(fromLbs: from, stepLbs: step) : null,
        photoAssets: exercise?.photoAssets ?? const [],
        muscle: exercise?.muscle ?? circuit?.muscle,
        templateItemId: e.templateItemId,
        originTemplateName: originTemplates[e.templateItemId],
        originExerciseId: origins[e.templateItemId] ?? e.swappedFromExerciseId ?? e.exerciseId,
        swappedFromExerciseId: e.swappedFromExerciseId,
        swapReason: e.swapReason,
        isKeptInTemplate: e.isKeptInTemplate ?? false,
        isFavorite: setting?.preference == Preference.favorite,
        isTempo: e.isTempo,
        isAtGym: isAtGym,
        // Tours visés pour un AMRAP : les rounds d'un circuit de Tabata n'en sont pas.
        rounds: e.rounds ?? (e.format == ExerciseFormat.amrap ? null : circuit?.rounds),
        everySeconds: e.everySeconds,
        workSeconds: e.workSeconds ?? circuit?.workSeconds,
        offSeconds: e.offSeconds ?? circuit?.restSeconds,
        timeSeconds: e.timeSeconds,
        moves: circuit?.moves ?? const [],
        wasDoneBefore: e.exerciseId == null || doneBefore.contains(e.exerciseId),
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
  /// Dans un superset, le pas du moteur décide (E07-REQ-15) : enchaîner sans repos (le repos en cours est effacé),
  /// ou repos du dernier membre ; curseur et fin du repos sont écrits dans la même transaction (INV-3).
  /// Quand il ne reste rien à faire, le repos s'efface avec la dernière série (E08-REQ-04.2).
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
      // Superset (E07-REQ-15) : le curseur et le repos sont écrits avec la série, une fermeture reprend au bon endroit.
      if (stepAfterSet(supersetSlotsOf(entries), index) case final step?) {
        final (String? toDo, int? rest) = switch (step) {
          SupersetChain(:final index) => (entries[index].id, null),
          SupersetRest(:final index, :final lastMember) => (entries[index].id, entries[lastMember].rest),
          SupersetDone(:final lastMember) => switch (_nextAfter(entries, lastMember)) {
            final after? => (after.id, entries[lastMember].rest),
            null => (null, null),
          },
        };
        final endsAt = rest == null ? null : _now().add(Duration(seconds: rest));
        await _updateActive(
          ActiveWorkoutsCompanion(
            currentEntryId: Value(toDo),
            restEndsAt: Value(endsAt?.millisecondsSinceEpoch),
            restSeconds: Value(rest),
          ),
        );
        await _commitPoint('noteSet');
        return NoteOutcome(setId: setId, nextEntryId: toDo, restSeconds: rest, restEndsAt: endsAt);
      }
      final String? next = noted.isComplete ? _nextAfter(entries, index)?.id : noted.id;
      if (next == null) {
        await _updateActive(
          const ActiveWorkoutsCompanion(currentEntryId: Value(null), restEndsAt: Value(null), restSeconds: Value(null)),
        );
      } else if (next != active.currentEntryId) {
        await _updateActive(ActiveWorkoutsCompanion(currentEntryId: Value(next)));
      }
      await _commitPoint('noteSet');
      return NoteOutcome(setId: setId, nextEntryId: next, restSeconds: next == null ? null : noted.rest);
    }),
  );

  /// L'exercice qui suit [index] : le suivant qui reste à faire (un format chronométré s'affiche avec Suivant),
  /// sinon un exercice resté incomplet plus haut ; null quand tout est fait.
  WorkoutEntry? _nextAfter(List<WorkoutEntry> entries, int index) => entryAfter(entries, index);

  /// L'exercice à faire après [entryId] quand on passe un format chronométré (Suivant).
  Future<Result<String?>> nextEntryAfter(String entryId) => _guard(() async {
    final active = await _requireActive();
    final entries = await _readEntries(active.sessionId);
    final entry = entries.where((e) => e.id == entryId).firstOrNull;
    if (entry == null) return null;
    // Un AMRAP ou un Tabata de la maison se passe en entier : la suite vient après son dernier exercice.
    final last = amrapIn(entries, entry)?.members.last ?? tabataIn(entries, entry)?.members.last ?? entry;
    return _nextAfter(entries, entries.indexOf(last))?.id;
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

  // ——— EMOM et Tabata (E07, AD-10)

  /// Lance le chrono de l'EMOM ou du Tabata [entryId] : son heure de fin est écrite tout de suite, avec l'entrée qui
  /// le porte, et le repos en cours s'arrête. Il ne se relance que sans round noté. Le même chrono déjà lancé rend
  /// son heure de fin. La charge et les reps réglées sont écrites avec lui : les rounds finis pendant que l'app est
  /// fermée se notent avec elles (INV-3). Renvoie l'heure de fin.
  Future<Result<DateTime>> startClock(String entryId, {required double weightKg, required int reps}) => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      final (_, entries) = await _requireEntry(entryId);
      final entry = _shownInterval(entries, entryId);
      final plan = entry.intervalPlan;
      if (plan == null) throw const WorkoutException(WorkoutFailure.notInterval);
      return _anchorClock(
        active,
        entries,
        holderId: entry.id,
        hasRounds: entry.sets.isNotEmpty,
        seconds: plan.totalSeconds,
        weightKg: weightKg,
        reps: reps,
      );
    }),
  );

  /// Écrit l'heure de fin d'un chrono de [seconds] porté par l'entrée [holderId] ; à appeler dans une transaction.
  Future<DateTime> _anchorClock(
    ActiveWorkoutRow active,
    List<WorkoutEntry> entries, {
    required String holderId,
    required bool hasRounds,
    required int seconds,
    double? weightKg,
    int? reps,
  }) async {
    final now = _now();
    final running = active.clockEndsAt != null && active.clockEndsAt! > now.millisecondsSinceEpoch;
    if (running && active.clockEntryId == holderId) {
      return DateTime.fromMillisecondsSinceEpoch(active.clockEndsAt!);
    }
    if (running && active.clockEntryId != null) throw const WorkoutException(WorkoutFailure.clockRunning);
    if (hasRounds) throw const WorkoutException(WorkoutFailure.roundsAlreadyNoted);
    // Un chrono fini dont les derniers rounds ne sont pas encore écrits : ils le sont avant d'être remplacé (INV-3) ;
    // un AMRAP fini perd son tour pas terminé.
    final ended = entries.where((e) => e.id == active.clockEntryId).firstOrNull;
    final endedWeightKg = active.clockWeightKg, endedReps = active.clockReps;
    if (ended != null && ended.isAmrap) {
      await _dropUnfinishedRound(amrapIn(entries, ended)!);
    } else if (ended != null && endedWeightKg != null && endedReps != null) {
      final plan = _shownInterval(entries, ended.id).intervalPlan;
      await _writeIntervalRounds(entries, ended, plan?.rounds ?? 0, weightKg: endedWeightKg, reps: endedReps);
    }
    // En millisecondes, comme en base : l'heure rendue est celle qui sera relue.
    final endsAt = DateTime.fromMillisecondsSinceEpoch(now.add(Duration(seconds: seconds)).millisecondsSinceEpoch);
    await _updateActive(
      ActiveWorkoutsCompanion(
        currentEntryId: Value(holderId),
        clockEntryId: Value(holderId),
        clockEndsAt: Value(endsAt.millisecondsSinceEpoch),
        clockWeightKg: Value(weightKg),
        clockReps: Value(reps),
        restEndsAt: const Value(null),
        restSeconds: const Value(null),
      ),
    );
    await _commitPoint('startClock');
    return endsAt;
  }

  static const _noClock = ActiveWorkoutsCompanion(
    clockEntryId: Value(null),
    clockEndsAt: Value(null),
    clockWeightKg: Value(null),
    clockReps: Value(null),
  );

  /// Change la charge et les reps des prochains rounds du chrono en cours ; sans chrono, ne fait rien.
  Future<Result<void>> updateClockDraft({required double weightKg, required int reps}) => _guard(() async {
    await (_db.update(_db.activeWorkouts)..where((a) => a.id.equals(_activeId) & a.clockEntryId.isNotNull())).write(
      ActiveWorkoutsCompanion(clockWeightKg: Value(weightKg), clockReps: Value(reps)),
    );
  });

  /// Note les rounds finis de l'EMOM ou du Tabata [entryId] jusqu'au round [upTo], à [weightKg] et [reps] : seuls
  /// les rounds qui manquent sont écrits, plafonnés aux rounds prévus. Rappelé avec le même [upTo], il ne change rien.
  /// Sans chrono sur cet exercice (arrêté entre-temps), rien n'est écrit. Un Tabata de la maison de plusieurs exercices
  /// n'écrit que les rounds après son dernier round noté : un round retiré au milieu n'est pas réécrit. Quand le temps
  /// arrive au dernier round prévu, le chrono s'efface dans la même transaction. Renvoie le dernier round noté.
  Future<Result<int>> noteRounds(String entryId, {required int upTo, required double weightKg, required int reps}) =>
      _guard(
        () => _db.transaction(() async {
          final active = await _requireActive();
          final (_, entries) = await _requireEntry(entryId);
          final entry = _shownInterval(entries, entryId);
          final plan = entry.intervalPlan;
          if (plan == null) throw const WorkoutException(WorkoutFailure.notInterval);
          if (active.clockEntryId != entry.id) return entry.lastNotedRound;
          final target = upTo < plan.rounds ? upTo : plan.rounds;
          final noted = await _writeIntervalRounds(entries, entry, target, weightKg: weightKg, reps: reps);
          // Le temps est au bout : le chrono s'efface, même si le dernier round, retiré, reste sans série.
          if (upTo >= plan.rounds) await _updateActive(_noClock);
          await _commitPoint('noteRounds');
          return noted;
        }),
      );

  /// L'EMOM ou le Tabata [entryId] tel que l'écran le mène : un Tabata de la maison entier, sous l'id de son premier
  /// exercice (E07-REQ-35).
  WorkoutEntry _shownInterval(List<WorkoutEntry> entries, String entryId) {
    final entry = entries.firstWhere((e) => e.id == entryId);
    return tabataIn(entries, entry)?.asEntry ?? entry;
  }

  /// Écrit les rounds qui manquent à l'EMOM ou au Tabata [entry] pour en avoir [target] ; renvoie le dernier round
  /// noté. Un Tabata de la maison note chaque round sur l'exercice du round (E07-REQ-35.4) : aux reps du chrono, à la
  /// charge réglée s'il est seul, sinon à la charge prévue de l'exercice (celle du lieu, E07-REQ-36.2). À plusieurs, il
  /// n'écrit que les rounds après le dernier noté : un round retiré au milieu reste retiré.
  Future<int> _writeIntervalRounds(
    List<WorkoutEntry> entries,
    WorkoutEntry entry,
    int target, {
    required double weightKg,
    required int reps,
  }) async {
    final group = tabataIn(entries, entry);
    if (group == null || group.members.length == 1) {
      return _writeRounds(group?.lead ?? entry, target, weightKg: weightKg, reps: reps);
    }
    // Par round, la position de la série est l'index du round ; sinon, comme avant, la suivante de son exercice.
    final byRound = group.isByRound;
    final last = group.lastNotedRound;
    final next = {for (final m in group.members) m.id: m.sets.isEmpty ? 0 : m.sets.last.position + 1};
    var round = last;
    while (round < target && round < group.rounds) {
      round++;
      final member = group.memberOf(round);
      await _db
          .into(_db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              id: _uuid.v4(),
              entryId: member.id,
              position: byRound ? round - 1 : next[member.id]!,
              weightKg: member.plannedWeightKg ?? 0,
              pulleyRatio: Value(member.pulleyRatio),
              reps: reps,
            ),
          );
      next[member.id] = next[member.id]! + 1;
    }
    return round;
  }

  /// Écrit les rounds qui manquent à [entry] pour en avoir [target] ; renvoie les rounds notés.
  Future<int> _writeRounds(WorkoutEntry entry, int target, {required double weightKg, required int reps}) async {
    var noted = entry.sets.length;
    var position = entry.sets.isEmpty ? 0 : entry.sets.last.position + 1;
    while (noted < target) {
      await _db
          .into(_db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              id: _uuid.v4(),
              entryId: entry.id,
              position: position++,
              weightKg: weightKg,
              pulleyRatio: Value(entry.pulleyRatio),
              reps: reps,
            ),
          );
      noted++;
    }
    return noted;
  }

  /// Arrête le chrono en cours ; les rounds notés restent (E07-REQ-10), et les tours finis d'un AMRAP.
  Future<Result<void>> stopClock() => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      final entries = await _readEntries(active.sessionId);
      final holder = entries.where((e) => e.id == active.clockEntryId).firstOrNull;
      if (holder != null && holder.isAmrap) await _dropUnfinishedRound(amrapIn(entries, holder)!);
      await _updateActive(_noClock);
      await _commitPoint('stopClock');
    }),
  );

  // ——— AMRAP (E07-REQ-12, 13, AD-10)

  /// Lance l'AMRAP dont [entryId] fait partie : l'heure de fin est écrite tout de suite sur le premier exercice du
  /// circuit, et le repos en cours s'arrête. Il ne se relance que sans tour noté. [drafts] : charge et reps réglées par
  /// id d'exercice ; elles deviennent la prescription de cette Séance, pour qu'une fermeture de l'app ne les perde pas
  /// (INV-3). La séance type n'est pas touchée. Renvoie l'heure de fin.
  Future<Result<DateTime>> startAmrap(String entryId, {Map<String, ({double weightKg, int reps})> drafts = const {}}) =>
      _guard(
        () => _db.transaction(() async {
          final active = await _requireActive();
          final (_, entries) = await _requireEntry(entryId);
          final amrap = amrapIn(entries, entries.firstWhere((e) => e.id == entryId));
          if (amrap == null) throw const WorkoutException(WorkoutFailure.notAmrap);
          for (final e in amrap.members) {
            final draft = drafts[e.id];
            if (draft == null) continue;
            await _writePlanned(e.id, weightKg: draft.weightKg, reps: draft.reps);
          }
          return _anchorClock(
            active,
            entries,
            holderId: amrap.lead.id,
            hasRounds: amrap.roundsDone > 0,
            seconds: amrap.seconds,
          );
        }),
      );

  /// Change la charge et les reps des prochains tours de l'exercice [entryId] pendant son AMRAP (INV-3) : comme au
  /// départ, dans cette Séance seulement.
  Future<Result<void>> updateAmrapDraft(String entryId, {required double weightKg, required int reps}) =>
      _guard(() async {
        await _requireEntry(entryId);
        await _writePlanned(entryId, weightKg: weightKg, reps: reps);
      });

  Future<void> _writePlanned(String entryId, {required double weightKg, required int reps}) =>
      (_db.update(_db.sessionEntries)..where((s) => s.id.equals(entryId))).write(
        SessionEntriesCompanion(plannedWeightKg: Value(weightKg), plannedReps: Value(reps)),
      );

  /// Note l'exercice [entryId], en cours dans l'AMRAP lancé ; le suivant s'enchaîne sans repos (E07-REQ-12.1). Dans
  /// un circuit, un second appel pour le même exercice ne note rien : ce n'est plus lui l'exercice en cours ; seul dans
  /// son AMRAP, c'est l'écran qui ignore le double tap. Après l'heure de fin, rien n'est noté et le circuit s'arrête
  /// (E07-REQ-13.2). Renvoie vrai si la série est notée.
  Future<Result<bool>> noteAmrapSet(String entryId, {required double weightKg, required int reps}) => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      final (_, entries) = await _requireEntry(entryId);
      final entry = entries.firstWhere((e) => e.id == entryId);
      final amrap = amrapIn(entries, entry), endsAt = active.clockEndsAt;
      if (amrap == null) throw const WorkoutException(WorkoutFailure.notAmrap);
      if (active.clockEntryId != amrap.lead.id || endsAt == null || amrap.current.id != entryId) return false;
      if (endsAt <= _now().millisecondsSinceEpoch) {
        await _dropUnfinishedRound(amrap);
        await _updateActive(_noClock);
        return false;
      }
      await _writeRounds(entry, entry.sets.length + 1, weightKg: weightKg, reps: reps);
      await _commitPoint('noteAmrapSet');
      return true;
    }),
  );

  /// Arrête l'AMRAP dont l'heure de fin est passée ; ne fait rien sinon (E07-REQ-13.2).
  Future<Result<void>> closeEndedAmrap() => _guard(
    () => _db.transaction(() async {
      final active = await _activeRow();
      final endsAt = active?.clockEndsAt;
      if (active == null || endsAt == null || endsAt > _now().millisecondsSinceEpoch) return;
      final entries = await _readEntries(active.sessionId);
      final holder = entries.where((e) => e.id == active.clockEntryId).firstOrNull;
      if (holder == null || !holder.isAmrap) return;
      await _dropUnfinishedRound(amrapIn(entries, holder)!);
      await _updateActive(_noClock);
      await _commitPoint('closeEndedAmrap');
    }),
  );

  /// Retire le tour d'AMRAP dont [setId] est une série : la même série de chaque exercice du circuit.
  Future<Result<void>> removeAmrapRound(String setId) => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      final entries = await _readEntries(active.sessionId);
      final entry = entries.where((e) => e.isAmrap && e.sets.any((s) => s.id == setId)).firstOrNull;
      if (entry == null) throw const WorkoutException(WorkoutFailure.setNotFound);
      final round = entry.sets.indexWhere((s) => s.id == setId);
      await _deleteSets([
        for (final e in amrapIn(entries, entry)!.members)
          if (round < e.sets.length) e.sets[round].id,
      ]);
    }),
  );

  /// Retire les séries du tour commencé et pas fini : seuls les tours finis comptent (E07-REQ-13).
  Future<void> _dropUnfinishedRound(Amrap amrap) => _deleteSets([
    for (final e in amrap.members)
      for (final s in e.sets.skip(amrap.roundsDone)) s.id,
  ]);

  Future<void> _deleteSets(List<String> ids) async {
    if (ids.isNotEmpty) await (_db.delete(_db.workoutSets)..where((s) => s.id.isIn(ids))).go();
  }

  // ——— Remplacer (story 2.2 : E02-REQ-13 à 20, INV-2, INV-9)

  Future<(SessionEntry, List<WorkoutEntry>)> _requireEntry(String entryId) async {
    final active = await _requireActive();
    final row = await (_db.select(
      _db.sessionEntries,
    )..where((e) => e.id.equals(entryId) & e.sessionId.equals(active.sessionId))).getSingleOrNull();
    if (row == null) throw const WorkoutException(WorkoutFailure.setNotFound);
    return (row, await _readEntries(active.sessionId));
  }

  /// La dernière fois que chacun de [exerciseIds] a été fait en séries, hors tempo lent, dans une séance terminée :
  /// date, séries notées ce jour-là, charge de la dernière série. Une charge de tempo lent, prise faute de mieux au
  /// lieu, ne se propose pas à un remplaçant (E05-REQ-21).
  Future<Map<String, LastPerformance>> _lastPerformances(Iterable<String> exerciseIds) async {
    final ids = exerciseIds.toSet();
    if (ids.isEmpty) return const {};
    final rows =
        await (_db.select(_db.workoutSets).join([
                innerJoin(_db.sessionEntries, _db.sessionEntries.id.equalsExp(_db.workoutSets.entryId)),
                innerJoin(_db.sessions, _db.sessions.id.equalsExp(_db.sessionEntries.sessionId)),
              ])
              ..where(
                _db.sessions.endedAt.isNotNull() &
                    _db.sessionEntries.format.equalsValue(ExerciseFormat.series) &
                    _db.sessionEntries.isTempo.equals(false) &
                    _db.sessionEntries.exerciseId.isIn(ids),
              )
              ..orderBy([
                OrderingTerm(expression: _db.sessions.startedAt),
                OrderingTerm(expression: _db.sessionEntries.position),
                OrderingTerm(expression: _db.workoutSets.position),
              ]))
            .get();
    final latest = <String, (String sessionId, int startedAt, int sets, double weightKg)>{};
    for (final row in rows) {
      final set = row.readTable(_db.workoutSets);
      final entry = row.readTable(_db.sessionEntries);
      final session = row.readTable(_db.sessions);
      final id = entry.exerciseId!;
      final known = latest[id];
      final sameSession = known != null && known.$1 == session.id;
      // Lignes rangées dans l'ordre : chaque série remplace la précédente comme dernière série.
      latest[id] = (session.id, session.startedAt, sameSession ? known.$3 + 1 : 1, set.weightKg);
    }
    return {
      for (final MapEntry(:key, :value) in latest.entries)
        key: LastPerformance(date: DateTime.fromMillisecondsSinceEpoch(value.$2), sets: value.$3, weightKg: value.$4),
    };
  }

  /// Ce que la feuille Remplacer propose pour l'exercice [entryId] de la séance en cours : même mouvement avec un
  /// autre matériel, puis les autres exercices du muscle, favoris d'abord (le moins récemment fait en tête),
  /// sans l'exercice en cours ni ceux marqués douleur. Tout vient du catalogue et de la base (INV-5).
  Future<Result<ReplacementChoices>> replacements(String entryId) => _guard(() async {
    final (row, entries) = await _requireEntry(entryId);
    final entry = entries.firstWhere((e) => e.id == entryId);
    final exerciseId = row.exerciseId;
    if (exerciseId == null || entry.isTimed) throw const WorkoutException(WorkoutFailure.notReplaceable);
    final settings = await _db.select(_db.exerciseSettings).get();
    final favorites = {
      for (final s in settings)
        if (s.preference == Preference.favorite) s.exerciseId,
    };
    final pain = {
      for (final s in settings)
        if (s.preference == Preference.pain) s.exerciseId,
    };
    final disliked = {
      for (final s in settings)
        if (s.preference == Preference.dislike) s.exerciseId,
    };
    final muscle = _catalogue.byId(exerciseId)?.muscle;
    final last = await _lastPerformances([
      for (final e in _catalogue.exercises)
        if (e.muscle == muscle) e.id,
    ]);
    final lists = replacementsFor(
      _catalogue,
      exerciseId,
      favorites: favorites,
      history: {for (final MapEntry(:key, :value) in last.entries) key: value.date},
      excluded: pain,
      disliked: disliked,
    );
    final equipmentSetting = {for (final s in settings) s.exerciseId: s.equipment};
    Replacement toReplacement(CatalogueExercise e) => Replacement(
      exerciseId: e.id,
      name: e.name,
      equipment: equipmentSetting[e.id] ?? e.equipment,
      isFavorite: favorites.contains(e.id),
      photoAssets: e.photoAssets,
      last: last[e.id],
    );
    final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(row.sessionId))).getSingle();
    final originId = entry.originExerciseId ?? exerciseId;
    return ReplacementChoices(
      entryId: entryId,
      exerciseName: entry.name,
      originExerciseId: originId,
      originName: _catalogue.byId(originId)?.name ?? originId,
      preferredExerciseId: preferredReplacementOf(entries, entry),
      templateName: entry.originTemplateName ?? session.name,
      muscle: muscle,
      sameMovement: [for (final e in lists.sameMovement) toReplacement(e)],
      sameMuscle: [for (final e in lists.sameMuscle) toReplacement(e)],
    );
  });

  /// Remplace l'exercice [entryId] par [exerciseId] pour la raison [reason], en une transaction.
  /// Seule la Séance change (AD-7) ; « je préfère celui-ci » marque l'entrée à garder, la séance type ne change qu'à
  /// la fin de la séance (INV-9). Sans série notée, l'entrée prend le nouvel exercice ; avec des séries, elles restent
  /// sur l'exercice d'origine et une nouvelle entrée juste après reprend les séries restantes, au moins une
  /// (E02-REQ-18) ; dans un superset, l'exercice d'origine en sort et passe devant lui, le remplaçant prend sa place.
  /// Une préférence survit à « machine prise » (E08-REQ-03.2) : sans série, elle attend dans `swapped_from_exercise_id`
  /// de l'entrée réécrite ; avec des séries, elle reste sur la sienne. Reprendre le remplaçant préféré le garde, quelle
  /// que soit la raison. « Je préfère » l'exercice de la séance type efface toute préférence de l'élément. L'entrée est
  /// marquée remplacée à la main (E05-REQ-23), sauf quand elle revient à un exercice que le lieu n'avait pas changé.
  /// Le tempo lent ne suit pas le remplaçant : il reprend les reps de la ligne de séance type (E05-REQ-11.1, 21.1).
  /// Renvoie l'entrée à faire.
  Future<Result<String>> replaceExercise(String entryId, String exerciseId, SwapReason reason) => _guard(
    () => _db.transaction(() async {
      final (row, entries) = await _requireEntry(entryId);
      final entry = entries.firstWhere((e) => e.id == entryId);
      final from = row.exerciseId;
      if (from == null || entry.isTimed) throw const WorkoutException(WorkoutFailure.notReplaceable);
      final target = _catalogue.byId(exerciseId);
      if (target == null) throw const WorkoutException(WorkoutFailure.exerciseNotFound);
      if (exerciseId == from) return entryId;

      final origin = entry.originExerciseId ?? from;
      final backToOrigin = exerciseId == origin;
      final kept =
          !backToOrigin && (reason == SwapReason.preferred || exerciseId == preferredReplacementOf(entries, entry));
      // Le remplaçant préféré de cette entrée attend quand « machine prise » la réécrit.
      final pending = entry.sets.isNotEmpty || kept || reason == SwapReason.preferred
          ? null
          : (entry.isKeptInTemplate ? from : entry.pendingExerciseId);
      final replaced = pending != null && pending != exerciseId ? pending : (backToOrigin ? null : origin);
      // Charge prévue : de retour à l'exercice de la séance type, sa charge de référence, comme au lancement ;
      // sinon la dernière notée du remplaçant dans une séance terminée ; jamais fait, voir `_freshWeight`. Un exercice
      // chargé n'est jamais proposé à 0 kg (E08-REQ-02).
      final line = (!backToOrigin && !row.isTempo) || row.templateItemId == null
          ? null
          : await (_db.select(_db.templateItems)..where((i) => i.id.equals(row.templateItemId!))).getSingleOrNull();
      final item = backToOrigin ? line : null;
      final double? proposed;
      if (item?.exerciseId == exerciseId) {
        proposed = item!.referenceWeightKg;
      } else if ((await _lastPerformances([exerciseId]))[exerciseId] case final last?) {
        proposed = last.weightKg;
      } else if (backToOrigin) {
        proposed = null;
      } else {
        // En tempo lent, la charge en cours est celle du lieu : le remplaçant part de la charge prévue.
        final planned = line?.referenceWeightKg;
        proposed = await _freshWeight(entry, target, fromKg: row.isTempo && (planned ?? 0) > 0 ? planned : null);
      }
      final plannedWeight = await referenceOrStartingWeight(_db, _catalogue, exerciseId, proposed);
      final byHand =
          !backToOrigin || entry.isPlaceSwap || await _isBlockedAtPlace(row.sessionId, target, plannedWeight);
      final swap = SessionEntriesCompanion(
        exerciseId: Value(exerciseId),
        equipmentOverride: const Value(null),
        // Le matériel en vigueur du remplaçant, copié comme au lancement (E06-REQ-51.2).
        equipment: Value(
          (await (_db.select(
            _db.exerciseSettings,
          )..where((s) => s.exerciseId.equals(exerciseId))).getSingleOrNull())?.equipment,
        ),
        swappedFromExerciseId: Value(replaced),
        swapReason: Value(replaced == null ? null : (kept ? SwapReason.preferred : reason)),
        isKeptInTemplate: Value(kept),
        plannedWeightKg: Value(plannedWeight),
        // Les reps de référence sont celles de l'exercice de la séance type : un remplaçant ne les reprend pas.
        plannedReps: Value(item?.exerciseId == exerciseId ? item!.referenceReps : null),
        isReplacedByHand: Value(byHand),
        isTempo: const Value(false),
        // Sorti du tempo lent : les reps de la séance type, sans ligne lisible celles d'avant.
        repsMin: row.isTempo && line != null ? Value(line.repsMin) : const Value.absent(),
        repsMax: row.isTempo && line != null ? Value(line.repsMax) : const Value.absent(),
      );

      // « Je préfère » l'exercice de la séance type : plus aucun remplaçant de cet élément n'est gardé ni en attente.
      if (backToOrigin && reason == SwapReason.preferred) {
        for (final e in entries.where((e) => isSameElement(e, entry))) {
          final isOrigin = e.exerciseId == origin;
          await (_db.update(_db.sessionEntries)..where((s) => s.id.equals(e.id))).write(
            SessionEntriesCompanion(
              isKeptInTemplate: const Value(false),
              swappedFromExerciseId: Value(isOrigin ? null : origin),
              swapReason: Value(isOrigin ? null : (e.isPlaceSwap ? SwapReason.place : SwapReason.machineTaken)),
            ),
          );
        }
      }

      String toDo = entryId;
      if (entry.sets.isEmpty) {
        await (_db.update(_db.sessionEntries)..where((e) => e.id.equals(entryId))).write(swap);
      } else {
        // Les séries faites restent sur l'exercice d'origine ; le remplaçant suit avec les séries restantes.
        // Coupée à ses séries faites, l'entrée d'origine quitte son superset et passe devant lui : le remplaçant prend
        // sa place entre les autres membres, qui restent côte à côte (E07-REQ-15).
        final done = entry.sets.length;
        final members = supersetMembers(supersetSlotsOf(entries), entries.indexOf(entry));
        final first = members == null ? row.position : entries[members.first].position;
        await (_db.update(_db.sessionEntries)..where((e) => e.id.equals(entryId))).write(
          // Jamais plus que prévu : une série de plus faite par l'utilisateur n'est pas une série de l'adaptation.
          SessionEntriesCompanion(
            plannedSets: Value(min(done, entry.targetSets)),
            groupKey: const Value(null),
            position: Value(first),
          ),
        );
        for (final e in entries.where((e) => e.position >= first && e.id != entryId)) {
          await (_db.update(
            _db.sessionEntries,
          )..where((s) => s.id.equals(e.id))).write(SessionEntriesCompanion(position: Value(e.position + 1)));
        }
        toDo = _uuid.v4();
        final left = entry.targetSets - done;
        await _db
            .into(_db.sessionEntries)
            .insert(
              row
                  .copyWith(
                    id: toDo,
                    position: row.position + 1,
                    plannedSets: Value(left < 1 ? 1 : left),
                    format: ExerciseFormat.series,
                  )
                  .toCompanion(false)
                  .copyWith(
                    exerciseId: swap.exerciseId,
                    equipmentOverride: swap.equipmentOverride,
                    equipment: swap.equipment,
                    swappedFromExerciseId: swap.swappedFromExerciseId,
                    swapReason: swap.swapReason,
                    isKeptInTemplate: swap.isKeptInTemplate,
                    plannedWeightKg: swap.plannedWeightKg,
                    plannedReps: swap.plannedReps,
                    isReplacedByHand: swap.isReplacedByHand,
                    isTempo: swap.isTempo,
                    repsMin: swap.repsMin.present ? swap.repsMin : Value(row.repsMin),
                    repsMax: swap.repsMax.present ? swap.repsMax : Value(row.repsMax),
                  ),
            );
      }
      await _updateActive(ActiveWorkoutsCompanion(currentEntryId: Value(toDo)));
      await _commitPoint('replaceExercise');
      return toDo;
    }),
  );

  /// L'exercice [exercise] ne se fait pas au lieu de la séance [sessionId] à [targetKg] : le lieu l'avait remplacé au
  /// lancement, même si un autre remplacement l'a fait oublier depuis.
  Future<bool> _isBlockedAtPlace(String sessionId, CatalogueExercise exercise, double? targetKg) async {
    final place = await _placeOf(sessionId);
    if (place.isGym) return false;
    final setting = await (_db.select(
      _db.exerciseSettings,
    )..where((s) => s.exerciseId.equals(exercise.id))).getSingleOrNull();
    return _obstacleAt(place, exercise, setting?.equipment ?? exercise.equipment, targetKg) != null;
  }

  PlaceObstacle? _obstacleAt(
    PlaceDescription place,
    CatalogueExercise exercise,
    Equipment equipment,
    double? targetKg,
  ) => placeObstacle(
    place,
    PlaceExercise(id: exercise.id, pwaName: exercise.pwaName, muscle: exercise.muscle, equipment: equipment),
    targetKg,
  );

  /// Le lieu a-t-il écarté la charge de [entry] de [referenceKg], la référence d'un élément de séance type ? Hors de la
  /// salle : l'exercice remplace celui prévu, sa charge prévue n'est pas la référence, ou le lieu n'a pas cette charge.
  /// Plus légère ou plus lourde, ce qui s'y note ne dit pas que la référence est trop lourde (E05-REQ-17.1).
  bool _isHeldByPlace(PlaceDescription place, WorkoutEntry entry, double? referenceKg) {
    if (place.isGym) return false;
    if (entry.isPlaceSwap) return true;
    if (referenceKg == null || referenceKg <= 0) return false;
    final planned = entry.plannedWeightKg, exercise = _catalogue.byId(entry.exerciseId ?? '');
    if (planned != null && (planned - referenceKg).abs() > 0.01) return true;
    if (exercise == null) return false;
    if (_obstacleAt(place, exercise, entry.equipment, referenceKg) != null) return true;
    return (closeLoad(place, entry.equipment, referenceKg)! - referenceKg).abs() > 0.01;
  }

  /// Charge proposée pour un remplaçant jamais fait. Le même mouvement avec un autre matériel part de la charge en cours
  /// (dernière série, sinon prévue), selon `freshLoad` ; un autre exercice, de la charge courante de son matériel
  /// (`typicalLoad`) : la charge d'une presse à cuisses ne dit rien d'un squat bulgare. Rien au poids du corps.
  /// [fromKg] : la charge à convertir à la place de celle en cours (la charge prévue d'un tempo lent).
  Future<double?> _freshWeight(WorkoutEntry entry, CatalogueExercise target, {double? fromKg}) async {
    final setting = await (_db.select(
      _db.exerciseSettings,
    )..where((s) => s.exerciseId.equals(target.id))).getSingleOrNull();
    final equipment = setting?.equipment ?? target.equipment;
    final from = setting?.stackFromLbs, step = setting?.stackStepLbs;
    final stack = from != null && step != null ? StackSetting(fromLbs: from, stepLbs: step) : null;
    final currentName = entry.exerciseId == null ? null : _catalogue.byId(entry.exerciseId!)?.pwaName;
    final current = fromKg ?? entry.lastSet?.weightKg ?? entry.plannedWeightKg;
    final sameMovement = currentName != null && movementKey(currentName) == movementKey(target.pwaName);
    if (sameMovement) {
      return freshLoad(equipment, target.muscle, target.pwaName, from: entry.equipment, fromKg: current, stack: stack);
    }
    return typicalLoad(equipment, target.muscle, target.pwaName, stack: stack);
  }

  /// Pose ou retire le favori de l'exercice [entryId], en une transaction. Le favori est une préférence, écrite
  /// tout de suite (E02-REQ-20). Sur un remplaçant, il vaut accord : l'entrée est gardée dans la séance type à la fin
  /// de la séance (E02-REQ-19, INV-9) ; retiré, elle ne l'est plus que si la raison était « je préfère celui-ci », et
  /// une préférence en attente reprend sa place (E08-REQ-03.2).
  Future<Result<void>> setFavorite(String entryId, bool favorite) => _guard(
    () => _db.transaction(() async {
      final (row, entries) = await _requireEntry(entryId);
      final exerciseId = row.exerciseId;
      if (exerciseId == null) throw const WorkoutException(WorkoutFailure.notReplaceable);
      final preference = favorite ? Preference.favorite : Preference.neutral;
      final changed = await (_db.update(
        _db.exerciseSettings,
      )..where((s) => s.exerciseId.equals(exerciseId))).write(ExerciseSettingsCompanion(preference: Value(preference)));
      if (changed == 0) {
        await _db
            .into(_db.exerciseSettings)
            .insert(ExerciseSettingsCompanion.insert(exerciseId: exerciseId, preference: Value(preference)));
      }
      if (entries.firstWhere((e) => e.id == entryId).isReplacement) {
        await (_db.update(_db.sessionEntries)..where((e) => e.id.equals(entryId))).write(
          SessionEntriesCompanion(isKeptInTemplate: Value(favorite || row.swapReason == SwapReason.preferred)),
        );
      }
      await _commitPoint('setFavorite');
    }),
  );

  // ——— Fin (AD-8)

  /// Termine la Séance en une transaction : date de fin, plus en cours, remplaçants gardés (INV-9), puis charge et
  /// reps de la prochaine fois de chaque exercice fait en séries, calculées par le moteur pour chaque élément de séance
  /// type qui le fait en séries, et écrites sans rien demander (E03-REQ-01, 13, 14, INV-7). Le RPE de la dernière série
  /// est retenu avec elles (E02-REQ-22). La charge d'un mouvement à faire progresser monte dès qu'une série touche le
  /// haut de la fourchette (E03-REQ-18) ; une charge qui casse un rapport du physique visé laisse l'ancienne, pour ces
  /// mouvements aussi (E03-REQ-11, INV-8). Une séance adaptée se juge sur les séries de la séance type : d'un exercice
  /// allongé, seules les premières comptent, pour la charge, les reps et le RPE. Une séance de deload ne fait rien
  /// progresser : seuls ses remplaçants gardés sont écrits (E06-REQ-07). Hors de la salle, un exercice ou
  /// une charge changés par le lieu ne baisse aucune charge de référence et ne fait progresser ni les rounds ni les
  /// tours (E05-REQ-17.1). Une écriture coupée ne change rien : la séance reste en cours (E03-REQ-13.1).
  ///
  /// Après l'enregistrement, hors de sa transaction, les records que la séance a battus (E06-REQ-59.1) : leur lecture
  /// ratée rend un bilan sans carte, et la séance reste enregistrée.
  Future<Result<FinishedWorkout>> finish() => _guard(() async {
    late final String sessionId;
    final finished = await _db.transaction(() async {
      final active = await _requireActive();
      sessionId = active.sessionId;
      final endedAt = _now();
      await (_db.update(_db.sessions)..where((s) => s.id.equals(active.sessionId))).write(
        SessionsCompanion(endedAt: Value(endedAt.millisecondsSinceEpoch)),
      );
      await (_db.delete(_db.activeWorkouts)..where((a) => a.id.equals(_activeId))).go();
      // Une séance d'une semaine finie, terminée après minuit : sa semaine se juge maintenant (E06-REQ-76).
      await settleEarnedBlocks(_db, endedAt);
      final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(active.sessionId))).getSingle();
      var entries = await _readEntries(session.id);
      // Terminer pendant un AMRAP : le tour commencé et pas fini ne compte pas (E07-REQ-13).
      for (final e in entries.where((e) => e.isAmrap)) {
        final amrap = amrapIn(entries, e)!;
        if (amrap.lead.id == e.id) await _dropUnfinishedRound(amrap);
      }
      if (entries.any((e) => e.isAmrap)) entries = await _readEntries(session.id);
      final activeItems = await _activeProgramItemIds();
      final place = await _placeOf(session.id);
      // Remplaçants gardés ou en attente (INV-9, E08-REQ-03) : l'élément de la séance type prend l'exercice, avec sa
      // dernière charge notée, sinon sa charge prévue, sinon sa charge de départ ; séries, reps, repos et format ne
      // changent pas (E02-REQ-17.2). Le choix « à faire progresser » suit l'exercice dans le programme en cours. La
      // progression qui suit part ensuite de ses séries, comme pour tout exercice de la séance type.
      final elements = {for (final e in entries) ?e.templateItemId: e};
      for (final MapEntry(key: itemId, value: element) in elements.entries) {
        final exerciseId = preferredReplacementOf(entries, element), origin = element.originExerciseId;
        if (exerciseId == null || exerciseId == origin) continue;
        final of = entries.where((e) => isSameElement(e, element) && e.exerciseId == exerciseId);
        final source = of.where((e) => e.sets.isNotEmpty).lastOrNull ?? of.lastOrNull;
        final last = source?.lastSet;
        await (_db.update(_db.templateItems)..where((i) => i.id.equals(itemId))).write(
          TemplateItemsCompanion(
            exerciseId: Value(exerciseId),
            referenceWeightKg: Value(
              await referenceOrStartingWeight(_db, _catalogue, exerciseId, last?.weightKg ?? source?.plannedWeightKg),
            ),
            referenceReps: Value(source?.plannedReps),
            // Le RPE d'un deload ne dit rien de la charge.
            referenceRpe: Value(session.isDeload ? null : last?.rpe),
            // La progression qui suit la note de nouveau, si elle écrit ; sinon rien à réparer (W7).
            referenceSessionId: const Value(null),
            previousReferenceWeightKg: const Value(null),
            previousReferenceReps: const Value(null),
            previousReferenceRpe: const Value(null),
          ),
        );
        if (origin != null && activeItems.contains(itemId)) await moveFocus(_db, from: origin, to: exerciseId);
      }
      if (session.isDeload) return _finishDeload(session, entries, activeItems, endedAt);

      // Ce qui est écrit dans le programme en cours : par élément de séance type, et le premier élément écrit de chaque
      // exercice. Un ancien programme est écrit aussi, mais le bilan n'annonce jamais sa charge (E08-REQ-04.1).
      final written = <String, NextLoad>{};
      final firstWritten = <String, NextLoad>{};
      final itemExercise = <String, String>{};
      final focus = await _focusIds();
      final judged = await _judgedSets(entries);
      // Rapports du physique visé (E03-REQ-10, 11, INV-8) : charges des groupes avant toute écriture, séance comprise ;
      // chaque montée est jugée contre elles, sans enchaînement entre les montées de la séance.
      final physique = await _physiqueAt(endedAt);
      for (final MapEntry(key: exerciseId, value: sets) in judged.done.entries) {
        final entry = judged.lastEntry[exerciseId]!;
        final items = await (_db.select(
          _db.templateItems,
        )..where((i) => i.exerciseId.equals(exerciseId) & i.format.equalsValue(ExerciseFormat.series))).get();
        for (final item in items) {
          final before = item.referenceWeightKg;
          final next = _nextLoadOf(
            item,
            sets,
            entry,
            physique,
            isFocus: focus.contains(exerciseId),
            previousWeightKg: before,
          );
          if (before != null &&
              next.weightKg < before &&
              judged.entriesOf[exerciseId]!.any((e) => _isHeldByPlace(place, e, before))) {
            continue;
          }
          if (activeItems.contains(item.id)) {
            written[item.id] = next;
            itemExercise[item.id] = exerciseId;
            firstWritten.putIfAbsent(exerciseId, () => next);
          }
          await (_db.update(_db.templateItems)..where((i) => i.id.equals(item.id))).write(
            TemplateItemsCompanion(
              referenceWeightKg: Value(next.weightKg),
              referenceReps: Value(next.reps),
              referenceRpe: Value(sets.last.rpe),
              // La séance qui a écrit cette charge, et la référence d'avant elle : la corriger ou la supprimer la répare
              // (W7, E06-REQ-43.3, 43.5).
              referenceSessionId: Value(session.id),
              previousReferenceWeightKg: Value(item.referenceWeightKg),
              previousReferenceReps: Value(item.referenceReps),
              previousReferenceRpe: Value(item.referenceRpe),
            ),
          );
        }
      }
      // EMOM et Tabata (E07-REQ-18, 19) : une rep de plus par round dans l'élément copié au lancement, s'il est
      // toujours dans ce format, quand tous les rounds prévus ont atteint la cible. La charge ne change jamais ici,
      // et les rounds n'entrent pas dans la progression des séries (E07-REQ-21).
      final roundReps = <String, int>{};
      for (final e in entries) {
        final plan = e.intervalPlan, itemId = e.templateItemId;
        if (plan == null || e.sets.isEmpty) continue;
        if (!place.isGym && _isHeldByPlace(place, e, await _referenceOf(itemId))) continue;
        final target = e.roundReps;
        final next = nextRoundReps([for (final s in e.sets) s.reps], plan.rounds, target);
        roundReps[e.id] = next;
        if (next == target || itemId == null) continue;
        await (_db.update(_db.templateItems)..where((i) => i.id.equals(itemId) & i.format.equalsValue(e.format))).write(
          TemplateItemsCompanion(referenceReps: Value(next)),
        );
      }
      // AMRAP (E07-REQ-20) : un tour de plus que les tours faits, dans chaque élément du circuit resté en AMRAP. La
      // charge ne change pas.
      final amrapTargets = <String, NextAmrap>{};
      for (final e in entries) {
        final roundsDone = amrapIn(entries, e)?.roundsDone ?? 0, itemId = e.templateItemId;
        if (roundsDone == 0) continue;
        if (!place.isGym && await _isCircuitChanged(place, session.templateId, amrapIn(entries, e)!)) continue;
        final next = nextAmrapRounds(roundsDone);
        final item = itemId == null
            ? null
            : await (_db.select(_db.templateItems)..where((i) => i.id.equals(itemId))).getSingleOrNull();
        amrapTargets[e.id] = (rounds: next, weightKg: item?.referenceWeightKg);
        if (itemId == null) continue;
        await (_db.update(_db.templateItems)..where((i) => i.id.equals(itemId) & i.format.equalsValue(e.format))).write(
          TemplateItemsCompanion(rounds: Value(next)),
        );
      }
      // La semaine de la séance est mesurée avec elle, même terminée après minuit le dimanche (E04-REQ-19).
      await recordWeekMeasure(_db, _catalogue, DateTime.fromMillisecondsSinceEpoch(session.startedAt));
      await _commitPoint('finish');
      // Le bilan montre exactement ce qui est écrit : l'élément copié au lancement s'il fait (désormais) cet exercice,
      // sinon le premier élément de l'exercice ; rien pour un exercice que le programme en cours ne fait pas en séries.
      NextLoad? writtenFor(WorkoutEntry e) {
        final itemId = e.templateItemId;
        if (itemId != null && itemExercise[itemId] == e.exerciseId) return written[itemId];
        return firstWritten[e.exerciseId];
      }

      return FinishedWorkout(
        name: session.name,
        startedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
        endedAt: endedAt,
        entries: [
          for (final e in entries)
            if (e.sets.isNotEmpty) e,
        ],
        notStarted: [
          for (final e in entries)
            if (e.sets.isEmpty) e,
        ],
        nextLoads: {
          for (final e in entries)
            if (e.sets.isNotEmpty && progresses(e)) e.id: ?writtenFor(e),
        },
        nextRoundReps: roundReps,
        nextAmraps: amrapTargets,
      );
    });
    return finished.withRecords(await _recordsOf(sessionId, finished));
  });

  /// Les records battus par la séance [sessionId], qui vient d'être enregistrée (E06-REQ-59.1) : contre les séances
  /// commencées avant elle, PWA comprise, à clé égale (AD-17). Un échec de lecture n'en rend aucun.
  Future<List<LiftRecord>> _recordsOf(String sessionId, FinishedWorkout finished) async {
    try {
      await beforeRecords?.call();
      final ids = {for (final e in finished.entries) ?e.exerciseId};
      if (ids.isEmpty) return const [];
      final (:sets, formats: _) = await readLiftSets(_db, _catalogue, exerciseIds: ids);
      final found = sessionRecords([for (final s in sets.values) ...s], sessionId: sessionId);
      // Dans l'ordre des exercices de la séance, chacun dans l'ordre des kinds.
      return [for (final id in ids) ...found.where((r) => r.set.exerciseId == id)];
    } on Object {
      return const [];
    }
  }

  /// Les séries qui jugent la charge de chaque exercice de [entries] (E03-REQ-01, E07) : celles des entrées en séries,
  /// hors tempo, ni circuit ni format chronométré. Seule l'adaptation prévoit plus de séries que la séance type : celles
  /// de rattrapage ne jugent pas la charge ; les séries que l'utilisateur ajoute de lui-même, elles, comptent toutes.
  /// Avec, par exercice, sa dernière entrée et toutes ses entrées. Partagé par la fin de séance et la réparation (W7).
  Future<_JudgedSets> _judgedSets(List<WorkoutEntry> entries) async {
    final done = <String, List<NotedSet>>{};
    final lastEntry = <String, WorkoutEntry>{};
    final entriesOf = <String, List<WorkoutEntry>>{};
    final itemIds = {for (final e in entries) ?e.templateItemId};
    final templateSets = {
      for (final i in await (_db.select(_db.templateItems)..where((i) => i.id.isIn(itemIds))).get())
        i.id: i.sets ?? defaultPlannedSets,
    };
    for (final e in entries) {
      final exerciseId = e.exerciseId;
      if (exerciseId == null || e.sets.isEmpty || !progresses(e)) continue;
      final template = templateSets[e.templateItemId];
      final isExtended = template != null && e.targetSets > template;
      done.putIfAbsent(exerciseId, () => []).addAll(isExtended ? e.sets.take(template) : e.sets);
      lastEntry[exerciseId] = e;
      entriesOf.putIfAbsent(exerciseId, () => []).add(e);
    }
    return (done: done, lastEntry: lastEntry, entriesOf: entriesOf);
  }

  /// Le physique visé et les charges de ses groupes à [at] (E03-REQ-10, INV-8), séance de [at] comprise : la lecture
  /// que Progress montre (`readPhysiqueAt`).
  Future<PhysiqueAt> _physiqueAt(DateTime at) => readPhysiqueAt(_db, _catalogue, at);

  /// Charge et reps de la prochaine fois de l'élément [item] d'après les séries [sets] de son exercice, faites sur
  /// [entry] (E03-REQ-01 à 11, 18) : la double progression, puis le physique visé, qui laisse [previousWeightKg] à une
  /// charge qui casserait un rapport (INV-8).
  NextLoad _nextLoadOf(
    TemplateItem item,
    List<NotedSet> sets,
    WorkoutEntry entry,
    PhysiqueAt physique, {
    required bool isFocus,
    required double? previousWeightKg,
  }) => balancedNextLoad(
    nextLoadFor(
      sets,
      plannedSets: item.sets,
      repsMin: item.repsMin,
      repsMax: item.repsMax,
      equipment: entry.equipment,
      stack: entry.stack,
      pulleyRatio: entry.pulleyRatio,
      focus: isFocus,
    ),
    physique: physique.target,
    groupLoads: physique.loads,
    // Squat d'abord : la presse et le hack squat ne sont pas contrôlés quand un squat compte (E03-REQ-10.4).
    reference: countedReference(
      referenceMovement(entry.exerciseId!, entry.muscle, entry.equipment),
      physique.sets,
      at: physique.at,
    ),
    previousWeightKg: previousWeightKg,
    repsMin: item.repsMin ?? item.repsMax ?? defaultReps,
    repsMax: item.repsMax ?? item.repsMin ?? defaultReps,
    equipment: entry.equipment,
    stack: entry.stack,
    pulleyRatio: entry.pulleyRatio ?? 1,
  );

  Future<double?> _referenceOf(String? itemId) async => itemId == null
      ? null
      : (await (_db.select(_db.templateItems)..where((i) => i.id.equals(itemId))).getSingleOrNull())?.referenceWeightKg;

  /// Le lieu a-t-il changé ou retiré un exercice du circuit AMRAP, ou sa charge ? Ses tours ne se comparent alors plus
  /// à ceux de la séance type.
  Future<bool> _isCircuitChanged(PlaceDescription place, String? templateId, Amrap amrap) async {
    for (final e in amrap.members) {
      if (_isHeldByPlace(place, e, await _referenceOf(e.templateItemId))) return true;
    }
    final groupKey = amrap.lead.groupKey;
    if (templateId == null || groupKey == null) return false;
    final planned =
        await (_db.select(_db.templateItems)..where(
              (i) =>
                  i.templateId.equals(templateId) &
                  i.groupKey.equals(groupKey) &
                  i.format.equalsValue(ExerciseFormat.amrap),
            ))
            .get();
    final done = {for (final e in amrap.members) e.templateItemId};
    return planned.any((i) => !done.contains(i.id));
  }

  /// Fin d'une séance de deload (E06-REQ-07) : ni charge, ni reps, ni RPE, ni tours visés n'est écrit. La semaine est
  /// mesurée, et le bilan annonce ce que la séance type garde pour la prochaine fois. Comme pour une autre séance, rien
  /// n'est annoncé pour un exercice que le programme en cours ne fait plus en séries (E08-REQ-04.1). Un AMRAP fait pour
  /// la première fois n'a pas encore de tours visés : rien n'est annoncé non plus.
  Future<FinishedWorkout> _finishDeload(
    Session session,
    List<WorkoutEntry> entries,
    Set<String> activeItems,
    DateTime endedAt,
  ) async {
    final startedAt = DateTime.fromMillisecondsSinceEpoch(session.startedAt);
    await recordWeekMeasure(_db, _catalogue, startedAt);
    await _commitPoint('finish');

    final done = [
      for (final e in entries)
        if (e.sets.isNotEmpty) e,
    ];
    final items = await _db.select(_db.templateItems).get();
    final nextLoads = <String, NextLoad>{};
    final nextRoundReps = <String, int>{};
    final nextAmraps = <String, NextAmrap>{};
    for (final e in done) {
      final own = items.where((i) => i.id == e.templateItemId).firstOrNull;
      if (e.isInterval) {
        nextRoundReps[e.id] = own?.referenceReps ?? e.roundReps;
      } else if (e.isAmrap) {
        final rounds = own?.rounds ?? 0;
        if ((amrapIn(entries, e)?.roundsDone ?? 0) > 0 && rounds > 0) {
          nextAmraps[e.id] = (rounds: rounds, weightKg: own?.referenceWeightKg);
        }
      } else if (progresses(e)) {
        // L'élément copié au lancement s'il fait cet exercice, sinon le premier de l'exercice.
        bool isDoneIn(TemplateItem i) =>
            activeItems.contains(i.id) && i.exerciseId == e.exerciseId && i.format == ExerciseFormat.series;
        final item = own != null && isDoneIn(own) ? own : items.where(isDoneIn).firstOrNull;
        if (item == null) continue;
        // Sans charge de référence, celle que le prochain lancement proposera (E08-REQ-02).
        final weightKg =
            await referenceOrStartingWeight(_db, _catalogue, e.exerciseId!, item.referenceWeightKg) ??
            e.plannedWeightKg ??
            0;
        final reps = item.referenceReps ?? item.repsMax ?? item.repsMin ?? defaultReps;
        nextLoads[e.id] = NextLoad(
          weightKg: weightKg,
          reps: reps,
          hint: ProgressionHint.held,
          fromWeightKg: weightKg,
          fromReps: reps,
          fromSets: e.sets.length,
        );
      }
    }
    return FinishedWorkout(
      name: session.name,
      startedAt: startedAt,
      endedAt: endedAt,
      entries: done,
      notStarted: [
        for (final e in entries)
          if (e.sets.isEmpty) e,
      ],
      nextLoads: nextLoads,
      nextRoundReps: nextRoundReps,
      nextAmraps: nextAmraps,
    );
  }

  /// Les éléments des séances types du programme en cours.
  Future<Set<String>> _activeProgramItemIds() async {
    final query = _db.select(_db.templateItems).join([
      innerJoin(_db.sessionTemplates, _db.sessionTemplates.id.equalsExp(_db.templateItems.templateId)),
      innerJoin(_db.programs, _db.programs.id.equalsExp(_db.sessionTemplates.programId)),
    ])..where(_db.programs.isActive.equals(true));
    return {for (final row in await query.get()) row.readTable(_db.templateItems).id};
  }

  // ——— Séance passée (E06, story 7 : E06-REQ-40 à 43, W1, W7)

  /// La séance passée [sessionId], telle qu'elle a été faite ; null si elle n'existe plus, ou si elle est en cours : une
  /// séance en cours ne s'ouvre pas depuis le calendrier (E06-REQ-41.4).
  Future<Result<PastWorkout?>> readPastWorkout(String sessionId) => _guard(() => _readPast(sessionId));

  /// La séance passée [sessionId], relue à chaque changement des tables qui la composent (AD-1).
  Stream<Result<PastWorkout?>> watchPastWorkout(String sessionId) async* {
    yield await readPastWorkout(sessionId);
    final updates = _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.sessions, _db.sessionEntries, _db.workoutSets, _db.activeWorkouts]),
    );
    await for (final _ in updates) {
      yield await readPastWorkout(sessionId);
    }
  }

  Future<PastWorkout?> _readPast(String sessionId) async {
    final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(sessionId))).getSingleOrNull();
    if (session == null || await _isRunning(sessionId)) return null;
    final entries = await _readEntries(session.id, isPast: true);
    return PastWorkout(
      id: session.id,
      name: session.name,
      startedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
      place: await _placeKindOf(session.id),
      isDeload: session.isDeload,
      entries: entries,
      records: await _pastRecords(session.id, entries),
    );
  }

  /// Les records que chaque série de la séance passée [sessionId] a battus (E06-REQ-40.6), contre les séances commencées
  /// avant elle : recalculés à chaque lecture, une séance d'avant corrigée ou supprimée les change (E06-REQ-60.3). Leur
  /// lecture ratée n'en rend aucun : la séance s'ouvre quand même, ses séries à corriger.
  Future<Map<String, List<LiftRecordKind>>> _pastRecords(String sessionId, List<WorkoutEntry> entries) async {
    final ids = {
      for (final e in entries)
        if (e.format == ExerciseFormat.series && e.sets.isNotEmpty) ?e.exerciseId,
    };
    if (ids.isEmpty) return const {};
    try {
      await beforeRecords?.call();
      final (:sets, formats: _) = await readLiftSets(_db, _catalogue, exerciseIds: ids);
      final records = <String, List<LiftRecordKind>>{};
      for (final r in sessionRecords([for (final s in sets.values) ...s], sessionId: sessionId)) {
        if (r.set.setId case final setId?) records.putIfAbsent(setId, () => []).add(r.kind);
      }
      return records;
    } on Object {
      return const {};
    }
  }

  Future<bool> _isRunning(String sessionId) async => (await _activeRow())?.sessionId == sessionId;

  /// La séance passée [sessionId] ; lève [WorkoutFailure.workoutNotFound] si elle n'existe plus,
  /// [WorkoutFailure.stillRunning] si elle est en cours.
  Future<Session> _requirePast(String sessionId) async {
    final session = await (_db.select(_db.sessions)..where((s) => s.id.equals(sessionId))).getSingleOrNull();
    if (session == null) throw const WorkoutException(WorkoutFailure.workoutNotFound);
    if (await _isRunning(sessionId)) throw const WorkoutException(WorkoutFailure.stillRunning);
    return session;
  }

  /// Corrige la série [setId] d'une séance passée (E06-REQ-41.2) : charge en kg affichés, reps et effort. Dans la même
  /// transaction (AD-8), sa semaine est remesurée aux cibles d'aujourd'hui (W1, E06-REQ-43.1), et la charge de référence
  /// que cette séance avait écrite est recalculée par la règle de fin de séance (W7, E06-REQ-43.4). Série introuvable ou
  /// séance en cours : une erreur, et rien ne change.
  Future<Result<void>> correctPastSet(String setId, {required double weightKg, required int reps, double? rpe}) =>
      _guard(
        () => _db.transaction(() async {
          final row = await (_db.select(_db.workoutSets).join([
            innerJoin(_db.sessionEntries, _db.sessionEntries.id.equalsExp(_db.workoutSets.entryId)),
          ])..where(_db.workoutSets.id.equals(setId))).getSingleOrNull();
          if (row == null) throw const WorkoutException(WorkoutFailure.setNotFound);
          final session = await _requirePast(row.readTable(_db.sessionEntries).sessionId);
          await (_db.update(_db.workoutSets)..where((s) => s.id.equals(setId))).write(
            WorkoutSetsCompanion(weightKg: Value(weightKg), reps: Value(reps), rpe: Value(rpe)),
          );
          final startedAt = DateTime.fromMillisecondsSinceEpoch(session.startedAt);
          await recordWeekMeasure(_db, _catalogue, startedAt);
          // Le bloc en cours suit ses semaines faites ; un bloc fini reste acquis (E06-REQ-76.8).
          await settleEarnedBlocks(_db, _now());
          // Une séance d'un bloc fini : son maintien est remesuré (E06-REQ-43.9).
          await recordBlockResults(_db, _catalogue, _now(), changed: [startedAt]);
          await _repairAfterCorrection(session);
          await _commitPoint('correctPastSet');
        }),
      );

  /// Supprime la séance passée [sessionId], ses entrées et ses séries (E06-REQ-42.2), en une transaction (AD-8) : les
  /// charges de référence qu'elle avait écrites reprennent celles d'avant elle (W7, E06-REQ-43.5), puis sa semaine est
  /// remesurée aux cibles d'aujourd'hui (W1, E06-REQ-43.1). Introuvable ou en cours : une erreur, et rien ne change.
  Future<Result<void>> deletePastWorkout(String sessionId) => _guard(
    () => _db.transaction(() async {
      final session = await _requirePast(sessionId);
      for (final item in await _itemsWrittenBy(session.id)) {
        await _restoreBefore(item);
      }
      await (_db.delete(_db.sessions)..where((s) => s.id.equals(sessionId))).go();
      final startedAt = DateTime.fromMillisecondsSinceEpoch(session.startedAt);
      await recordWeekMeasure(_db, _catalogue, startedAt);
      // Une semaine du bloc en cours défaite le fait repartir en semaine 1 ; un bloc fini reste acquis (E06-REQ-76.8).
      await settleEarnedBlocks(_db, _now());
      await recordBlockResults(_db, _catalogue, _now(), changed: [startedAt]);
      await _commitPoint('deletePastWorkout');
    }),
  );

  /// Les éléments de séance type en séries dont la charge de référence a été écrite par la séance [sessionId] (W7) ;
  /// un élément passé depuis en Tabata ou en EMOM garde ses reps par round.
  Future<List<TemplateItem>> _itemsWrittenBy(String sessionId) => (_db.select(
    _db.templateItems,
  )..where((i) => i.referenceSessionId.equals(sessionId) & i.format.equalsValue(ExerciseFormat.series))).get();

  /// Remet à [item] la référence qu'il avait avant la séance qui l'a écrite, comme si elle n'avait rien écrit
  /// (E06-REQ-43.5) ; la séance et la référence d'avant s'effacent.
  Future<void> _restoreBefore(TemplateItem item) =>
      (_db.update(_db.templateItems)..where((i) => i.id.equals(item.id))).write(
        TemplateItemsCompanion(
          referenceWeightKg: Value(item.previousReferenceWeightKg),
          referenceReps: Value(item.previousReferenceReps),
          referenceRpe: Value(item.previousReferenceRpe),
          referenceSessionId: const Value(null),
          previousReferenceWeightKg: const Value(null),
          previousReferenceReps: const Value(null),
          previousReferenceRpe: const Value(null),
        ),
      );

  /// Après la correction d'une série de [session] : chaque charge de référence qu'elle avait écrite est recalculée comme
  /// à sa fin (W7, E06-REQ-43.4), d'après ses séries corrigées, la référence d'avant elle et les rapports du physique
  /// visé à sa fin. Si le lieu tenait la charge et qu'elle baisse, la fin n'aurait rien écrit : la référence d'avant
  /// revient (E05-REQ-17.1). Une séance qui n'a rien écrit (deload, PWA) : rien ne
  /// change (E06-REQ-43.6).
  Future<void> _repairAfterCorrection(Session session) async {
    final items = await _itemsWrittenBy(session.id);
    if (items.isEmpty) return;
    final entries = await _readEntries(session.id, isPast: true);
    final judged = await _judgedSets(entries);
    final physique = await _physiqueAt(DateTime.fromMillisecondsSinceEpoch(session.endedAt ?? session.startedAt));
    final focus = await _focusIds();
    final place = await _placeOf(session.id);
    for (final item in items) {
      final exerciseId = item.exerciseId;
      final sets = exerciseId == null ? null : judged.done[exerciseId];
      if (exerciseId == null || sets == null) {
        await _restoreBefore(item);
        continue;
      }
      final previous = item.previousReferenceWeightKg;
      final next = _nextLoadOf(
        item,
        sets,
        judged.lastEntry[exerciseId]!,
        physique,
        isFocus: focus.contains(exerciseId),
        previousWeightKg: previous,
      );
      if (previous != null &&
          next.weightKg < previous &&
          judged.entriesOf[exerciseId]!.any((e) => _isHeldByPlace(place, e, previous))) {
        await _restoreBefore(item);
        continue;
      }
      // La séance et la référence d'avant restent : une autre correction repart d'elles.
      await (_db.update(_db.templateItems)..where((i) => i.id.equals(item.id))).write(
        TemplateItemsCompanion(
          referenceWeightKg: Value(next.weightKg),
          referenceReps: Value(next.reps),
          referenceRpe: Value(sets.last.rpe),
        ),
      );
    }
  }

  /// Supprime la séance en cours et ses séries ; séances types et charges ne bougent pas (E02-REQ-24).
  Future<Result<void>> abandon() => _guard(
    () => _db.transaction(() async {
      final active = await _requireActive();
      await (_db.delete(_db.sessions)..where((s) => s.id.equals(active.sessionId))).go();
      // Sa semaine, si elle est finie, se juge sans elle (E06-REQ-76).
      await settleEarnedBlocks(_db, _now());
    }),
  );
}

/// L'entrée fait-elle progresser la charge de son exercice ? Un exercice en séries, hors tempo lent ; ni circuit ni
/// format chronométré (E03-REQ-01, E07).
bool progresses(WorkoutEntry entry) => entry.exerciseId != null && !entry.isTimed && !entry.isTempo;

/// Charge et reps de la prochaine fois (moteur, E03-REQ-01 à 09) d'après les séries [sets] d'un exercice, pour une
/// prescription telle que la base la garde : séries prévues absentes, 3 ; fourchette absente, l'autre borne, sinon 10.
/// [pulleyRatio] : le rapport de la poulie réglé sur l'exercice ; chaque série garde le sien pour sa charge réelle.
/// [focus] : mouvement à faire progresser (E03-REQ-18).
NextLoad nextLoadFor(
  List<NotedSet> sets, {
  int? plannedSets,
  int? repsMin,
  int? repsMax,
  required Equipment equipment,
  StackSetting? stack,
  double? pulleyRatio,
  bool focus = false,
}) => nextLoad(
  [for (final s in sets) DoneSet(weightKg: s.weightKg, reps: s.reps, pulleyRatio: s.pulleyRatio, rpe: s.rpe)],
  plannedSets: plannedSets ?? defaultPlannedSets,
  repsMin: repsMin ?? repsMax ?? defaultReps,
  repsMax: repsMax ?? repsMin ?? defaultReps,
  equipment: equipment,
  stack: stack,
  pulleyRatio: pulleyRatio ?? 1,
  focus: focus,
);

/// Les séries qui jugent la charge, par exercice, avec la dernière entrée de chacun et toutes ses entrées.
typedef _JudgedSets = ({
  Map<String, List<NotedSet>> done,
  Map<String, WorkoutEntry> lastEntry,
  Map<String, List<WorkoutEntry>> entriesOf,
});
