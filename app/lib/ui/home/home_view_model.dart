// Aujourd'hui : les séances types du programme en cours, relues à chaque changement de la base, et le lancement d'une
// séance type (E02-REQ-01). La séance type qui comble le plus de retard dans la semaine est montrée en grand, avec sa
// raison (E04-REQ-06, 07, E02-REQ-47) ; les autres attendent derrière « Change » (E02-REQ-51). Une séance en cours
// s'ouvre avant Aujourd'hui, par la redirection du routeur (E02-REQ-52.2).
// Quand la semaine ne peut plus être complète, Aujourd'hui le dit une fois par semaine, puis garde la jauge de l'objectif
// visé (E04-REQ-17).

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/week_aim.dart';
import '../../data/models/week_overview.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/block_repository.dart';
import '../../data/repositories/explanation_repository.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/session_plan_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/week_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../utils/command.dart';
import '../../utils/clock.dart';
import '../../utils/result.dart';
import 'block_controller.dart';
import 'session_start.dart';

class HomeViewModel extends ChangeNotifier implements BlockController {
  HomeViewModel({
    required ProgramRepository programRepository,
    required this._settingsRepository,
    required WorkoutRepository workoutRepository,
    required this._weekRepository,
    required this._blockRepository,
    required this._explanationRepository,
    required SessionPlanRepository sessionPlanRepository,
    required RestAlarm restAlarm,
    Now? now,
  }) : _now = now ?? DateTime.now,
       _starter = SessionStarter(
         sessionPlanRepository: sessionPlanRepository,
         workoutRepository: workoutRepository,
         restAlarm: restAlarm,
       ) {
    _starter.addListener(notifyListeners);
    advanceDeload = Command0(_blockRepository.advanceDeload);
    _recorded = _recordWeeks();
    _subscription = programRepository.watchActiveProgram().listen((result) {
      _loading = false;
      switch (result) {
        case Ok(:final value):
          _program = value;
          _failed = false;
        case Error():
          _failed = true;
      }
      _updateAim();
      notifyListeners();
    });
    _workoutSubscription = workoutRepository.watchActive().listen((result) {
      _workoutRead = true;
      if (result case Ok(:final value)) _activeWorkout = value;
      notifyListeners();
    });
    _weekSubscription = _weekRepository.watch().listen(_showWeek);
    _readExplanation();
    _readWeekNotice();
  }

  final SettingsRepository _settingsRepository;
  final WeekRepository _weekRepository;
  final BlockRepository _blockRepository;
  final ExplanationRepository _explanationRepository;
  final Now _now;
  final SessionStarter _starter;
  late final StreamSubscription<Result<ProgramOverview?>> _subscription;
  late final StreamSubscription<Result<CurrentWorkout?>> _workoutSubscription;
  late final StreamSubscription<Result<WeekOverview>> _weekSubscription;
  late final Future<Result<void>> _recorded;
  bool _disposed = false;

  /// Semaines enregistrées jusqu'à aujourd'hui : leurs séances prévues, puis leur mesure.
  Future<Result<void>> get weeksRecorded => _recorded;

  /// À chaque ouverture : les semaines sans séances prévues sont complétées avec Ta semaine (E01-REQ-24.1), puis
  /// mesurées (E04-REQ-19). Un programme sans bloc en commence un avant la mesure, qui en dépend (E06-REQ-02). Un échec
  /// ici ne gêne pas l'accueil ; la prochaine ouverture rattrape ce qui manque.
  Future<Result<void>> _recordWeeks() async {
    final planned = await _settingsRepository.recordPlannedWeeks(_now());
    if (planned is Error<void>) return planned;
    final started = await _blockRepository.ensureStarted();
    return started is Error<void> ? started : _weekRepository.recordMeasures();
  }

  /// L'app revient au premier plan, peut-être un autre jour : la semaine et la séance proposée sont relues à la date
  /// du moment, sans attendre un changement de la base.
  Future<void> refresh() async {
    await _recordWeeks();
    final week = await _weekRepository.load();
    if (_disposed) return;
    if (_explainedAt case final at? when !isSameDay(at, _now())) _explanationSeen = true;
    // Un autre jour, peut-être une autre semaine : le message montré hier ne reste pas, et ce qui a été vu est relu.
    if (_weekNoticeReadAt case final at? when !isSameDay(at, _now())) {
      _weekNoticeShownAt = null;
      await _readWeekNotice();
      if (_disposed) return;
    }
    _showWeek(week);
  }

