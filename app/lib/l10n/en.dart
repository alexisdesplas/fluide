// Tous les textes affichés, en anglais, et la raison de chaque rejet de l'import.
// L'app est en anglais seulement ; tout texte montré à l'écran vit ici, jamais dans un écran.
// Vocabulaire : séance = workout, séance type = workout template, série = set, tour = round.

import 'package:fluide_engine/fluide_engine.dart';

import '../data/models/program_overview.dart';
import '../pwa_import/import_issue.dart';

abstract final class En {
  static const appTitle = 'Fluide';

  // ——— Aujourd'hui (E02, story 5 ; E04, story 1)
  static const homeEmptyTitle = 'No program yet';
  // Le menu de la PWA est cité dans sa langue, le français.
  static const homeEmptyBody =
      'Bring your data back from a Fluide backup, or from the PWA: in the PWA, open '
      'Réglages › Exporter mes données, then choose that file here.';
  static const importMyData = 'Import my data';

  /// « Wednesday, October 28 ».
  static String todayDate(DateTime d) => '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}';
  static const todaySession = 'Today\'s workout';
  static const nextSession = 'Next workout';
  static const todayDone = 'Today\'s workout is done';
  static const change = 'Change';
  static const onTheProgram = 'On the program';
  static const edit = 'Edit';
  static const legs = 'Legs';

  /// Le retard sur une ligne : « Legs behind », « Abs behind », « 2 muscles behind ».
  static String muscleBehind(String what) => '$what behind';
  static String musclesBehind(int n) => '$n muscles behind';

  /// Séries faites sur la cible : « Quads 6 / 12 ».
  static String doneOfTarget(String muscle, int done, int target) => '$muscle $done / $target';
  static const showLateDetail = 'Show the sets done';
  static const hideLateDetail = 'Hide the sets done';
  static const upToDate = 'Up to date this week';
  static const proposalExplained =
      'Fluide picks the workout that makes up the most missing sets in your week. You can start another one.';
  static const nothingToCatchUp =
      'Your workouts have nothing left to catch up this week. Here is the one you did longest ago.';
  static const tapExerciseHint = 'Tap an exercise to change it.';

  // Le bloc (E06, story 1) : 4 semaines, puis un deload
  static const deload = 'Deload';
  static const deloadWeek = 'Deload week';
  static String blockWeek(int week, int weeks) => 'Week $week / $weeks';

  /// Lecteur d'écran : la pastille du bloc, puis la barre de ses semaines.
  static const openBlock = 'Show the block';
  static String blockWeeksDone(int done, int weeks) => '$done of $weeks training weeks done, then a deload week';
  static const deloadNote = 'Deload week: half the sets, same weights.';

  /// « October 26 to November 1 ».
  static String weekDates(DateTime from, DateTime to) =>
      '${months[from.month - 1]} ${from.day} to ${months[to.month - 1]} ${to.day}';
  static String blockExplained(DateTime deloadStart) =>
      'Four weeks of training, then one deload week: half the sets, same weights. '
      'The next deload starts ${todayDate(deloadStart)}.';
  static const deloadInstead = 'Deload this week instead';
  static String deloadExplained(DateTime nextBlock, {required bool isAdvanced}) =>
      'Half the sets and rounds, same weights: you recover, then you push again. '
      '${isAdvanced ? 'You started it early: a' : 'A'} new block starts ${todayDate(nextBlock)}.';

  // Avancer le deload : confirmation, échec
  static const advanceDeloadTitle = 'Deload this week?';
  static const advanceDeloadBody =
      'From your next workout: half the sets and rounds, same weights, half the weekly targets.';

  /// [done] : séances déjà faites cette semaine.
  static String advanceDeloadEffect(int done, DateTime nextBlock) {
    final kept = switch (done) {
      0 => '',
      1 => 'Your workout of the week stays as it is. ',
      _ => 'Your $done workouts of the week stay as they are. ',
    };
    return '${kept}A new block starts ${todayDate(nextBlock)}.';
  }

  static const startDeload = 'Start the deload';
  static const tryAgain = 'Try again';
  static String advanceDeloadError(int week) =>
      'The deload couldn\'t be saved. You\'re still in week $week, try again.';

  // ——— Progress (E06, story 2)
  static const progressTitle = 'Progress';
  static String percent(int value) => '$value%';
  static String setsOfTarget(int done, int target) => '$done of $target sets';
  static const liftsNotYet = 'They show up after your first workout.';
  static String shortWeek(int week) => 'W$week';
  static String weekNumber(int week) => 'Week $week';
  static const progressReadError = 'Your progress couldn\'t be read. Your workouts are still on this phone.';

  // La régularité (E06, story 6) : la pastille numérotée, la série, le calendrier, le bandeau de l'import, l'état vide
  static String numberedBlockWeek(int block, int week, int weeks) => 'Block $block · Week $week/$weeks';
  static String numberedBlockDeload(int block) => 'Block $block · Deload';

  /// La série : « 2 » puis « weeks in a row ». Jamais de reproche quand elle repart de zéro (E06-REQ-38.2).
  static String weeksInARow(int n) => n == 1 ? 'week in a row' : 'weeks in a row';
  static String bestStreak(int weeks) => 'Best: ${_count(weeks, 'week', 'weeks')}';
  static const firstWeekDone = 'Your first week is done';
  static const startStreak = 'Do this week\'s workouts to start one';
  static String streakLabel(int streak, String detail) => '$streak ${weeksInARow(streak)}. $detail.';

  /// « 1 of 3 workouts » ; sans séances prévues, « 1 workout ».
  static String workoutsOf(int done, int? planned) => planned == null
      ? _count(done, 'workout', 'workouts')
      : '$done of $planned ${planned == 1 ? 'workout' : 'workouts'}';
  static String thisWeekWorkouts(int done, int? planned, {required bool isDeload}) =>
      'This week: ${workoutsOf(done, planned)}${isDeload ? ' · deload' : ''}';
  static const deloadKeepsStreak = 'Lighter sets this week. It keeps your streak going.';

  // Le calendrier
  static const weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const now = 'Now';
  static const noBlock = 'No block';
  static const legendDone = 'Done';
  static const legendPerfect = 'Perfect · 90%+';
  static const legendThisWeek = 'This week';

  /// « 1/3 » dans la marque d'une semaine ; sans séances prévues, « 1 ».
  static String weekCount(int done, int? planned) => planned == null ? '$done' : '$done/$planned';
  static String fullCalendarSince(DateTime monday) => 'Full calendar · since ${shortDate(monday)}';
  static const calendarTitle = 'Calendar';
  static String calendarSince(DateTime monday, int workouts) =>
      'Since ${shortDate(monday)} · ${_count(workouts, 'workout', 'workouts')}';

  /// « December 2026 », en tête d'un mois du calendrier complet.
  static String monthYear(DateTime d) => '${months[d.month - 1]} ${d.year}';

  /// Une semaine pour le lecteur d'écran : « Week of Dec 7, deload, done, 3 of 3 workouts ».
  static String calendarWeekLabel({
    required DateTime monday,
    required int done,
    required int? planned,
    required bool isCurrent,
    required bool isDone,
    required bool isPerfect,
    required bool isDeload,
    required bool hasBlock,
  }) => [
    'Week of ${shortDate(monday)}',
    if (isDeload) 'deload' else if (!hasBlock) 'no block',
    if (isCurrent) 'this week' else if (isDone && isPerfect) 'perfect' else if (isDone) 'done' else 'not done',
    workoutsOf(done, planned),
  ].join(', ');

  /// Le détail d'une semaine dans la liste du texte agrandi : « Now · 1 of 3 workouts », « Done · no block ».
  static String calendarWeekDetail({
    required int done,
    required int? planned,
    required bool isCurrent,
    required bool isDone,
    required bool isPerfect,
    required bool isDeload,
    required bool hasBlock,
  }) {
    final workouts = workoutsOf(done, planned);
    if (isCurrent) return isDeload ? '$now · deload · $workouts' : '$now · $workouts';
    if (isDone) {
      final status = isPerfect ? 'Perfect week' : 'Done';
      return isDeload ? (isPerfect ? '$status · deload' : 'Deload · done') : (hasBlock ? status : '$status · no block');
    }
    return isDeload ? 'Deload · $workouts' : (hasBlock ? workouts : '$workouts · no block');
  }

  // ——— Séance passée (E06, story 7 ; maquettes 16.1 à 16.5)

  /// Sous le titre du calendrier complet : « Since Nov 9 · 10 workouts · tap a week to open it ».
  static String calendarSinceTap(DateTime monday, int workouts) =>
      '${calendarSince(monday, workouts)} · tap a week to open it';

  /// « Tue, Dec 15 ».
  static String weekdayDate(DateTime d) => '${weekdays[d.weekday - 1].substring(0, 3)}, ${shortDate(d)}';

  /// Ce qu'une séance a fait : « 16 sets », « 8 rounds », « 16 sets + Tabata ».
  static String workoutAmount({required int sets, required int rounds, required List<String> formats}) =>
      sets > 0 || formats.isEmpty ? [_count(sets, 'set', 'sets'), ...formats].join(' + ') : En.rounds(rounds);

  /// La feuille d'une semaine à plusieurs séances (16.5) : « Week of Dec 14 · 4 workouts ».
  static String weekWorkoutsTitle(DateTime monday, int workouts) =>
      'Week of ${shortDate(monday)} · ${_count(workouts, 'workout', 'workouts')}';

  /// Une séance dans cette feuille : « Tue, Dec 15 · Gym · 21 sets ».
  static String calendarWorkoutLine(DateTime startedAt, PlaceKind place, String amount) =>
      '${weekdayDate(startedAt)} · ${placeName(place)} · $amount';

  /// Sous le nom de la séance passée : « Tue, Dec 15 · Gym · 21 sets + Shoulders Tabata ».
  static String pastWorkoutSummary({
    required DateTime day,
    required PlaceKind place,
    required bool isDeload,
    required String amount,
  }) => [weekdayDate(day), placeName(place), if (isDeload) deload, amount].join(' · ');
  static const pastWorkoutHint = 'Tap a set to fix it.';
  static String plannedLine(String what) => 'Planned: $what';

  /// Une série d'une séance passée, pour le lecteur d'écran : « Set 2: 70 kg × 11 · RPE 9. Edit it ».
  static String pastSetLabel(int n, String set) => 'Set $n: $set. Edit it';

  /// Les rounds d'un format : « 10 rounds · 6 at 5 kg, 4 at 8 kg · 12 reps each ».
  static String roundsAt(int n, String load) => '$n at $load';
  static String repsEach(int n) => '${reps('$n')} each';

  /// Un format ne se compte qu'en séries équivalentes (AD-4) et n'entre pas dans les tendances (E06-REQ-44).
  static String countsAsSetsFor(int sets, Muscle? muscle) =>
      'Counts as ${_count(sets, 'set', 'sets')}${muscle == null ? '' : ' for ${musclePhrase(muscle)}'}. '
      'Not used for trends.';
  static const deleteWorkout = 'Delete workout';
  static const deleteWorkoutTitle = 'Delete this workout?';
  static String deleteWorkoutSummary(String name, DateTime day, String amount) =>
      '$name · ${weekdayDate(day)} · $amount.';
  static const deleteWorkoutBody =
      'Fluide updates your weeks, your records, your badges and the loads it proposes. This can\'t be undone.';
  static const delete = 'Delete';
  static const keepIt = 'Keep it';
  static const workoutGone = 'This workout is no longer in Fluide.';
  static const pastWorkoutReadError = 'This workout couldn\'t be read.';
  static const deleteWorkoutError = 'The workout couldn\'t be deleted. Nothing changed, try again.';
  static const backToCalendar = 'Back to the calendar';

  /// Corriger une série d'une séance passée (16.3).
  static const editSet = 'Edit set';
  static String editSetSubtitle(String exercise, int n, DateTime day) => '$exercise · set $n · ${weekdayDate(day)}';
  static const setGone = 'This set is no longer in the workout.';
  static const lessEffort = 'Less effort';
  static const moreEffort = 'More effort';

  /// La valeur de l'effort : « RPE 9 », sans effort « – ».
  static String effortValue(double? rpe) => rpe == null ? '–' : rpeOf(rpe);
  static const editSetNote =
      'After you save, Fluide updates this week, your records, your badges and the loads it proposes.';

  /// Le bandeau après l'import de la PWA (E06-REQ-32.7).
  static const historyInTitle = 'Your history is in';
  static String historyInBody(int workouts, DateTime first, DateTime last) =>
      '${_count(workouts, 'workout', 'workouts')}, ${shortDate(first)} to ${shortDate(last)}. '
      'Your calendar and streak count them.';

  /// Aucune séance notée (E06-REQ-32.8).
  static const nothingYetTitle = 'Nothing here yet';
  static const nothingYetBody = 'Log your first workout and Progress fills in: your weeks and your streak.';
  static const goToToday = 'Go to Today';

  // Les exercices (E06, story 8, maquettes 15.1, 18.1 à 18.6)
  static const liftsTitle = 'Lifts';
  static String allLifts(int n) => 'All $n';
  static const liftsPeriod = 'Last 6 weeks, deloads left out';
  static String liftsSubtitle(int n) => '${_count(n, 'lift', 'lifts')} · last 6 weeks, deloads left out';
  static String liftCount(int n) => _count(n, 'lift', 'lifts');
  static const searchLift = 'Search a lift';
  static const clearSearch = 'Clear search';
  static String liftsFound(int n, List<Muscle> muscles) =>
      '${_count(n, 'lift', 'lifts')} in ${muscles.length == 1 ? muscleName(muscles.single) : '${muscles.length} muscles'}';
  static String noLiftCalled(String query) => 'No lift called “$query” yet';
  static const noLiftBody = 'Lifts show up here once you log them in a workout.';

