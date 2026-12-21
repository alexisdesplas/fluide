// Parcours de mise en route : Ta semaine, objectif global, physique visé, points forts et faibles, objectif par muscle,
// programme proposé. Un seul ViewModel pour tout le parcours (porté par une ShellRoute) : les réglages restent en
// mémoire jusqu'à « Valider », rien n'est écrit avant (INV-1). En mode profileOnly (après un import PWA),
// seuls l'objectif global et le physique visé sont demandés, puis seul le profil s'écrit (E01-REQ-03.2).

import 'package:flutter/foundation.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../data/catalogue/catalogue.dart';
import '../../data/models/program_adoption.dart';
import '../../data/models/program_overview.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../l10n/fr.dart';
import '../../utils/clock.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

enum OnboardingMode { full, profileOnly }

class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel({
    required this.mode,
    required this._catalogue,
    required this._settingsRepository,
    required this._programRepository,
    Now? now,
  }) : _now = now ?? DateTime.now {
    adopt = Command0(_adopt);
    saveProfile = Command0(_saveProfile);
  }

  final OnboardingMode mode;
  final Catalogue _catalogue;
  final SettingsRepository _settingsRepository;
  final ProgramRepository _programRepository;
  final Now _now;

  /// Enregistre le programme proposé et tous les réglages, d'un bloc (E01-REQ-10.1).
  late final Command0<void> adopt;

  /// Enregistre l'objectif global et le physique visé, seuls (mode profileOnly).
  late final Command0<void> saveProfile;

  bool get profileOnly => mode == OnboardingMode.profileOnly;

  // ——— Ta semaine
  int _sessionsPerWeek = 3;
  int _minutesPerSession = 60;
  int get sessionsPerWeek => _sessionsPerWeek;
  int get minutesPerSession => _minutesPerSession;
  bool get canAddSession => _sessionsPerWeek < maxSessionsPerWeek;
  bool get canRemoveSession => _sessionsPerWeek > minSessionsPerWeek;
  bool get canAddTime => _minutesPerSession < maxMinutesPerSession;
  bool get canRemoveTime => _minutesPerSession > minMinutesPerSession;

  void addSession() => _setWeek(sessions: _sessionsPerWeek + 1);
  void removeSession() => _setWeek(sessions: _sessionsPerWeek - 1);
  void addTime() => _setWeek(minutes: _minutesPerSession + minutesStep);
  void removeTime() => _setWeek(minutes: _minutesPerSession - minutesStep);

  void _setWeek({int? sessions, int? minutes}) {
    final s = sessions ?? _sessionsPerWeek, m = minutes ?? _minutesPerSession;
    // Bornes : 2-6 séances, 30-90 min (E01-REQ-01.2, 01.3).
    if (s < minSessionsPerWeek || s > maxSessionsPerWeek) return;
    if (m < minMinutesPerSession || m > maxMinutesPerSession) return;
    _sessionsPerWeek = s;
    _minutesPerSession = m;
    _proposal = null;
    notifyListeners();
  }

  // ——— Objectif global et physique visé
  GlobalGoal? _goal;
  PhysiqueTarget? _physique;
  GlobalGoal? get goal => _goal;
  PhysiqueTarget? get physique => _physique;

  void selectGoal(GlobalGoal? goal) {
    if (goal == null) return;
    _goal = goal;
    _proposal = null;
    notifyListeners();
  }

  void selectPhysique(PhysiqueTarget? physique) {
    if (physique == null) return;
    _physique = physique;
    notifyListeners();
  }

  // ——— Points forts et faibles
  final Set<Muscle> _strong = {};
  final Set<Muscle> _weak = {};
  Set<Muscle> get strong => Set.unmodifiable(_strong);
  Set<Muscle> get weak => Set.unmodifiable(_weak);

  /// Un muscle déjà point faible ne peut pas devenir point fort (E01-REQ-04.2).
  bool canBeStrong(Muscle m) => !_weak.contains(m);
  bool canBeWeak(Muscle m) => !_strong.contains(m);

  void toggleStrong(Muscle m) => _toggle(_strong, m, allowed: canBeStrong(m));
  void toggleWeak(Muscle m) => _toggle(_weak, m, allowed: canBeWeak(m));

  void _toggle(Set<Muscle> set, Muscle m, {required bool allowed}) {
    if (!m.isTracked || (!allowed && !set.contains(m))) return;
    if (!set.remove(m)) set.add(m);
    _proposal = null;
    notifyListeners();
  }

  // ——— Objectif par muscle
  final Map<Muscle, TrainingGoal> _muscleGoals = {};
  TrainingGoal muscleGoal(Muscle m) => _muscleGoals[m] ?? TrainingGoal.hypertrophy;

  void selectMuscleGoal(Muscle m, TrainingGoal? goal) {
    if (goal == null) return;
    _muscleGoals[m] = goal;
    _proposal = null;
    notifyListeners();
  }

  /// Réglages Fluide qui découlent des choix : statut, cible, objectif de chaque muscle suivi.
  Map<Muscle, MuscleTarget> get muscles {
    final goal = _goal ?? GlobalGoal.muscleGain;
    return {
      for (final MapEntry(key: m, value: status) in statusesFromPoints(strong: _strong, weak: _weak).entries)
        m: MuscleTarget(status: status, targetSets: targetSets(goal, status), goal: muscleGoal(m)),
    };
  }

  // ——— Programme proposé
  GeneratedProgram? _proposal;
  GeneratedProgram? get proposal => _proposal;

  /// Génère le programme pour les réglages en cours (sans rien écrire) et le garde jusqu'au refus ou à la validation.
  GeneratedProgram propose() => _proposal ??= generateProgram(
    ProgramInput(
      sessionsPerWeek: _sessionsPerWeek,
      minutesPerSession: _minutesPerSession,
      muscles: muscles,
      exercises: [
        for (final e in _catalogue.exercises)
          if (e.muscle.isTracked) ExerciseOption(id: e.id, muscle: e.muscle, equipment: e.equipment, rank: e.rank),
      ],
    ),
  );

  /// Séances types proposées, pour l'aperçu (E01-REQ-09.1).
  List<TemplateOverview> get proposedTemplates => [
    for (final (i, s) in (_proposal?.sessions ?? const <GeneratedSession>[]).indexed)
      TemplateOverview(
        id: 'proposed-$i',
        name: Fr.sessionName(s.kind, s.letter),
        weekdays: [s.weekday],
        items: [
          for (final it in s.items)
            TemplateItemOverview(
              name: _catalogue.byId(it.exerciseId)?.name ?? it.exerciseId,
              equipment: _catalogue.byId(it.exerciseId)?.equipment ?? Equipment.barbell,
              format: it.format,
              isCircuit: false,
              sets: it.sets,
              repsMin: it.repsMin,
              repsMax: it.repsMax,
            ),
        ],
      ),
  ];

  /// Refus (E01-REQ-11) : la proposition est oubliée, les réglages restent en mémoire, rien n'est écrit.
  void refuse() {
    _proposal = null;
    adopt.clearResult();
    notifyListeners();
  }

  Future<Result<void>> _adopt() async {
    final program = _proposal, goal = _goal, physique = _physique;
    if (program == null || goal == null || physique == null) {
      return Result.error(StateError('réglages incomplets'));
    }
    return _programRepository.adoptProgram(
      ProgramAdoption(
        sessionsPerWeek: _sessionsPerWeek,
        minutesPerSession: _minutesPerSession,
        muscles: muscles,
        goal: goal,
        physique: physique,
        programName: Fr.programName(program.split),
        templateNames: [for (final s in program.sessions) Fr.sessionName(s.kind, s.letter)],
        program: program,
        now: _now(),
      ),
    );
  }

  Future<Result<void>> _saveProfile() async {
    final goal = _goal, physique = _physique;
    if (goal == null || physique == null) return Result.error(StateError('profil incomplet'));
    return _settingsRepository.saveProfile(goal: goal, physique: physique, now: _now());
  }

  @override
  void dispose() {
    adopt.dispose();
    saveProfile.dispose();
    super.dispose();
  }
}
