// Bloc d'entraînement (E06, story 1) : 4 semaines, puis une semaine de deload. Le deload se mérite (E06-REQ-76,
// story 17) : le bloc n'avance que sur une semaine faite, repart en semaine 1 après une semaine pas faite, et son deload
// vient après 4 semaines faites d'affilée. [settleBlocks] écrit chaque départ de bloc, redémarrages compris, et chaque
// deload commencé : [blockAt] lit alors ces lignes sans relire les séances. Une ligne sans deload suivie d'une autre est
// un bloc interrompu ; une ligne avec son deload, un bloc acquis. Le moteur reçoit la date (AD-3, AD-5).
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

  /// Un jour de sa semaine de deload, une fois qu'elle a commencé (E06-REQ-76.3), reprise de la PWA, ou avancée avant
  /// E06-REQ-77 ; null : pas encore de deload, prévu après ses [blockTrainingWeeks] semaines.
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

  /// Le deload du bloc a été avancé, avant E06-REQ-77 : il est gardé (E06-REQ-76.7).
  final bool isDeloadAdvanced;

  /// Semaine du deload : celle enregistrée, ou, tant qu'il n'a pas commencé, la plus proche possible, si toutes les
  /// semaines qui restent sont faites.
  final DateTime deloadStart;

  /// Première semaine du bloc suivant, au plus tôt.
  final DateTime nextStart;

  /// Dernier jour de la semaine.
  DateTime get sunday => DateTime(monday.year, monday.month, monday.day + 6);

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

/// Le lundi depuis lequel [settleBlocks] doit savoir si les semaines sont faites, pour la semaine de [day] : le départ
/// du bloc en cours, ou le lundi après le deload du dernier bloc acquis. null : rien à relire, avant tout bloc, ou dans
/// un bloc acquis jusqu'à son deload compris. Le dépôt ne lit que les semaines depuis ce lundi.
DateTime? earnedBlockFrom(Iterable<TrainingBlock> blocks, DateTime day) {
  final from = _settleFrom(blocks, _weekNumber(day));
  return from == null ? null : _mondayOf(from);
}

/// Les lignes de bloc à écrire pour que la semaine de [day] suive le bloc mérité (E06-REQ-76), le bloc en cours relu
/// depuis son départ ([earnedBlockFrom]) : chaque départ, et chaque deload commencé. [doneWeeks] : les lundis des
/// semaines faites (E06-REQ-33) ; seules les semaines finies avant celle de [day] sont jugées, la semaine en cours ne
/// fait jamais reculer le bloc (76.5). Une semaine pas faite, sans séance ou partielle, fait repartir le bloc en
/// semaine 1 le lundi suivant (76.2) ; la 4e semaine faite d'affilée amène le deload (76.3), qui s'écrit dès qu'il
/// commence : le bloc est alors acquis et ne se relit plus (76.8) ; après lui, fait ou non, un bloc part (76.4). Les
/// blocs acquis, repris de la PWA ou au deload avancé, ne changent pas (76.7). Vide : rien ne change. Une ligne rendue
/// remplace celle qui commence le même lundi. [openWeeks] : les lundis des semaines finies dont une séance est encore
/// en cours ; elles ne sont pas encore jugées, comme la semaine en cours, et rien n'est écrit à partir d'elles.
List<TrainingBlock> settleBlocks(
  Iterable<TrainingBlock> blocks, {
  required DateTime day,
  required Set<DateTime> doneWeeks,
  Set<DateTime> openWeeks = const {},
}) {
  final week = _weekNumber(day);
  final from = _settleFrom(blocks, week);
  if (from == null) return const [];
  final done = {for (final monday in doneWeeks) _weekNumber(monday)};
  final stored = {
    for (final b in blocks) _weekNumber(b.startWeek): b.deloadWeek == null ? null : _weekNumber(b.deloadWeek!),
  };
  final rows = <int, int?>{};
  void write(int start, [int? deload]) => rows[start] = deload;

  final open = {for (final monday in openWeeks) _weekNumber(monday)};
  var start = from;
  var judged = week;
  write(start);
  for (var x = from; x < week; x++) {
    if (open.contains(x)) {
      judged = x;
      break;
    }
    if (x - start == blockTrainingWeeks) {
      write(start, x);
      start = x + 1;
      write(start);
    } else if (!done.contains(x)) {
      start = x + 1;
      write(start);
    }
  }
  if (judged - start == blockTrainingWeeks) write(start, judged);
  return [
    for (final MapEntry(key: start, value: deload) in rows.entries)
      if (!stored.containsKey(start) || stored[start] != deload)
        TrainingBlock(startWeek: _mondayOf(start), deloadWeek: deload == null ? null : _mondayOf(deload)),
  ];
}

// Le départ du bloc à relire pour la semaine [week] : la dernière ligne commencée au plus tard cette semaine, ou, si
// elle est acquise et que son deload est passé, le lundi d'après. Une ligne qui commence après [week] (l'horloge a
// reculé) : rien n'est relu.
int? _settleFrom(Iterable<TrainingBlock> blocks, int week) {
  TrainingBlock? current;
  for (final block in blocks) {
    final start = _weekNumber(block.startWeek);
    if (start > week) return null;
    if (current == null || start > _weekNumber(current.startWeek)) current = block;
  }
  if (current == null) return null;
  final deload = current.deloadWeek;
  if (deload == null) return _weekNumber(current.startWeek);
  final end = _weekNumber(deload);
  return week > end ? end + 1 : null;
}

// Semaines comptées depuis le lundi 5 janvier 1970, sur des dates UTC : une semaine de changement d'heure dure 7 jours.
int _weekNumber(DateTime day) {
  final monday = weekStart(day);
  return DateTime.utc(monday.year, monday.month, monday.day).difference(DateTime.utc(1970, 1, 5)).inDays ~/ 7;
}

DateTime _mondayOf(int week) => DateTime(1970, 1, 5 + week * 7);
