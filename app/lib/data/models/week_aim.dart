// Ce que la semaine peut encore donner (E04, story 3) : le programme en cours et la semaine, passés au moteur comme pour
// la séance adaptée (`SessionPlanRepository`). Pendant un deload, les séances sont celles qui seront faites, face aux
// cibles déjà divisées (E06-REQ-08).

import 'package:fluide_engine/fluide_engine.dart';

import 'program_overview.dart';
import 'week_overview.dart';

/// L'objectif Fluide visé pour la semaine (E04-REQ-17, 18) ; null s'il n'y a plus rien à jouer : programme absent,
/// aucune séance proposée, sans Ta semaine, aucune séance qui reste, ou semaine finie.
WeekAim? aimOfWeek(ProgramOverview? program, WeekOverview week) {
  final proposal = week.proposal;
  if (program == null ||
      proposal == null ||
      week.plannedSessions == null ||
      week.remainingSessions <= 0 ||
      week.isWeekOver) {
    return null;
  }
  TemplateOverview asDone(TemplateOverview t) => week.isDeload ? t.inDeload() : t;
  return aimWeek(
    templates: [
      for (final t in program.templates)
        AimTemplate(id: t.id, items: [for (final i in asDone(t).items) i.adaptable], lastDoneAt: week.lastDoneAt[t.id]),
    ],
    gaps: week.gaps,
    remaining: week.remainingSessions,
    minutes: week.minutesPerSession,
    firstTemplateId: proposal.templateId,
  );
}
