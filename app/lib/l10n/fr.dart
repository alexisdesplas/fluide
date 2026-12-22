// Tous les textes affichés, en français, et la raison de chaque rejet de l'import.
// Le code reste en anglais ; seul ce fichier parle la langue de l'utilisateur.

import 'package:fluide_engine/fluide_engine.dart';

import '../data/models/program_overview.dart';
import '../pwa_import/import_issue.dart';

abstract final class Fr {
  static const appTitle = 'Fluide';

  // ——— Accueil
  static const homeTitle = 'Fluide';
  static const homeEmptyTitle = 'Pas encore de programme';
  static const homeEmptyBody =
      'Reprends tes données depuis une sauvegarde Fluide, ou depuis la PWA : dans la PWA, '
      'Réglages › Exporter mes données, puis choisis ce fichier ici.';
  static const importMyData = 'Importer mes données';
  // Séance du jour (E04, story 1)
  static const todaySession = 'Séance du jour';
  static const nextSession = 'Prochaine séance';
  static const otherSessions = 'Autres séances';
  static const legs = 'Jambes';

  /// « Jambes : 12 séries manquent cette semaine ».
  static String missingSets(String what, int n) =>
      '$what : ${_count(n, 'série', 'séries')} ${n > 1 ? 'manquent' : 'manque'} cette semaine';
  static const proposalExplained =
      'Fluide choisit la séance qui rattrape le plus de séries manquantes de ta semaine. Tu peux en lancer une autre.';
  static const nothingToCatchUp =
      'Tes séances n\'ont plus de retard à rattraper cette semaine. Voici la moins récente.';
  static const homeLoadError = 'Tes séances types n\'ont pas pu être lues.';
  static String otherPrograms(int n) => n == 1 ? '1 autre programme enregistré' : '$n autres programmes enregistrés';
  static const editProgram = 'Modifier mon programme';
  static const tapExerciseHint = 'Touche un exercice pour le changer.';

  /// Indication du lecteur d'écran sur un exercice de séance type qu'on peut toucher.
  static const changeExerciseHint = 'Changer d\'exercice';

  // ——— Changer un exercice d'une séance type (E01-REQ-13)
  static const changeExerciseTitle = 'Changer d\'exercice';
  static String replaceExerciseIntro(String current, Muscle muscle) =>
      'À la place de « $current ». Les exercices ${muscleName(muscle)} du catalogue, les plus courants d\'abord.';
  static const searchCatalogue = 'Rechercher dans tout le catalogue';
  static const noCatalogueMatch =
      'Aucun exercice du catalogue ne porte ce nom, hors ceux marqués douleur ou absents de ta salle.';
  static const noOtherSameMuscle =
      'Le catalogue n\'a pas d\'autre exercice pour ce muscle, hors ceux marqués douleur ou absents de ta salle. '
      'La recherche couvre tout le catalogue.';
  static const replaceConfirmTitle = 'Remplacer cet exercice ?';

