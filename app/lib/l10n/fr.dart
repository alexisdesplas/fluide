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
  static const lighter = 'Moins';
  static const heavier = 'Plus';
  static const placeAround = 'Autour';
  static const placeAroundCaption =
      'Un développé couché demande un banc, une traction une barre : sans eux, l\'exercice n\'est pas proposé.';
  static const save = 'Enregistrer';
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
