// Aujourd'hui : les séances types du programme en cours, relues à chaque changement de la base, et le lancement d'une
// séance type (E02-REQ-01). La séance type qui comble le plus de retard dans la semaine est montrée en grand, avec sa
// raison (E04-REQ-06, 07, E02-REQ-47) ; les autres attendent derrière « Change » (E02-REQ-51). Une séance en cours
// s'ouvre avant Aujourd'hui, par la redirection du routeur (E02-REQ-52.2).

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/program_overview.dart';
import '../../data/models/week_overview.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/block_repository.dart';
import '../../data/repositories/block_review_repository.dart';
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
    required this._blockReviewRepository,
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
    _recorded.then(_checkReview);
    _subscription = programRepository.watchActiveProgram().listen((result) {
      _loading = false;
      switch (result) {
        case Ok(:final value):
          _program = value;
          _failed = false;
        case Error():
          _failed = true;
      }
      notifyListeners();
    });
    _workoutSubscription = workoutRepository.watchActive().listen((result) {
      _workoutRead = true;
      if (result case Ok(:final value)) _activeWorkout = value;
      notifyListeners();
    });
    _weekSubscription = _weekRepository.watch().listen((result) {
      _showWeek(result);
      if (_weeksAreRecorded) _readReviewDue();
    });
    _readExplanation();
  }

  final SettingsRepository _settingsRepository;
  final WeekRepository _weekRepository;
  final BlockRepository _blockRepository;
  final BlockReviewRepository _blockReviewRepository;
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
    final recorded = await _recordWeeks();
    final week = await _weekRepository.load();
    if (_disposed) return;
    if (_explainedAt case final at? when !isSameDay(at, _now())) _explanationSeen = true;
    _showWeek(week);
    _checkReview(recorded);
  }

  /// Le bilan attend la mesure des semaines passées : sans elle, son objectif serait faux.
  void _checkReview(Result<void> recorded) {
    if (_disposed || recorded is! Ok<void>) return;
    _weeksAreRecorded = true;
    _readReviewDue();
  }

  Future<void> _readReviewDue() async {
    final due = await _blockReviewRepository.isDue();
    if (_disposed) return;
    _reviewDue = due is Ok<bool> && due.value;
    notifyListeners();
  }

  /// Le bilan de bloc doit s'ouvrir dès qu'Aujourd'hui se voit (E06-REQ-18.1). Une séance en cours, ou qui se lance,
  /// passe devant. Une seule fois par jour : un bilan illisible ne se rouvre pas en boucle.
  bool get isReviewDue {
    final openedAt = _reviewOpenedAt;
    return _reviewDue &&
        !loading &&
        !starting &&
        _activeWorkout == null &&
        (openedAt == null || !isSameDay(openedAt, _now()));
  }

  /// Juste avant de l'ouvrir : le bilan est-il toujours à ouvrir ? Il a pu l'être depuis Progress. [isVisible] :
  /// Aujourd'hui se voit encore. true une seule fois, à qui l'ouvre.
  Future<bool> takeReview(bool Function() isVisible) async {
    if (_takingReview) return false;
    _takingReview = true;
    await _readReviewDue();
    _takingReview = false;
    if (_disposed || !isReviewDue || !isVisible()) return false;
    reviewOpened();
    return true;
  }

  @override
  void reviewOpened() => _reviewOpenedAt = _now();

  /// Semaine illisible : l'accueil garde ses séances types, sans proposition.
  void _showWeek(Result<WeekOverview> result) {
    _weekRead = true;
    _week = result is Ok<WeekOverview> ? result.value : null;
    notifyListeners();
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
  bool _weeksAreRecorded = false;
  bool _reviewDue = false;
  bool _takingReview = false;
  DateTime? _reviewOpenedAt;
  DateTime? _explainedAt;
  ProgramOverview? _program;
  CurrentWorkout? _activeWorkout;
  WeekOverview? _week;

  /// La semaine, la séance en cours et la phrase déjà vue ou non sont attendues aussi : une séance n'est jamais proposée pendant une autre, et rien
  /// ne se déplace sous le doigt.
  bool get loading => _loading || (_program != null && !(_weekRead && _workoutRead && _explanationSeen != null));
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
