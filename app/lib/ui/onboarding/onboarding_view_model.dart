// Parcours de mise en route : Ta semaine, objectif global, physique visé, points forts et faibles, objectif par muscle,
// programme proposé. Un seul ViewModel pour tout le parcours (porté par une ShellRoute) : les réglages restent en
// mémoire jusqu'à « Valider », rien n'est écrit avant (INV-1). En mode profileOnly (après un import PWA),
// seuls l'objectif global et le physique visé sont demandés, puis seul le profil s'écrit (E01-REQ-03.2).
// En mode regenerate (« Modifier mon programme »), le parcours part des réglages en base et seul « Valider »
// écrit (E01-REQ-14, INV-1). Annuler, c'est quitter le parcours :
// ce ViewModel disparaît et la base n'a pas changé (E01-REQ-14.7). Dans les deux parcours, l'aperçu laisse
// choisir le type de programme et ses formats, la recommandation de Fluide présélectionnée (E01-REQ-08, E08-REQ-05,
// décisions du 2026-12-22).

import 'package:flutter/foundation.dart';
import 'package:fluide_engine/fluide_engine.dart';

import '../../data/catalogue/catalogue.dart';
import '../../data/models/current_settings.dart';
import '../../data/models/program_adoption.dart';
import '../../data/models/program_overview.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../l10n/en.dart';
import '../../utils/clock.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';

