// Bloc d'entraînement (E06, story 1) : 4 semaines, puis une semaine de deload. Seuls le départ d'un bloc et son deload
// avancé sont enregistrés ; la semaine du bloc et les blocs suivants se calculent. Le moteur reçoit la date (AD-3, AD-5).
// Un bloc repris de la PWA est enregistré avec son vrai deload : il peut compter 6 semaines (E06-REQ-71.3). Un bloc
// calculé que coupe, avant son deload, un bloc enregistré qui commence plus tard n'existe pas (W4, E06-REQ-71.4).

import 'week.dart';

/// Semaines d'entraînement d'un bloc, avant sa semaine de deload.
const blockTrainingWeeks = 4;

/// Un bloc enregistré.
class TrainingBlock {
  const TrainingBlock({required this.startWeek, this.deloadWeek});

  /// Un jour de sa première semaine.
  final DateTime startWeek;

  /// Un jour de sa semaine de deload, si elle a été avancée ou reprise de la PWA ; null : après ses
  /// [blockTrainingWeeks] semaines.
  final DateTime? deloadWeek;

  /// La semaine de [day] est-elle entre le départ de ce bloc et son deload, compris ? Les blocs calculés qui le suivent
  /// n'y entrent pas.
  bool covers(DateTime day) {
    final week = _weekNumber(day), start = _weekNumber(startWeek);
    final deload = deloadWeek == null ? start + blockTrainingWeeks : _weekNumber(deloadWeek!);
    return start <= week && week <= deload;
  }
}

/// Où tombe une semaine dans son bloc. Chaque date est un lundi 00:00, heure locale.
class BlockPosition {
  const BlockPosition({
    required this.monday,
    required this.start,
    required this.week,
    required this.isDeload,
    required this.isDeloadAdvanced,
    required this.deloadStart,
    required this.nextStart,
  });

  /// La semaine demandée.
  final DateTime monday;

  /// Première semaine du bloc.
  final DateTime start;

  /// Numéro de la semaine dans le bloc, à partir de 1. Pendant le deload, les semaines faites sont celles d'avant.
  final int week;

  /// La semaine est le deload du bloc.
  final bool isDeload;

  /// Le deload du bloc a été avancé.
  final bool isDeloadAdvanced;

  final DateTime deloadStart;

  /// Première semaine du bloc suivant.
  final DateTime nextStart;

  /// Dernier jour de la semaine.
  DateTime get sunday => DateTime(monday.year, monday.month, monday.day + 6);

  /// Première semaine du bloc suivant si le deload est avancé cette semaine.
  DateTime get nextStartIfAdvanced => DateTime(monday.year, monday.month, monday.day + 7);

  /// Semaines d'entraînement faites dans le bloc avant celle-ci.
  int get weeksDone => week - 1;

  /// Semaines d'entraînement du bloc, de son départ à son deload (E06-REQ-71.3) : 4 en général, 6 pour un bloc de la
  /// PWA, moins si le deload est avancé.
  int get trainingWeeks =>
      DateTime.utc(
        deloadStart.year,
        deloadStart.month,
        deloadStart.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays ~/
      7;

  @override
  String toString() => 'BlockPosition(${isDeload ? 'deload' : 'semaine $week'}, début $start)';
}

/// La semaine de [day] dans son bloc (E06-REQ-03, 09, 10) : le dernier des [blocks] commencé au plus tard cette
/// semaine, jusqu'à son deload ; après lui, des blocs de 4 semaines et un deload se suivent sans être enregistrés. null
/// avant tout bloc, et dans un bloc calculé qu'un bloc enregistré coupe avant son deload : ses semaines sont hors bloc
/// (W4, E06-REQ-71.4).
BlockPosition? blockAt(Iterable<TrainingBlock> blocks, DateTime day) {
  final week = _weekNumber(day);
  TrainingBlock? current;
  for (final block in blocks) {
    final start = _weekNumber(block.startWeek);
    if (start <= week && (current == null || start > _weekNumber(current.startWeek))) current = block;
  }
  if (current == null) return null;

  var start = _weekNumber(current.startWeek);
  final advanced = current.deloadWeek;
  var deload = advanced == null ? start + blockTrainingWeeks : _weekNumber(advanced);
  if (week > deload) {
    const length = blockTrainingWeeks + 1;
    start = deload + 1 + (week - deload - 1) ~/ length * length;
    deload = start + blockTrainingWeeks;
    // [current] est le dernier commencé : un autre bloc enregistré ne peut commencer qu'après cette semaine.
    final cut = blocks.any((b) {
      final s = _weekNumber(b.startWeek);
      return s > week && s <= deload;
    });
    if (cut) return null;
  }
  return BlockPosition(
    monday: _mondayOf(week),
    start: _mondayOf(start),
    week: week - start + 1,
    isDeload: week == deload,
    isDeloadAdvanced: deload < start + blockTrainingWeeks,
    deloadStart: _mondayOf(deload),
    nextStart: _mondayOf(deload + 1),
  );
}

// Semaines comptées depuis le lundi 5 janvier 1970, sur des dates UTC : une semaine de changement d'heure dure 7 jours.
int _weekNumber(DateTime day) {
  final monday = weekStart(day);
  return DateTime.utc(monday.year, monday.month, monday.day).difference(DateTime.utc(1970, 1, 5)).inDays ~/ 7;
}

DateTime _mondayOf(int week) => DateTime(1970, 1, 5 + week * 7);
