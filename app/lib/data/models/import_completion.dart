// Bilan du mode « compléter » de l'import PWA (AD-20, E06-REQ-73) : ce qui est ajouté à une base déjà importée.
// Le même bilan sert à l'aperçu (rien n'est écrit) et au résultat.

/// Un bloc passé repris de la PWA : son départ, sa semaine de deload et ses semaines d'entraînement.
class CompletedBlock {
  const CompletedBlock({required this.start, required this.deloadWeek, required this.trainingWeeks});

  /// Lundi de sa première semaine.
  final DateTime start;

  /// Lundi de sa semaine de deload.
  final DateTime deloadWeek;
  final int trainingWeeks;

  /// Dernier jour du bloc : le dimanche de son deload.
  DateTime get end => DateTime(deloadWeek.year, deloadWeek.month, deloadWeek.day + 6);
}

class ImportCompletion {
  const ImportCompletion({
    required this.fileSessions,
    required this.foundSessions,
    this.missingSessions = const [],
    this.deloadWeeks = const [],
    this.addedBlocks = const [],
    this.weeksOutsideBlock = const [],
    this.remeasuredWeeks = 0,
    this.fileFocus = 0,
    this.addedFocus = 0,
    this.keptFocus = 0,
    this.currentBlockStart,
    this.appHasSessions = true,
  });

  /// Séances de l'export, et celles retrouvées dans l'app par leur instant de début exact (E06-REQ-73.1).
  final int fileSessions;
  final int foundSessions;

  /// Début des séances de l'export que l'app n'a plus : laissées de côté (E06-REQ-73.3).
  final List<DateTime> missingSessions;

  /// Lundi des semaines qui deviennent deload : séances notées deload ou deload d'un bloc ajouté (E06-REQ-70).
  final List<DateTime> deloadWeeks;

  /// Blocs passés ajoutés (E06-REQ-71.1), du plus ancien au plus récent.
  final List<CompletedBlock> addedBlocks;

  /// Lundi des semaines avec une séance qui restent hors bloc après l'ajout d'un bloc (W4, E06-REQ-71.4).
  final List<DateTime> weeksOutsideBlock;

  /// Semaines supposées dont la mesure change, aux cibles d'origine (E06-REQ-73.4).
  final int remeasuredWeeks;

  /// Mouvements choisis du fichier, ceux repris, et ceux de l'app gardés à leur place (E06-REQ-72).
  final int fileFocus;
  final int addedFocus;
  final int keptFocus;

  /// Départ du bloc en cours, qui ne change pas (E06-REQ-71.5) ; null sans bloc.
  final DateTime? currentBlockStart;

  /// L'app a au moins une séance : sans elle, l'aperçu reste celui d'un import neuf (E01, E06-REQ-73.8).
  final bool appHasSessions;

  /// Aucune séance du fichier n'est dans l'app : rien à compléter, seul le remplacement reste (maquette 23.6).
  bool get isUnavailable => foundSessions == 0;

  /// Le fichier n'apporte rien de nouveau (E06-REQ-73.10).
  bool get isNothingToAdd => deloadWeeks.isEmpty && addedBlocks.isEmpty && remeasuredWeeks == 0 && addedFocus == 0;
}
