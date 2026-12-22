// Mouvements à faire progresser (E03, story 3.3 : E03-REQ-16, 19, INV-1, INV-5). Un choix est un réglage d'exercice :
// `exercise_settings.focused_at`, l'instant du choix ; null, pas choisi. Tout est en base locale, sans réseau.
//
// Choisir un mouvement absent du programme en cours vaut accord pour l'ajouter (décision d'Alexis, 2026-12-21) : il
// entre en tête de la séance type qui travaille le plus son muscle. Rien d'autre ne touche aux séances types (INV-1).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/focus.dart';

/// Ce qui empêche un choix, hors panne d'écriture.
enum FocusFailure {
  /// Exercice absent du catalogue.
  exerciseNotFound,
}

class FocusException implements Exception {
  const FocusException(this.failure);
  final FocusFailure failure;

  @override
  String toString() => 'FocusException(${failure.name})';
}

/// Prescription d'un mouvement ajouté quand sa séance type d'accueil n'a pas d'autre élément de son muscle en séries.
const _defaultSets = 3, _defaultRepsMin = 8, _defaultRepsMax = 12, _defaultRest = 90;

class FocusRepository {
  FocusRepository(this._db, this._catalogue, {Now? now}) : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final Catalogue _catalogue;
  final Now _now;
  static const _uuid = Uuid();

  /// Appelé à la fin de chaque transaction, avant qu'elle soit validée : un test y lève une erreur
  /// pour prouver que rien n'est écrit (« choose », « remove »).
  @visibleForTesting
  Future<void> Function(String operation)? beforeCommit;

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

  // ——— Lire

  /// Les mouvements à faire progresser et les exercices du programme en cours.
  Future<Result<FocusOverview>> loadFocus() => _guard(_readFocus);

  /// Les mêmes, relus à chaque changement des réglages d'exercice ou du programme (AD-1).
  Stream<Result<FocusOverview>> watchFocus() async* {
    yield await loadFocus();
    final updates = _db.tableUpdates(
      TableUpdateQuery.onAllTables([_db.exerciseSettings, _db.programs, _db.sessionTemplates, _db.templateItems]),
    );
    await for (final _ in updates) {
      yield await loadFocus();
    }
  }

  /// Réglages des mouvements à faire progresser, du plus ancien choix au plus récent.
  Future<List<ExerciseSetting>> _focusSettings() =>
      (_db.select(_db.exerciseSettings)
            ..where((s) => s.focusedAt.isNotNull())
            ..orderBy([(s) => OrderingTerm(expression: s.focusedAt), (s) => OrderingTerm(expression: s.exerciseId)]))
          .get();

  /// Séances types du programme en cours, dans l'ordre, avec leurs éléments dans l'ordre ; null sans programme.
  Future<List<(SessionTemplate, List<TemplateItem>)>?> _activeTemplates() async {
    final program = await (_db.select(_db.programs)..where((p) => p.isActive.equals(true))).get();
    if (program.isEmpty) return null;
    final templates =
        await (_db.select(_db.sessionTemplates)
              ..where((t) => t.programId.equals(program.first.id))
              ..orderBy([(t) => OrderingTerm(expression: t.position)]))
            .get();
    final items =
        await (_db.select(_db.templateItems)
              ..where((i) => i.templateId.isIn([for (final t in templates) t.id]))
              ..orderBy([(i) => OrderingTerm(expression: i.position)]))
            .get();
    return [
      for (final t in templates)
        (
          t,
          [
            for (final i in items)
              if (i.templateId == t.id) i,
          ],
        ),
    ];
  }

