// Tous les textes affichés, en français, et la raison de chaque rejet de l'import.
// Le code reste en anglais ; seul ce fichier parle la langue de l'utilisateur.

import 'package:fluide_engine/fluide_engine.dart';

import '../pwa_import/import_issue.dart';

abstract final class Fr {
  static const appTitle = 'Fluide';

  // ——— Accueil
  static const homeTitle = 'Fluide';
  static const homeEmptyTitle = 'Pas encore de programme';
  static const homeEmptyBody =
      'Reprends tes réglages, ton programme, tes charges et ton historique depuis la PWA Fluide : '
      'dans la PWA, Réglages › Exporter mes données, puis choisis ce fichier ici.';
  static const importFromPwa = 'Importer depuis la PWA';
  static const homeLoadError = 'Tes séances types n\'ont pas pu être lues.';
  static String otherPrograms(int n) => n == 1 ? '1 autre programme enregistré' : '$n autres programmes enregistrés';
  static const editProgram = 'Modifier mon programme';
  static const tapExerciseHint = 'Touche un exercice pour le changer.';

  /// Indication du lecteur d'écran sur un exercice de séance type qu'on peut toucher.
  static const changeExerciseHint = 'Changer d\'exercice';

  // ——— Changer un exercice d'une séance type (E01-REQ-13)
  static const replaceExerciseTitle = 'Changer d\'exercice';
  static String replaceExerciseIntro(String current, Muscle muscle) =>
      'À la place de « $current ». Les exercices ${muscleName(muscle)} du catalogue, les plus courants d\'abord.';
  static const searchCatalogue = 'Rechercher dans tout le catalogue';
  static const noExerciseFound = 'Aucun exercice du catalogue ne porte ce nom.';
  static const replaceConfirmTitle = 'Remplacer cet exercice ?';
  static String replaceConfirmBody(String from, String to, String template, String prescription) =>
      '« $to » remplace « $from » dans $template${prescription.isEmpty ? '' : ', en $prescription'}, '
      'sans charge de référence.';
  static const confirm = 'Confirmer';
  static const replaceExerciseError =
      'L\'exercice n\'a pas pu être remplacé. Ta séance type n\'a pas changé, réessaie.';
  static const replaceExerciseLoadError = 'Cet exercice n\'a pas pu être lu. Ta séance type n\'a pas changé.';
  static String exerciseDetail(Muscle muscle, Equipment equipment) =>
      '${muscleName(muscle)} · ${equipmentName(equipment)}';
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

  // ——— Bienvenue (E01-REQ-01.1, 01.4)
  static const welcomeTitle = 'Bienvenue dans Fluide';
  static const welcomeBody =
      'Fluide construit ton programme à partir de ta semaine, de ton objectif et de tes muscles. '
      'Tout reste sur ton téléphone, même sans connexion.';
  static const createProgram = 'Créer mon programme';
  static const importBackup = 'Importer une sauvegarde';
  static const welcomeImportHint = 'Tu utilisais la PWA Fluide ? Reprends tes données au lieu de repartir de zéro.';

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
  static String belowRangeWarning(List<Muscle> muscles) =>
      'Sous ${muscles.length > 1 ? 'leur' : 'sa'} fourchette : ${_list(muscles)}. Ta semaine est trop courte '
      'pour ${muscles.length > 1 ? 'eux' : 'lui'}. Tu peux valider quand même, ou allonger ta semaine.';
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
  static String statusName(MuscleStatus s) => switch (s) {
    MuscleStatus.maintain => 'Maintenir',
    MuscleStatus.progress => 'Progresser',
    MuscleStatus.weakPoint => 'Point faible',
  };

  static String _list(List<Muscle> muscles) {
    final names = [for (final m in muscles) muscleName(m)];
    if (names.length < 2) return names.join();
    return '${names.sublist(0, names.length - 1).join(', ')} et ${names.last}';
  }

  // ——— Import : aperçu
  static const importTitle = 'Importer depuis la PWA';
  static const importIntro =
      'Choisis le fichier exporté depuis la PWA (Réglages › Exporter mes données). '
      'Rien n\'est remplacé avant ta confirmation, et rien ne quitte ton téléphone.';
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
      'Le fichier est coupé ou abîmé. Exporte-le à nouveau depuis la PWA, puis réessaie. Tes données n\'ont pas changé.';
  static const notPwaExportBody = 'Ce fichier n\'est pas un export de la PWA Fluide. Tes données n\'ont pas changé.';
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
  static const resultNoProgram = 'L\'export ne contenait pas de séance type.';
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
      UnreadableField.sessionEntry =>
        '${s.isEmpty ? 'Séance' : '« $s »'} : exercice illisible, ${_count(i.count, 'exercice rejeté', 'exercices rejetés')}.',
      UnreadableField.workoutSet => '« $s » : série illisible, ${_count(i.count, 'série rejetée', 'séries rejetées')}.',
    };
  }

  static String _placeName(String key) => switch (PlaceKind.fromKey(key)) {
    PlaceKind.gym => 'Salle',
    PlaceKind.home => 'Chez moi',
    PlaceKind.street => 'Street',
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
