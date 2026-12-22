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
            sets: Value(model?.sets ?? focusDefaultSets),
            repsMin: Value(model?.repsMin ?? focusDefaultRepsMin),
            repsMax: Value(model?.repsMax ?? focusDefaultRepsMax),
            restSeconds: Value(model?.restSeconds ?? focusDefaultRestSeconds),
            // 0 au poids du corps : sans charge de référence, la carte du mouvement ne dirait pas ses prochaines reps.
            referenceWeightKg: Value(await startingWeight(_db, exercise) ?? 0),
          ),
        );
    return template.name;
  }
}

/// Charge de départ d'un exercice sans charge de référence (E08-REQ-02, E03-REQ-19) : la plus lourde de la dernière
/// séance terminée où il a été fait en séries avec son matériel, calée sur ce matériel ; une entrée faite sur un autre
/// matériel (`equipment_override`) ou en tempo lent ne compte pas, ni une série à 0 kg d'un exercice chargé. Jamais fait
/// ainsi, ou trop léger pour ce matériel, la charge courante de son matériel (`typicalLoad`). Au poids du corps, null
/// (« sans charge ») à la place de 0.
Future<double?> startingWeight(AppDatabase db, CatalogueExercise exercise) async {
  final setting = await _settingOf(db, exercise.id);
  final equipment = setting?.equipment ?? exercise.equipment;
  final from = setting?.stackFromLbs, step = setting?.stackStepLbs;
  final stack = from != null && step != null ? StackSetting(fromLbs: from, stepLbs: step) : null;

  final heaviest = await _lastHeaviestInSets(db, exercise.id, loadedOnly: equipment != Equipment.bodyweight) ?? 0;
  final last = heaviest > 0 ? nearestWeight(equipment, heaviest, stack: stack) : 0.0;
  if (last > 0) return last;
  final usual = typicalLoad(equipment, exercise.muscle, exercise.pwaName, stack: stack);
  return usual > 0 ? usual : null;
}

/// La charge de référence [reference] de [exerciseId], ou sa charge de départ ([startingWeight]) quand il n'en a pas ;
/// 0 kg sur un exercice chargé n'en est pas une (E08-REQ-02). Un exercice hors catalogue garde [reference].
Future<double?> referenceOrStartingWeight(
  AppDatabase db,
  Catalogue catalogue,
  String exerciseId,
  double? reference,
) async {
  if (reference != null && reference > 0) return reference;
  final exercise = catalogue.byId(exerciseId);
  if (exercise == null) return reference;
  if (reference != null) {
    final equipment = (await _settingOf(db, exerciseId))?.equipment ?? exercise.equipment;
    if (equipment == Equipment.bodyweight) return reference;
  }
  return startingWeight(db, exercise);
}

Future<ExerciseSetting?> _settingOf(AppDatabase db, String exerciseId) =>
    (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(exerciseId))).getSingleOrNull();

/// La charge la plus lourde de la dernière séance terminée où [exerciseId] a été fait en séries avec son matériel,
/// hors tempo lent ; null s'il ne l'a jamais été. [loadedOnly] : les séries à 0 kg ne comptent pas.
Future<double?> _lastHeaviestInSets(AppDatabase db, String exerciseId, {required bool loadedOnly}) async {
  final last = (await lastHeaviestInSets(db, exerciseId: exerciseId))[exerciseId];
  return loadedOnly ? last?.loadedKg : last?.anyKg;
}

/// La charge la plus lourde de la dernière séance terminée où un exercice a été fait en séries avec son matériel, hors
/// tempo lent : [anyKg] toutes séries comprises, [loadedKg] sans les séries à 0 kg (null si toutes l'étaient).
typedef LastHeaviest = ({double anyKg, double? loadedKg});

/// [LastHeaviest] de chaque exercice déjà fait, en une requête ; [exerciseId] : de celui-là seulement.
Future<Map<String, LastHeaviest>> lastHeaviestInSets(AppDatabase db, {String? exerciseId}) async {
  final entries = db.sessionEntries, heaviest = db.workoutSets.weightKg.max();
  final query =
      db.selectOnly(entries).join([
          innerJoin(db.sessions, db.sessions.id.equalsExp(entries.sessionId), useColumns: false),
          innerJoin(db.workoutSets, db.workoutSets.entryId.equalsExp(entries.id), useColumns: false),
        ])
        ..addColumns([entries.exerciseId, heaviest])
        ..where(
          db.sessions.endedAt.isNotNull() &
              (exerciseId == null ? entries.exerciseId.isNotNull() : entries.exerciseId.equals(exerciseId)) &
              entries.format.equalsValue(ExerciseFormat.series) &
              entries.equipmentOverride.isNull() &
              entries.isTempo.equals(false),
        )
        ..groupBy([entries.exerciseId, db.sessions.id])
        ..orderBy([OrderingTerm(expression: db.sessions.startedAt)]);
  final last = <String, LastHeaviest>{};
  for (final row in await query.get()) {
    // De la plus ancienne séance à la plus récente : la dernière l'emporte.
    final id = row.read(entries.exerciseId)!, kg = row.read(heaviest)!;
    last[id] = (anyKg: kg, loadedKg: kg > 0 ? kg : last[id]?.loadedKg);
  }
  return last;
}
