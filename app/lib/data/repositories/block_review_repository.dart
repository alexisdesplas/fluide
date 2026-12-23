// Le bilan de bloc (E06, story 3), lu d'un seul tenant dans la base du téléphone, sans réseau (INV-5), et les choix de
// l'utilisateur. Aucune séance type ne change ici sans accord (INV-1) : « Done » enregistre les décisions, et
// [applyDueAdjustments] écrit les séries acceptées le lundi du bloc suivant. Les écrire dès « Done » changerait le deload
// en cours, qui divise les séries des séances types (E06-REQ-28).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/clock.dart';
import '../../utils/result.dart';
import '../catalogue/catalogue.dart';
import '../database/app_database.dart';
import '../models/block_review.dart';
import '../models/program_overview.dart';
import '../models/progress_overview.dart';
import '../models/workout.dart' show defaultPlannedSets;
import 'block_repository.dart';
import 'load_measures_repository.dart';
import 'program_repository.dart';
import 'progress_repository.dart';
import 'settings_repository.dart';
import 'week_repository.dart';

class BlockReviewRepository {
  BlockReviewRepository(this._db, this._catalogue, this._programs, this._progress, {Now? now})
    : _loads = LoadMeasuresRepository(_db),
      _now = now ?? DateTime.now;
  final AppDatabase _db;
  final Catalogue _catalogue;
  final ProgramRepository _programs;
  final ProgressRepository _progress;
  final LoadMeasuresRepository _loads;
  final Now _now;

  /// Le bilan doit-il s'ouvrir de lui-même (E06-REQ-18) : semaine de deload, au moins une semaine finie avant elle, un
  /// programme actif, et jamais ouvert pour ce bloc.
  Future<Result<bool>> isDue() => _guard(() async {
    final block = await readBlock(_db, _now());
    if (block == null || !_hasReview(block)) return false;
    final active = await (_db.select(_db.programs)..where((p) => p.isActive.equals(true))).get();
    if (active.isEmpty) return false;
    final opened = await (_db.select(
      _db.blockReviews,
    )..where((r) => r.startWeek.equals(plannedWeekKey(block.start)))).getSingleOrNull();
    return opened == null;
  });

  /// Le bilan du bloc dont c'est le deload ; null hors deload, ou sans semaine finie.
  Future<Result<BlockReview?>> load() => _guard(() => _read(_now()));

  /// [review] vient de s'afficher : il ne s'ouvrira plus de lui-même. Déjà ouvert, il garde sa première date. Un choix
  /// enregistré pour une proposition qu'il ne montre plus est abandonné : il ne s'appliquera pas lundi à l'insu de
  /// l'utilisateur (E06-REQ-27, INV-1).
  Future<Result<void>> markOpened(BlockReview review) => _guard(() async {
    final saved = await _choicesOf(review.block);
    for (final row in saved) {
      if (row.appliedAt == null && !review.adjustments.any((a) => a.muscle == row.muscle && _isFor(a, saved))) {
        await _db.delete(_db.blockAdjustments).delete(row);
      }
    }
    await _db
        .into(_db.blockReviews)
        .insert(
          BlockReviewsCompanion.insert(
            startWeek: plannedWeekKey(review.block.start),
            openedAt: _now().millisecondsSinceEpoch,
          ),
          mode: InsertMode.insertOrIgnore,
        );
  });

  /// Remplace toutes les décisions du bloc par [decisions], une par ajustement de [review], ou aucune si une écriture
  /// échoue (E06-REQ-27).
  Future<Result<void>> saveDecisions(BlockReview review, Map<Muscle, bool> decisions) => _guard(() async {
    final startWeek = plannedWeekKey(review.block.start), now = _now();
    await (_db.delete(_db.blockAdjustments)..where((a) => a.startWeek.equals(startWeek) & a.appliedAt.isNull())).go();
    for (final adjustment in review.adjustments) {
      final isAccepted = decisions[adjustment.muscle];
      if (isAccepted == null) throw StateError('ajustement pas décidé : ${adjustment.muscle.key}');
      for (final line in adjustment.lines) {
        await _db
            .into(_db.blockAdjustments)
            .insert(
              BlockAdjustmentsCompanion.insert(
                startWeek: startWeek,
                templateItemId: line.itemId,
                exerciseId: line.exerciseId,
                muscle: adjustment.muscle,
                setsFrom: line.setsFrom,
                setsTo: line.setsTo,
                isAccepted: isAccepted,
                appliesOn: plannedWeekKey(review.block.nextStart),
              ),
            );
      }
    }
    // Écran resté ouvert jusqu'au lundi : ce qui vient d'être accepté est déjà dû.
    await applyDueAdjustments(_db, _catalogue, now);
  });