  /// Les exercices dont la période n'a qu'une semaine, et ceux faits seulement en deload (18.1) ; null sans les uns ni
  /// les autres.
  static String? oneWeekLifts(int oneWeek, int deloadOnly) {
    final parts = [
      if (oneWeek > 0) oneWeek == 1 ? '1 lift has only one week so far.' : '$oneWeek lifts have only one week so far.',
      if (deloadOnly > 0)
        oneWeek > 0
            ? (deloadOnly == 1 ? '1 was done only in a deload week.' : '$deloadOnly were done only in a deload week.')
            : (deloadOnly == 1
                  ? '1 lift was done only in a deload week.'
                  : '$deloadOnly lifts were done only in a deload week.'),
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }

  static String trendName(LiftTrend t) => switch (t) {
    LiftTrend.up => 'Up',
    LiftTrend.holding => 'Holding',
    LiftTrend.flat => 'Flat',
    LiftTrend.down => 'Down',
  };

  /// « Up +15 kg », « Down −10 kg », « Holding ».
  static String trendTag(LiftTrend t, String? delta) => delta == null ? trendName(t) : '${trendName(t)} $delta';
  static String trendCount(LiftTrend t, int n) => '${trendName(t)} $n';
  static String trendCountLabel(LiftTrend t, int n) => '${_count(n, 'lift', 'lifts')} ${trendName(t).toLowerCase()}';
  static const liftOneWeek = 'One week';
  static const liftDeloadOnly = 'Deload only';
  static const liftNotInPeriod = 'Not in 6 weeks';
  static const liftNotLogged = 'Not logged yet';

  /// Sous le nom d'un exercice : sa dernière meilleure série et le jour de sa séance (E06-REQ-47.5).
  static String liftLine(String set, String date) => '$set · $date';

  // L'écran d'un exercice
  static String liftSubtitle(Muscle m, MuscleStatus? status, Equipment e) =>
      [muscleName(m), if (status != null) statusName(status), equipmentName(e)].join(' · ');
  static String setOn(String set, String date) => '$set on $date';
  static String fromSetOn(String set, String date) => 'From $set on $date';
  static String sameAsOn(String date) => 'Same as on $date';

  /// Un exercice au poids du corps, sans lest, stable (18.6) : la charge ne bouge pas, les reps comptent.
  static String sameAsOnBodyweight(String date) => 'Same as on $date. Bodyweight lifts follow reps.';

  /// La ligne d'un format fait dans la liste des exercices (18.1) : « Shoulders Tabata ».
  static String formatRowName(Muscle m, ExerciseFormat f) => '${muscleName(m)} ${formatName(f)}';
  static const formatRowNote = 'Counts as sets · no trend';
  static const oneWeekSoFar = 'One week so far';
  static const doItAgain = 'Do it again to see a trend.';
  static const deloadOnlyBody =
      'Done only in a deload week lately, and a deload makes no trend. Do it again to see one.';
  static const notInPeriodBody = 'Not done in the last 6 weeks. Do it again to see a trend.';
  static String setsLeftOut(int n) => '${_count(n, 'set', 'sets')} left out (other equipment)';
  static const bestSetEachWeek = 'Best set each week';
  static const barsLegend = 'Taller bar = stronger set. Dashed = no workout that week.';
  static const bestWeek = 'Best';
  static const previousProgram = 'Previous program';

  /// Une barre pour le lecteur d'écran : « Week of Nov 16: 80 kg × 12, best » ; « Week of Nov 23: no workout ».
  static String liftBarLabel(
    DateTime monday,
    String? set, {
    bool isDeload = false,
    bool isCurrent = false,
    bool isBest = false,
    bool isBlockStart = false,
    String? program,
  }) => [
    '${isCurrent ? 'This week' : 'Week of ${shortDate(monday)}'}: ${set ?? 'no workout'}',
    if (isDeload) 'deload',
    if (isBest) 'best',
    if (isBlockStart) 'new block',
    if (program != null) 'new program: $program',
  ].join(', ');
  static const weeksTitle = 'Weeks';
  static const tapAWeek = 'Tap a week to open the workout';
  static String setsCount(int n) => _count(n, 'set', 'sets');

  /// Une baisse sur un muscle à maintenir (E06-REQ-46.2) : le changement, sans reproche.
  static String downOnMaintainTitle({required bool isLighter, required bool hasMoreReps}) =>
      isLighter ? (hasMoreReps ? 'Lighter, with more reps' : 'Lighter') : 'Fewer reps';
  static String downOnMaintainBody(Muscle m) =>
      '${muscleName(m)} ${m == Muscle.chest || m == Muscle.back ? 'is' : 'are'} on maintain, so this is not a '
      'warning. Fluide just shows the change.';
  static const bestSetNote = 'Best set of each week. Slow tempo, EMOM, Tabata and AMRAP sets aren\'t included.';

  // Les records (E06, story 11, maquettes 16.2, 18.3 à 18.6, 20.1)
  static const recordsTitle = 'Records';
  static const sameEquipmentOnly = 'Same equipment only';
  static String recordKindName(LiftRecordKind kind) => switch (kind) {
    LiftRecordKind.bestSet => 'Best set',
    LiftRecordKind.heaviest => 'Heaviest',
    LiftRecordKind.mostReps => 'Most reps',
  };
  static const newRecord = 'New record';
  static const noRecordYet = 'No record yet';

  /// Une rangée de record pour le lecteur d'écran : « Best set: 80 kg × 12, Nov 17 », « Best set to beat: 80 kg × 10, Dec 1 ».
  static String recordRowLabel(String name, String value, String date) => '$name: $value, $date';

  /// Un exercice fait une seule fois (18.5) : la série à battre, et pourquoi ce n'est pas un record.
  static String firstTimeToBeat(String set, String date) =>
      'First time: $set on $date. A first time is never a record: beat it next time.';

  /// Un exercice sans record après plusieurs séances : la meilleure série à battre ; [isFirstTime] : faite la première
  /// fois. [nextReps] : au poids du corps sans lest, les reps qui feraient le premier record.
  static String bestSoFarToBeat(String set, String date, {required bool isFirstTime, int? nextReps}) =>
      'Best so far: $set on $date${isFirstTime ? ', your first time' : ''}. '
      '${nextReps == null ? 'Beat it to set your first record.' : '${reps('$nextReps')} sets your first record.'}';

  /// Records partiels : le nom de la série jamais battue, montrée à côté des records (« Best set to beat »).
  static String toBeatName(LiftRecordKind kind) => '${recordKindName(kind)} to beat';

  /// Le record battu : « was 70 kg × 11 on Dec 15 ».
  static String recordWas(String value, String date) => 'was $value on $date';

  /// Une ligne de la carte « New record » (20.1) : « Best set · 70 kg × 12 · was 70 kg × 11 on Dec 15 ».
  static String recordLine(LiftRecordKind kind, String value, String? was) =>
      [recordKindName(kind), value, ?was].join(' · ');

  /// L'étiquette d'une série record dans une séance passée (16.2) : « Best set · Heaviest ».
  static String recordTag(List<LiftRecordKind> kinds) => kinds.map(recordKindName).join(' · ');

  /// La même, pour le lecteur d'écran : « Heaviest record », « Best set and Heaviest records ».
  static String recordTagLabel(List<LiftRecordKind> kinds) {
    final names = [for (final k in kinds) recordKindName(k)];
    return names.length == 1
        ? '${names.single} record'
        : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last} records';
  }

  // Les muscles (E06, story 9, maquettes 15.1, 17.1 à 17.3)
  static const musclesTitle = 'Muscles';
  static const musclesNote = 'Sets this week · weak points first, then most behind';
  static const muscleNotFollowed = 'Fluide doesn\'t follow this muscle.';

  /// Une ligne de muscle pour le lecteur d'écran : « Shoulders, weak point, 7 of 18 sets, target reached ».
  static String muscleRowLabel(Muscle m, MuscleStatus? status, int done, int target) => [
    muscleName(m),
    if (status != null) statusName(status).toLowerCase(),
    setsOfTarget(done, target),
    if (done >= target) 'target reached',
  ].join(', ');

  /// Sous le nom du muscle (17.1, 17.2) : « Weak point · aims for 18 sets a week », « Maintain · 8 sets a week ».
  static String muscleAim(MuscleStatus status, int target) => status == MuscleStatus.maintain
      ? '${statusName(status)} · ${_count(target, 'set', 'sets')} a week'
      : '${statusName(status)} · aims for ${_count(target, 'set', 'sets')} a week';
  static const thisWeek = 'This week';
  static const thisWeekDeload = 'This week · Deload';

  /// À côté du nombre de séries de la semaine : « of 18 sets » ; sans cible, « sets ».
  static String ofTargetSets(int target) => 'of ${_count(target, 'set', 'sets')}';
  static String setsWord(int n) => n == 1 ? 'set' : 'sets';

  /// Ce qui reste à faire (17.1, 17.2) : « 11 to go · 2 workouts left this week », « 5 to go · enough to hold your
  /// level ».
  static String muscleToGo(int missing, {required int workoutsLeft, required bool isMaintain}) => isMaintain
      ? '$missing to go · enough to hold your level'
      : workoutsLeft > 0
      ? '$missing to go · ${_count(workoutsLeft, 'workout', 'workouts')} left this week'
      : '$missing to go';
  static const targetReachedThisWeek = 'Target reached this week';
  static const noTargetThisWeek = 'No target for this muscle. Its sets still count.';
  static const pastWeeksTitle = 'Past weeks';
  static const pastWeeksNote = 'Sets per week. Deload weeks are lighter on purpose.';
  static const noPastWeeks = 'Your past weeks show up here once this one is over.';
  static const noMuscleSets = 'No sets logged for this muscle yet.';

  /// Une semaine passée pour le lecteur d'écran : « Week of Nov 9: 6 sets », « Week of Dec 7: 15 sets, deload ».
  static String muscleWeekLabel(String date, int sets, {required bool isDeload}) =>
      'Week of $date: ${setsCount(sets)}${isDeload ? ', deload' : ''}';
  static String noMuscleLift(Muscle m) => 'No ${musclePhrase(m)} lift logged yet.';
  static const holdingNote =
      'Your best sets stay where they were, within 3%. That is the goal for a muscle you maintain.';

  // Le physique visé (E06, story 10, maquette 15.1, E06-REQ-67)
  static const physiqueSectionTitle = 'Target physique';

  /// Sous le titre : « Boxer · each group compared with your chest ».
  static String physiqueSubtitle(PhysiqueTarget p) => '${physiqueName(p)} · each group compared with your chest';
  static String physiqueGroupTitle(MuscleGroup group) => switch (group) {
    MuscleGroup.arms => 'Arms',
    MuscleGroup.back => 'Back',
    MuscleGroup.chest => 'Chest',
    MuscleGroup.legs => 'Legs',
  };

  /// « 85% of chest · target 85% » ; sans rapport, « target 85% ».
  static String physiqueValue(int ratioPercent, int targetPercent) =>
      '$ratioPercent% of chest · ${physiqueTarget(targetPercent)}';
  static String physiqueTarget(int targetPercent) => 'target $targetPercent%';
  static String ratioBandName(RatioBand band) => switch (band) {
    RatioBand.below => 'Below target',
    RatioBand.within => 'On target',
    RatioBand.above => 'Above target',
  };

  /// Une rangée pour le lecteur d'écran : « Back: 85% of chest, target 85%, on target ».
  static String physiqueRowLabel(MuscleGroup group, int ratioPercent, int targetPercent, RatioBand band) =>
      '${physiqueGroupTitle(group)}: $ratioPercent% of chest, target $targetPercent%, '
      '${ratioBandName(band).toLowerCase()}';

  /// Un groupe sans mouvement de référence en 8 semaines : « Legs: target 110%. No squat in the last 8 weeks. … ».
  static String physiqueNoGroupLabel(MuscleGroup group, int targetPercent) =>
      '${physiqueGroupTitle(group)}: target $targetPercent%. ${physiqueNoGroup(group)}';
  static const physiqueNoPhysique =
      'No target physique yet, so your back, arms and legs are not compared with your chest.';
  static const physiqueNoChest =
      'No bench press in the last 8 weeks. Log one to compare your back, arms and legs with your chest.';
  static String physiqueNoGroup(MuscleGroup group) => switch (group) {
    MuscleGroup.back => 'No row in the last 8 weeks. Log one to see this ratio.',
    MuscleGroup.arms => 'No curl in the last 8 weeks. Log one to see this ratio.',
    MuscleGroup.legs => 'No squat in the last 8 weeks. A squat, leg press or hack squat shows this ratio.',
    MuscleGroup.chest => 'No bench press in the last 8 weeks.',
  };

  // Le bilan de bloc : un mouvement depuis la semaine 1 du bloc (E06-REQ-21.2)
  static const liftUp = 'Up';
  static String sinceWeek1(String set, String week1) => '$set · week 1: $week1';
  static String sameAsWeek1(String set) => '$set · same as week 1';
  static String firstWeek1(String set) => '$set · week 1';
  static String firstTimeThisBlock(String set) => '$set · first time this block';
  static String notDoneInWeek1(String set) => '$set · not done in week 1';
  static String notDoneThisBlock(String set) => '$set · not done this block';
  static String withDeload(String what) => '$what · deload';

  /// « Oct 26 ».
  static String shortDate(DateTime d) => '${months[d.month - 1].substring(0, 3)} ${d.day}';

  // Dimanche, séance faite
  static const weekDone = 'Week done';
  static const restDay = 'Rest';
  static const sundayDone = 'Sunday workout done';
  static const nextTomorrow = 'Fluide suggests the next one tomorrow, Monday.';
  static const chooseAnyway = 'Choose a workout anyway';