  Future<FocusOverview> _readFocus() async {
    final templates = await _activeTemplates();
    final movements = <FocusMovement>[];
    for (final setting in await _focusSettings()) {
      final exercise = _catalogue.byId(setting.exerciseId);
      if (exercise == null) continue;
      final host = templates?.where((t) => t.$2.any((i) => i.exerciseId == exercise.id)).firstOrNull;
      final item = host?.$2.firstWhere((i) => i.exerciseId == exercise.id);
      final series = item != null && item.format == ExerciseFormat.series && item.referenceWeightKg != null;
      movements.add(
        FocusMovement(
          exerciseId: exercise.id,
          name: exercise.name,
          muscle: exercise.muscle,
          equipment: setting.equipment ?? exercise.equipment,
          templateName: host?.$1.name,
          nextWeightKg: series ? item.referenceWeightKg : null,
          nextReps: series ? item.referenceReps ?? item.repsMax ?? item.repsMin : null,
          pulleyRatio: setting.pulleyRatio,
        ),
      );
    }
    return FocusOverview(
      movements: movements,
      programExerciseIds: {
        for (final (_, items) in templates ?? const <(SessionTemplate, List<TemplateItem>)>[])
          for (final i in items)
            if (i.exerciseId != null) i.exerciseId!,
      },
      hasProgram: templates != null,
    );
  }

  // ——— Choisir, retirer

  /// Choisit [exerciseId] comme mouvement à faire progresser, en une transaction : il devient le plus récent, et le
  /// plus ancien est retiré au-delà de trois (E03-REQ-16). Absent du programme en cours, il est ajouté en tête de la
  /// séance type qui travaille le plus son muscle, sans question (E03-REQ-19, INV-1). Renvoie le nom de cette séance
  /// type, ou null s'il n'a été ajouté nulle part (déjà au programme, ou pas de programme).
  Future<Result<String?>> choose(String exerciseId) => _guard(
    () => _db.transaction(() async {
      final exercise = _catalogue.byId(exerciseId);
      if (exercise == null) throw const FocusException(FocusFailure.exerciseNotFound);

      final current = await _focusSettings();
      final next = withFocus([for (final s in current) s.exerciseId], exerciseId);
      for (final s in current) {
        if (!next.contains(s.exerciseId)) await _setFocusedAt(s.exerciseId, null);
      }
      // Un instant strictement après le dernier choix : l'ordre du choix tient même dans la même milliseconde.
      final last = current.isEmpty ? null : current.last.focusedAt;
      final now = _now().millisecondsSinceEpoch;
      await _setFocusedAt(exerciseId, last != null && last >= now ? last + 1 : now);

      final host = await _addToProgram(exercise);
      await _commitPoint('choose');
      return host;
    }),
  );

  /// Retire [exerciseId] des mouvements à faire progresser ; sa ligne de réglages reste, comme pour le favori.
  Future<Result<void>> remove(String exerciseId) => _guard(
    () => _db.transaction(() async {
      await _setFocusedAt(exerciseId, null);
      await _commitPoint('remove');
    }),
  );

  Future<void> _setFocusedAt(String exerciseId, int? focusedAt) async {
    final changed = await (_db.update(
      _db.exerciseSettings,
    )..where((s) => s.exerciseId.equals(exerciseId))).write(ExerciseSettingsCompanion(focusedAt: Value(focusedAt)));
    if (changed == 0 && focusedAt != null) {
      await _db
          .into(_db.exerciseSettings)
          .insert(ExerciseSettingsCompanion.insert(exerciseId: exerciseId, focusedAt: Value(focusedAt)));
    }
  }