  /// Semaine illisible : l'accueil garde ses séances types, sans proposition.
  void _showWeek(Result<WeekOverview> result) {
    _weekRead = true;
    _week = result is Ok<WeekOverview> ? result.value : null;
    _updateAim();
    notifyListeners();
  }

  /// L'objectif visé, recalculé quand le programme ou la semaine change. Un calcul en échec ne dit rien.
  void _updateAim() {
    final week = _week;
    try {
      _aim = week == null ? null : aimOfWeek(_program, week);
    } on Object {
      _aim = null;
    }
  }

  /// Illisible : le message n'est pas montré, la jauge l'est.
  Future<void> _readWeekNotice() async {
    final seen = await _explanationRepository.isSeenThisWeek(Explanation.weekIncomplete);
    if (_disposed) return;
    _weekNoticeSeen = seen is Ok<bool> ? seen.value : true;
    _weekNoticeReadAt = _now();
    notifyListeners();
  }

  /// Le message de la semaine incomplète vient de s'afficher : marqué vu pour la semaine, il reste jusqu'à « Got it »,
  /// jusqu'à ce qu'Aujourd'hui ne se voie plus ([weekNoticeLeft]) ou que le jour change (E04-REQ-17.3). Le marquage
  /// en échec, il revient le lendemain.
  Future<void> weekNoticeShown() async {
    if (_weekNoticeShownAt != null) return;
    _weekNoticeShownAt = _now();
    await _explanationRepository.markSeenThisWeek(Explanation.weekIncomplete);
  }

  /// Aujourd'hui ne se voit plus : un message déjà montré laisse la place à la jauge au retour (E04-REQ-17.3).
  void weekNoticeLeft() {
    if (_weekNoticeShownAt == null || _weekNoticeSeen != false || _disposed) return;
    _weekNoticeSeen = true;
    notifyListeners();
  }

  /// « Got it » : le message laisse la place à la jauge.
  Future<void> dismissWeekNotice() async {
    _weekNoticeSeen = true;
    notifyListeners();
    await weekNoticeShown();
  }

  /// Illisible : la phrase d'explication n'est pas montrée.
  Future<void> _readExplanation() async {
    final seen = await _explanationRepository.isSeen(Explanation.sessionProposal);
    if (_disposed) return;
    _explanationSeen = seen is Ok<bool> ? seen.value : true;
    notifyListeners();
  }

  /// La phrase d'explication vient de s'afficher : marquée vue, elle reste jusqu'à ce qu'on quitte l'accueil ou que le
  /// jour change (E04-REQ-20.1). C'est l'écran qui le dit : l'accueil peut être relu sous un autre écran.
  Future<void> explanationShown() async {
    if (_explainedAt != null) return;
    _explainedAt = _now();
    await _explanationRepository.markSeen(Explanation.sessionProposal);
  }

  bool _loading = true;
  bool _failed = false;
  bool _weekRead = false;
  bool _workoutRead = false;
  bool? _explanationSeen;
  DateTime? _explainedAt;
  bool? _weekNoticeSeen;
  DateTime? _weekNoticeReadAt;
  DateTime? _weekNoticeShownAt;
  WeekAim? _aim;
  ProgramOverview? _program;
  CurrentWorkout? _activeWorkout;
  WeekOverview? _week;

  /// La semaine, la séance en cours et la phrase déjà vue ou non sont attendues aussi : une séance n'est jamais proposée pendant une autre, et rien
  /// ne se déplace sous le doigt.
  bool get loading =>
      _loading ||
      (_program != null && !(_weekRead && _workoutRead && _explanationSeen != null && _weekNoticeSeen != null));
  bool get failed => _failed;

  /// Programme en cours ; null tant que rien n'a été importé.
  ProgramOverview? get program => _program;

  /// Séance en cours, à reprendre ; null sinon.
  CurrentWorkout? get activeWorkout => _activeWorkout;

