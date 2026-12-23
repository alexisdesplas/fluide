// Le programme en cours et ses séances types (propriétaire : E01) : lecture, adoption d'un programme validé et
// changement d'un exercice.

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import 'package:uuid/uuid.dart';

import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/program_adoption.dart';
import '../models/program_overview.dart';
import 'block_repository.dart';
import 'focus_repository.dart';
import 'settings_repository.dart';
import 'week_repository.dart';

class ProgramRepository {
  ProgramRepository(this._db, this._catalogue);
  final AppDatabase _db;
  final Catalogue _catalogue;

  /// Programme en cours, ou null si l'app est vide.
  Future<Result<ProgramOverview?>> loadActiveProgram() async {
    try {
      return Result.ok(await _readActiveProgram());
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Le programme en cours, relu à chaque changement des tables qui le composent (AD-1).
  Stream<Result<ProgramOverview?>> watchActiveProgram() async* {
    yield await loadActiveProgram();
    final updates = _db.tableUpdates(
      TableUpdateQuery.onAllTables([
        _db.programs,
        _db.sessionTemplates,
        _db.templateItems,
        _db.programWeekDays,
        _db.circuits,
        _db.exerciseSettings,
      ]),
    );
    await for (final _ in updates) {
      yield await loadActiveProgram();
    }
  }

  /// Enregistre le programme validé à l'onboarding ou à une regénération, avec Ta semaine, les Réglages Fluide,
  /// le profil, les séances types, la semaine type et les séances prévues de la semaine en cours, dans une seule
  /// transaction (E01-REQ-10.1, 14.3, 24.1) : si une écriture échoue, la base reste celle d'avant. Le programme validé
  /// devient le programme en cours ; l'ancien reste en base, inactif. Un exercice que l'ancien programme en cours fait
  /// en séries garde ensemble sa charge, ses reps et son RPE de référence, les reps ramenées dans la nouvelle fourchette
  /// (E01-REQ-14.4, 14.10 à 14.12) ; les autres partent de leur charge de départ (E08-REQ-02).
  Future<Result<void>> adoptProgram(ProgramAdoption adoption) async {
    const uuid = Uuid();
    final programId = uuid.v4();
    final templateIds = [for (final _ in adoption.program.sessions) uuid.v4()];
    try {
      await _db.transaction(() async {
        final references = await _activeProgramReferences();
        // Avant les nouvelles cibles : les semaines passées jamais mesurées gardent les anciennes (E04-REQ-19).
        await recordDueMeasures(_db, _catalogue, adoption.now);
        await _db
            .into(_db.weekSettings)
            .insertOnConflictUpdate(
              WeekSettingsCompanion.insert(
                id: const Value(1),
                sessionsPerWeek: adoption.sessionsPerWeek,
                minutesPerSession: adoption.minutesPerSession,
              ),
            );
        for (final MapEntry(key: muscle, value: setting) in adoption.muscles.entries) {
          await _db
              .into(_db.muscleSettings)
              .insertOnConflictUpdate(
                MuscleSettingsCompanion.insert(
                  muscle: muscle,
                  status: setting.status,
                  targetSets: setting.targetSets,
                  goal: setting.goal,
                ),
              );
        }
        await _db.into(_db.profiles).insertOnConflictUpdate(profileRow(adoption.goal, adoption.physique, adoption.now));
        await _db.update(_db.programs).write(const ProgramsCompanion(isActive: Value(false)));
        await _db
            .into(_db.programs)
            .insert(
              ProgramsCompanion.insert(
                id: programId,
                name: adoption.programName,
                isActive: true,
                createdAt: Value(adoption.now.millisecondsSinceEpoch),
              ),
            );
        for (final (i, session) in adoption.program.sessions.indexed) {
          await _db
              .into(_db.sessionTemplates)
              .insert(
                SessionTemplatesCompanion.insert(
                  id: templateIds[i],
                  programId: programId,
                  name: adoption.templateNames[i],
                  position: i,
                ),
              );
          for (final (j, item) in session.items.indexed) {
            final kept = references[item.exerciseId];
            await _db
                .into(_db.templateItems)
                .insert(
                  TemplateItemsCompanion.insert(
                    id: uuid.v4(),
                    templateId: templateIds[i],
                    position: j,
                    exerciseId: Value(item.exerciseId),
                    format: item.format,
                    // Un Tabata ou un EMOM prévoit ses rounds, pas des séries (E08-REQ-05.16).
                    sets: Value(item.isTimed ? null : item.sets),
                    repsMin: Value(item.repsMin),
                    repsMax: Value(item.repsMax),
                    restSeconds: Value(item.restSeconds),
                    groupKey: Value(item.groupKey),
                    rounds: Value(item.rounds),
                    everySeconds: Value(item.everySeconds),
                    workSeconds: Value(item.workSeconds),
                    offSeconds: Value(item.offSeconds),
                    referenceWeightKg: Value(
                      kept?.weightKg ?? await referenceOrStartingWeight(_db, _catalogue, item.exerciseId, null),
                    ),
                    referenceReps: Value(kept?.reps?.clamp(item.repsMin, item.repsMax)),
                    referenceRpe: Value(kept?.rpe),
                  ),
                );
          }
          await _db
              .into(_db.programWeekDays)
              .insert(
                ProgramWeekDaysCompanion.insert(
                  programId: programId,
                  weekday: session.weekday,
                  templateId: templateIds[i],
                ),
              );
        }
        await _db
            .into(_db.plannedWeeks)
            .insertOnConflictUpdate(
              PlannedWeeksCompanion.insert(
                weekStart: plannedWeekKey(adoption.now),
                plannedSessions: adoption.sessionsPerWeek,
              ),
            );
        // Le premier programme commence le premier bloc ; une regénération garde le bloc en cours (E06-REQ-02).
        await ensureBlockStarted(_db, adoption.now);
        // Nouvelles cibles, nouvelles séances prévues : la mesure de la semaine suit (E04-REQ-19).
        await recordWeekMeasure(_db, _catalogue, adoption.now);
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Remplace l'exercice d'une ligne de séance type par [exerciseId], un exercice du catalogue (E01-REQ-13.4) :
  /// séries, reps, repos, format et superset restent ceux de la ligne ; la charge, les reps et le RPE de référence de
  /// l'exercice remplacé partent avec lui, le remplaçant prend sa charge de départ (E01-REQ-13.7, E08-REQ-02).
  /// Si l'exercice remplacé était un mouvement à faire progresser, le choix passe au remplaçant, au même rang, et
  /// l'ancien quitte la liste (décision d'Alexis du 2026-12-22). Le tout en une transaction.
  /// Une ligne introuvable, un circuit ou un exercice hors catalogue : une erreur, et la base ne change pas.
  Future<Result<void>> replaceTemplateExercise(String itemId, String exerciseId) async {
    try {
      final exercise = _catalogue.byId(exerciseId);
      if (exercise == null) {
        return Result.error(ArgumentError.value(exerciseId, 'exerciseId', 'exercice absent du catalogue'));
      }
      await _db.transaction(() async {
        final item = await (_db.select(
          _db.templateItems,
        )..where((i) => i.id.equals(itemId) & i.exerciseId.isNotNull())).getSingleOrNull();
        if (item == null) throw StateError('exercice de séance type introuvable : $itemId');
        await (_db.update(_db.templateItems)..where((i) => i.id.equals(itemId))).write(
          TemplateItemsCompanion(
            exerciseId: Value(exerciseId),
            referenceWeightKg: Value(await startingWeight(_db, exercise)),
            referenceReps: const Value(null),
            referenceRpe: const Value(null),
            // Charge choisie à la main : corriger ou supprimer une séance passée ne la touche plus (E06-REQ-43.14).
            referenceSessionId: const Value(null),
            previousReferenceWeightKg: const Value(null),
            previousReferenceReps: const Value(null),
            previousReferenceRpe: const Value(null),
          ),
        );
        await moveFocus(_db, from: item.exerciseId!, to: exerciseId);
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Charge, reps et RPE de référence de chaque exercice que le programme en cours fait en séries (E01-REQ-14.12) : ceux
  /// du premier élément qui a une charge, dans l'ordre des séances types puis de leurs exercices. 0 kg sur un exercice
  /// chargé n'est pas une charge de référence (E08-REQ-02).
  Future<Map<String, ({double weightKg, int? reps, double? rpe})>> _activeProgramReferences() async {
    final active = await (_db.select(_db.programs)..where((p) => p.isActive.equals(true))).get();
    if (active.isEmpty) return const {};
    final query =
        _db.select(_db.templateItems).join([
            innerJoin(_db.sessionTemplates, _db.sessionTemplates.id.equalsExp(_db.templateItems.templateId)),
          ])
          ..where(
            _db.sessionTemplates.programId.isIn([for (final p in active) p.id]) &
                _db.templateItems.exerciseId.isNotNull() &
                _db.templateItems.format.equalsValue(ExerciseFormat.series) &
                _db.templateItems.referenceWeightKg.isNotNull(),
          )
          ..orderBy([
            OrderingTerm(expression: _db.sessionTemplates.position),
            OrderingTerm(expression: _db.templateItems.position),
          ]);
    final references = <String, ({double weightKg, int? reps, double? rpe})>{};
    for (final row in await query.get()) {
      final item = row.readTable(_db.templateItems);
      final id = item.exerciseId!, weightKg = item.referenceWeightKg!;
      if (references.containsKey(id)) continue;
      if (await referenceOrStartingWeight(_db, _catalogue, id, weightKg) != weightKg) continue;
      references[id] = (weightKg: weightKg, reps: item.referenceReps, rpe: item.referenceRpe);
    }
    return references;
  }

  Future<ProgramOverview?> _readActiveProgram() async {
    final programs = await _db.select(_db.programs).get();
    final active = programs.where((p) => p.isActive).firstOrNull;
    if (active == null) return null;
    final templates =
        await (_db.select(_db.sessionTemplates)
              ..where((t) => t.programId.equals(active.id))
              ..orderBy([(t) => OrderingTerm(expression: t.position)]))
            .get();
    final templateIds = [for (final t in templates) t.id];
    final items =
        await (_db.select(_db.templateItems)
              ..where((i) => i.templateId.isIn(templateIds))
              ..orderBy([(i) => OrderingTerm(expression: i.position)]))
            .get();
    final days = await (_db.select(_db.programWeekDays)..where((d) => d.programId.equals(active.id))).get();
    final circuits = {for (final c in await _db.select(_db.circuits).get()) c.id: c};
    final settings = {for (final s in await _db.select(_db.exerciseSettings).get()) s.exerciseId: s};

    TemplateItemOverview overview(TemplateItem item) {
      final exercise = item.exerciseId == null ? null : _catalogue.byId(item.exerciseId!);
      final circuit = item.circuitId == null ? null : circuits[item.circuitId!];
      final setting = settings[item.exerciseId];
      return TemplateItemOverview(
        id: item.id,
        exerciseId: item.exerciseId,
        // Un id absent du catalogue (catalogue plus ancien que les données) s'affiche tel quel, sans planter.
        name: exercise?.name ?? circuit?.name ?? item.exerciseId ?? '',
        // Matériel choisi par l'utilisateur d'abord : la charge de référence est exprimée pour lui.
        equipment: setting?.equipment ?? exercise?.equipment ?? circuit?.equipment ?? Equipment.barbell,
        format: item.format,
        isCircuit: circuit != null,
        muscle: exercise?.muscle ?? circuit?.muscle,
        sets: item.sets,
        // Un circuit sans réglage copié reprend les siens, comme au lancement de la séance.
        repsMin: item.repsMin ?? circuit?.reps,
        repsMax: item.repsMax,
        referenceReps: item.referenceReps,
        referenceWeightKg: item.referenceWeightKg,
        pulleyRatio: setting?.pulleyRatio,
        groupKey: item.groupKey,
        // Tours visés pour un AMRAP : les rounds d'un circuit de Tabata n'en sont pas.
        rounds: item.rounds ?? (item.format == ExerciseFormat.amrap ? null : circuit?.rounds),
        everySeconds: item.everySeconds,
        workSeconds: item.workSeconds ?? circuit?.workSeconds,
        offSeconds: item.offSeconds ?? circuit?.restSeconds,
        timeSeconds: item.timeSeconds,
        restSeconds: item.restSeconds,
        isFocus: setting?.focusedAt != null,
        isDiscarded: setting != null && (setting.preference == Preference.pain || setting.isAbsentAtGym),
      );
    }

    return ProgramOverview(
      name: active.name,
      otherProgramCount: programs.length - 1,
      templates: [
        for (final t in templates)
          TemplateOverview(
            id: t.id,
            name: t.name,
            weekdays: [
              for (final d in days)
                if (d.templateId == t.id) d.weekday,
            ]..sort(),
            items: [
              for (final i in items)
                if (i.templateId == t.id) overview(i),
            ],
          ),
      ],
    );
  }
}

/// Le choix « à faire progresser » de [from] passe à [to], avec son instant de choix (donc son rang). Déjà choisi,
/// [to] garde le sien et [from] est seulement retiré : la liste ne dépasse jamais trois (E03-REQ-16). À appeler dans la
/// transaction qui change l'exercice : dans le programme, ou en fin de séance (E08-REQ-03.1).
Future<void> moveFocus(AppDatabase db, {required String from, required String to}) async {
  if (from == to) return;
  final old = await (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(from))).getSingleOrNull();
  final focusedAt = old?.focusedAt;
  if (focusedAt == null) return;
  await (db.update(
    db.exerciseSettings,
  )..where((s) => s.exerciseId.equals(from))).write(const ExerciseSettingsCompanion(focusedAt: Value(null)));
  final target = await (db.select(db.exerciseSettings)..where((s) => s.exerciseId.equals(to))).getSingleOrNull();
  if (target == null) {
    await db
        .into(db.exerciseSettings)
        .insert(ExerciseSettingsCompanion.insert(exerciseId: to, focusedAt: Value(focusedAt)));
  } else if (target.focusedAt == null) {
    await (db.update(
      db.exerciseSettings,
    )..where((s) => s.exerciseId.equals(to))).write(ExerciseSettingsCompanion(focusedAt: Value(focusedAt)));
  }
}