  // Aucune séance proposée
  static const today = 'Today';
  static const noWorkoutToday = 'No workout suggested today.';
  static const chooseWorkout = 'Choose a workout';

  // Lecture en échec
  static const readErrorOverline = 'Can\'t read';
  static const errorTitle = 'Error';
  static const homeLoadError = 'Your workout templates couldn\'t be read.';
  static const homeLoadErrorBody =
      'Close the app and open it again. If it keeps happening, back up your data before anything else.';
  static const openMyData = 'Open my data';

  // Exercices d'une séance type
  static String supersetLine(int n) => n > 2 ? 'Triset · all three in a row' : 'Superset · both in a row';
  static const chained = 'chained';

  // ——— Bilan de bloc (E06, story 3)
  static const blockReview = 'Block review';
  static const seeBlockReview = 'See the block review';
  static String reviewDay(DateTime monday) => '${todayDate(monday)} · deload week';
  static String reviewExplained(int weeks) =>
      'After ${_smallNumbers[weeks - 1]} ${weeks == 1 ? 'week' : 'weeks'}, Fluide looks at your block and suggests '
      'what to change in the next one.';
  static const _smallNumbers = ['one', 'two', 'three', 'four'];
  static const reviewReadError = 'Your block review couldn\'t be read. Your workouts are still on this phone.';

  /// « 4 / 4 », lu « 4 of 4 » ; « – » quand il n'y a rien à mesurer.
  static String outOf(int n, int total) => '$n / $total';
  static String outOfSpoken(int n, int total) => '$n of $total';
  static const noMeasure = '–';
  static const noMeasureSpoken = 'Nothing to measure:';
  static String weeksFullyLogged(int weeks) => weeks == 1 ? 'week fully logged' : 'weeks fully logged';

  /// [startPercent] : le même objectif avant Fluide.
  static String averageGoal(int? startPercent) =>
      'of your weekly goal on average${startPercent == null ? '. No starting point yet' : ' ($startPercent% at the start)'}';
  static const focusLiftsWentUp = 'focus lifts went up';
  static const suggestedWeightsAsIs = 'suggested weights done as is';
  static const setsAtRpe10 = 'Sets at RPE 10';
  static String rpe10Week(int week, int sets) => '${weekNumber(week)}: ${_count(sets, 'set', 'sets')}';

  /// Le lundi du bloc suivant. Vrai pour chaque raison : programme, exercice, format, séries, place ou temps changés.
  static String droppedAdjustments({required bool isPartial}) =>
      '${isPartial ? 'Some of your' : 'Your'} extra sets no longer fit your program, so they weren\'t added.';
  static const nothingToAdjust = 'Nothing to adjust: your next block keeps the same program.';
  static String underTargetMissed(List<Muscle> muscles) =>
      '${_muscles(muscles)} stayed under target, but workouts were missed. Fluide doesn\'t add sets for that.';
  static String underTargetNoRoom(List<Muscle> muscles) =>
      '${_muscles(muscles)} stayed under target, but no exercise in your workouts can take more sets.';

  /// « Shoulders and calves », en début de phrase.
  static String _muscles(List<Muscle> muscles) =>
      _join([muscleName(muscles.first), for (final m in muscles.skip(1)) musclePhrase(m)]);
  static String seeAdjustments(int n) => 'See ${_count(n, 'adjustment', 'adjustments')}';

  // Les ajustements proposés
  static const forNextBlock = 'For the next block';
  static String acceptedSetsJoin(DateTime monday) =>
      'Accepted sets join your program on ${todayDate(monday)}. Nothing changes without your OK.';
  static String adjustmentTitle(Muscle m, int sets) => '${muscleName(m)}: ${setsDelta(sets)}';
  static String underTargetIn(List<int> weeks) =>
      'Under target in weeks ${_join([for (final w in weeks) '$w'])}, with every workout done.';

  /// [minutes] : durée de la séance type avant et après ; null si elle ne change pas.
  static String adjustmentLine({
    required String template,
    required String exercise,
    required int from,
    required int to,
    (int, int)? minutes,
  }) =>
      '$template · $exercise, $from to $to sets'
      '${minutes == null ? '' : ' · about ${minutes.$2} min instead of ${minutes.$1}'}';
  static const accept = 'Accept';
  static const decline = 'Decline';
  static const accepted = 'Accepted';
  static const declined = 'Declined';
  static String leftToDecide(int n) => '$n left to decide';
  static const saveChoicesError = 'Your choices couldn\'t be saved. Your program hasn\'t changed, try again.';

  /// Lecteur d'écran : le même bouton sur chaque ajustement.
  static String acceptAdjustment(String adjustment) => 'Accept $adjustment';
  static String declineAdjustment(String adjustment) => 'Decline $adjustment';
  static String changeChoice(String adjustment) => 'Change your choice for $adjustment';

  // ——— Changer de séance (E02-REQ-51)
  static const changeTitle = 'Change workout';
  static String stillProposed(String name) => '$name stays suggested on Today.';

  /// Indication du lecteur d'écran sur un exercice de séance type qu'on peut toucher.
  static const changeExerciseHint = 'Change exercise';

  // ——— Changer un exercice d'une séance type (E01-REQ-13)
  static const changeExerciseTitle = 'Change exercise';
  static String replaceExerciseIntro(String current, Muscle muscle) =>
      'Instead of “$current”. Every ${muscleName(muscle).toLowerCase()} exercise in the catalogue, most common first.';
  static const searchCatalogue = 'Search the whole catalogue';
  static const noCatalogueMatch =
      'No exercise in the catalogue has this name, apart from those marked as painful or missing from your gym.';
  static const noOtherSameMuscle =
      'The catalogue has no other exercise for this muscle, apart from those marked as painful or missing from your '
      'gym. Search covers the whole catalogue.';
  static const replaceConfirmTitle = 'Replace this exercise?';

  /// [loaded] : l'exercice se charge, sa charge de départ est annoncée (E01-REQ-13.7, E08-REQ-02).
  static String replaceConfirmBody(
    String from,
    String to,
    String template,
    String prescription, {
    required bool loaded,
  }) =>
      '“$to” replaces “$from” in $template${prescription.isEmpty ? '' : ', at $prescription'}.'
      '${loaded ? ' It starts from the weight of its last workout done in sets, or from a starting weight to adjust.' : ''}';
  static const confirm = 'Confirm';
  static const replaceExerciseError =
      'The exercise couldn\'t be replaced. Your workout template hasn\'t changed, try again.';
  static const replaceExerciseLoadError = 'This exercise couldn\'t be read. Your workout template hasn\'t changed.';
  static String exerciseDetail(Muscle muscle, Equipment equipment) =>
      '${muscleName(muscle)} · ${equipmentName(equipment)}';
  // ——— Regénérer le programme (E01-REQ-14)
  static const regenerateWeekIntro =
      'Change what you like and Fluide will suggest a new program. '
      'Your current program stays in place until you accept the new one.';
  static const regenerateLoadError = 'Your settings couldn\'t be read. Your program hasn\'t changed.';
  static const regenerateProposedTitle = 'New program';
  static const regenerateProposedIntro =
      'Fluide\'s suggestion, pick another type if you prefer. Your current program stays until you accept this one.';

  // ——— Réglages (E02-REQ-52.3)
  static const settingsTitle = 'Settings';
  static const settingsTraining = 'Training';
  static const settingsEquipmentAndData = 'Equipment and data';
  static const settingsData = 'Data';
  static const myProgram = 'My program';
  static String otherSaved(int n) => '$n other saved';
  static String otherPrograms(int n) => n == 1 ? '1 other saved program' : '$n other saved programs';
  static const myPlaces = 'My places';
  static const myDataValue = 'Back up';
  static const myDataCaption = 'or import a file';

  // ——— Mes lieux (E05)
  static const placesIntro = 'Your workout adapts to what you have on site.';
  static const placesGymNote = 'The gym has all the equipment: your program runs there as is.';
  static const placesLoadError = 'Your places couldn\'t be read.';
  static const placeAllEquipment = 'All equipment';
  static const placeToDescribe = 'Not set up yet';
  static String placeName(PlaceKind kind) => switch (kind) {
    PlaceKind.gym => 'Gym',
    PlaceKind.home => 'Home',
    PlaceKind.street => 'Street',
  };

  // ——— Le lieu du jour (E05-REQ-06, 13)
  static String placeChanges(int n, PlaceKind place) => n == 1
      ? '1 exercise changes at ${placeName(place)}. Start shows why.'
      : '$n exercises change at ${placeName(place)}. Start shows why.';
  static String nothingFeasible(String template, PlaceKind place, {bool hasOthers = true}) =>
      'No exercise in $template can be done at ${placeName(place)}. '
      'Pick another place${hasOthers ? ' or another workout' : ''}.';
  static const chooseAnotherWorkout = 'Choose another workout';
  static String placesUnreadable(String? template) =>
      'Your places couldn\'t be read. ${template ?? 'Your workout'} will start as planned, with all the equipment.';
  static const placeChooseError = 'Your place couldn\'t be saved. Nothing has changed, try again.';
  static String setUpPlaceFirst(PlaceKind place) => 'Set up ${placeName(place)} first';
  static const setUpPlaceBody = 'Tell Fluide what you have there, and your workout will adapt. It takes a minute.';
  static String setUpPlace(PlaceKind place) => 'Set up ${placeName(place)}';
  static String stayAt(PlaceKind place) => 'Stay at ${placeName(place)}';

  // ——— Ce que le lieu change (E05-REQ-18)
  static String templateAt(String template, PlaceKind place) => '$template at ${placeName(place)}';
  static const placeExplained =
      'Fluide adapts today\'s workout to the equipment you have here. Your template doesn\'t change.';

  static String atPlace(PlaceKind place) => 'At ${placeName(place)}';
  static const tagSwapped = 'Swapped';
  static const tagRemoved = 'Removed';
  static const tagLighter = 'Lighter';
  static const tagHeavier = 'Heavier';
  static const tagSlowTempo = 'Slow tempo';
  static String insteadOf(String name) => 'Instead of $name.';

  /// « No barbell at Home ».
  static String noneAt(String missing, PlaceKind place) => 'No $missing at ${placeName(place)}';
  static String noEquipmentForMovement(PlaceKind place) => 'No equipment for this movement at ${placeName(place)}';
  static String noCloseLoad(String load, PlaceKind place) => 'No weight close to $load at ${placeName(place)}';
  static String closestWeight(String planned, PlaceKind place) =>
      'Instead of $planned: the closest weight you have at ${placeName(place)}.';

  // ——— Tempo lent (E05-REQ-19 à 21, maquettes 12.1 et 12.2)
  /// « Planned at 8 kg, and Home stops at 5 kg. Lower the weight for 3 s on every rep to keep it hard. »
  static String slowTempoReason(String planned, String load, PlaceKind place) =>
      'Planned at $planned, and ${placeName(place)} stops at $load. '
      'Lower the weight for 3 s on every rep to keep it hard.';

  /// Sous les changements du lieu ; [planned] : la charge prévue quand un seul exercice est en tempo lent.
  static String slowTempoCounts(String? planned) =>
      'Slow tempo sets count for your week. '
      '${planned == null ? 'Your planned weights stay' : 'Your $planned stays'} your reference for next time.';
  static const tempoDown = '3 s down';
  static const tempoOnEveryRep = 'on every rep';
  static String missingEquipment(Equipment e) => switch (e) {
    Equipment.barbell => 'barbell',
    Equipment.dumbbell => 'dumbbells',
    Equipment.cable => 'cable',
    Equipment.machine => 'machine',
    Equipment.smith => 'Smith machine',
    Equipment.kettlebell => 'kettlebell',
    Equipment.band => 'resistance band',
    Equipment.bodyweight => 'bodyweight exercises',
  };
  static String missingNeed(PlaceNeed n) => switch (n) {
    PlaceNeed.gym => 'gym equipment',
    PlaceNeed.bench => 'bench',
    PlaceNeed.incline => 'adjustable bench',
    PlaceNeed.pullup => 'pull-up bar',
    PlaceNeed.dips => 'dip bars',
    PlaceNeed.rings => 'rings or straps',
    PlaceNeed.seat => 'bench or chair',
  };
  static String sameMovementWith(Equipment e) => switch (e) {
    Equipment.barbell => 'same movement with a barbell.',
    Equipment.dumbbell => 'same movement with dumbbells.',
    Equipment.cable => 'same movement on a cable.',
    Equipment.machine => 'same movement on a machine.',
    Equipment.smith => 'same movement on a Smith machine.',
    Equipment.kettlebell => 'same movement with a kettlebell.',
    Equipment.band => 'same movement with a band.',
    Equipment.bodyweight => 'same movement at bodyweight.',
  };
  static String sameMovementWithout(Equipment e) => switch (e) {
    Equipment.dumbbell => 'Same movement without dumbbells.',
    _ => 'Same movement without a ${missingEquipment(e)}.',
  };
  static String anotherExercise(Muscle? m) => m == null ? 'another exercise.' : 'another ${musclePhrase(m)} exercise.';

  /// « Nothing at Street trains them. », sous le nom du muscle.
  static String nothingTrains(Muscle m, PlaceKind place) =>
      'Nothing at ${placeName(place)} trains ${_isPlural(m) ? 'them' : 'it'}.';
  static String nothingReplaces(PlaceKind place) => 'Nothing at ${placeName(place)} replaces it.';

  /// Les séries retirées qui restent à rattraper cette semaine ; null : aucune (E05-REQ-15.1). [muscle] : le retrait
  /// porte sur tout un muscle.
  static String? setsStayMissing(int sets, int missing, {Muscle? muscle}) {
    if (missing == 0) return null;
    final whose = muscle != null && _isPlural(muscle) ? 'their' : 'its';
    final which = missing == sets
        ? '${whose == 'their' ? 'Their' : 'Its'} ${setCount(sets)}'
        : '$missing of $whose ${setCount(sets)}';
    return '$which ${missing == 1 ? 'stays' : 'stay'} in your missing sets this week.';
  }