  /// Des séries acceptées ont été abandonnées, et l'utilisateur ne le sait pas encore ; null sinon. Relu à chaque
  /// changement.
  Stream<Result<DroppedAdjustments?>> watchDropped() async* {
    yield await _guard(_dropped);
    await for (final _ in _db.tableUpdates(TableUpdateQuery.onTable(_db.blockAdjustments))) {
      yield await _guard(_dropped);
    }
  }

  Future<DroppedAdjustments?> _dropped() async {
    final rows = await _db.select(_db.blockAdjustments).get();
    final weeks = {
      for (final r in rows)
        if (r.droppedAt != null) r.startWeek,
    };
    if (weeks.isEmpty) return null;
    return rows.any((r) => r.appliedAt != null && weeks.contains(r.startWeek))
        ? DroppedAdjustments.some
        : DroppedAdjustments.all;
  }

  /// L'utilisateur vient de le lire : cela ne se dira plus.
  Future<Result<void>> markDroppedSeen() =>
      _guard(() => (_db.delete(_db.blockAdjustments)..where((a) => a.droppedAt.isNotNull())).go());

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await _db.transaction(action));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  static bool _hasReview(BlockPosition block) => block.isDeload && block.weeksDone >= 1;

  Future<BlockReview?> _read(DateTime day) async {
    final overview = await _progress.read(day);
    final block = overview.week.block;
    if (block == null || !_hasReview(block)) return null;

    final mondays = [
      for (var i = 0; i < block.weeksDone; i++) DateTime(block.start.year, block.start.month, block.start.day + 7 * i),
    ];
    final window = (from: block.start, to: block.monday);
    final rpe10 = _valueOf(await _loads.rpe10ByWeek(window: window));
    final complete = {
      for (final w in await _db.select(_db.plannedWeeks).get())
        if (w.isComplete ?? false) w.weekStart,
    };
    final program = _valueOf(await _programs.loadActiveProgram());
    final plan = blockAdjustments(
      weeks: await _reviewedWeeks(mondays, complete),
      templates: [
        for (final t in program?.templates ?? const <TemplateOverview>[])
          ReviewedTemplate(id: t.id, items: [for (final i in t.items) i.adaptable], timesPerWeek: t.weekdays.length),
      ],
      minutes: overview.week.minutesPerSession,
    );
    final start = await _startingPoint();
    return BlockReview(
      block: block,
      weeks: [
        for (final (i, monday) in mondays.indexed)
          BlockReviewWeek(
            week: i + 1,
            isComplete: complete.contains(plannedWeekKey(monday)),
            rpe10Sets: rpe10[monday] ?? 0,
          ),
      ],
      averageGoal: averageGoal([
        for (final w in overview.blockWeeks)
          if (w.stage == BlockWeekStage.done) w.goal,
      ]),
      startingGoal: start.goal,
      startingLiftsUp: start.liftsUp,
      focusLifts: overview.focusLifts,
      weightAcceptance: _valueOf(await _loads.weightAcceptance(window: window)),
      adjustments: await _withChoices(block, [for (final a in plan.adjustments) _proposed(a, program!.templates)]),
      musclesWithoutRoom: plan.musclesWithoutRoom,
      musclesWithMissedWorkouts: plan.musclesWithMissedWorkouts,
    );
  }

  /// Les semaines finies face aux cibles en place. Une semaine où une séance a commencé avant le programme actif n'y est
  /// pas : son retard vient d'un autre programme.
  Future<List<ReviewedWeek>> _reviewedWeeks(List<DateTime> mondays, Set<String> complete) async {
    final active = await (_db.select(_db.programs)..where((p) => p.isActive.equals(true))).get();
    final createdAt = active.firstOrNull?.createdAt;
    final weeks = <ReviewedWeek>[];
    final progresses = await readWeeksProgress(_db, _catalogue, mondays);
    for (final (i, monday) in mondays.indexed) {
      final progress = progresses[monday]!;
      if (createdAt != null && progress.sessions.any((s) => s.millisecondsSinceEpoch < createdAt)) continue;
      weeks.add(ReviewedWeek(week: i + 1, isComplete: complete.contains(plannedWeekKey(monday)), gaps: progress.gaps));
    }
    return weeks;
  }

  /// D'où l'utilisateur part (E06-REQ-24) : les semaines reprises de la PWA, d'avant le premier bloc ouvert dans l'app.
  /// Les blocs repris de la PWA (story 6.5) couvrent ces semaines : le premier bloc retenu est le premier qui commence
  /// après la dernière d'entre elles. L'objectif est refait aux cibles d'origine (E01-REQ-26) :
  /// `planned_weeks.fluide_goal` l'a mesuré à celles du moment.
  Future<({double? goal, int? liftsUp})> _startingPoint() async {
    final blocks = await (_db.select(_db.blocks)..orderBy([(b) => OrderingTerm(expression: b.startWeek)])).get();
    final assumed =
        await (_db.select(_db.plannedWeeks)
              ..where((w) => w.isAssumed)
              ..orderBy([(w) => OrderingTerm(expression: w.weekStart)]))
            .get();
    if (blocks.isEmpty || assumed.isEmpty) return (goal: null, liftsUp: null);
    final first = blocks.firstWhere(
      (b) => b.startWeek.compareTo(assumed.last.weekStart) > 0,
      orElse: () => blocks.first,
    );
    final weeks = [
      for (final w in assumed)
        if (w.weekStart.compareTo(first.startWeek) < 0) w,
    ];
    if (weeks.isEmpty) return (goal: null, liftsUp: null);

    final targets = {for (final t in await _db.select(_db.originalMuscleTargets).get()) t.muscle: t.targetSets};
    final progresses = targets.isEmpty
        ? const <DateTime, ({List<MuscleGap> gaps, List<DateTime> sessions})>{}
        : await readWeeksProgress(_db, _catalogue, [
            for (final w in weeks) DateTime.parse(w.weekStart),
          ], targets: targets);
    final goals = <double?>[
      if (targets.isNotEmpty)
        for (final w in weeks) fluideGoal(progresses[DateTime.parse(w.weekStart)]!.gaps),
    ];
    final lifts = await _progress.focusLiftsIn(startingPointBlock(DateTime.parse(weeks.last.weekStart)));
    return (
      goal: averageGoal(goals),
      // Monté : la tendance d'AD-14 de la semaine 1 à la dernière semaine d'entraînement, comme sur Progress (E06-REQ-21.2).
      liftsUp: lifts.any((l) => l.progress?.blockLatest != null) ? lifts.where((l) => l.hasProgressed).length : null,
    );
  }

  static ProposedAdjustment _proposed(MuscleAdjustment adjustment, List<TemplateOverview> templates) {
    final setsTo = {for (final i in adjustment.items) i.id: i.setsTo};
    return ProposedAdjustment(
      muscle: adjustment.muscle,
      weeks: adjustment.weeks,
      lines: [
        for (final item in adjustment.items)
          if (templates.firstWhere((t) => t.id == item.templateId) case final template)
            if (template.items.firstWhere((i) => i.id == item.id) case final exercise)
              AdjustmentLine(
                itemId: item.id,
                exerciseId: exercise.exerciseId!,
                exerciseName: exercise.name,
                templateName: template.name,
                setsFrom: item.setsFrom,
                setsTo: item.setsTo,
                minutesBefore: template.estimatedMinutes,
                minutesAfter: template.withSets(setsTo).estimatedMinutes,
              ),
      ],
    );
  }

  Future<List<BlockAdjustmentRow>> _choicesOf(BlockPosition block) =>
      (_db.select(_db.blockAdjustments)..where((a) => a.startWeek.equals(plannedWeekKey(block.start)))).get();

  /// Les lignes de [saved] sur ce muscle portent sur la même proposition : mêmes exercices, mêmes séries.
  static bool _isFor(ProposedAdjustment adjustment, List<BlockAdjustmentRow> saved) {
    final rows = {
      for (final r in saved)
        if (r.muscle == adjustment.muscle) r.templateItemId: r,
    };
    return rows.length == adjustment.lines.length &&
        adjustment.lines.every((l) {
          final r = rows[l.itemId];
          return r != null && r.exerciseId == l.exerciseId && r.setsFrom == l.setsFrom && r.setsTo == l.setsTo;
        });
  }

  /// Les propositions avec le choix déjà enregistré, s'il portait sur la même.
  Future<List<ProposedAdjustment>> _withChoices(BlockPosition block, List<ProposedAdjustment> proposed) async {
    final saved = await _choicesOf(block);
    bool? choiceOf(ProposedAdjustment adjustment) =>
        _isFor(adjustment, saved) ? saved.firstWhere((r) => r.muscle == adjustment.muscle).isAccepted : null;

    return [
      for (final a in proposed)
        ProposedAdjustment(muscle: a.muscle, weeks: a.weeks, lines: a.lines, isAccepted: choiceOf(a)),
    ];
  }
}

