// La séance à lancer face à la semaine (E04, story 2) : lit le programme en cours et la semaine, et laisse le moteur
// adapter la séance (AD-3). N'écrit rien : c'est le lancement qui copie la version choisie (INV-1, INV-2, INV-5).

import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/result.dart';
import '../models/program_overview.dart';
import '../models/session_plan.dart';
import '../models/week_overview.dart';
import 'program_repository.dart';
import 'week_repository.dart';

class SessionPlanRepository {
  const SessionPlanRepository(this._programRepository, this._weekRepository);
  final ProgramRepository _programRepository;
  final WeekRepository _weekRepository;

  /// La séance type [templateId] du programme en cours, et sa version adaptée à la semaine s'il y a lieu. Une lecture en
  /// échec, une séance type introuvable : une erreur, jamais une séance « sans adaptation ».
  Future<Result<SessionPlan>> load(String templateId) async {
    final program = await _programRepository.loadActiveProgram();
    if (program is Error<ProgramOverview?>) return Result.error(program.error);
    final week = await _weekRepository.load();
    if (week is Error<WeekOverview>) return Result.error(week.error);
    try {
      return Result.ok(_plan(templateId, (program as Ok<ProgramOverview?>).value, (week as Ok<WeekOverview>).value));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  SessionPlan _plan(String templateId, ProgramOverview? program, WeekOverview week) {
    final templates = program?.templates ?? const <TemplateOverview>[];
    final planned = templates.where((t) => t.id == templateId).firstOrNull;
    if (planned == null) throw StateError('séance type introuvable : $templateId');
    final others = [
      for (final t in templates)
        if (t.id != templateId) t,
    ];
    final adaptation = adaptToWeek(
      session: [for (final i in planned.items) i.adaptable],
      known: [
        for (final t in others)
          for (final i in t.items) i.adaptable,
      ],
      gaps: week.gaps,
      remaining: week.remainingSessions,
      minutes: week.minutesPerSession,
    );
    if (adaptation == null) {
      return SessionPlan(
        planned: planned,
        remainingSessions: week.remainingSessions,
        minutesPerSession: week.minutesPerSession,
      );
    }

    final changed = {for (final c in adaptation.changes) c.id: c};
    final known = {
      for (final t in others)
        for (final i in t.items) i.id: (item: i, template: t.name),
    };
    final items = {
      for (final i in planned.items) i.id: changed.containsKey(i.id) ? i.withSets(changed[i.id]!.sets) : i,
      for (final a in adaptation.added) a.id: known[a.id]!.item.withSets(a.sets, isAdded: true),
    };
    return SessionPlan(
      planned: planned,
      adapted: TemplateOverview(
        id: planned.id,
        name: planned.name,
        weekdays: planned.weekdays,
        items: items.values.toList(),
      ),
      changes: [
        for (final c in adaptation.changes)
          SessionChange(
            item: items[c.id]!,
            plannedSets: c.plannedSets,
            gap: c.gap,
            isLeastLate: c.isLeastLate,
            originTemplateName: c.isAdded ? known[c.id]!.template : null,
          ),
      ],
      remainingSessions: week.remainingSessions,
      minutesPerSession: week.minutesPerSession,
    );
  }
}