  static bool _isPlural(Muscle m) => switch (m) {
    Muscle.chest || Muscle.back || Muscle.warmup || Muscle.mobility => false,
    _ => true,
  };

  // ——— Écran d'un lieu
  static const placeEquipment = 'Equipment';
  static const placeEquipmentCaption = 'What you have on site: your workout only suggests these.';
  static const placeDumbbells = 'Your dumbbells, in pairs';
  static const placeDumbbellsCaption = 'The weights you have, in kg per dumbbell.';
  static const placeKettlebells = 'Your kettlebells';
  static const placeKettlebellsCaption = 'The weights you have, in kg.';
  static const allLoads = 'All';
  static const barbellMax = 'Barbell loaded up to';
  static const noLimit = 'No limit';
  static const placeAround = 'Around you';
  static const placeAroundCaption =
      'A bench press needs a bench, a pull-up needs a bar: without them, the exercise isn\'t suggested.';
  static const placeReadError = 'This place couldn\'t be read.';
  static const placeWriteError = 'The place couldn\'t be saved. Try again.';
  static String placeProblem(PlaceProblem p) => switch (p) {
    PlaceProblem.noEquipment => 'Keep at least one type of equipment',
    PlaceProblem.noDumbbellLoad => 'Select at least one dumbbell weight',
    PlaceProblem.noKettlebellLoad => 'Select at least one kettlebell weight',
  };
  static String familyName(EquipmentFamily f) => switch (f) {
    EquipmentFamily.machines => 'Machines and cables',
    EquipmentFamily.barbell => 'Barbells',
    EquipmentFamily.dumbbell => 'Dumbbells',
    EquipmentFamily.kettlebell => 'Kettlebells',
    EquipmentFamily.band => 'Resistance bands',
    EquipmentFamily.bodyweight => 'Bodyweight',
  };
  static String extraName(PlaceExtra x) => switch (x) {
    PlaceExtra.bench => 'Flat bench',
    PlaceExtra.incline => 'Adjustable bench',
    PlaceExtra.pullup => 'Pull-up bar',
    PlaceExtra.dips => 'Dip bars',
    PlaceExtra.rings => 'Rings or straps',
    PlaceExtra.chair => 'Sturdy chair',
  };

  // ——— Résumé d'un lieu : « 5 and 10 kg dumbbells, bodyweight, flat bench »
  static String pairOfDumbbells(String kg) => '2 × $kg kg dumbbells';
  static String dumbbellLoads(String loads) => '$loads kg dumbbells';
  static String oneKettlebell(String kg) => '$kg kg kettlebell';
  static String kettlebellLoads(String loads) => '$loads kg kettlebells';
  static String barbellUpTo(String kg) => 'Barbell up to $kg kg';
  static String loadRange(String from, String to) => '$from to $to';
  static String loadList(List<String> loads) => _join(loads);

  // ——— Bienvenue (E01-REQ-01.1, 01.4)
  static const welcomeTitle = 'Welcome to Fluide';
  static const welcomeBody =
      'Fluide builds your program from your week, your goal and your muscles. '
      'Everything works offline.';
  static const createProgram = 'Create my program';
  static const welcomeImportHint =
      'Have a Fluide backup, or used the PWA? Bring your data back instead of starting from scratch.';

  // ——— Onboarding : Ta semaine (E01-REQ-01.2, 01.3)
  static const continueButton = 'Continue';
  static const weekTitle = 'Your week';
  static const weekIntro = 'How many strength workouts can you do per week, and how long is each one?';
  static const sessionsPerWeekLabel = 'Workouts per week';
  static const minutesPerSessionLabel = 'Time per workout';
  static const minutesPerSessionHint = 'Warm-up included';
  static String sessionsValue(int n) => _count(n, 'workout', 'workouts');
  static String minutesValue(int m) => '$m min';
  static const fewerSessions = 'One workout fewer';
  static const moreSessions = 'One workout more';
  static const lessTime = 'Less time';
  static const moreTime = 'More time';

  // ——— Onboarding : objectif global (E01-REQ-02.1)
  static const globalGoalTitle = 'Your goal';
  static const globalGoalIntro = 'It sets where each muscle\'s set target sits in its range.';
  static String globalGoalName(GlobalGoal g) => switch (g) {
    GlobalGoal.weightLoss => 'Weight loss',
    GlobalGoal.muscleGain => 'Muscle gain',
  };
  static String globalGoalDescription(GlobalGoal g) => switch (g) {
    GlobalGoal.weightLoss => 'Targets in the middle of the range: 6, 13 or 19 sets per week.',
    GlobalGoal.muscleGain => 'Targets at the top of the range: 8, 16 or 22 sets per week.',
  };

  // ——— Onboarding : physique visé (E01-REQ-03.1)
  static const physiqueTitle = 'Your target physique';
  static const physiqueIntro = 'The build you are aiming for. It will guide how your weights progress.';
  static String physiqueName(PhysiqueTarget p) => switch (p) {
    PhysiqueTarget.sprinter => 'Sprinter',
    PhysiqueTarget.gymnast => 'Gymnast',
    PhysiqueTarget.swimmer => 'Swimmer',
    PhysiqueTarget.climber => 'Climber',
    PhysiqueTarget.boxer => 'Boxer',
    PhysiqueTarget.classicBodybuilder => 'Classic bodybuilder',
    PhysiqueTarget.rugbyPlayer => 'Rugby player',
    PhysiqueTarget.weightlifter => 'Weightlifter',
  };
  static const saveProfile = 'Save';
  static const profileAfterImport =
      'Your data is back. Only your goal and target physique are left to set: '
      'your program doesn\'t change.';
  static const profileSaveError = 'Your profile couldn\'t be saved. Nothing has changed, try again.';

  // ——— Onboarding : points forts et faibles (E01-REQ-04)
  static const pointsTitle = 'Your strong and weak points';
  static const pointsIntro =
      'A strong point grows fast: it stays on Maintain. A weak point lags behind: it moves to Weak point. '
      'The other muscles progress.';
  static const strongPoints = 'Strong points';
  static const weakPoints = 'Weak points';
  static const pointTakenHint = 'A muscle can\'t be both a strong point and a weak point.';

  // ——— Onboarding : objectif par muscle (E01-REQ-05)
  static const muscleGoalsTitle = 'Goal per muscle';
  static const muscleGoalsIntro = 'It sets the reps and rest of each exercise. Hypertrophy by default.';
  static String muscleGoalSheetTitle(Muscle m) => 'Goal · ${muscleName(m)}';
  static const seeProgram = 'See my program';
  static String trainingGoalName(TrainingGoal g) => switch (g) {
    TrainingGoal.strength => 'Strength',
    TrainingGoal.hypertrophy => 'Hypertrophy',
    TrainingGoal.endurance => 'Endurance',
  };
  static String trainingGoalDescription(TrainingGoal g) => switch (g) {
    TrainingGoal.strength => 'Heavy weights, 4 to 8 reps, 2 min 30 to 3 min of rest.',
    TrainingGoal.hypertrophy => '6 to 15 reps depending on the exercise, 1 min 15 to 2 min 30 of rest.',
    TrainingGoal.endurance => 'Long sets, 15 to 20 reps, 45 s of rest.',
  };
  static String muscleSetting(MuscleStatus status, int target, TrainingGoal goal) =>
      '${statusName(status)} · ${_count(target, 'set', 'sets')} per week · ${trainingGoalName(goal)}';

  // ——— Onboarding : programme proposé (E01-REQ-08 à 12)
  static const proposedTitle = 'Your program';
  static const proposedIntro =
      'Fluide\'s suggestion, pick another type if you prefer. Nothing is saved until you accept.';
  static const programTypeTitle = 'Program type';
  static const recommendedSplit = 'Fluide\'s pick for your week.';
  static String otherThanRecommended(SplitKind recommended) =>
      'Your choice. Fluide recommends ${programName(recommended)} for your week.';
  static const formatsTitle = 'Formats';
  static String formatStyleName(FormatStyle f) => switch (f) {
    FormatStyle.sets => 'Sets only',
    FormatStyle.supersets => 'Supersets',
    FormatStyle.mix => 'Fluide mix',
  };

  /// Pourquoi Fluide recommande ces formats (E08-REQ-05.11).
  static String recommendedFormats(FormatStyle f) => switch (f) {
    FormatStyle.sets => 'Fluide\'s pick: your workouts fit your time, one exercise at a time.',
    FormatStyle.supersets => 'Fluide\'s pick: same sets, shorter workouts.',
    FormatStyle.mix => 'Fluide\'s pick: each muscle in the format of its goal, same sets.',
  };
  static String otherThanRecommendedFormats(FormatStyle recommended) =>
      'Your choice. Fluide recommends ${formatStyleName(recommended)} for your goals.';
  static String proposedWeek(int sessions, int minutes) =>
      '${_count(sessions, 'workout', 'workouts')} of $minutes min at most';
  static String estimatedMinutes(int minutes) => 'about $minutes min';
  static String loweredWarning(List<Muscle> muscles) =>
      'Short on time: ${_list(muscles)} ${muscles.length > 1 ? 'drop' : 'drops'} towards the bottom of '
      '${muscles.length > 1 ? 'their' : 'its'} range.';

  /// [withDiscarded] : ceux de ces muscles qui ont aussi des exercices écartés (E01-REQ-14.17).
  static String belowRangeWarning(List<Muscle> muscles, {List<Muscle> withDiscarded = const []}) =>
      'Below ${muscles.length > 1 ? 'their' : 'its'} range: ${_list(muscles)}. Your week is too short '
      'for ${muscles.length > 1 ? 'them' : 'it'}. '
      '${withDiscarded.isEmpty ? '' : 'Another cause, exercises marked as painful or missing from your gym: ${_list(withDiscarded)}. '}'
      'You can accept anyway, or make your week longer.';

  /// Ce que la regénération retire du programme en cours (E01-REQ-14.15).
  static String retiredFormatsWarning(List<RetiredFormat> formats) =>
      'Your new program doesn\'t have all your current formats. '
      'Removed from the current one: ${_join([for (final f in formats) _retiredFormat(f)])}.';
  static String _retiredFormat(RetiredFormat f) => switch (f) {
    RetiredFormat.superset => 'superset',
    RetiredFormat.emom => formatName(ExerciseFormat.emom),
    RetiredFormat.tabata => formatName(ExerciseFormat.tabata),
    RetiredFormat.amrap => formatName(ExerciseFormat.amrap),
    RetiredFormat.circuit => 'circuit',
  };

  /// Titre du bloc replié des alertes, sous le programme (E02-REQ-82).
  static String programAlerts(int count) => '${_count(count, 'alert', 'alerts')} on this program';
  static const plannedVolumeTitle = 'Sets per week';
  static String plannedVolume(int planned, int target) => '$planned / $target';
  static const validateProgram = 'Accept this program';
  static const refuseProgram = 'Decline';
  static const adoptError = 'The program couldn\'t be saved. Nothing has changed, try again.';
  static String sessionName(SessionKind kind, String? letter) {
    final name = switch (kind) {
      SessionKind.fullBody => 'Full body',
      SessionKind.upper => 'Upper',
      SessionKind.lower || SessionKind.legs => 'Legs',
      SessionKind.push => 'Push',
      SessionKind.pull => 'Pull',
      SessionKind.chestAbs => 'Chest and abs',
      SessionKind.back => 'Back',
      SessionKind.shoulders => 'Shoulders',
      SessionKind.arms => 'Arms',
    };
    return letter == null ? name : '$name $letter';
  }

  static String programName(SplitKind split) => switch (split) {
    SplitKind.fullBody => 'Full body',
    SplitKind.pushPullLegs => 'Push / Pull / Legs',
    SplitKind.upperLower => 'Upper / Legs',
    SplitKind.upperLowerPushPullLegs => 'Upper / Legs + Push / Pull / Legs',
    SplitKind.musclePerSession => 'One muscle per workout',
    SplitKind.pushPullLegsTwice => 'Push / Pull / Legs × 2',
  };

  // ——— Muscles et statuts
  static String statusName(MuscleStatus s) => switch (s) {
    MuscleStatus.maintain => 'Maintain',
    MuscleStatus.progress => 'Progress',
    MuscleStatus.weakPoint => 'Weak point',
  };

  static String _list(List<Muscle> muscles) => _join([for (final m in muscles) muscleName(m)]);

  /// « a, b and c ».
  static String _join(List<String> names) {
    if (names.length < 2) return names.join();
    return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  }

  // ——— Mes données : export et import (E01-REQ-20, INV-6)
  static const myData = 'My data';
  static const exportData = 'Export my data';
  static const exportBody = 'All your data in a single file, to save or send wherever you want.';

  /// Où vont les données hors export, selon le téléphone (E01-REQ-25.4).
  static const storageOnIphone = 'Your phone\'s iCloud backup, if it is on, also keeps your data.';
  static const storageOnAndroid = 'Unless you export it, your data stays only on this phone.';
  static const exporting = 'Preparing the file…';
  static const exportError = 'The export couldn\'t be completed. Nothing was sent.';
  static const importFile = 'Import a file';
  static const importDuringWorkout =
      'A workout is in progress. Finish or discard it before importing a file: the import would replace everything, '
      'this workout included. You can still export.';
  static const importFileBody = 'A Fluide backup or the PWA export. Nothing is replaced until you confirm.';

