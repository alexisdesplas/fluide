// Réglages de l'utilisateur hors programme : profil (objectif global, physique visé), séances prévues par semaine,
// et l'état de départ de l'app (propriétaire : E01, écrit par l'onboarding d'E08).

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../utils/result.dart';
import '../database/app_database.dart';
import '../models/current_settings.dart';

/// Où l'app démarre.
enum StartState {
  /// Pas de programme : bienvenue, puis onboarding ou import (E01-REQ-01.1, 01.4).
  empty,

  /// Programme repris d'un import, sans profil : objectif global et physique visé à demander (E01-REQ-03.2).
  needsProfile,

  /// Programme et profil : accueil.
  ready,
}

/// Semaine de [day], désignée par son lundi en jour local `AAAA-MM-JJ` (AD-5 : horloge du moteur).
String plannedWeekKey(DateTime day) {
  final monday = weekStart(day);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${monday.year}-${two(monday.month)}-${two(monday.day)}';
}

class SettingsRepository {
  SettingsRepository(this._db);
  final AppDatabase _db;

  Future<Result<StartState>> startState() async {
    try {
      final active = await (_db.select(_db.programs)..where((p) => p.isActive.equals(true))).get();
      if (active.isEmpty) return const Result.ok(StartState.empty);
      final profile = await _db.select(_db.profiles).getSingleOrNull();
      return Result.ok(profile == null ? StartState.needsProfile : StartState.ready);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Ta semaine, les Réglages Fluide, le profil et les réglages d'exercices tels qu'ils sont en base (lecture seule).
  Future<Result<CurrentSettings>> currentSettings() async {
    try {
      final week = await _db.select(_db.weekSettings).getSingleOrNull();
      final profile = await _db.select(_db.profiles).getSingleOrNull();
      final exercises = await _db.select(_db.exerciseSettings).get();
      return Result.ok(
        CurrentSettings(
          sessionsPerWeek: week?.sessionsPerWeek,
          minutesPerSession: week?.minutesPerSession,
          muscles: {
            for (final m in await _db.select(_db.muscleSettings).get())
              m.muscle: MuscleTarget(status: m.status, targetSets: m.targetSets, goal: m.goal),
          },
          goal: profile?.globalGoal,
          physique: profile?.physiqueTarget,
          focusExerciseIds: [
            for (final row
                in await (_db.select(_db.exerciseSettings)
                      ..where((s) => s.focusedAt.isNotNull())
                      ..orderBy([
                        (s) => OrderingTerm(expression: s.focusedAt),
                        (s) => OrderingTerm(expression: s.exerciseId),
                      ]))
                    .get())
              row.exerciseId,
          ],
          preferences: {for (final e in exercises) e.exerciseId: e.preference},
          absentExerciseIds: {
            for (final e in exercises)
              if (e.isAbsentAtGym) e.exerciseId,
          },
        ),
      );
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Écrit le profil seul (après un import : ni programme ni Réglages Fluide ne changent, INV-1).
  Future<Result<void>> saveProfile({
    required GlobalGoal goal,
    required PhysiqueTarget physique,
    required DateTime now,
  }) async {
    try {
      await _db.into(_db.profiles).insertOnConflictUpdate(profileRow(goal, physique, now));
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// À l'ouverture : complète les semaines sans ligne, jusqu'à celle de [now], avec Ta semaine (E01-REQ-24.1).
  /// Sans Ta semaine, rien n'est écrit. Une semaine déjà enregistrée ne change pas. Les semaines supposées de la PWA ne
  /// comptent pas : les trous entre elles n'ont rien de prévu (E04-REQ-19.2).
  Future<Result<void>> recordPlannedWeeks(DateTime now) async {
    try {
      await _db.transaction(() async {
        final week = await _db.select(_db.weekSettings).getSingleOrNull();
        if (week == null) return;
        final last =
            await (_db.select(_db.plannedWeeks)
                  ..where((w) => w.isAssumed.not())
                  ..orderBy([(w) => OrderingTerm.desc(w.weekStart)])
                  ..limit(1))
                .getSingleOrNull();
        final current = weekStart(now);
        var monday = current;
        if (last != null) {
          final lastMonday = DateTime.parse(last.weekStart);
          monday = DateTime(lastMonday.year, lastMonday.month, lastMonday.day + 7);
        }
        while (!monday.isAfter(current)) {
          await _db
              .into(_db.plannedWeeks)
              .insert(
                PlannedWeeksCompanion.insert(weekStart: plannedWeekKey(monday), plannedSessions: week.sessionsPerWeek),
                mode: InsertMode.insertOrIgnore,
              );
          monday = DateTime(monday.year, monday.month, monday.day + 7);
        }
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Séances prévues, de la semaine la plus ancienne à la plus récente.
  Future<Result<List<PlannedWeek>>> plannedWeeks() async {
    try {
      return Result.ok(await (_db.select(_db.plannedWeeks)..orderBy([(w) => OrderingTerm.asc(w.weekStart)])).get());
    } on Object catch (e) {
      return Result.error(e);
    }
  }
}

/// Ligne du profil (id 1).
ProfilesCompanion profileRow(GlobalGoal goal, PhysiqueTarget physique, DateTime now) => ProfilesCompanion.insert(
  id: const Value(1),
  globalGoal: goal,
  physiqueTarget: physique,
  updatedAt: now.millisecondsSinceEpoch,
);
