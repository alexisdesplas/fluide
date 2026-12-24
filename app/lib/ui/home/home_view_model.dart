// Aujourd'hui : les séances types du programme en cours, relues à chaque changement de la base, et le lancement d'une
// séance type (E02-REQ-01). La séance type qui comble le plus de retard dans la semaine est montrée en grand, avec sa
// raison (E04-REQ-06, 07, E02-REQ-47) ; les autres attendent derrière « Change » (E02-REQ-51). Une séance en cours
// s'ouvre avant Aujourd'hui, par la redirection du routeur (E02-REQ-52.2).
// Le lieu du jour se choisit ici (E05-REQ-06) : la séance proposée s'affiche telle que « Start » la lancera à ce lieu,
// exercices et formats compris (version « Suggested »), puis est recalculée au moment de « Start ».
// Quand la semaine ne peut plus être complète, Aujourd'hui le dit une fois par semaine, puis garde la jauge de l'objectif
// visé (E04-REQ-17).

import 'dart:async';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/foundation.dart';

import '../../data/models/block_review.dart' show DroppedAdjustments;
import '../../data/models/place_adaptation.dart';
import '../../data/models/program_overview.dart';
import '../../data/models/session_plan.dart';
import '../../data/models/week_aim.dart';
import '../../data/models/week_overview.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/block_repository.dart';
import '../../data/repositories/block_review_repository.dart';
import '../../data/repositories/explanation_repository.dart';
import '../../data/repositories/place_adaptation_repository.dart';
import '../../data/repositories/places_repository.dart';
import '../../data/repositories/program_repository.dart';
import '../../data/repositories/session_plan_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/week_repository.dart';
import '../../data/repositories/workout_repository.dart';
import '../../data/services/rest_alarm.dart';
import '../../l10n/en.dart';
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
    required this._placesRepository,
    required this._adaptationRepository,
    required SessionPlanRepository sessionPlanRepository,
    required RestAlarm restAlarm,
    Now? now,
  }) : _now = now ?? DateTime.now,
       _sessionPlanRepository = sessionPlanRepository,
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
      _updateAim();
      _adapt();
      notifyListeners();
    });
    _placeSubscription = _placesRepository.watchChosen().listen((result) {
      _placeRead = true;
      _place = result is Ok<PlaceKind> ? result.value : null;
      _adapt();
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
    _droppedSubscription = _blockReviewRepository.watchDropped().listen((result) {
      _pendingDropped = result is Ok<DroppedAdjustments?> ? result.value : null;
      // Déjà montré : effacé de la base, il reste à l'écran jusqu'à ce qu'on le quitte.
      if (_droppedShownAt != null) return;
      _dropped = _pendingDropped;
      notifyListeners();
    });
    _readExplanation();
    _readWeekNotice();
  }

  final SettingsRepository _settingsRepository;
  final WeekRepository _weekRepository;
  final BlockRepository _blockRepository;
  final BlockReviewRepository _blockReviewRepository;
  final ExplanationRepository _explanationRepository;
  final PlacesRepository _placesRepository;
  final PlaceAdaptationRepository _adaptationRepository;
  final SessionPlanRepository _sessionPlanRepository;
  final Now _now;
  final SessionStarter _starter;
  late final StreamSubscription<Result<ProgramOverview?>> _subscription;
  late final StreamSubscription<Result<CurrentWorkout?>> _workoutSubscription;
  late final StreamSubscription<Result<WeekOverview>> _weekSubscription;
  late final StreamSubscription<Result<PlaceKind>> _placeSubscription;
  late final StreamSubscription<Result<DroppedAdjustments?>> _droppedSubscription;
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
    _weeksAreRecorded = false;
    final recorded = await _recordWeeks();
    final week = await _weekRepository.load();
    if (_disposed) return;
    if (_explainedAt case final at? when !isSameDay(at, _now())) _explanationSeen = true;
    if (_droppedShownAt case final at? when !isSameDay(at, _now())) {
      _droppedShownAt = null;
      _dropped = _pendingDropped;
    }
    // Un autre jour, peut-être une autre semaine : le message montré hier ne reste pas, et ce qui a été vu est relu.
    if (_weekNoticeReadAt case final at? when !isSameDay(at, _now())) {
      _weekNoticeShownAt = null;
      await _readWeekNotice();
      if (_disposed) return;
    }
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
        _weeksAreRecorded &&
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
    _updateAim();
    _adapt();
    notifyListeners();
  }

  /// Ce que le lieu change à la séance proposée, recalculé à chaque changement de l'une ou de l'autre. En échec : rien
  /// n'est annoncé, « Start » le dira.
  Future<void> _adapt() async {
    // Entière, même pendant un deload : c'est la copie du lancement qui se divise.
    final template = _wholeProposal, place = _place, run = ++_adaptRun;
    _plan(template, place, run);
    if (template == null || place == null || place == PlaceKind.gym) {
      _adapting = false;
      // Accueil déjà lu à la salle : le premier passage à un autre lieu ne le remplace pas par un chargement.
      if (_program != null && _weekRead && _placeRead) _hasAdapted = true;
      return;
    }
    _adapting = true;
    final result = await _adaptationRepository.adapt(template, place, week: _week);
    if (_disposed || run != _adaptRun) return;
    _adapting = false;
    _hasAdapted = true;
    _adaptation = result is Ok<PlaceAdaptation> ? result.value : null;
    notifyListeners();
  }

  /// La séance proposée telle que « Start » la lancera au lieu du jour : semaine, lieu, puis format (le même calcul que
  /// « ce qui change »). En échec, Aujourd'hui montre la séance type, et « Start » dira ce qui ne va pas.
  Future<void> _plan(TemplateOverview? template, PlaceKind? place, int run) async {
    if (template == null || place == null) return;
    final result = await _sessionPlanRepository.load(template.id);
    if (_disposed || run != _adaptRun) return;
    _sessionPlan = result is Ok<SessionPlan> ? result.value : null;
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

  /// Des séries acceptées au bilan n'ont pas pu entrer dans les séances types ; null : rien à dire.
  DroppedAdjustments? get dropped => _dropped;

  /// Le message vient de se voir : il ne reviendra plus, et reste jusqu'à ce qu'Aujourd'hui ne se voie plus
  /// ([droppedLeft]) ou que le jour change. Pas noté comme vu, il revient à la prochaine ouverture.
  Future<void> droppedShown() async {
    if (_droppedShownAt != null) return;
    _droppedShownAt = _now();
    await _blockReviewRepository.markDroppedSeen();
  }

  void droppedLeft() {
    if (_droppedShownAt == null || _dropped == null || _disposed) return;
    _dropped = null;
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
  bool _placeRead = false;
  bool _adapting = false;
  bool _hasAdapted = false;
  int _adaptRun = 0;
  PlaceKind? _place;
  PlaceAdaptation? _adaptation;
  SessionPlan? _sessionPlan;
  String? _message;
  bool? _explanationSeen;
  bool _weeksAreRecorded = false;
  bool _reviewDue = false;
  bool _takingReview = false;
  DateTime? _reviewOpenedAt;
  DateTime? _explainedAt;
  bool? _weekNoticeSeen;
  DateTime? _weekNoticeReadAt;
  DateTime? _weekNoticeShownAt;
  DroppedAdjustments? _dropped;
  DroppedAdjustments? _pendingDropped;
  DateTime? _droppedShownAt;
  WeekAim? _aim;
  ProgramOverview? _program;
  CurrentWorkout? _activeWorkout;
  WeekOverview? _week;

  /// La semaine, la séance en cours, les phrases déjà vues ou non, le lieu et ce qu'il change sont attendus aussi : une
  /// séance n'est jamais proposée pendant une autre, et rien ne se déplace sous le doigt.
  bool get loading =>
      _loading ||
      (_program != null &&
          !(_weekRead && _workoutRead && _placeRead && _explanationSeen != null && _weekNoticeSeen != null)) ||
      (_adapting && !_hasAdapted);
  bool get failed => _failed;

  /// Programme en cours ; null tant que rien n'a été importé.
  ProgramOverview? get program => _program;

  /// Séance en cours, à reprendre ; null sinon.
  CurrentWorkout? get activeWorkout => _activeWorkout;

  /// La séance type qui comble le plus de retard (E04-REQ-06) ; null sans séance à proposer. Une séance en cours, elle,
  /// passe par la redirection du routeur : l'accueil ne change pas pendant un lancement. Pendant un deload, avec les
  /// séries que le lancement copiera (E06-REQ-04).
  TemplateOverview? get proposedTemplate => isDeload ? _wholeProposal?.inDeload() : _wholeProposal;

  TemplateOverview? get _wholeProposal {
    final id = _week?.proposal?.templateId;
    return id == null ? null : _program?.templates.where((t) => t.id == id).firstOrNull;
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

  /// L'objectif atteint de la semaine, le même que Progress (AD-16, E06-REQ-39.3) ; null sans cible.
  ({int done, int target})? get weekGoal => _week?.goal;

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

  /// Le lieu du jour : le dernier choisi, la salle si aucun ne l'a été ; null si les lieux sont illisibles, et la
  /// séance se lance alors comme à la salle (E05-REQ-06.1).
  PlaceKind? get place => _place;

  /// La séance proposée telle que « Start » la lancera au lieu du jour : exercices remplacés, formats (Tabata, AMRAP,
  /// supersets) et séries de la version « Suggested », sinon « As planned » au lieu. La séance type tant que ce n'est
  /// pas calculé, en échec, ou si rien ne se fait au lieu. Pendant un deload, avec les séries que le lancement copiera.
  TemplateOverview? get shownTemplate {
    final proposed = proposedTemplate;
    return switch (_sessionPlan) {
      final plan?
          when proposed != null && plan.planned.id == proposed.id && plan.place == _place && !plan.isNothingFeasible =>
        plan.asLaunched(plan.adapted ?? plan.asPlanned),
      _ => proposed,
    };
  }

  /// Ce que le lieu change à la séance proposée ; null à la salle, ou tant que ce n'est pas calculé.
  PlaceAdaptation? get adaptation => switch (_adaptation) {
    final adaptation? when adaptation.place == _place && adaptation.planned.id == proposedTemplate?.id => adaptation,
    _ => null,
  };

  /// [kind] a déjà été décrit ; sinon il se décrit avant d'être choisi. null : illisible, [message] le dit.
  Future<bool?> isPlaceDescribed(PlaceKind kind) async {
    final result = await _placesRepository.isDescribed(kind);
    if (result is Ok<bool>) return result.value;
    if (_disposed) return null;
    _message = En.placesLoadError;
    notifyListeners();
    return null;
  }

  /// Retient un lieu comme lieu du jour ; il restera présélectionné (E05-REQ-06.1).
  late final Command1<void, PlaceKind> choosePlace = Command1((kind) async {
    final result = await _placesRepository.choose(kind);
    if (_disposed) return result;
    _message = result is Ok<void> ? null : En.placeChooseError;
    notifyListeners();
    return result;
  });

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

  /// Message d'échec du lancement ou du lieu, tiré de `en.dart`.
  String? get message => _message ?? _starter.message;

  void clearMessage() {
    _message = null;
    _starter.clearMessage();
  }

  /// Fait de cette semaine le deload du bloc (E06-REQ-30) ; la semaine et la proposition sont relues avec la base.
  @override
  late final Command0<void> advanceDeload;

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    _workoutSubscription.cancel();
    _weekSubscription.cancel();
    _placeSubscription.cancel();
    _droppedSubscription.cancel();
    _starter
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}