  // ——— Import : aperçu
  static const importTitle = 'Import my data';
  static const importIntro =
      'Choose a Fluide backup, or the file exported from the PWA (Réglages › Exporter mes données). '
      'Nothing is replaced until you confirm.';
  static const chooseFile = 'Choose the file';
  static const chooseAnotherFile = 'Choose another file';
  static const reading = 'Reading the file…';
  static const previewTitle = 'What will be imported';
  static const issuesTitle = 'What won\'t be imported';
  static const noIssues = 'Everything is imported.';
  static const importButton = 'Import';
  static const importing = 'Importing…';

  static String countPrograms(int n) => _count(n, 'program', 'programs');
  static String countTemplates(int n) => _count(n, 'workout template', 'workout templates');
  static String countTemplateItems(int n) => _count(n, 'exercise in the program', 'exercises in the program');
  static String countSessions(int n) => _count(n, 'past workout', 'past workouts');
  static String countSets(int n) => _count(n, 'set', 'sets');
  static String countMuscles(int n) =>
      n == 1 ? '1 muscle with its status, target and goal' : '$n muscles with their status, target and goal';
  static String countPlaces(int n) => _count(n, 'place', 'places');
  static String countExerciseSettings(int n) => _count(
    n,
    'customized exercise (favorite, preference, pulley, weight stack)',
    'customized exercises (favorites, preferences, pulleys, weight stacks)',
  );
  static String countCircuits(int n) => _count(n, 'circuit', 'circuits');
  static String week(int sessions, int minutes) =>
      'Your week: ${_count(sessions, 'workout', 'workouts')} of $minutes min';

  // ——— Import : compléter une base déjà importée (E06-REQ-73, parcours 23)
  static String pwaFileSummary(int sessions, DateTime? first, DateTime? last) =>
      'PWA export · ${_count(sessions, 'workout', 'workouts')}'
      '${first == null || last == null ? '' : ', ${shortDate(first)} – ${shortDate(last)}'}';
  static String alreadyHasWorkouts(int found, int total) => found == total
      ? 'Fluide already has ${total == 1 ? 'this workout' : 'these $total workouts'}. '
            'It can add what the first import left out.'
      : 'Fluide already has $found of these $total workouts. It can add what the first import left out.';
  static const noneInFluideTitle = 'None of these workouts are in Fluide';
  static const noneInFluideBody =
      'This file may come from another phone or another person. There is nothing to complete.';
  static const whatShouldFluideDo = 'What should Fluide do?';
  static const completeOption = 'Complete what\'s missing';
  static const completeOptionBody = 'Adds what the first import left out. No workout is added or removed.';
  static const recommended = 'Recommended';
  static const unavailable = 'Unavailable';
  static const completeUnavailableBody = 'Not possible: Fluide only completes workouts it already has.';
  static const replaceOption = 'Replace everything';
  static const replaceOptionBody =
      'Erases Fluide\'s data and imports the file again. Workouts logged since then are lost.';
  static const replaceOptionBodyOther =
      'Erases Fluide\'s data and imports this file instead. Your workouts logged in Fluide are lost.';
  static const replaceConfirmNote = 'Fluide will ask you to confirm before erasing anything.';
  static const whatWillBeAdded = 'What will be added';
  static const whatWasAdded = 'What was added';
  static String deloadWeekAdded(DateTime monday) => 'Deload · week of ${shortDate(monday)}';
  static const deloadWeekAddedBody = 'Marked as a deload week, lighter on purpose';
  static String pastBlockAdded(DateTime start, DateTime end) => 'Past block · ${shortDate(start)} – ${shortDate(end)}';
  static String pastBlockAddedBody(int weeks) => '${_count(weeks, 'training week', 'training weeks')}, then the deload';
  static String weekOutsideBlock(DateTime monday) => 'Week of ${shortDate(monday)} · no block';
  static const weekOutsideBlockBody = 'Between two blocks. It still counts in your streak.';
  static String weeksRemeasured(int n) => '${_count(n, 'past week', 'past weeks')} re-measured';
  static const weeksRemeasuredBody = 'With the targets of that time, halved in deload';
  static const focusNoneInFile = 'Focus lifts · none in the file';
  static const focusNoneInFileBody = 'The PWA had none chosen. Yours in Fluide stay as they are.';
  static String focusInFile(int n) => 'Focus lifts · $n in the file';
  static String focusKeptBody(int kept) => 'You had already chosen $kept in Fluide: yours are kept.';
  static const focusAddedBody = 'Chosen in the same order as in the PWA.';
  static const whatStays = 'What stays as it is';
  static String staysWorkouts(int n) => n == 1 ? 'Your workout and its sets' : 'Your $n workouts and their sets';
  static const staysLoggedSince = 'Workouts logged in Fluide since then';
  static String staysCurrentBlock(DateTime start) => 'Your current block, from ${shortDate(start)}';
  static const staysProgram = 'Your program and workout templates';
  static const cantBeAdded = 'What can\'t be added';
  static const cantBeAddedNote = 'Fluide shows these before you confirm. Nothing else changes.';
  static String workoutNotInFluide(DateTime at) =>
      '${shortDate(at)}: this workout is no longer in Fluide, so it stays out.';
  static const completeButton = 'Complete my data';
  static const replaceEverythingButton = 'Replace everything…';
  static const replaceInsteadButton = 'Replace everything instead…';
  static const completing = 'Completing…';
  static const alreadyCompleteTitle = 'Already complete';
  static String alreadyCompleteBody(int sessions, List<DateTime> deloads, List<DateTime> blocks) {
    final parts = [
      'the ${_count(sessions, 'workout', 'workouts')}',
      for (final d in deloads) 'the deload of ${shortDate(d)}',
      for (final b in blocks) 'the block of ${shortDate(b)}',
    ];
    return 'Fluide already has everything this file can add: ${_join(parts)}. Importing it again changes nothing.';
  }

  // ——— Import : bilan du mode compléter
  static const dataCompletedTitle = 'Data completed';
  static String completedFrom(String? file) =>
      '${file == null ? 'From the file' : 'From $file'}. No workout was added or removed.';
  static const workoutsInFile = 'Workouts in the file';
  static String foundOf(int total) => 'of $total found';
  static String notFound(List<DateTime> missing) => missing.isEmpty
      ? '0 not found'
      : '${missing.length} not found · ${_join([for (final at in missing) shortDate(at)])}. '
            '${missing.length == 1 ? 'It is no longer in Fluide, so it stays out.' : 'They are no longer in Fluide, so they stay out.'}';
  static const seeProgress = 'See Progress';

  // ——— Import : erreurs
  static const unreadableFileTitle = 'Unreadable file';
  static const unreadableFileBody =
      'The file is cut off or damaged. Export it again, then retry. Your data hasn\'t changed.';
  static const notFluideFileTitle = 'File not recognized';
  static const notFluideFileBody = 'Neither a Fluide backup nor a PWA export. Your data hasn\'t changed.';
  static const newerBackupTitle = 'Backup too recent';
  static const newerBackupBody =
      'This backup comes from a newer version: update the app, then retry. Your data hasn\'t changed.';
  static const pickerError = 'The file couldn\'t be opened. Your data hasn\'t changed.';
  static const writeError = 'The import couldn\'t be completed. Your previous data is kept.';

  // ——— Import : confirmation (INV-1)
  static const replaceTitle = 'Replace my data?';
  static const replaceBody =
      'Fluide already contains data. The import replaces all of it with the data in the file. '
      'Cancel changes nothing.';
  static const replace = 'Replace';
  static const cancel = 'Cancel';

  // ——— Import : résultat
  static const resultTitle = 'Import complete';
  static const resultBody = 'Your workout templates, with the reference weight of each exercise:';
  static const resultNoProgram = 'The file contained no workout template.';
  static const done = 'Done';

  // ——— Séances types
  static const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const emptyTemplate = 'No exercises';
  static const noLoad = 'no weight';
  static const kg = 'kg';
  static const lbs = 'lbs';
  static const bodyweight = 'bodyweight';
  static const superset = 'Superset';
  static String pulley(String ratio) => '$ratio pulley';
  static String reps(String count) => count == '1' ? '1 rep' : '$count reps';
  static String repsUnit(int n) => n == 1 ? 'rep' : 'reps';
  static String rounds(int n) => _count(n, 'round', 'rounds');
  static String every(String interval) => 'every $interval';
  static String seconds(int s) => '$s s';
  static String minutes(int m) => '$m min';
  static String minutesSeconds(int m, String s) => '$m min $s';
  static String formatName(ExerciseFormat f) => switch (f) {
    ExerciseFormat.series => 'Sets',
    ExerciseFormat.emom => 'EMOM',
    ExerciseFormat.tabata => 'Tabata',
    ExerciseFormat.amrap => 'AMRAP',
  };

  // ——— Lancer une séance (E02)
  static const launch = 'Start';
  static String launchTemplate(String name) => 'Start $name';
  static const launchError = 'The workout couldn\'t be started. Nothing was created, try again.';
  static const launchEmptyTemplate = 'This workout template has no exercises.';

  // ——— Séance adaptée à la semaine (E04, story 2)
  static const suggested = 'Suggested';
  static const asPlanned = 'As planned';
  static const planError = 'The workout couldn\'t be adapted. Nothing was created. Try again, or start it as planned.';
  static const planChanged = 'Your week changed, so this workout did too. Check it, then start.';
  static String catchUpTitle(String name) => '$name, to catch up';
  static String lastOfWeekTitle(String name) => '$name, last of the week';
  static String asPlannedTitle(String name) => '$name, as planned';
  static const catchUpSection = 'To catch up';

  /// Séries en plus ou en moins : « +2 sets », « −1 set ».
  static String setsDelta(int n) => '${n < 0 ? '−' : '+'}${_count(n.abs(), 'set', 'sets')}';
  static const newExercise = 'New';
  static String setsPlanned(int n) => '${_count(n, 'set', 'sets')} planned';
  static String setsMissing(Muscle m, int n) => '${muscleName(m)}: ${_count(n, 'set', 'sets')} missing this week.';
  static String fromTemplate(String template) => 'From your $template workout.';

  /// Pourquoi un exercice perd des séries (maquette 8.4).
  static String setsRemoved(Muscle m, int n, int minutes) =>
      'Your week no longer needs ${n == 1 ? 'this' : 'these $n'} ${_muscleOfSets(m)} ${n == 1 ? 'set' : 'sets'}. '
      'Removed to fit your $minutes min.';
  static String unchangedExercises(int n) => n == 1 ? '1 exercise doesn\'t change.' : '$n exercises don\'t change.';
  static String withinTime(int minutes) => 'Within your $minutes min.';

  // ——— Format proposé au lancement (E07, story 4)
  static String formatTitle(String name, TrainingFormat f, {required bool forTime}) => switch (f) {
    TrainingFormat.superset when forTime => '$name in supersets',
    TrainingFormat.superset => '$name with a superset',
    TrainingFormat.emom => '$name with an EMOM',
    TrainingFormat.tabata => '$name with a Tabata',
    TrainingFormat.amrap => '$name with an AMRAP',
  };
  static String fitInTime(int minutes) => 'To fit in $minutes min';
  static const changeOfPace = 'Change of pace';
  static String supersetsSave(int planned, int allowed, int saved) =>
      'Planned at $planned min, and your week allows $allowed. Supersets save $saved min, with the same sets.';
  static String formatDue(TrainingFormat f, List<Muscle> muscles) =>
      'No ${trainingFormatName(f)} for 2 weeks: a change of pace for your '
      '${_join([for (final m in muscles) musclePhrase(m)])}, with the same sets.';
  static String trainingFormatName(TrainingFormat f) => switch (f) {
    TrainingFormat.superset => 'superset',
    TrainingFormat.emom => 'EMOM',
    TrainingFormat.tabata => 'Tabata',
    TrainingFormat.amrap => 'AMRAP',
  };
  static String _thisFormat(TrainingFormat f, bool plural) =>
      plural ? 'these ${trainingFormatName(f)}s' : 'this ${trainingFormatName(f)}';

  /// La case qui garde le format dans la séance type (maquettes 11.1, 11.4) : « Keep these supersets in Upper ».
  static String keepFormat(TrainingFormat f, String name, {required bool plural}) =>
      'Keep ${_thisFormat(f, plural)} in $name';
  static String formatKept(TrainingFormat f, String name, {required bool plural}) =>
      '$name will open with ${_thisFormat(f, plural)} from now on. You can change it in your program.';
  static String supersetTitle(int n, int count) => count > 1 ? 'Superset $n' : 'Superset';
  static String roundsAndRest(int n, String rest) => '${rounds(n)} · rest $rest';
  static String tabataRhythm(int work, int off) => '$work s on, $off s off';
  static String roundsCountAs(int rounds, int sets, Muscle m) =>
      '${_count(rounds, 'round', 'rounds')} count as ${_count(sets, 'set', 'sets')} for your ${musclePhrase(m)}.';
  static const amrapCounts = 'Each round counts as 1 set for each exercise.';

  // ——— Format de la maison (E07, story 5 ; maquettes 11.7, 11.10)
  static const homeFormatSection = 'For rhythm at home';

  /// La tuile de la maison : « At home: a Tabata of push-ups and rows, 20 s on, 10 s off, with the same sets. »
  static String homeTabata(List<String> names, int work, int off) =>
      'At home: a Tabata of ${_join(names)}, ${tabataRhythm(work, off)}, with the same sets.';
  static String homeAmrap(List<String> names) => 'At home: an AMRAP of ${_join(names)}, with the same sets.';
  static String homeAmrapAndTabata(List<Muscle> amrap, List<Muscle> tabata) =>
      'At home: an AMRAP for your ${_join([for (final m in amrap) musclePhrase(m)])}, a Tabata for your '
      '${_join([for (final m in tabata) musclePhrase(m)])} in endurance, with the same sets.';