  /// [loaded] : l'exercice se charge, sa charge de départ est annoncée (E01-REQ-13.7, E08-REQ-02).
  static String replaceConfirmBody(
    String from,
    String to,
    String template,
    String prescription, {
    required bool loaded,
  }) =>
      '« $to » remplace « $from » dans $template${prescription.isEmpty ? '' : ', en $prescription'}.'
      '${loaded ? ' Il part de la charge de sa dernière séance en séries, ou d\'une charge de départ à ajuster.' : ''}';
  static const confirm = 'Confirmer';
  static const replaceExerciseError =
      'L\'exercice n\'a pas pu être remplacé. Ta séance type n\'a pas changé, réessaie.';
  static const replaceExerciseLoadError = 'Cet exercice n\'a pas pu être lu. Ta séance type n\'a pas changé.';
  static String exerciseDetail(Muscle muscle, Equipment equipment) =>
      '${muscleName(muscle)} · ${equipmentName(equipment)}';
  // ——— Regénérer le programme (E01-REQ-14)
  static const regenerateWeekIntro =
      'Change ce que tu veux, Fluide te proposera un nouveau programme. '
      'Ton programme actuel reste en place tant que tu n\'as pas validé le nouveau.';
  static const regenerateLoadError = 'Tes réglages n\'ont pas pu être lus. Ton programme n\'a pas changé.';
  static const regenerateProposedTitle = 'Nouveau programme';
  static const regenerateProposedIntro =
      'Le programme que Fluide te propose. Ton programme actuel reste en place tant que tu ne valides pas celui-ci.';
  static const otherProposal = 'Autre proposition';
  static const noOtherProposal =
      'Pas d\'autre répartition pour ta semaine : voici la dernière proposition. Valide-la, ou annule.';

  // ——— Réglages
  static const settingsTitle = 'Réglages';
  static const myPlaces = 'Mes lieux';
  static const myPlacesSubtitle = 'Le matériel de la salle, de chez toi et du street';

  // ——— Mes lieux (E05)
  static const placesIntro = 'La séance s\'adapte à ce que tu as sur place.';
  static const placesGymNote = 'La salle a tout le matériel : ton programme s\'y fait tel quel.';
  static const placesLoadError = 'Tes lieux n\'ont pas pu être lus.';
  static const placeAllEquipment = 'Tout le matériel';
  static const placeToDescribe = 'À décrire';
  static String placeName(PlaceKind kind) => switch (kind) {
    PlaceKind.gym => 'Salle',
    PlaceKind.home => 'Chez moi',
    PlaceKind.street => 'Street',
  };

  // ——— Écran d'un lieu
  static const placeEquipment = 'Matériel';
  static const placeEquipmentCaption = 'Ce que tu as sur place : la séance ne propose que ça.';
  static const placeDumbbells = 'Tes haltères, par paire';
  static const placeDumbbellsCaption = 'Les charges que tu as, en kg par haltère.';
  static const placeKettlebells = 'Tes kettlebells';
  static const placeKettlebellsCaption = 'Les charges que tu as, en kg.';
  static const allLoads = 'Toutes';
  static const barbellMax = 'Barre chargée jusqu\'à';
  static const noLimit = 'Sans limite';
  static const placeAround = 'Autour';
  static const placeAroundCaption =
      'Un développé couché demande un banc, une traction une barre : sans eux, l\'exercice n\'est pas proposé.';
  static const placeReadError = 'Ce lieu n\'a pas pu être lu.';
  static const placeWriteError = 'Le lieu n\'a pas pu être enregistré. Réessaie.';
  static String placeProblem(PlaceProblem p) => switch (p) {
    PlaceProblem.noEquipment => 'Garde au moins un matériel',
    PlaceProblem.noDumbbellLoad => 'Coche au moins une charge d\'haltères',
    PlaceProblem.noKettlebellLoad => 'Coche au moins une charge de kettlebell',
  };
  static String familyName(EquipmentFamily f) => switch (f) {
    EquipmentFamily.machines => 'Machines et poulies',
    EquipmentFamily.barbell => 'Barres',
    EquipmentFamily.dumbbell => 'Haltères',
    EquipmentFamily.kettlebell => 'Kettlebells',
    EquipmentFamily.band => 'Élastiques',
    EquipmentFamily.bodyweight => 'Poids du corps',
  };
  static String extraName(PlaceExtra x) => switch (x) {
    PlaceExtra.bench => 'Banc plat',
    PlaceExtra.incline => 'Banc inclinable',
    PlaceExtra.pullup => 'Barre de traction',
    PlaceExtra.dips => 'Barres à dips',
    PlaceExtra.rings => 'Anneaux ou sangles',
    PlaceExtra.chair => 'Chaise solide',
  };

  // ——— Résumé d'un lieu : « Haltères de 5 et 10 kg, poids du corps, banc plat »
  static String pairOfDumbbells(String kg) => '2 haltères de $kg kg';
  static String dumbbellLoads(String loads) => 'Haltères de $loads kg';
  static String oneKettlebell(String kg) => 'Kettlebell de $kg kg';
  static String kettlebellLoads(String loads) => 'Kettlebells de $loads kg';
  static String barbellUpTo(String kg) => 'Barre jusqu\'à $kg kg';
  static String loadRange(String from, String to) => '$from à $to';
  static String loadList(List<String> loads) =>
      loads.length < 2 ? loads.join() : '${loads.sublist(0, loads.length - 1).join(', ')} et ${loads.last}';

  // ——— Bienvenue (E01-REQ-01.1, 01.4)
  static const welcomeTitle = 'Bienvenue dans Fluide';
  static const welcomeBody =
      'Fluide construit ton programme à partir de ta semaine, de ton objectif et de tes muscles. '
      'Tout marche sans connexion.';
  static const createProgram = 'Créer mon programme';
  static const welcomeImportHint =
      'Tu as une sauvegarde Fluide, ou tu utilisais la PWA ? Reprends tes données au lieu de repartir de zéro.';

  // ——— Onboarding : Ta semaine (E01-REQ-01.2, 01.3)
  static const continueButton = 'Continuer';
  static const weekTitle = 'Ta semaine';
  static const weekIntro = 'Combien de séances de muscu peux-tu faire par semaine, et combien de temps dure chacune ?';
  static const sessionsPerWeekLabel = 'Séances par semaine';
  static const minutesPerSessionLabel = 'Temps par séance';
  static const minutesPerSessionHint = 'Échauffement compris';
  static String sessionsValue(int n) => _count(n, 'séance', 'séances');
  static String minutesValue(int m) => '$m min';
  static const fewerSessions = 'Une séance de moins';
  static const moreSessions = 'Une séance de plus';
  static const lessTime = 'Moins de temps';
  static const moreTime = 'Plus de temps';

  // ——— Onboarding : objectif global (E01-REQ-02.1)
  static const globalGoalTitle = 'Ton objectif';
  static const globalGoalIntro = 'Il place la cible de séries de chaque muscle dans sa fourchette.';
  static String globalGoalName(GlobalGoal g) => switch (g) {
    GlobalGoal.weightLoss => 'Perte de poids',
    GlobalGoal.muscleGain => 'Prise de volume',
  };
  static String globalGoalDescription(GlobalGoal g) => switch (g) {
    GlobalGoal.weightLoss => 'Cibles au milieu de la fourchette : 6, 13 ou 19 séries par semaine.',
    GlobalGoal.muscleGain => 'Cibles en haut de la fourchette : 8, 16 ou 22 séries par semaine.',
  };

  // ——— Onboarding : physique visé (E01-REQ-03.1)
  static const physiqueTitle = 'Ton physique visé';
  static const physiqueIntro = 'La silhouette que tu vises. Elle guidera la progression de tes charges.';
  static String physiqueName(PhysiqueTarget p) => switch (p) {
    PhysiqueTarget.sprinter => 'Sprinter',
    PhysiqueTarget.gymnast => 'Gymnaste',
    PhysiqueTarget.swimmer => 'Nageur',
    PhysiqueTarget.climber => 'Grimpeur',
    PhysiqueTarget.boxer => 'Boxeur',
    PhysiqueTarget.classicBodybuilder => 'Bodybuilder classique',
    PhysiqueTarget.rugbyPlayer => 'Rugbyman',
    PhysiqueTarget.weightlifter => 'Haltérophile',
  };
  static const saveProfile = 'Enregistrer';
  static const profileAfterImport =
      'Tes données sont reprises. Il reste ton objectif et ton physique visé : '
      'ton programme ne change pas.';
  static const profileSaveError = 'Ton profil n\'a pas pu être enregistré. Rien n\'a changé, réessaie.';

  // ——— Onboarding : points forts et faibles (E01-REQ-04)
  static const pointsTitle = 'Tes points forts et faibles';
  static const pointsIntro =
      'Un point fort prend vite : il reste en Maintenir. Un point faible suit moins : il passe en Point faible. '
      'Les autres muscles progressent.';
  static const strongPoints = 'Points forts';
  static const weakPoints = 'Points faibles';
  static const pointTakenHint = 'Un muscle déjà point fort ne peut pas être point faible, et inversement.';

  // ——— Onboarding : objectif par muscle (E01-REQ-05)
  static const muscleGoalsTitle = 'Objectif par muscle';
  static const muscleGoalsIntro = 'Il fixe les reps et le repos de chaque exercice. Hypertrophie par défaut.';
  static String muscleGoalSheetTitle(Muscle m) => 'Objectif · ${muscleName(m)}';
  static const seeProgram = 'Voir mon programme';
  static String trainingGoalName(TrainingGoal g) => switch (g) {
    TrainingGoal.strength => 'Force',
    TrainingGoal.hypertrophy => 'Hypertrophie',
    TrainingGoal.endurance => 'Endurance',
  };
  static String trainingGoalDescription(TrainingGoal g) => switch (g) {
    TrainingGoal.strength => 'Charges lourdes, 4 à 8 reps, 2 min 30 à 3 min de repos.',
    TrainingGoal.hypertrophy => '6 à 15 reps selon l\'exercice, 1 min 15 à 2 min 30 de repos.',
    TrainingGoal.endurance => 'Séries longues, 15 à 20 reps, 45 s de repos.',
  };
  static String muscleSetting(MuscleStatus status, int target, TrainingGoal goal) =>
      '${statusName(status)} · ${_count(target, 'série', 'séries')} par semaine · ${trainingGoalName(goal)}';

  // ——— Onboarding : programme proposé (E01-REQ-08 à 12)
  static const proposedTitle = 'Ton programme';
  static const proposedIntro = 'Le programme que Fluide te propose. Rien n\'est enregistré avant « Valider ».';
  static String proposedWeek(int sessions, int minutes) =>
      '${_count(sessions, 'séance', 'séances')} de $minutes min au plus';
  static String estimatedMinutes(int minutes) => 'environ $minutes min';
  static String loweredWarning(List<Muscle> muscles) =>
      'Temps court : ${_list(muscles)} ${muscles.length > 1 ? 'descendent' : 'descend'} vers le bas de '
      '${muscles.length > 1 ? 'leur' : 'sa'} fourchette.';

  /// [withDiscarded] : ceux de ces muscles qui ont aussi des exercices écartés (E01-REQ-14.17).
  static String belowRangeWarning(List<Muscle> muscles, {List<Muscle> withDiscarded = const []}) =>
      'Sous ${muscles.length > 1 ? 'leur' : 'sa'} fourchette : ${_list(muscles)}. Ta semaine est trop courte '
      'pour ${muscles.length > 1 ? 'eux' : 'lui'}. '
      '${withDiscarded.isEmpty ? '' : 'Autre cause, des exercices en douleur ou absents de ta salle : ${_list(withDiscarded)}. '}'
      'Tu peux valider quand même, ou allonger ta semaine.';

  /// Ce que la regénération retire du programme en cours (E01-REQ-14.15).
  static String retiredFormatsWarning(List<RetiredFormat> formats) =>
      'Ton nouveau programme sera tout en séries. '
      '${formats.length > 1 ? 'Retirés' : 'Retiré'} de l\'actuel : ${_join([for (final f in formats) _retiredFormat(f)])}.';
  static String _retiredFormat(RetiredFormat f) => switch (f) {
    RetiredFormat.superset => 'superset',
    RetiredFormat.emom => formatName(ExerciseFormat.emom),
    RetiredFormat.tabata => formatName(ExerciseFormat.tabata),
    RetiredFormat.amrap => formatName(ExerciseFormat.amrap),
    RetiredFormat.circuit => 'circuit',
  };
  static const plannedVolumeTitle = 'Séries par semaine';
  static String plannedVolume(int planned, int target) => '$planned / $target';
  static const validateProgram = 'Valider ce programme';
  static const refuseProgram = 'Refuser';
  static const adoptError = 'Le programme n\'a pas pu être enregistré. Rien n\'a changé, réessaie.';
  static String sessionName(SessionKind kind, String? letter) {
    final name = switch (kind) {
      SessionKind.fullBody => 'Full body',
      SessionKind.upper => 'Haut',
      SessionKind.lower || SessionKind.legs => 'Jambes',
      SessionKind.push => 'Push',
      SessionKind.pull => 'Pull',
      SessionKind.chestAbs => 'Pecs et abdos',
      SessionKind.back => 'Dos',
      SessionKind.shoulders => 'Épaules',
      SessionKind.arms => 'Bras',
    };
    return letter == null ? name : '$name $letter';
  }

  static String programName(SplitKind split) => switch (split) {
    SplitKind.fullBody => 'Full body',
    SplitKind.pushPullLegs => 'Push / Pull / Jambes',
    SplitKind.upperLower => 'Haut / Jambes',
    SplitKind.upperLowerPushPullLegs => 'Haut / Jambes + Push / Pull / Jambes',
    SplitKind.musclePerSession => 'Un muscle par séance',
    SplitKind.pushPullLegsTwice => 'Push / Pull / Jambes × 2',
  };

  // ——— Muscles et statuts
  static String statusName(MuscleStatus s) => switch (s) {
    MuscleStatus.maintain => 'Maintenir',
    MuscleStatus.progress => 'Progresser',
    MuscleStatus.weakPoint => 'Point faible',
  };

  static String _list(List<Muscle> muscles) => _join([for (final m in muscles) muscleName(m)]);

  /// « a, b et c ».
  static String _join(List<String> names) {
    if (names.length < 2) return names.join();
    return '${names.sublist(0, names.length - 1).join(', ')} et ${names.last}';
  }

  // ——— Mes données : export et import (E01-REQ-20, INV-6)
  static const myData = 'Mes données';
  static const exportData = 'Exporter mes données';
  static const exportBody = 'Toutes tes données dans un seul fichier, que tu enregistres ou envoies où tu veux.';

  /// Où vont les données hors export, selon le téléphone (E01-REQ-25.4).
  static const storageOnIphone = 'La sauvegarde iCloud de ton téléphone, si elle est active, garde aussi tes données.';
  static const storageOnAndroid = 'Sans export, tes données restent seulement sur ce téléphone.';
  static const exporting = 'Préparation du fichier…';
  static const exportError = 'L\'export n\'a pas pu aller au bout. Rien n\'a été envoyé.';
  static const importFile = 'Importer un fichier';
  static const importDuringWorkout =
      'Une séance est en cours. Termine-la ou abandonne-la pour importer un fichier : l\'import remplacerait tout, '
      'séance comprise. L\'export reste possible.';
  static const importFileBody =
      'Une sauvegarde Fluide ou l\'export de la PWA. Rien n\'est remplacé avant ta confirmation.';

  // ——— Import : aperçu
  static const importTitle = 'Importer mes données';
  static const importIntro =
      'Choisis une sauvegarde Fluide, ou le fichier exporté depuis la PWA (Réglages › Exporter mes données). '
      'Rien n\'est remplacé avant ta confirmation.';
  static const chooseFile = 'Choisir le fichier';
  static const chooseAnotherFile = 'Choisir un autre fichier';
  static const reading = 'Lecture du fichier…';
  static const previewTitle = 'Ce qui sera repris';
  static const issuesTitle = 'Ce qui ne sera pas repris';
  static const noIssues = 'Tout est repris.';
  static const importButton = 'Importer';
  static const importing = 'Import en cours…';

  static String countPrograms(int n) => _count(n, 'programme', 'programmes');
  static String countTemplates(int n) => _count(n, 'séance type', 'séances types');
  static String countTemplateItems(int n) => _count(n, 'exercice au programme', 'exercices au programme');
  static String countSessions(int n) => _count(n, 'séance passée', 'séances passées');
  static String countSets(int n) => _count(n, 'série', 'séries');
  static String countMuscles(int n) =>
      '${_count(n, 'muscle', 'muscles')} avec leur statut, leur cible et leur objectif';
  static String countPlaces(int n) => _count(n, 'lieu', 'lieux');
  static String countExerciseSettings(int n) => _count(
    n,
    'exercice réglé (favori, préférence, poulie, pile)',
    'exercices réglés (favoris, préférences, poulies, piles)',
  );
  static String countCircuits(int n) => _count(n, 'circuit', 'circuits');
  static String week(int sessions, int minutes) =>
      'Ta semaine : ${_count(sessions, 'séance', 'séances')} de $minutes min';

  // ——— Import : erreurs
  static const unreadableFileTitle = 'Fichier illisible';
  static const unreadableFileBody =
      'Le fichier est coupé ou abîmé. Exporte-le à nouveau, puis réessaie. Tes données n\'ont pas changé.';
  static const notFluideFileTitle = 'Fichier non reconnu';
  static const notFluideFileBody = 'Ni une sauvegarde Fluide ni un export de la PWA. Tes données n\'ont pas changé.';
  static const newerBackupTitle = 'Sauvegarde trop récente';
  static const newerBackupBody =
      'Sauvegarde d\'une version plus récente : mets l\'app à jour, puis réessaie. Tes données n\'ont pas changé.';
  static const pickerError = 'Le fichier n\'a pas pu être ouvert. Tes données n\'ont pas changé.';
  static const writeError = 'L\'import n\'a pas pu aller au bout. Tes données d\'avant sont gardées.';

  // ——— Import : confirmation (INV-1)
  static const replaceTitle = 'Remplacer mes données ?';
  static const replaceBody =
      'Fluide contient déjà des données. L\'import les remplace toutes par celles du fichier. '
      'Annuler ne change rien.';
  static const replace = 'Remplacer';
  static const cancel = 'Annuler';

  // ——— Import : résultat
  static const resultTitle = 'Import terminé';
  static const resultBody = 'Tes séances types, avec la charge de référence de chaque exercice :';
  static const resultNoProgram = 'Le fichier ne contenait pas de séance type.';
  static const done = 'Terminé';

  // ——— Séances types
  static const weekdays = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
  static const emptyTemplate = 'Aucun exercice';
  static const noLoad = 'sans charge';
  static const kg = 'kg';
  static const lbs = 'lbs';
  static const bodyweight = 'poids du corps';
  static const superset = 'Superset';
  static String pulley(String ratio) => 'poulie $ratio';
  static String reps(String count) => '$count reps';
  static String rounds(int n) => '$n rounds';
  static String every(String interval) => 'toutes les $interval';
  static String seconds(int s) => '$s s';
  static String minutes(int m) => '$m min';
  static String minutesSeconds(int m, String s) => '$m min $s';
  static String formatName(ExerciseFormat f) => switch (f) {
    ExerciseFormat.series => 'Séries',
    ExerciseFormat.emom => 'EMOM',
    ExerciseFormat.tabata => 'Tabata',
    ExerciseFormat.amrap => 'AMRAP',
  };

  // ——— Lancer une séance (E02)
  static const launch = 'Lancer';
  static String launchTemplate(String name) => 'Lancer $name';
  static const workoutInProgress = 'Séance en cours';
  static const resume = 'Reprendre';
  static const launchError = 'La séance n\'a pas pu être lancée. Rien n\'a été créé, réessaie.';
  static const launchEmptyTemplate = 'Cette séance type n\'a aucun exercice.';

  // ——— Séance : série à faire
  static const workoutClose = 'Revenir à l\'accueil (la séance reste en cours)';
  static String setOf(int n, int total) => 'Série $n / $total';
  static const load = 'Charge';
  static const repsLabel = 'Reps';
  static const rpeLabel = 'Effort ressenti (RPE), facultatif';
  static String rpeChip(int rpe) => 'RPE $rpe';
  static const lighter = 'Moins lourd';
  static const heavier = 'Plus lourd';
  static const fewerReps = 'Une rep de moins';
  static const moreReps = 'Une rep de plus';
  static const setDone = 'Série faite';
  static const previousExercise = 'Exercice précédent';
  static const nextExercise = 'Exercice suivant';
  static const doneSetsTitle = 'Séries notées';
  static const tapToCorrect = 'Touche une série pour la corriger.';
  static String plannedReps(String reps) => 'Prévu : $reps';
  static const noteError = 'La série n\'a pas pu être notée. Elle est toujours là, réessaie.';
  static const saveError = 'Le changement n\'a pas pu être enregistré. Réessaie.';
  static const formatComingTitle = 'Format à venir';
  static const formatComingBody =
      'Les circuits en séries arrivent dans une prochaine version. '
      'Fais-le à part pour l\'instant, puis passe à la suite.';
  static const next = 'Suivant';
  static String setLine(String load, int reps, double? rpe) =>
      rpe == null ? '$load × $reps' : '$load × $reps · RPE ${_rpe(rpe)}';
  static String exerciseProgress(int done, int total) => '$done / $total';

  // ——— Séance : remplacer un exercice et favori (story 2.2)
  static const replaceExercise = 'Remplacer';
  static const replaceExerciseTitle = 'Remplacer l\'exercice';
  static String replaceSubtitle(String name) => 'À la place de $name. Tu diras ensuite pourquoi.';
  static const sameMovementTitle = 'Même mouvement, autre matériel';
  static String otherExercisesFor(Muscle? muscle) =>
      muscle == null ? 'Autres exercices' : 'Autres exercices pour ${musclePhrase(muscle)}';
  static const nothingElseTitle = 'Rien d\'autre ici';
  static String nothingElseBody(Muscle? muscle) =>
      'Aucun autre exercice${muscle == null ? '' : ' pour ${musclePhrase(muscle)}'}, hors ceux marqués douleur. '
      'Attends que la machine se libère.';
  static const waitForMachine = 'Attendre la machine';
  static const favorite = 'favori';
  static const neverDone = 'jamais fait';
  static String doneOn(DateTime date, int sets, String load) =>
      'fait le ${date.day} ${months[date.month - 1]}, $sets × $load';
  static const whyTitle = 'Pourquoi ?';
  static String whySubtitle(String name) => '$name à la place.';
  static const reasonMachineTaken = 'Machine prise';
  static const reasonMachineTakenBody = 'Pour cette séance seulement.';
  static const reasonPreferred = 'Je préfère celui-ci';
  static String reasonPreferredBody(String origin, String template) =>
      'Il remplace $origin dans $template dès la prochaine fois.';
  static String reasonPreferredBackBody(String template) => 'Il reste dans $template, comme prévu.';
  static const back = 'Retour';
  static String replacedForSession(String name) => '$name à la place, pour cette séance seulement';
  static String replacedInTemplate(String name, String origin, String template) =>
      '$name remplace $origin dans $template dès la prochaine fois';
  static String replacedBack(String name) => 'Retour à $name';
  static const addFavorite = 'Mettre en favori';
  static const removeFavorite = 'Retirer des favoris';
  static String favoriteOn(String name) => '$name en favori';
  static String favoriteKept(String name, String template) => '$name en favori, gardé dans $template';
  static String favoriteOff(String name) => '$name retiré des favoris';
  static String favoriteOffNotKept(String name, String template) =>
      '$name retiré des favoris : $template garde son exercice';
  static const replaceError =
      'Le remplacement n\'a pas pu être enregistré. L\'exercice d\'origine est gardé, réessaie.';
  static const replacementsError = 'Les exercices de remplacement n\'ont pas pu être lus. Réessaie.';

  // ——— Réglages : mouvements à faire progresser
  static const focusSettingsRow = 'Mouvements à faire progresser';
  static String focusCount(int n, int max) => '$n sur $max';

  // ——— Réglages › À faire progresser (E03, story 3.3)
  static const focusTitle = 'À faire progresser';
  static String focusHelp(int max) =>
      'Jusqu\'à $max mouvements. Ils passent en tête de leur séance, frais, et leur charge monte dès qu\'une série '
      'touche le haut de la fourchette. Pour tous les exercices, une série au-delà de la fourchette fait monter la '
      'charge à la séance suivante, recalée d\'après ce que tu as fait.';
  static const focusEmpty = 'Aucun mouvement prioritaire pour l\'instant.';
  static const focusLoadError = 'Tes mouvements à faire progresser n\'ont pas pu être lus.';
  static String inTemplate(String template) => 'dans $template';
  static const inNoTemplate = 'dans aucune séance type';
  static String focusNext(String load, int reps) => 'Prochaine : $load × $reps';
  static const focusRemove = 'Retirer';
  static String focusRemoveLabel(String name) => 'Retirer $name';
  static String focusRemoved(String name) => '$name retiré';
  static const focusRemoveError = 'Le mouvement n\'a pas pu être retiré. Réessaie.';
  static const focusPick = 'Choisir un mouvement';
  static String focusWillLeave(String name) => '$name sera retiré';

  // ——— Réglages › À faire progresser › Choisir un mouvement
  static const focusPickSubtitle = 'Pas au programme : il entre en tête de la séance qui travaille le plus ce muscle.';
  static const searchExercise = 'Chercher un exercice';
  static const noExerciseFound = 'Aucun exercice ne correspond.';
  static const alreadyChosen = 'déjà choisi';
  static const inProgram = 'au programme';
  static String focusAddedTo(String name, String template) => '$name ajouté en tête de $template';
  static String focusChosen(String name) => '$name à faire progresser';
  static const focusChooseError = 'Le choix n\'a pas pu être enregistré. Rien n\'a changé, réessaie.';

  // ——— Matériel et muscles
  static String equipmentName(Equipment e) => switch (e) {
    Equipment.barbell => 'Barre',
    Equipment.dumbbell => 'Haltères',
    Equipment.cable => 'Poulie',
    Equipment.machine => 'Machine',
    Equipment.smith => 'Smith',
    Equipment.kettlebell => 'Kettlebell',
    Equipment.band => 'Élastique',
    Equipment.bodyweight => 'Poids du corps',
  };

  static String muscleName(Muscle m) => switch (m) {
    Muscle.chest => 'Pecs',
    Muscle.back => 'Dos',
    Muscle.shoulders => 'Épaules',
    Muscle.biceps => 'Biceps',
    Muscle.triceps => 'Triceps',
    Muscle.quads => 'Quadris',
    Muscle.hamstrings => 'Ischios',
    Muscle.glutes => 'Fessiers',
    Muscle.calves => 'Mollets',
    Muscle.abs => 'Abdos',
    Muscle.forearms => 'Avant-bras',
    Muscle.warmup => 'Échauffement',
    Muscle.mobility => 'Mobilité',
  };

  /// Le muscle avec son article : « les pecs », « le dos », « l'échauffement ».
  static String musclePhrase(Muscle m) => switch (m) {
    Muscle.back => 'le dos',
    Muscle.warmup => 'l\'échauffement',
    Muscle.mobility => 'la mobilité',
    _ => 'les ${muscleName(m).toLowerCase()}',
  };

  // ——— Séance : repos (AD-10)
  static const rest = 'Repos';
  static String thenExercise(String name) => 'Ensuite $name';
  static String thenSet(int n, int total) => 'Ensuite série $n / $total';
  static const restOver = 'À toi';
  static const minus15 = '−15 s';
  static const plus15 = '+15 s';
  static const shortenRest = 'Raccourcir le repos de 15 secondes';
  static const extendRest = 'Allonger le repos de 15 secondes';
  static const skipRest = 'Passer';
  static const startSet = 'Lancer la série';
  static const restOverTitle = 'Repos terminé';
  static const restOverBody = 'À toi : série suivante.';

  // ——— Séance : sons des chronos (E02-REQ-54 à 57)
  /// Titre d'une notification qui part avec les clics, 5 s avant la fin qu'annonce [title].
  static String inFiveSeconds(String title) => '$title dans 5 s';

  /// Canaux de notification, visibles dans les réglages d'Android : un par son.
  static const timerEndCountdownChannelName = 'Fin de chrono, avec les clics';
  static const timerEndCountdownChannelDescription = 'Cinq clics puis le son de fin d\'un repos ou d\'un chrono.';
  static const timerEndChannelName = 'Fin de chrono';
  static const timerEndChannelDescription = 'Le son de fin d\'un repos ou d\'un chrono, sans les clics.';
  static const phaseChangeCountdownChannelName = 'Changement de phase, avec les clics';
  static const phaseChangeCountdownChannelDescription =
      'Cinq clics puis le son court d\'un changement de phase, en EMOM et en Tabata.';
  static const phaseChangeChannelName = 'Changement de phase';
  static const phaseChangeChannelDescription =
      'Le son court d\'un changement de phase, en EMOM et en Tabata, sans les clics.';

  // ——— Séance : EMOM et Tabata (E07)
  /// Ce qu'est le format, avant « Lancer le chrono » (E07-REQ-30).
  static String emomExplained(int reps, String every) =>
      'EMOM : au début de chaque intervalle de $every, fais tes $reps reps ; le reste de l\'intervalle sert de repos. '
      'Chaque round se note tout seul à la fin de l\'intervalle.';
  static String tabataExplained(String work, String off) =>
      'Tabata : $work d\'effort, autant de reps que prévu, puis $off de repos, round après round. '
      'Chaque round se note tout seul à la fin de l\'effort.';
  static String tabataMovesExplained(int moves, String work, String off) =>
      'Tabata de $moves mouvements, un par round : $work d\'effort, $off pour changer. '
      'Chaque round se note tout seul à la fin de l\'effort.';
  static const roundsFixLater = 'Touche un round noté pour le corriger.';
  static String emomSettings(int rounds, String every) => '$rounds rounds · toutes les $every';
  static String tabataSettings(int rounds, String work, String off) => '$rounds rounds · $work / $off';
  static const movesTitle = 'Mouvements';
  static const roundReps = 'Reps par round';
  static const startClock = 'Lancer le chrono';
  static String clockRunningElsewhere(String name) => 'Le chrono de $name tourne encore : arrête-le d\'abord.';
  static const clockRunningError = 'Un autre chrono tourne encore. Arrête-le avant d\'en lancer un.';
  static const roundsError = 'Les rounds finis n\'ont pas pu être notés. Fluide réessaie à la seconde suivante.';
  static String intervalRoundOf(int round, int rounds) => 'Round $round / $rounds';
  static const effortPhase = 'Effort';
  static const restPhase = 'Repos';
  static String minuteOf(int round, int rounds) => 'Minute $round / $rounds';
  static const nowMove = 'Maintenant';
  static const nextMove = 'Ensuite';
  static const lastRoundDone = 'Dernier round fait';
  static String roundsNoted(int n) => _count(n, 'round noté', 'rounds notés');
  static const roundsTitle = 'Rounds notés';
  static const stopClock = 'Arrêter le chrono';
  static const stopClockTitle = 'Arrêter le chrono ?';
  static String stopClockBody(int noted) => noted == 0
      ? 'Aucun round fini pour l\'instant : rien ne sera noté.'
      : '${roundsNoted(noted)} : ${noted > 1 ? 'ils restent' : 'il reste'}. Le round en cours n\'est pas noté.';
  static const continueClock = 'Continuer';
  static String roundsDoneTitle(int n, int planned) => '$n / $planned rounds faits';
  static const skipFormat = 'Passer ce format';
  static String correctRoundSubtitle(String exercise, int n) => '$exercise · round $n';
  static const removeRound = 'Retirer le round';

  /// Textes des bips (notifications) d'un chrono.
  static String restBeepBody(int round, int rounds, String? nextMove) =>
      'Round $round / $rounds fait.${nextMove == null ? '' : ' Ensuite : $nextMove.'}';
  static String effortBeepBody(int round, int rounds, String move) => 'Round $round / $rounds : $move.';
  static const clockOverTitle = 'Chrono terminé';
  static String clockOverBody(String name, int rounds) => '$name : ${_count(rounds, 'round', 'rounds')}.';

  /// Reps par round de la prochaine fois sous un EMOM ou un Tabata du bilan (E07-REQ-19).
  static String nextRoundReps(int reps, String? load) =>
      'Prochaine fois : $reps reps par round${load == null ? '' : ' · $load'}';

  // ——— Séance : AMRAP (E07-REQ-12, 13, 20, 30)
  static const amrapExplained =
      'AMRAP : enchaîne les exercices sans repos, et fais autant de tours que possible avant la fin du temps.';
  static String amrapSettings(String time, int exercises) => '$time · ${_count(exercises, 'exercice', 'exercices')}';
  static String amrapTarget(int n) => _count(n, 'tour visé', 'tours visés');
  static const amrapSetUp = 'Touche un exercice pour régler sa charge et ses reps.';
  static const amrapReps = 'Reps par tour';
  static const startAmrap = 'Lancer l\'AMRAP';
  static String amrapRoundOf(int round, int? target) =>
      target == null ? 'Tour $round' : 'Tour $round · ${amrapTarget(target)}';
  static const amrapCircuit = 'Circuit';
  static const amrapExerciseDone = 'Exercice fait';
  static const amrapRoundDone = 'Tour fait';
  static String amrapNext(String name) => 'Ensuite $name, sans repos.';
  static String amrapNextRound(String name) => 'Ensuite tour suivant : $name, sans repos.';
  static String amrapRounds(int n) => _count(n, 'tour fait', 'tours faits');
  static const stopAmrap = 'Arrêter l\'AMRAP';
  static const stopAmrapTitle = 'Arrêter l\'AMRAP ?';
  static String stopAmrapBody(int rounds) => rounds == 0
      ? 'Aucun tour fini pour l\'instant : rien ne sera noté.'
      : '${amrapRounds(rounds)} : ${rounds > 1 ? 'ils restent' : 'il reste'}. Le tour en cours ne compte pas.';
  static const amrapEndError =
      'La fin de l\'AMRAP n\'a pas pu être enregistrée. Fluide réessaie à la seconde suivante.';
  static const amrapOverTitle = 'AMRAP terminé';
  static const amrapOverBody = 'Pose ta charge : les tours finis sont notés.';
  static String correctAmrapSubtitle(String exercise, int n) => '$exercise · tour $n';
  static const removeAmrapRound = 'Retirer ce tour du circuit';

  /// Tours visés la prochaine fois sous un exercice d'AMRAP du bilan (E07-REQ-20).
  static String nextAmrap(int rounds, String? load) =>
      'Prochaine fois : ${_count(rounds, 'tour', 'tours')}${load == null ? '' : ' · $load'}';

  // ——— Séance : superset (E07-REQ-15, 16)
  static const triset = 'Triset';
  static String roundOf(int n, int total) => n >= total ? 'Dernier tour · $n / $total' : 'Tour $n / $total';
  static String startRound(int n) => 'Lancer le tour $n';
  static const roundDone = 'Fait';
  static const roundUpcoming = 'À venir';
  static const roundFinished = 'Fini';
  static String chainWith(String name) => 'Enchaîne avec $name, sans repos.';
  static String restThenRound(String rest, int round) => 'Puis repos $rest, et tour $round.';
  static String restThenExercise(String rest, String name) => 'Puis repos $rest, et $name.';
  static const lastRound = 'Dernier tour.';
  static const lastSetOfWorkout = 'Dernière série de la séance.';
  static String roundTileCorrect(String name) => 'Corriger $name';

  // ——— Séance : corriger une série (E02-REQ-08)
  static const correctSetTitle = 'Corriger la série';
  static String correctSetSubtitle(String exercise, int n) => '$exercise · série $n';
  static const save = 'Enregistrer';
  static const removeSet = 'Retirer la série';

  // ——— Séance : fin
  static const allSetsDone = 'Toutes les séries faites';
  static const allSetsDoneBody = 'Termine la séance pour l\'enregistrer et retenir tes charges.';
  static const finish = 'Terminer la séance';
  static const finishTitle = 'Terminer la séance ?';
  static const finishBody =
      'La séance est enregistrée, et Fluide écrit dans tes séances types la charge et les reps de la prochaine fois.';
  static const finishNoSets = 'Aucune série notée : il n\'y a rien à enregistrer. Abandonne la séance pour en sortir.';
  static const keepGoing = 'Continuer la séance';
  static const finishError = 'La séance n\'a pas pu être enregistrée. Elle est toujours en cours, rien n\'est perdu.';
  static const abandon = 'Abandonner la séance';
  static const abandonTitle = 'Abandonner la séance ?';
  static const abandonBody =
      'La séance et ses séries sont supprimées. Tes séances types et tes charges ne changent pas.';
  static const abandonConfirm = 'Abandonner';
  static const abandonError = 'La séance n\'a pas pu être supprimée. Réessaie.';

  // ——— Bilan (E02-REQ-23)
  static const summaryTitle = 'Séance terminée';

  /// Charge et reps de la prochaine fois sous un exercice du bilan (E03-REQ-15) : « Prochaine fois : 42,5 kg × 8 ».
  static String nextTime(String load, int reps) => 'Prochaine fois : $load × $reps';

  /// Raison d'une charge gardée par un rapport du physique visé, sous « Prochaine fois » (E03-REQ-12.1) :
  /// « Charge gardée : rapport jambes / pecs ».
  static String ratioKept(MuscleGroup group) => 'Charge gardée : rapport ${muscleGroupName(group)} / pecs';
  static String muscleGroupName(MuscleGroup group) => switch (group) {
    MuscleGroup.arms => 'bras',
    MuscleGroup.back => 'dos',
    MuscleGroup.chest => 'pecs',
    MuscleGroup.legs => 'jambes',
  };
  static const backHome = 'Retour à l\'accueil';
  static const months = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];
  static String date(DateTime d) => '${weekdays[d.weekday - 1]} ${d.day} ${months[d.month - 1]} ${d.year}';
  static String summarySets(int n) => _count(n, 'série', 'séries');

  static String _rpe(double rpe) =>
      rpe == rpe.roundToDouble() ? rpe.toInt().toString() : rpe.toString().replaceAll('.', ',');

  // ——— Raisons des rejets (INV-4, E01-REQ-17)
  static String issue(ImportIssue i) => switch (i.kind) {
    ImportIssueKind.unknownExercise => _unknownExercise(i),
    ImportIssueKind.unreadable => _unreadable(i),
    ImportIssueKind.notImported => _notImported(i),
  };

  static String _unknownExercise(ImportIssue i) {
    final cited = [
      if (i.templateItemCount > 0) _count(i.templateItemCount, 'exercice de séance type', 'exercices de séance type'),
      if (i.sessionCount > 0) _count(i.sessionCount, 'séance passée', 'séances passées'),
    ];
    final where = cited.isEmpty ? 'cité nulle part' : 'cité par ${cited.join(' et ')}';
    return '« ${i.subject} » : exercice absent du catalogue de la v1, $where.';
  }

  static String _unreadable(ImportIssue i) {
    final s = i.subject;
    return switch (i.field!) {
      UnreadableField.setWeight => '« $s » : charge illisible, ${_count(i.count, 'série rejetée', 'séries rejetées')}.',
      UnreadableField.setReps => '« $s » : reps illisibles, ${_count(i.count, 'série rejetée', 'séries rejetées')}.',
      UnreadableField.setRpe =>
        '« $s » : RPE illisible, ${_count(i.count, 'série gardée', 'séries gardées')} sans RPE.',
      UnreadableField.itemWeight =>
        '« $s » : charge de référence illisible, ${_count(i.count, 'exercice gardé', 'exercices gardés')} sans charge.',
      UnreadableField.format => '« $s » : format inconnu, ${_count(i.count, 'exercice rejeté', 'exercices rejetés')}.',
      UnreadableField.sessionDate =>
        '${s.isEmpty ? 'Séance' : '« $s »'} : date illisible, ${_count(i.count, 'séance rejetée', 'séances rejetées')}.',
      UnreadableField.exerciseReference =>
        'Exercice introuvable dans l\'export : ${_count(i.count, 'élément rejeté', 'éléments rejetés')}.',
      UnreadableField.muscleSetting => '« $s » : réglage du muscle illisible, non repris.',
      UnreadableField.place => 'Lieu « ${_placeName(s)} » : réglage illisible, le défaut de la PWA est pris.',
      UnreadableField.equipment => '« $s » : matériel illisible, celui du catalogue est pris.',
      UnreadableField.circuitSetting =>
        '« $s » : muscle ou matériel du circuit illisible, épaules ou barre pris par défaut.',
      UnreadableField.sessionPlace => '« $s » : lieu de la séance illisible, la salle est prise.',
      UnreadableField.sessionFeeling => '« $s » : ressenti illisible, séance gardée sans ressenti.',
      UnreadableField.exercise =>
        'Exercice illisible dans l\'export : ${_count(i.count, 'exercice rejeté', 'exercices rejetés')}.',
      UnreadableField.template =>
        'Programme « $s » : séance type illisible, ${_count(i.count, 'séance type rejetée', 'séances types rejetées')}.',
      UnreadableField.templateItem =>
        'Séance type « $s » : exercice illisible, ${_count(i.count, 'exercice rejeté', 'exercices rejetés')}.',
      UnreadableField.supersetSize =>
        'Séance type « $s » : un superset lie trois exercices au plus, ${_count(i.count, 'exercice sorti', 'exercices sortis')} du superset.',
      UnreadableField.sessionEntry =>
        '${s.isEmpty ? 'Séance' : '« $s »'} : exercice illisible, ${_count(i.count, 'exercice rejeté', 'exercices rejetés')}.',
      UnreadableField.workoutSet => '« $s » : série illisible, ${_count(i.count, 'série rejetée', 'séries rejetées')}.',
    };
  }

  static String _placeName(String key) => switch (PlaceKind.fromKey(key)) {
    final kind? => placeName(kind),
    null => key,
  };

  static String _notImported(ImportIssue i) => switch (i.category!) {
    NotImportedCategory.dailyHabits => 'Pas du jour et habitudes : pas encore dans la v1.',
    NotImportedCategory.ropePlan => 'Plan corde : pas encore dans la v1.',
    NotImportedCategory.blocks =>
      'Blocs (passés, en cours, semaine de bloc et deload des séances) : ils reviennent avec le suivi des blocs.',
    NotImportedCategory.returnAfterBreak => 'Reprise après pause : elle revient avec la semaine qui s\'adapte.',
    NotImportedCategory.activeWorkout => 'Séance en cours non terminée : seules les séances terminées sont reprises.',
    NotImportedCategory.recentExercises => 'Exercices récents : la liste se refait à l\'usage.',
    NotImportedCategory.profile =>
      'Profil (prénom, âge, taille, poids, objectif, niveau, échauffement) : il revient avec l\'onboarding.',
    NotImportedCategory.lastPlace => 'Dernier lieu choisi : il revient avec les lieux et le matériel.',
    NotImportedCategory.focusExercises =>
      'Mouvements à faire progresser (${i.count}) : ils reviennent avec la progression des charges.',
    NotImportedCategory.exerciseNotes => 'Notes d\'exercices (${i.count}) : pas encore de place dans la v1.',
    NotImportedCategory.programOrigin =>
      'Type de programme généré et origine des programmes partagés : la génération revient avec l\'onboarding.',
    NotImportedCategory.suggestedLoads =>
      'Charge proposée après chaque séance passée : la progression la recalculera. '
          'Les charges de tes séances types sont reprises.',
  };

  static String _count(int n, String one, String many) => '$n ${n > 1 ? many : one}';
}
