// Lecture du programme en cours et de ses séances types (propriétaire : E01).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/program_overview.dart';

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
        // Un id absent du catalogue (catalogue plus ancien que les données) s'affiche tel quel, sans planter.
        name: exercise?.name ?? circuit?.name ?? item.exerciseId ?? '',
        // Matériel choisi par l'utilisateur d'abord : la charge de référence est exprimée pour lui.
        equipment: setting?.equipment ?? exercise?.equipment ?? circuit?.equipment ?? Equipment.barbell,
        format: item.format,
        isCircuit: circuit != null,
        sets: item.sets,
        repsMin: item.repsMin,
        repsMax: item.repsMax,
        referenceWeightKg: item.referenceWeightKg,
        pulleyRatio: setting?.pulleyRatio,
        groupKey: item.groupKey,
        rounds: item.rounds,
        everySeconds: item.everySeconds,
        workSeconds: item.workSeconds,
        offSeconds: item.offSeconds,
        timeSeconds: item.timeSeconds,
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