  /// Ajoute [exercise] en tête de la séance type qui travaille le plus son muscle s'il n'est dans aucune séance type
  /// du programme en cours (E03-REQ-19.1) ; renvoie le nom de cette séance type, ou null.
  Future<String?> _addToProgram(CatalogueExercise exercise) async {
    final templates = await _activeTemplates();
    if (templates == null || templates.isEmpty) return null;
    if (templates.any((t) => t.$2.any((i) => i.exerciseId == exercise.id))) return null;

    final index = templateForMuscle([
      for (final (_, items) in templates)
        [for (final i in items) i.exerciseId == null ? null : _catalogue.byId(i.exerciseId!)?.muscle],
    ], exercise.muscle)!;
    final (template, items) = templates[index];
    // Le programme porte déjà l'objectif du muscle : séries, fourchette et repos du premier élément de ce muscle en
    // séries dans cette séance type, champ par champ ; ce qu'il ne dit pas, et sans lui tout, 3 × 8-12, 90 s.
    final model = items
        .where(
          (i) =>
              i.format == ExerciseFormat.series &&
              i.exerciseId != null &&
              _catalogue.byId(i.exerciseId!)?.muscle == exercise.muscle,
        )
        .firstOrNull;

    for (final i in items.reversed) {
      await (_db.update(
        _db.templateItems,
      )..where((t) => t.id.equals(i.id))).write(TemplateItemsCompanion(position: Value(i.position + 1)));
    }
    await _db
        .into(_db.templateItems)
        .insert(
          TemplateItemsCompanion.insert(
            id: _uuid.v4(),
            templateId: template.id,
            position: 0,
            exerciseId: Value(exercise.id),
            format: ExerciseFormat.series,
            sets: Value(model?.sets ?? _defaultSets),
            repsMin: Value(model?.repsMin ?? _defaultRepsMin),
            repsMax: Value(model?.repsMax ?? _defaultRepsMax),
            restSeconds: Value(model?.restSeconds ?? _defaultRest),
            referenceWeightKg: Value(await _startingWeight(exercise)),
          ),
        );
    return template.name;
  }

  /// Charge de départ d'un mouvement ajouté : la plus lourde de la dernière séance terminée où il a été fait en
  /// séries avec son matériel, calée sur ce matériel ; une entrée faite sur un autre matériel (`equipment_override`) ne
  /// compte pas. Jamais fait ainsi, la charge courante de son matériel (`typicalLoad`).
  Future<double> _startingWeight(CatalogueExercise exercise) async {
    final setting = await (_db.select(
      _db.exerciseSettings,
    )..where((s) => s.exerciseId.equals(exercise.id))).getSingleOrNull();
    final equipment = setting?.equipment ?? exercise.equipment;
    final from = setting?.stackFromLbs, step = setting?.stackStepLbs;
    final stack = from != null && step != null ? StackSetting(fromLbs: from, stepLbs: step) : null;

    final lastSession =
        await (_db.select(_db.sessionEntries).join([
                innerJoin(_db.sessions, _db.sessions.id.equalsExp(_db.sessionEntries.sessionId)),
                innerJoin(_db.workoutSets, _db.workoutSets.entryId.equalsExp(_db.sessionEntries.id)),
              ])
              ..where(
                _db.sessions.endedAt.isNotNull() &
                    _db.sessionEntries.exerciseId.equals(exercise.id) &
                    _db.sessionEntries.format.equalsValue(ExerciseFormat.series) &
                    _db.sessionEntries.equipmentOverride.isNull(),
              )
              ..orderBy([OrderingTerm.desc(_db.sessions.startedAt)])
              ..limit(1))
            .map((row) => row.readTable(_db.sessions).id)
            .getSingleOrNull();
    if (lastSession == null) return typicalLoad(equipment, exercise.muscle, exercise.name, stack: stack);

    final weights =
        await (_db.select(_db.workoutSets).join([
              innerJoin(_db.sessionEntries, _db.sessionEntries.id.equalsExp(_db.workoutSets.entryId)),
            ])..where(
              _db.sessionEntries.sessionId.equals(lastSession) &
                  _db.sessionEntries.exerciseId.equals(exercise.id) &
                  _db.sessionEntries.format.equalsValue(ExerciseFormat.series) &
                  _db.sessionEntries.equipmentOverride.isNull(),
            ))
            .map((row) => row.readTable(_db.workoutSets).weightKg)
            .get();
    final heaviest = weights.reduce((a, b) => a > b ? a : b);
    return nearestWeight(equipment, heaviest, stack: stack);
  }
}