T _valueOf<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Error(:final error) => throw error,
};

/// Écrit dans les séances types les ajustements acceptés dont le lundi est arrivé, une seule fois (E06-REQ-28). Si le
/// programme n'est plus actif, si l'exercice a été remplacé ou a pris un format (E07-REQ-28.1), si ses séries ont changé
/// ou si la séance type dépasserait ses limites (E06-REQ-26), l'accord ne vaut plus : l'ajustement est abandonné pour de
/// bon, sans revenir en cours de bloc, et Aujourd'hui le dit ([BlockReviewRepository.watchDropped]). À appeler dans une
/// transaction.
Future<void> applyDueAdjustments(AppDatabase db, Catalogue catalogue, DateTime now) async {
  final due =
      await (db.select(db.blockAdjustments)..where(
            (a) =>
                a.isAccepted &
                a.appliedAt.isNull() &
                a.droppedAt.isNull() &
                a.appliesOn.isSmallerOrEqualValue(plannedWeekKey(now)),
          ))
          .get();
  if (due.isEmpty) return;
  final minutes = (await db.select(db.weekSettings).getSingleOrNull())?.minutesPerSession;
  for (final a in due) {
    final item =
        await (db.select(db.templateItems).join([
              innerJoin(db.sessionTemplates, db.sessionTemplates.id.equalsExp(db.templateItems.templateId)),
              innerJoin(db.programs, db.programs.id.equalsExp(db.sessionTemplates.programId)),
            ])..where(db.templateItems.id.equals(a.templateItemId) & db.programs.isActive))
            .map((row) => row.readTable(db.templateItems))
            .getSingleOrNull();
    if (item == null ||
        item.exerciseId != a.exerciseId ||
        item.format != ExerciseFormat.series ||
        (item.sets ?? defaultPlannedSets) != a.setsFrom ||
        !await _fitsTemplate(db, catalogue, item, a.setsTo, minutes)) {
      await db.update(db.blockAdjustments).replace(a.copyWith(droppedAt: Value(now.millisecondsSinceEpoch)));
      continue;
    }
    await (db.update(
      db.templateItems,
    )..where((i) => i.id.equals(item.id))).write(TemplateItemsCompanion(sets: Value(a.setsTo)));
    await db.update(db.blockAdjustments).replace(a.copyWith(appliedAt: Value(now.millisecondsSinceEpoch)));
  }
}

/// La séance type de [item] tient encore ses limites avec [sets] séries. Relue à chaque ligne : elle a pu changer depuis
/// le bilan, et les ajustements déjà écrits comptent.
Future<bool> _fitsTemplate(AppDatabase db, Catalogue catalogue, TemplateItem item, int sets, int? minutes) async {
  final program = _valueOf(await ProgramRepository(db, catalogue).loadActiveProgram());
  final template = program!.templates.firstWhere((t) => t.id == item.templateId);
  return fitsLimits(items: [for (final i in template.items) i.adaptable], id: item.id, sets: sets, minutes: minutes);
}