  // ——— Format du street (E07, story 6 ; maquettes 11.11 à 11.14)
  static const streetFormatSection = 'Calisthenics at the street';

  /// La tuile du street : « At the street: an EMOM of pull-up, a superset of bar dip and pike push-up, an AMRAP of
  /// bodyweight squat and lunge, with the same sets. » ; [parts] dans l'ordre des cartes.
  static String streetNote(List<String> parts) => 'At the street: ${parts.join(', ')}, with the same sets.';
  static String streetEmomPart(List<String> names) => 'an EMOM of ${_join(names)}';
  static String streetSupersetPart(String first, String second) => 'a superset of $first and $second';
  static String streetAmrapPart(List<String> names) => 'an AMRAP of ${_join(names)}';

  /// La carte de l'EMOM du street : « 2 reps a minute ».
  static String repsAMinute(int n) => '${_count(n, 'rep', 'reps')} a minute';

  /// « Instead of 5 × 5–8, catch-up sets included. »
  static String insteadOfWithCatchUp(String prescription) => 'Instead of $prescription, catch-up sets included.';

  /// Pourquoi deux exercices se lient au street (E07-REQ-38.4, 38.5) ; [sets] : leurs séries, si elles sont égales.
  static String pullThenPush(int? sets) =>
      'A pull, then a push. ${sets == null ? 'Each keeps its sets.' : 'Each keeps its ${_count(sets, 'set', 'sets')}.'}';
  static const twoPushes = 'No pull exercise to pair with today: two pushes, one after the other. Same sets.';
  static const twoPulls = 'No push exercise to pair with today: two pulls, one after the other. Same sets.';
  static const twoMuscles = 'Two muscles, one after the other. Same sets.';

  /// Une ligne de la semaine ou du lieu menée dans un format du street (maquette 11.14) : « Done in the EMOM below. »
  static String doneInFormatBelow(TrainingFormat f) => 'Done in the ${trainingFormatName(f)} below.';

  /// Le pied de la liste au street (maquette 11.13).
  static String priorityMovements(List<String> names) =>
      names.length == 1 ? '${names.single} is your priority movement.' : '${_join(names)} are your priority movements.';
  static String noPartnerLeft(List<String> names) => names.length == 1
      ? '${names.single} has no exercise left to pair with.'
      : '${_join(names)} have no exercise left to pair with.';

  /// La carte du Tabata de la maison : « 24 rounds · 3 blocks ».
  static String roundsInBlocks(int rounds, int blocks) => '${En.rounds(rounds)} · ${_count(blocks, 'block', 'blocks')}';

  /// La carte de l'AMRAP de la maison : « 8 min · aim for 3 rounds ».
  static String amrapAim(int minutes, int rounds) => '${En.minutes(minutes)} · aim for ${En.rounds(rounds)}';
  static String insteadOfEach(String prescription) => 'Instead of $prescription each.';
  static String insteadOfAll(List<String> prescriptions) => 'Instead of ${_join(prescriptions)}.';
  static String burpeesInstead(String name) => 'Burpees instead of $name, for your quads.';

  /// Pourquoi le Tabata de la maison s'enchaîne ainsi : alterné à plusieurs, en blocs de [blockRounds].
  static String tabataBlocksRhythm({
    required bool alternates,
    required int work,
    required int off,
    required int blockRounds,
  }) => alternates
      ? 'Rounds alternate, with 1:00 of rest every $blockRounds.'
      : '${tabataRhythm(work, off)}, with 1:00 of rest after $blockRounds rounds.';

  /// « 12 rounds count as 3 sets for your chest, and 3 for your back. »
  static String roundsCountAsEach(List<(int rounds, int sets, Muscle muscle)> counts) {
    final first = counts.first;
    final parts = [
      '${_count(first.$1, 'round', 'rounds')} count as ${_count(first.$2, 'set', 'sets')} for your '
          '${musclePhrase(first.$3)}',
      for (final c in counts.skip(1))
        c.$1 == first.$1
            ? 'and ${c.$2} for your ${musclePhrase(c.$3)}'
            : 'and ${_count(c.$1, 'round', 'rounds')} count as ${_count(c.$2, 'set', 'sets')} for your '
                  '${musclePhrase(c.$3)}',
    ];
    return '${parts.join(', ')}.';
  }

  /// « As planned » quand la séance dépasse le temps de la semaine (maquette 11.3).
  static String overTime(int planned, int allowed) =>
      'About $planned min: ${planned - allowed} min over the $allowed min of your week.';

  /// Lu par le lecteur d'écran sur un chiffre qui change : « 19 sets instead of 15 ».
  static String factChange(int before, int after, String unit) => '$after $unit instead of $before';

  // ——— Semaine incomplète (E04, story 3)
  static const weekIncompleteTitle = 'Your week won\'t be complete';
  static String weekIncompleteBody(int done, int planned, int aim) =>
      '${_count(done, 'workout', 'workouts')} done out of $planned. With the days left, Fluide aims for $aim% of your '
      'sets. Your workouts won\'t get longer.';
  static const gotIt = 'Got it';

  /// Le visé d'E04, dit autrement que le fait (E06-REQ-39.4).
  static String aimsFor(int aim) => 'Fluide aims for $aim% this week';

  /// Le fait de la semaine, le même que Progress (E06-REQ-39.3, 39.4).
  static String setsDone(int done, int target) => '$done of $target sets done';

  /// Lu par le lecteur d'écran sur la jauge de la semaine.
  static String weekGaugeLabel(int aim, ({int done, int target})? goal) =>
      'Fluide aims for $aim% of your sets this week${goal == null ? '' : ', ${setsDone(goal.done, goal.target)}'}.';

  // ——— Séance : série à faire
  static String exerciseOf(String workout, int n, int total) => '$workout · exercise $n / $total';
  static String exercisesOf(String workout, int first, int last, int total) => first + 1 == last
      ? '$workout · superset · ex. $first and $last / $total'
      : '$workout · triset · ex. $first to $last / $total';
  static String roundRested(String workout, bool isTriset, int round, int rounds) =>
      '$workout · ${isTriset ? 'triset' : 'superset'} · round $round / $rounds done';
  static String exercisesDone(String workout, int done, int total) => '$workout · $done / $total exercises';

  /// Lu par le lecteur d'écran à la place des segments d'avancement.
  static String progress(int done, int total) => '$done of ${_count(total, 'exercise', 'exercises')} done';
  static String setOf(int n, int total) => 'Set $n / $total';

  /// Le rang de l'exercice dans l'en-tête de la série : « Exercise 2 / 5 », « Exercises 1–2 / 5 » pour un superset.
  static String exerciseRank(int n, int total) => 'Exercise $n / $total';
  static String exercisesRank(int first, int last, int total) => 'Exercises $first–$last / $total';

  /// « Exercise 2 / 5 · Set 1 / 3 · 6–10 reps ».
  static String rankLine(List<String> parts) => parts.join(' · ');

  /// Le bouton « ⋯ » de la série : favori et Remplacer (E02-REQ-45.2).
  static const moreActions = 'More actions';
  static const showTheMove = 'Show the move';
  static const hideTheMove = 'Hide the move';
  static String restAfterSet(String clock) => 'rest $clock';
  static String restAfterRound(String clock) => 'rest $clock after the round';
  static const movement = 'Movement';
  static const movements = 'Movements';
  static const showMovement = 'See the movement';
  static const showMovements = 'See the movements';
  static const startPosition = 'Start position';
  static const finishPosition = 'Finish position';

  /// Rappel de la série d'avant : « Set 1: 62.5 kg × 10. », puis ce qu'il faut viser.
  static String previousSet(int n, String set) => 'Set $n: $set.';
  static String aimFor(int n, {required bool again}) => 'Aim for ${reps('$n')}${again ? ' again' : ''}.';
  static const load = 'Weight';
  static const repsLabel = 'Reps';
  static const addedWeight = 'Added weight';
  static const addedWeightHint = 'in $kg, if you add any';
  static const rpeLabel = 'Effort';
  static const optional = 'optional';

  /// « 8: 2 reps left in the tank ».
  static String effortLeft(double rpe) =>
      '${_rpe(rpe)}: ${rpe >= 10 ? 'nothing left' : reps(_rpe(10 - rpe))}${rpe >= 10 ? '' : ' left in the tank'}';

  /// L'indication courte sous « Effort », sur une ligne : « optional », « 2 reps left », « nothing left ».
  static String effortHint(double? rpe) => rpe == null
      ? optional
      : rpe >= 10
      ? 'nothing left'
      : '${reps(_rpe(10 - rpe))} left';
  static String rpeChip(int rpe) => 'RPE $rpe';

  /// Le choix rapide des charges proches, au tap sur la charge (E02-REQ-70.1) : « Pick a weight · kg ».
  static String pickWeight(String unit) => 'Pick a weight · $unit';
  static const nearbyWeightsHint = 'Tap for nearby weights';
  static const lighter = 'Lighter';
  static const heavier = 'Heavier';
  static const fewerReps = 'One rep fewer';
  static const moreReps = 'One rep more';
  static const setDone = 'Set done';
  static const previousExercise = 'Previous exercise';
  static const nextExercise = 'Next exercise';

  /// La pastille entre ‹ et › : « 2 / 5 », lue « Exercise 2 of 5 ».
  static String exercisePosition(int n, int total) => '$n / $total';
  static String exercisePositionLabel(int n, int total) => 'Exercise $n of $total';
  static const doneSetsTitle = 'Logged sets';
  static const tapToCorrect = 'Tap a set to correct it.';
  static const noteError = 'The set couldn\'t be logged. It is still here, try again.';
  static const saveError = 'The change couldn\'t be saved. Try again.';
  static const formatComingTitle = 'Format coming soon';
  static const formatComingBody =
      'Circuits done in sets are coming in a future version. '
      'Do this one on your own for now, then move on.';
  static const next = 'Next';
  static const stop = 'Stop';
  static String setLine(String load, int reps, double? rpe) =>
      rpe == null ? '$load × $reps' : '$load × $reps · ${rpeOf(rpe)}';
  static String rpeOf(double rpe) => 'RPE ${_rpe(rpe)}';

  // ——— Séance : remplacer un exercice et favori (story 2.2)
  static const replaceExercise = 'Replace';
  static const replaceExerciseTitle = 'Replace exercise';
  static String replaceSubtitle(String name) => 'Instead of $name. You\'ll say why next.';
  static const sameMovementTitle = 'Other equipment';
  static String otherExercisesFor(Muscle? muscle) =>
      muscle == null ? 'Other exercises' : 'More for ${musclePhrase(muscle)}';
  static const nothingElseTitle = 'Nothing else here';
  static String nothingElseBody(Muscle? muscle) =>
      'No other exercise${muscle == null ? '' : ' for ${musclePhrase(muscle)}'}, apart from those marked as painful. '
      'Wait for the machine to free up.';
  static const waitForMachine = 'Wait for the machine';
  static const favorite = 'favorite';
  static const neverDone = 'never done';
  static String doneOn(DateTime date, int sets, String load) =>
      'done on ${months[date.month - 1]} ${date.day}, $sets × $load';
  static const whyTitle = 'Why?';
  static String whySubtitle(String name) => '$name instead.';
  static const reasonMachineTaken = 'Machine taken';
  static const reasonMachineTakenBody = 'For this workout only.';
  static const reasonPreferred = 'I prefer this one';
  static String reasonPreferredBody(String origin, String template) =>
      'It replaces $origin in $template from next time.';
  static String reasonPreferredBackBody(String template) => 'It stays in $template, as planned.';
  static const back = 'Back';
  static String replacedForSession(String name) => '$name instead, for this workout only';
  static String replacedInTemplate(String name, String origin, String template) =>
      '$name replaces $origin in $template from next time';
  static String replacedBack(String name) => 'Back to $name';
  static const addFavorite = 'Add to favorites';
  static const removeFavorite = 'Remove from favorites';
  static String favoriteOn(String name) => '$name added to favorites';
  static String favoriteKept(String name, String template) => '$name added to favorites, kept in $template';
  static String favoriteOff(String name) => '$name removed from favorites';
  static String favoriteOffNotKept(String name, String template) =>
      '$name removed from favorites: $template keeps its exercise';
  static const replaceError = 'The replacement couldn\'t be saved. The original exercise is kept, try again.';
  static const replacementsError = 'The replacement exercises couldn\'t be read. Try again.';

  // ——— Réglages : mouvements à faire progresser
  static const focusSettingsRow = 'Focus lifts';
  static String focusCount(int n, int max) => '$n of $max';

  // ——— Réglages › À faire progresser (E03, story 3.3)
  static const focusTitle = 'Focus lifts';
  static String focusHelp(int max) =>
      'Up to $max lifts. They come first in their workout, while you are fresh, and their weight goes up as soon as one '
      'set reaches the top of the range. For every exercise, a set beyond the range raises the weight at the next '
      'workout, adjusted to what you did.';
  static const focusEmpty = 'No focus lift yet.';
  static const focusLoadError = 'Your focus lifts couldn\'t be read.';
  static String inTemplate(String template) => 'in $template';
  static const inNoTemplate = 'in no workout template';
  static String focusNext(String load, int reps) => 'Next: $load × $reps';
  static const focusRemove = 'Remove';
  static String focusRemoveLabel(String name) => 'Remove $name';
  static String focusRemoved(String name) => '$name removed';
  static const focusRemoveError = 'The lift couldn\'t be removed. Try again.';
  static const focusPick = 'Choose a lift';
  static String focusWillLeave(String name) => '$name will be removed';