enum OnboardingMode { full, profileOnly, regenerate }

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
    load = Command0(_load);
    if (regenerating) load.execute();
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

  /// Relit les réglages en base pour préremplir le parcours (mode regenerate, lancé à la création).
  late final Command0<void> load;

  bool get profileOnly => mode == OnboardingMode.profileOnly;
  bool get regenerating => mode == OnboardingMode.regenerate;

  /// En regénération, les réglages en base ne sont pas encore relus.
  bool get loading => regenerating && !_loaded;
  bool _loaded = false;
  bool _disposed = false;

  // Réglages en base au départ de la regénération (décision 2).
  GlobalGoal? _savedGoal;
  Map<Muscle, MuscleTarget> _savedMuscles = const {};

  /// Mouvements à faire progresser en base, du plus ancien choix au plus récent : chaque proposition de la
  /// regénération porte ceux qui lui manquent (E03-REQ-19, décision d'Alexis du 2026-12-22).
  List<String> _focusIds = const [];

  /// Regénération : goûts de l'utilisateur, favoris d'abord et évités en dernier (E01-REQ-14.14), et exercices écartés,
  /// en douleur ou absents de la salle (E01-REQ-14.13).
  Map<String, Preference> _preferences = const {};
  Set<String> _discardedIds = const {};

  /// Regénération : les supersets, formats et circuits du programme en cours que la proposition n'a pas, à nommer
  /// avant « Valider » (E01-REQ-14.15) ; vide si elle les a tous, ou s'il n'y en a pas.
  List<RetiredFormat> get retiredFormats {
    if (_retiredFormats.isEmpty) return const [];
    final kept = ProgramOverview(name: '', templates: proposedTemplates, otherProgramCount: 0).retiredFormats;
    return [
      for (final f in _retiredFormats)
        if (!kept.contains(f)) f,
    ];
  }

  List<RetiredFormat> _retiredFormats = const [];

  /// Muscles proposés sous leur fourchette qui ont aussi des exercices écartés : la semaine n'est pas la seule cause
  /// (E01-REQ-14.17).
  List<Muscle> get belowRangeWithDiscarded {
    // Un mouvement à faire progresser reste dans la proposition, même en douleur ou absent : il n'est pas écarté.
    final discarded = {
      for (final id in _discardedIds)
        if (!_focusIds.contains(id)) ?_catalogue.byId(id)?.muscle,
    };
    return [
      for (final m in _proposal?.belowRange ?? const <Muscle>[])
        if (discarded.contains(m)) m,
    ];
  }

  Future<Result<void>> _load() async {
    final settings = await _settingsRepository.currentSettings();
    if (settings case Error(:final error)) return Result.error(error);
    // Le programme en cours, pour nommer ce que le nouveau en retire ; illisible, l'erreur plutôt qu'un aperçu muet.
    final program = await _programRepository.loadActiveProgram();
    if (program case Error(:final error)) return Result.error(error);
    // Parcours quitté pendant la lecture : plus personne n'écoute.
    if (_disposed) return const Result.ok(null);
    _retiredFormats = (program as Ok<ProgramOverview?>).value?.retiredFormats ?? const [];
    _prefill((settings as Ok<CurrentSettings>).value);
    return const Result.ok(null);
  }

  void _prefill(CurrentSettings settings) {
    // Une valeur reprise de la PWA peut sortir des bornes ou du pas de 15 min : elle est ramenée dedans.
    _sessionsPerWeek = (settings.sessionsPerWeek ?? _sessionsPerWeek).clamp(minSessionsPerWeek, maxSessionsPerWeek);
    final minutes = settings.minutesPerSession ?? _minutesPerSession;
    _minutesPerSession = ((minutes / minutesStep).round() * minutesStep).clamp(
      minMinutesPerSession,
      maxMinutesPerSession,
    );
    _goal = _savedGoal = settings.goal;
    _physique = settings.physique;
    _savedMuscles = settings.muscles;
    _focusIds = settings.focusExerciseIds;
    _preferences = settings.preferences;
    _discardedIds = settings.discardedExerciseIds;
    _strong.clear();
    _weak.clear();
    _muscleGoals.clear();
    for (final MapEntry(key: m, value: setting) in settings.muscles.entries) {
      if (!m.isTracked) continue;
      if (setting.status == MuscleStatus.maintain) _strong.add(m);
      if (setting.status == MuscleStatus.weakPoint) _weak.add(m);
      _muscleGoals[m] = setting.goal;
    }
    _loaded = true;
    _dropProposal();
    notifyListeners();
  }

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
    _dropProposal();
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
    _dropProposal();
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
    _dropProposal();
    notifyListeners();
  }

  // ——— Objectif par muscle
  final Map<Muscle, TrainingGoal> _muscleGoals = {};
  TrainingGoal muscleGoal(Muscle m) => _muscleGoals[m] ?? TrainingGoal.hypertrophy;

  void selectMuscleGoal(Muscle m, TrainingGoal? goal) {
    if (goal == null) return;
    _muscleGoals[m] = goal;
    _dropProposal();
    notifyListeners();
  }

  /// Réglages Fluide qui découlent des choix : statut, cible, objectif de chaque muscle suivi.
  Map<Muscle, MuscleTarget> get muscles {
    final goal = _goal ?? GlobalGoal.muscleGain;
    return {
      for (final MapEntry(key: m, value: status) in statusesFromPoints(strong: _strong, weak: _weak).entries)
        m: MuscleTarget(
          status: status,
          targetSets: _keptTarget(m, status, goal) ?? targetSets(goal, status),
          goal: muscleGoal(m),
        ),
    };
  }

  /// Décision 2 : en regénération, un muscle dont le statut et l'objectif global n'ont pas changé garde sa cible
  /// en base (une cible reprise de la PWA n'est pas recalculée en silence) ; sinon la cible suit E01-REQ-07.
  int? _keptTarget(Muscle m, MuscleStatus status, GlobalGoal goal) {
    final saved = _savedMuscles[m];
    if (!regenerating || saved == null || saved.status != status || _savedGoal != goal) return null;
    return saved.targetSets;
  }

  // ——— Programme proposé
  GeneratedProgram? _proposal;
  GeneratedProgram? get proposal => _proposal;

  // Pour chaque format, les types de programme au choix pour les réglages en cours, la recommandation de Fluide
  // d'abord (E01-REQ-08) ; générés à la demande.
  final Map<FormatStyle, List<GeneratedProgram>> _options = {};
  List<GeneratedProgram> _optionsFor(FormatStyle formats) => _options[formats] ??= programOptions(_input(formats));

  /// Type choisi par l'utilisateur ; gardé quand un réglage change, tant que Ta semaine le permet.
  SplitKind? _chosenSplit;

  /// Formats choisis par l'utilisateur ; gardés quand un réglage ou le type change, tant qu'ils sont proposés
  /// (E08-REQ-05.14).
  FormatStyle? _chosenFormats;

  /// Formats de la proposition, et ceux au choix pour son type (E08-REQ-05.10 à 05.12) ; null avant [propose].
  FormatStyle? _formats;
  ({List<FormatStyle> styles, FormatStyle recommended})? _formatChoices;

  /// Types de programme au choix pour Ta semaine, dans l'ordre de [availableSplits] (sans ceux qui laissent une
  /// séance vide) ; vide avant [propose].
  List<SplitKind> get splitChoices {
    final formats = _formats;
    if (formats == null || !_options.containsKey(formats)) return const [];
    final offered = {for (final p in _optionsFor(formats)) p.split};
    return [
      for (final s in availableSplits(_sessionsPerWeek))
        if (offered.contains(s)) s,
    ];
  }

  /// La recommandation de Fluide pour les réglages en cours, choisie avec son mélange de formats (E08-REQ-05.15).
  SplitKind? get recommendedSplit => _formats == null ? null : _optionsFor(FormatStyle.mix).first.split;

  /// Formats de la proposition en cours ; null avant [propose].
  FormatStyle? get formats => _formats;

  /// Formats au choix pour le type proposé, dans l'ordre de l'aperçu ; vide avant [propose].
  List<FormatStyle> get formatStyles => _formatChoices?.styles ?? const [];

  /// Les formats que Fluide recommande pour le type proposé.
  FormatStyle? get recommendedFormats => _formatChoices?.recommended;

  /// Choisit un autre type de programme : l'aperçu change, rien n'est écrit (INV-1).
  void chooseSplit(SplitKind split) {
    if (_proposal == null || _proposal!.split == split || !splitChoices.contains(split)) return;
    _chosenSplit = split;
    _repropose();
  }

  /// Choisit d'autres formats (E08-REQ-05.13) : l'aperçu, ses durées et son volume changent, rien n'est écrit (INV-1).
  void chooseFormats(FormatStyle formats) {
    if (_proposal == null || formats == _formats || !formatStyles.contains(formats)) return;
    _chosenFormats = formats;
    _repropose();
  }

  void _repropose() {
    _proposal = null;
    propose();
    adopt.clearResult();
    notifyListeners();
  }

  void _dropProposal() {
    _proposal = null;
    _options.clear();
    _formats = null;
    _formatChoices = null;
  }

  ProgramInput _input(FormatStyle formats) => ProgramInput(
    sessionsPerWeek: _sessionsPerWeek,
    minutesPerSession: _minutesPerSession,
    muscles: muscles,
    exercises: [
      for (final e in _catalogue.exercises)
        if (e.muscle.isTracked && !_discardedIds.contains(e.id))
          ExerciseOption(
            id: e.id,
            muscle: e.muscle,
            equipment: e.equipment,
            rank: e.rank,
            preference: _preferences[e.id] ?? Preference.neutral,
            isIsolation: isIsolationName(e.pwaName),
          ),
    ],
    // Regénération : les mouvements à faire progresser entrent dans chaque proposition, dans le temps de la séance, même
    // écartés : le choix le plus récent l'emporte (E01-REQ-14.13).
    focus: [
      for (final id in _focusIds)
        if (_catalogue.byId(id) case final e?) (id, e.muscle),
    ],
    goal: _goal ?? GlobalGoal.muscleGain,
    formats: formats,
  );

  /// Génère les programmes au choix pour les réglages en cours (sans rien écrire) et propose le type et les formats
  /// choisis, sinon la recommandation de Fluide ; la proposition reste jusqu'au refus, à la validation ou à un réglage
  /// changé.
  GeneratedProgram propose() {
    if (_proposal case final proposal?) return proposal;
    final recommended = _optionsFor(FormatStyle.mix);
    final split = recommended.where((p) => p.split == _chosenSplit).firstOrNull?.split ?? recommended.first.split;
    GeneratedProgram programFor(FormatStyle formats) {
      final options = _optionsFor(formats);
      return options.where((p) => p.split == split).firstOrNull ?? options.first;
    }

    final choices = _formatChoices = formatChoices({for (final f in FormatStyle.values) f: programFor(f)});
    final chosen = _chosenFormats;
    final formats = _formats = chosen != null && choices.styles.contains(chosen) ? chosen : choices.recommended;
    return _proposal = programFor(formats);
  }

  /// Séances types proposées, pour l'aperçu (E01-REQ-09.1).
  List<TemplateOverview> get proposedTemplates => [
    for (final (i, s) in (_proposal?.sessions ?? const <GeneratedSession>[]).indexed)
      TemplateOverview(
        id: 'proposed-$i',
        name: En.sessionName(s.kind, s.letter),
        weekdays: [s.weekday],
        items: [
          for (final it in s.items)
            TemplateItemOverview(
              name: _catalogue.byId(it.exerciseId)?.name ?? it.exerciseId,
              equipment: _catalogue.byId(it.exerciseId)?.equipment ?? Equipment.barbell,
              format: it.format,
              isCircuit: false,
              sets: it.isTimed ? null : it.sets,
              repsMin: it.repsMin,
              repsMax: it.repsMax,
              restSeconds: it.restSeconds,
              groupKey: it.groupKey,
              rounds: it.rounds,
              everySeconds: it.everySeconds,
              workSeconds: it.workSeconds,
              offSeconds: it.offSeconds,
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
        programName: En.programName(program.split),
        templateNames: [for (final s in program.sessions) En.sessionName(s.kind, s.letter)],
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
    // Une lecture en cours notifie encore à sa fin : la commande est laissée au ramasse-miettes.
    if (!load.running) load.dispose();
    _disposed = true;
    super.dispose();
  }
}