  /// La séance type qui comble le plus de retard (E04-REQ-06) ; null sans séance à proposer. Une séance en cours, elle,
  /// passe par la redirection du routeur : l'accueil ne change pas pendant un lancement. Pendant un deload, avec les
  /// séries que le lancement copiera (E06-REQ-04).
  TemplateOverview? get proposedTemplate {
    final id = _week?.proposal?.templateId;
    if (id == null) return null;
    final template = _program?.templates.where((t) => t.id == id).firstOrNull;
    return isDeload ? template?.inDeload() : template;
  }

  /// La semaine dans son bloc ; null avant tout bloc, ou semaine illisible.
  @override
  BlockPosition? get block => _week?.block;

  /// Semaine de deload (E06-REQ-04).
  bool get isDeload => _week?.isDeload ?? false;

  /// Séances faites cette semaine : avancer le deload ne les change pas (E06-REQ-30.3).
  @override
  int get doneSessions => _week?.doneSessions ?? 0;

  /// Les séances types à montrer sous la proposition : toutes les autres, qui se lancent aussi.
  List<TemplateOverview> get otherTemplates {
    final proposed = proposedTemplate;
    return [
      for (final t in _program?.templates ?? const <TemplateOverview>[])
        if (t.id != proposed?.id) t,
    ];
  }

  /// Les muscles en retard que la séance proposée travaille, le plus en retard d'abord (E04-REQ-07).
  List<MuscleGap> get lateMuscles => _week?.proposal?.lateMuscles ?? const [];

  /// Montrer la phrase qui explique le choix : la première fois seulement (E04-REQ-20.1).
  bool get showExplanation => _explanationSeen == false;

  /// Ce que la semaine peut encore donner (E04-REQ-17, 18) ; null s'il n'y a plus rien à jouer.
  WeekAim? get weekAim => _aim;

  bool get _isWeekIncomplete => !(_aim?.isComplete ?? true);

  /// Dire que la semaine ne sera pas complète : une fois par semaine (E04-REQ-17.1, 17.3).
  bool get showWeekNotice => _isWeekIncomplete && _weekNoticeSeen == false;

  /// Le message vu, la jauge fait / visé reste (E04-REQ-17.2) ; elle part quand la semaine redevient complète.
  bool get showWeekGauge => _isWeekIncomplete && !showWeekNotice;

  /// Séances prévues de la semaine ; null sans Ta semaine.
  int? get plannedSessions => _week?.plannedSessions;

  /// Une séance est déjà faite aujourd'hui : la proposée est la prochaine.
  bool get isDoneToday => _week?.isDoneToday ?? false;

  /// Le jour affiché en tête.
  DateTime get today => _now();

  /// Dimanche, séance faite : la semaine est finie, rien n'est proposé avant lundi (E04-REQ-06.3).
  @override
  bool get isWeekFinished => _week?.isWeekOver ?? false;

  /// « Change » mène à d'autres séances types : il y en a au moins une à part la proposée (E02-REQ-51.3).
  bool get canChange => otherTemplates.isNotEmpty;

  bool _editing = false;

  /// Mode « Edit » : les exercices se touchent pour être changés ; sinon les lignes sont inertes (E02-REQ-76).
  bool get editing => _editing;

  void toggleEditing() {
    _editing = !_editing;
    notifyListeners();
  }

  /// « Start » : lance la séance type, ou laisse voir ce qui change (E04-REQ-13.1).
  Command1<StartStep, String> get start => _starter.start;

  /// Lance la séance type dont l'id est passé telle quelle (« As planned ») ; renvoie l'id de la Séance créée.
  Command1<String, String> get launch => _starter.launch;

  /// Un lancement ou son calcul est en cours.
  bool get starting => _starter.running;

  /// La séance type dont l'adaptation n'a pas pu être calculée (maquette 8.7) ; null sinon.
  String? get failedTemplateId => _starter.failedTemplateId;

  /// Message d'échec du lancement, tiré de `en.dart`.
  String? get message => _starter.message;
  void clearMessage() => _starter.clearMessage();

  /// Fait de cette semaine le deload du bloc (E06-REQ-30) ; la semaine et la proposition sont relues avec la base.
  @override
  late final Command0<void> advanceDeload;

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    _workoutSubscription.cancel();
    _weekSubscription.cancel();
    _starter
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}