  // ——— Réglages › À faire progresser › Choisir un mouvement
  static const focusPickSubtitle =
      'Not in your program? It goes first in the workout that trains this muscle the most.';
  static const searchExercise = 'Search for an exercise';
  static const noExerciseFound = 'No exercise matches.';
  static const alreadyChosen = 'already chosen';
  static const inProgram = 'in your program';
  static String focusAddedTo(String name, String template) => '$name added at the top of $template';
  static String focusChosen(String name) => '$name is now a focus lift';
  static const focusChooseError = 'Your choice couldn\'t be saved. Nothing has changed, try again.';

  // ——— Matériel et muscles
  static String equipmentName(Equipment e) => switch (e) {
    Equipment.barbell => 'Barbell',
    Equipment.dumbbell => 'Dumbbells',
    Equipment.cable => 'Cable',
    Equipment.machine => 'Machine',
    Equipment.smith => 'Smith',
    Equipment.kettlebell => 'Kettlebell',
    Equipment.band => 'Band',
    Equipment.bodyweight => 'Bodyweight',
  };

  static String muscleName(Muscle m) => switch (m) {
    Muscle.chest => 'Chest',
    Muscle.back => 'Back',
    Muscle.shoulders => 'Shoulders',
    Muscle.biceps => 'Biceps',
    Muscle.triceps => 'Triceps',
    Muscle.quads => 'Quads',
    Muscle.hamstrings => 'Hamstrings',
    Muscle.glutes => 'Glutes',
    Muscle.calves => 'Calves',
    Muscle.abs => 'Abs',
    Muscle.forearms => 'Forearms',
    Muscle.warmup => 'Warm-up',
    Muscle.mobility => 'Mobility',
  };

  /// Le muscle devant « sets » : « 2 shoulder sets ».
  static String _muscleOfSets(Muscle m) => switch (m) {
    Muscle.shoulders => 'shoulder',
    Muscle.quads => 'quad',
    Muscle.hamstrings => 'hamstring',
    Muscle.glutes => 'glute',
    Muscle.calves => 'calf',
    Muscle.abs => 'ab',
    Muscle.forearms => 'forearm',
    _ => musclePhrase(m),
  };

  /// Le muscle dans une phrase : « chest », « back », « warm-up ».
  static String musclePhrase(Muscle m) => muscleName(m).toLowerCase();

  // ——— Séance : repos (AD-10)
  static const rest = 'Rest';
  static const restOver = 'Your turn';
  static const minus15 = '−15';
  static const plus15 = '+15';
  static const shortenRest = 'Shorten rest by 15 seconds';
  static const extendRest = 'Extend rest by 15 seconds';
  static String startSet(int n) => 'Start set $n';
  static const upNext = 'Up next';

  /// La carte « Up next » sous le chrono (E02-REQ-62) : « Up next · Set 2 / 3 ».
  static String upNextOverline(String? rank) => rank == null ? upNext : '$upNext · $rank';

  /// Sa valeur en grand : « 62.5 kg × 10 », ou « 8 reps » sans charge.
  static String upNextValue(String? load, int n) => load == null ? reps('$n') : setLine(load, n, null);

  /// Ce que lit le lecteur d'écran, dans l'ordre de l'écran : « Up next · Set 2 / 3: Barbell bench press, 62.5 kg × 10 ».
  static String upNextLabel(String name, {String? rank, String? value}) =>
      ['${upNextOverline(rank)}: $name', ?value].join(', ');
  static const restOverTitle = 'Rest over';
  static const restOverBody = 'Your turn: next set.';

  // ——— Séance : sons des chronos (E02-REQ-54 à 57)
  /// Titre d'une notification qui part avec les clics, 5 s avant la fin qu'annonce [title].
  static String inFiveSeconds(String title) => 'In 5 s: $title';

  /// Canaux de notification, visibles dans les réglages d'Android : un par son.
  static const timerEndCountdownChannelName = 'Timer end, with clicks';
  static const timerEndCountdownChannelDescription = 'Five clicks, then the end sound of a rest or a timer.';
  static const timerEndChannelName = 'Timer end';
  static const timerEndChannelDescription = 'The end sound of a rest or a timer, without the clicks.';
  static const phaseChangeCountdownChannelName = 'Phase change, with clicks';
  static const phaseChangeCountdownChannelDescription =
      'Five clicks, then the short sound of a phase change, in EMOM and Tabata.';
  static const phaseChangeChannelName = 'Phase change';
  static const phaseChangeChannelDescription =
      'The short sound of a phase change, in EMOM and Tabata, without the clicks.';

  // ——— Séance : EMOM et Tabata (E07)
  /// Ce qu'est le format, avant « Start the timer » (E07-REQ-30).
  static String emomExplained(int reps, String every) =>
      'EMOM: at the start of each $every interval, do your ${En.reps('$reps')}; the rest of the interval is your rest. '
      'Each round logs itself at the end of the interval.';
  static String tabataExplained(String work, String off) =>
      'Tabata: $work of work, for as many reps as planned, then $off of rest, round after round. '
      'Each round logs itself when the work ends.';
  static String tabataMovesExplained(int moves, String work, String off) =>
      'Tabata with $moves exercises, one per round: $work of work, $off to switch. '
      'Each round logs itself when the work ends.';
  static const roundsFixLater = 'Tap a logged round to correct it.';
  static String moves(int n) => _count(n, 'movement', 'movements');
  static String roundsPerMove(int n) => n == 1 ? 'one per movement' : '$n per movement';
  static const asManyMinutes = 'one per minute';
  static String totalTime(String clock) => '$clock in total';
  static const restIncluded = 'rest included';
  static const workAndRest = 'work / rest';
  static String formatAt(String format, String load) => '$format at $load';
  static const roundReps = 'Reps per round';
  static const startClock = 'Start the timer';
  static String clockRunningElsewhere(String name) => 'The $name timer is still running: stop it first.';
  static const clockRunningError = 'Another timer is still running. Stop it before starting a new one.';
  static const roundsError = 'The finished rounds couldn\'t be logged. Fluide will retry in a second.';
  static String everyMinute(String set) => '$set every minute';
  static String everyRound(String set) => '$set every round';
  static String intervalRoundOf(int round, int rounds) => 'Round $round / $rounds';
  static String workRoundOf(int round, int rounds) => '$effortPhase · round $round / $rounds';
  static String restRoundOf(int round, int rounds) => '$restPhase · round $round / $rounds done';

  // ——— Tabata de la maison en blocs (E07-REQ-35.3, maquettes 11.8, 11.9)
  static String blockRestOf(int block, int blocks) => '$restPhase · block $block / $blocks done';
  static String blockRoundsNoted(int block, int blocks, int n) => 'Block $block / $blocks · ${roundsNoted(n)}.';
  static String nextBlock(int noted, int block, int first, int last) =>
      '${roundsNoted(noted)}. Block $block: rounds $first to $last, after this minute.';
  static String blocksOf(int blocks, int rounds) =>
      blocks == 1 ? 'one block' : '${_count(blocks, 'block', 'blocks')} of $rounds';
  static String tabataBlocksExplained(int moves, String work, String off, int blockRounds) =>
      'Tabata${moves > 1 ? ' with $moves exercises, alternating each round' : ''}: $work of work, $off of rest, and '
      '1:00 of rest every $blockRounds rounds. Each round logs itself when the work ends.';
  static const effortPhase = 'Work';
  static const restPhase = 'Rest';
  static String minuteOf(int round, int rounds) => 'Minute $round / $rounds';
  static const nowMove = 'Now';
  static const getReady = 'Get ready';
  static String nextMove(String name) => 'Next: $name';
  static String moveAfterNext(String name) => 'Then: $name';
  static String roundsNoted(int n) => _count(n, 'round logged', 'rounds logged');
  static const roundsTitle = 'Logged rounds';
  static const stopClock = 'Stop the timer';
  static const stopClockTitle = 'Stop the timer?';
  static String stopClockBody(int noted) => noted == 0
      ? 'No round finished yet: nothing will be logged.'
      : '${roundsNoted(noted)}: ${noted > 1 ? 'they stay' : 'it stays'}. The current round isn\'t logged.';
  static const continueClock = 'Continue';
  static const roundsDone = 'Rounds done';
  static const clockStopped = 'Timer stopped';
  static const skipFormat = 'Skip';

  /// Textes des bips (notifications) d'un chrono.
  static String restBeepBody(int round, int rounds, String? nextMove) =>
      'Round $round / $rounds done.${nextMove == null ? '' : ' Next: $nextMove.'}';
  static String effortBeepBody(int round, int rounds, String move) => 'Round $round / $rounds: $move.';
  static String blockRestBeepBody(int block, int blocks, String? nextMove) =>
      'Block $block / $blocks done: 1:00 of rest.${nextMove == null ? '' : ' Then: $nextMove.'}';
  static const clockOverTitle = 'Timer finished';
  static String clockOverBody(String name, int rounds) => '$name: ${En.rounds(rounds)}.';

  /// Reps par round de la prochaine fois sous un EMOM ou un Tabata du bilan (E07-REQ-19).
  static String nextRoundReps(int reps, String? load) =>
      'Next time: ${En.reps('$reps')} per round${load == null ? '' : ' · $load'}';

  // ——— Séance : AMRAP (E07-REQ-12, 13, 20, 30)
  static const amrapExplained =
      'AMRAP: go through the exercises without rest, and do as many rounds as possible before time runs out.';
  static String amrapSettings(String time, int exercises) => '$time · ${_count(exercises, 'exercise', 'exercises')}';
  static String amrapTarget(int n) => 'target: ${_count(n, 'round', 'rounds')}';
  static const amrapSetUp = 'Tap an exercise to set its weight and reps.';
  static const amrapReps = 'Reps per round';
  static const startAmrap = 'Start the AMRAP';
  static String amrapRoundOf(int round, int? target) =>
      target == null ? 'Round $round' : 'Round $round · ${amrapTarget(target)}';
  static const timeUp = 'Time\'s up';
  static String amrapSets(int rounds, int reps, String? load) => '$rounds × $reps${load == null ? '' : ' at $load'}';
  static const amrapFixLater = 'Tap an exercise to correct its rounds.';
  static const amrapExerciseDone = 'Exercise done';
  static const amrapRoundDone = 'Round done';
  static String amrapNext(String name) => 'Next: $name, no rest.';
  static String amrapNextRound(String name) => 'Then the next round: $name, no rest.';
  static String amrapRounds(int n) => _count(n, 'round done', 'rounds done');
  static const stopAmrap = 'Stop the AMRAP';
  static const stopAmrapTitle = 'Stop the AMRAP?';
  static String stopAmrapBody(int rounds) => rounds == 0
      ? 'No round finished yet: nothing will be logged.'
      : '${amrapRounds(rounds)}: ${rounds > 1 ? 'they stay' : 'it stays'}. The current round doesn\'t count.';
  static const amrapEndError = 'The end of the AMRAP couldn\'t be saved. Fluide will retry in a second.';
  static const amrapOverTitle = 'AMRAP finished';
  static const amrapOverBody = 'Put the weight down: your finished rounds are logged.';
  static const removeAmrapRound = '“Remove” takes out the whole round, for every exercise in it.';

  /// Tours visés la prochaine fois sous un exercice d'AMRAP du bilan (E07-REQ-20).
  static String nextAmrap(int rounds, String? load) =>
      'Next time: ${En.rounds(rounds)}${load == null ? '' : ' · $load'}';

  // ——— Séance : superset (E07-REQ-15, 16)
  static const triset = 'Triset';
  static String roundOf(int n, int total) => n >= total ? 'Last round · $n / $total' : 'Round $n / $total';
  static String startRound(int n) => 'Start round $n';
  static const roundDone = 'Done';
  static const roundUpcoming = 'Up next';

  /// Lu sur la puce d'un round passé sans série (retiré) : « Round 2 not logged ».
  static String roundNotLogged(int n) => 'Round $n not logged';

  /// Lu par le lecteur d'écran sur la puce d'un round : « Round 3: 60 kg × 8, Done ».
  static String roundChip(int n, String set, String state) => 'Round $n: $set, $state';
  static const roundFinished = 'Finished';
  static String chainWith(String name) => 'Go straight to $name, no rest.';
  static String restThenRound(String rest, int round) => 'Then rest $rest, and round $round.';
  static String restThenExercise(String rest, String name) => 'Then rest $rest, and $name.';
  static const lastRound = 'Last round.';
  static const lastSetOfWorkout = 'Last set of the workout.';

  // ——— Séance : corriger une série (E02-REQ-08)
  static String editFrom(String workout) => 'Workout · $workout';
  static String correctSet(int n) => 'Correct set $n';
  static String correctRound(int n) => 'Correct round $n';
  static const clockGoesOn = 'The timer keeps going while you correct.';
  static const save = 'Save';
  static const remove = 'Remove';

  // ——— Séance : préparer la série à venir, ou les prochains rounds d'un chrono (E02-REQ-44.2)
  static String prepareSet(int n) => 'Prepare set $n';
  static String prepareRound(int n) => 'Prepare round $n';
  static const prepareRounds = 'Prepare the next rounds';
  static const targetReps = 'Target reps';
  static String setWillOpen(int n) => 'Set $n will open with these values.';
  static String roundWillOpen(int n) => 'Round $n will open with these values.';
  static const restGoesOn = 'Rest keeps going.';
  static const restIsOver = 'Rest is over.';
  static const roundsWillLog = 'The next rounds will be logged with these values. The timer keeps going.';
  static String keepForSet(int n) => 'Keep for set $n';
  static String keepForRound(int n) => 'Keep for round $n';
  static const keepForRounds = 'Keep these values';

  // ——— Séance : fin
  static const allSetsDone = 'All done';
  static String allSetsDoneBody(int sets, int minutes) =>
      '${summarySets(sets)} in ${En.minutes(minutes)}. Tap a set to correct it.';
  static const finish = 'Finish';
  static const saveWorkout = 'Save workout';
  static const finishTitle = 'Finish the workout?';
  static String finishBody(int sets) =>
      '${summarySets(sets)} logged. Fluide saves ${sets == 1 ? 'it' : 'them'} and keeps the weight and reps for next time.';
  static const finishNoSets = 'No set logged: there is nothing to save.';

  /// Exercices dont rien ne sera enregistré, sous le texte de la feuille « Finish » (E02-REQ-72.1).
  static String notStarted(int n) => '${_count(n, 'exercise', 'exercises')} not started';
  static const keepGoing = 'Keep going';
  static const finishError = 'The workout couldn\'t be saved. It is still in progress, nothing is lost.';
  static const abandon = 'Discard workout';
  static const abandonTitle = 'Discard everything?';
  static String abandonBody(int sets) =>
      'The workout and its ${sets == 1 ? 'set' : summarySets(sets)} are deleted. '
      'Your workout templates and weights don\'t change.';
  static const abandonConfirm = 'Discard';
  static const abandonError = 'The workout couldn\'t be deleted. Try again.';

  // ——— Bilan (E02-REQ-23)
  /// « Wednesday, October 28 · workout complete ».
  static String summaryOverline(DateTime d) =>
      '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day} · workout complete';
  static String setsUnit(int n) => n == 1 ? 'set' : 'sets';
  static String setCount(int n) => '$n ${setsUnit(n)}';
  static String exercisesUnit(int n) => n == 1 ? 'exercise' : 'exercises';
  static String minutesUnit(int n) => n == 1 ? 'minute' : 'minutes';

  /// Légende du volume de la séance, sous « 6,300 » (E02-REQ-77.1).
  static const volumeUnit = 'kg lifted';

  /// Carte des exercices dont la charge monte la prochaine fois (E02-REQ-78.1).
  static const summaryProgressTitle = 'Going up';

  /// « +2.5 kg next time ».
  static String loadIncrease(String gap) => '$gap next time';

  /// Exercice du bilan dont rien n'a été enregistré, en gris sous les exercices faits (E02-REQ-73.1).
  static const notStartedTag = 'Not started';

  /// Charge et reps de la prochaine fois sous un exercice du bilan (E03-REQ-15) : « Next time: 42.5 kg × 8 ».
  static String nextTime(String load, int reps) => 'Next time: $load × $reps';

  /// Raison d'une charge gardée par un rapport du physique visé, sous « Next time » (E03-REQ-12.1) :
  /// « Weight kept: legs / chest ratio ».
  static String ratioKept(MuscleGroup group) => 'Weight kept: ${muscleGroupName(group)} / chest ratio';
  static String muscleGroupName(MuscleGroup group) => switch (group) {
    MuscleGroup.arms => 'arms',
    MuscleGroup.back => 'back',
    MuscleGroup.chest => 'chest',
    MuscleGroup.legs => 'legs',
  };
  static const backHome = 'Back to Today';
  static const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// « Tuesday, December 22, 2026 ».
  static String date(DateTime d) => '${weekdays[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}, ${d.year}';
  static String summarySets(int n) => _count(n, 'set', 'sets');

  static String _rpe(double rpe) => rpe == rpe.roundToDouble() ? rpe.toInt().toString() : rpe.toString();

  // ——— Raisons des rejets (INV-4, E01-REQ-17)
  static String issue(ImportIssue i) => switch (i.kind) {
    ImportIssueKind.unknownExercise => _unknownExercise(i),
    ImportIssueKind.unreadable => _unreadable(i),
    ImportIssueKind.notImported => _notImported(i),
    ImportIssueKind.stoppedBlock =>
      'Block of ${shortDate(i.date!)}: it was stopped before its deload, so it isn\'t a past block.',
  };

  static String _unknownExercise(ImportIssue i) {
    final cited = [
      if (i.templateItemCount > 0)
        _count(i.templateItemCount, 'workout template exercise', 'workout template exercises'),
      if (i.sessionCount > 0) _count(i.sessionCount, 'past workout', 'past workouts'),
    ];
    final where = cited.isEmpty ? 'not used anywhere' : 'used by ${cited.join(' and ')}';
    return '“${i.subject}”: exercise missing from the v1 catalogue, $where.';
  }

  static String _unreadable(ImportIssue i) {
    final s = i.subject;
    return switch (i.field!) {
      UnreadableField.setWeight => '“$s”: unreadable weight, ${_count(i.count, 'set', 'sets')} rejected.',
      UnreadableField.setReps => '“$s”: unreadable reps, ${_count(i.count, 'set', 'sets')} rejected.',
      UnreadableField.setRpe => '“$s”: unreadable RPE, ${_count(i.count, 'set', 'sets')} kept without RPE.',
      UnreadableField.itemWeight =>
        '“$s”: unreadable reference weight, ${_count(i.count, 'exercise', 'exercises')} kept without a weight.',
      UnreadableField.format => '“$s”: unknown format, ${_count(i.count, 'exercise', 'exercises')} rejected.',
      UnreadableField.sessionDate =>
        '${s.isEmpty ? 'Workout' : '“$s”'}: unreadable date, ${_count(i.count, 'workout', 'workouts')} rejected.',
      UnreadableField.exerciseReference =>
        'Exercise not found in the export: ${_count(i.count, 'item', 'items')} rejected.',
      UnreadableField.muscleSetting => '“$s”: unreadable muscle setting, not imported.',
      UnreadableField.place => 'Place “${_placeName(s)}”: unreadable setting, the PWA default is used.',
      UnreadableField.equipment => '“$s”: unreadable equipment, the catalogue\'s is used.',
      UnreadableField.circuitSetting =>
        '“$s”: unreadable circuit muscle or equipment, shoulders or barbell used by default.',
      UnreadableField.sessionPlace => '“$s”: unreadable workout place, the gym is used.',
      UnreadableField.sessionFeeling => '“$s”: unreadable feeling, workout kept without it.',
      UnreadableField.exercise =>
        'Unreadable exercise in the export: ${_count(i.count, 'exercise', 'exercises')} rejected.',
      UnreadableField.template =>
        'Program “$s”: unreadable workout template, ${_count(i.count, 'workout template', 'workout templates')} rejected.',
      UnreadableField.templateItem =>
        'Workout template “$s”: unreadable exercise, ${_count(i.count, 'exercise', 'exercises')} rejected.',
      UnreadableField.supersetSize =>
        'Workout template “$s”: a superset links three exercises at most, '
            '${_count(i.count, 'exercise', 'exercises')} taken out of the superset.',
      UnreadableField.sessionEntry =>
        '${s.isEmpty ? 'Workout' : '“$s”'}: unreadable exercise, ${_count(i.count, 'exercise', 'exercises')} rejected.',
      UnreadableField.workoutSet => '“$s”: unreadable set, ${_count(i.count, 'set', 'sets')} rejected.',
      UnreadableField.block => 'Unreadable block: ${_count(i.count, 'block', 'blocks')} not imported.',
    };
  }

  static String _placeName(String key) => switch (PlaceKind.fromKey(key)) {
    final kind? => placeName(kind),
    null => key,
  };

  static String _notImported(ImportIssue i) => switch (i.category!) {
    NotImportedCategory.dailyHabits => 'Daily steps and habits: not in v1 yet.',
    NotImportedCategory.ropePlan => 'Jump rope plan: not in v1 yet.',
    NotImportedCategory.returnAfterBreak => 'Return after a break: it comes back with the adaptive week.',
    NotImportedCategory.activeWorkout => 'Unfinished workout in progress: only finished workouts are imported.',
    NotImportedCategory.recentExercises => 'Recent exercises: the list rebuilds as you train.',
    NotImportedCategory.profile =>
      'Profile (first name, age, height, weight, goal, level, warm-up): it comes back with onboarding.',
    NotImportedCategory.lastPlace => 'Last place chosen: it comes back with places and equipment.',
    NotImportedCategory.exerciseNotes => 'Exercise notes (${i.count}): no place for them in v1 yet.',
    NotImportedCategory.programOrigin =>
      'Generated program type and origin of shared programs: generation comes back with onboarding.',
    NotImportedCategory.suggestedLoads =>
      'Weight suggested after each past workout: progression will work it out again. '
          'The weights in your workout templates are imported.',
  };

  // ——— Badges (E06, story 12 ; maquettes 15.1, 19.1, 19.2)

  static const badgesTitle = 'Badges';
  static String seeAllBadges(int n) => 'See all $n';
  static const notYet = 'Not yet';
  static const levelDone = 'Done';

  /// Le nom de chaque famille (E06-REQ-61.1).
  static String badgeName(BadgeFamily family) => switch (family) {
    BadgeFamily.streak => 'Streak',
    BadgeFamily.perfectWeeks => 'Perfect Weeks',
    BadgeFamily.workouts => 'Workouts',
    BadgeFamily.blocks => 'Blocks',
    BadgeFamily.records => 'Records',
    BadgeFamily.weakSpots => 'Weak Spots',
    BadgeFamily.maintain => 'Maintain',
    BadgeFamily.physique => 'Physique',
    BadgeFamily.variety => 'Variety',
  };

  /// Ce qui fait monter chaque famille (19.2).
  static String badgeDescription(BadgeFamily family) => switch (family) {
    BadgeFamily.streak => 'Weeks done in a row, every planned workout logged. A missed week never takes a level back.',
    BadgeFamily.perfectWeeks => 'Weeks at 90% or more of your targets.',
    BadgeFamily.workouts => 'Every finished workout counts, whatever its length.',
    BadgeFamily.blocks => 'Blocks finished with their deload done.',
    BadgeFamily.records => 'Beat a record on any lift. Same equipment only. A first time is never a record.',
    BadgeFamily.weakSpots => 'Weeks where a weak point reaches 90% of its target.',
    BadgeFamily.maintain => 'Finished blocks where no lift of a muscle you maintain went down.',
    BadgeFamily.physique => 'Back, arms and legs within their target next to your chest, held for whole weeks.',
    BadgeFamily.variety => 'Each new place and format pair: gym sets, home Tabata, street EMOM…',
  };

  /// Les 6 niveaux (E06-REQ-62.4), de 1 à 6.
  static const levelNames = ['Rookie', 'Regular', 'Pro', 'Expert', 'Master', 'Legend'];

  /// « Level 2 · Regular ».
  static String badgeLevel(int level) => 'Level $level · ${levelNames[level - 1]}';

  /// L'unité de chaque famille : « 7 records », « 1 block ».
  static String badgeAmount(BadgeFamily family, int n) => switch (family) {
    BadgeFamily.streak || BadgeFamily.perfectWeeks || BadgeFamily.weakSpots => _count(n, 'week', 'weeks'),
    BadgeFamily.workouts => _count(n, 'workout', 'workouts'),
    BadgeFamily.blocks || BadgeFamily.maintain => _count(n, 'block', 'blocks'),
    BadgeFamily.records => _count(n, 'record', 'records'),
    BadgeFamily.physique => _count(n, 'week', 'weeks'),
    BadgeFamily.variety => _count(n, 'combo', 'combos'),
  };

  /// Le seuil d'un niveau de Physique : « 2 ratios for 4 weeks ».
  static String physiqueStep(int groups, int weeks) =>
      '${_count(groups, 'ratio', 'ratios')} for ${_count(weeks, 'week', 'weeks')}';

  /// Sous un badge : ce qui mène au niveau suivant, « 7 of 12 records » ; au niveau 6, sa valeur.
  static String badgeProgress(BadgeLevel b) {
    final next = b.next;
    if (next == null) return badgeAmount(b.family, b.value);
    if (b.family == BadgeFamily.physique) {
      final step = physiqueStep(b.nextGroups!, next);
      return b.value == 0 ? step : '${b.value} of $next weeks · ${_count(b.nextGroups!, 'ratio', 'ratios')}';
    }
    return '${b.value} of ${badgeAmount(b.family, next)}';
  }

  /// La barre du niveau suivant (19.2) : « 7 of 12 · 5 to go ».
  static String badgeToGo(BadgeLevel b) => '${b.value} of ${b.next} · ${b.toGo} to go';

  /// Ce que lit le lecteur d'écran sur un badge : « Records, level 1, Rookie. 7 of 12 records ».
  static String badgeSemantics(BadgeLevel b) =>
      '${badgeName(b.family)}, ${b.level == 0 ? 'not yet' : 'level ${b.level}, ${levelNames[b.level - 1]}'}. '
      '${badgeProgress(b)}';

  static String badgesSince(DateTime since) => 'Counting since ${shortDate(since)}';
  static String badgesSinceNote(DateTime since) =>
      'Counting since ${shortDate(since)}. Your history still counts for records.';

  /// En tête de la collection (19.1).
  static String levelsEarned(int n) => n == 0 ? 'No level yet' : '${_count(n, 'level', 'levels')} earned';
  static String nextClosest(List<BadgeFamily> families, int toGo) {
    final names = [for (final f in families) badgeName(f)];
    final list = names.length == 1 ? names.first : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
    return 'Next closest: $list, ${_count(toGo, 'step', 'steps')} to the next level';
  }

  static const allLevelsEarned = 'Every badge is at Legend.';

  /// Le détail d'un badge (19.2) : « 7 records since Dec 21 ».
  static String badgeSinceValue(BadgeFamily family, int value, DateTime since) => family == BadgeFamily.physique
      ? '${_count(value, 'week', 'weeks')} in a row since ${shortDate(since)}'
      : '${badgeAmount(family, value)} since ${shortDate(since)}';

  /// Le garde-fou (E06-REQ-65), sous les niveaux.
  static const badgeGuard =
      'Fluide never counts a record set at RPE 10, sets past a muscle\'s target, or more than 10 sets of a muscle in '
      'one workout.';

  static String _count(int n, String one, String many) => '$n ${n == 1 ? one : many}';
}
