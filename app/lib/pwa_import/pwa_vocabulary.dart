// Valeurs du format PWA (en français, js/store.js) → valeurs du modèle v1 (en anglais).
// Seul le traducteur lit ce fichier (AD-11).

import 'package:fluide_engine/fluide_engine.dart';

const Map<String, Muscle> pwaMuscles = {
  'Pecs': Muscle.chest,
  'Dos': Muscle.back,
  'Épaules': Muscle.shoulders,
  'Biceps': Muscle.biceps,
  'Triceps': Muscle.triceps,
  'Quadris': Muscle.quads,
  'Ischios': Muscle.hamstrings,
  'Fessiers': Muscle.glutes,
  'Mollets': Muscle.calves,
  'Abdos': Muscle.abs,
  'Avant-bras': Muscle.forearms,
  'Échauffement': Muscle.warmup,
  'Mobilité': Muscle.mobility,
};

/// `STATUS` : maintien, focus (« Progresser »), faible (« Point faible »).
const Map<String, MuscleStatus> pwaStatuses = {
  'maintien': MuscleStatus.maintain,
  'focus': MuscleStatus.progress,
  'faible': MuscleStatus.weakPoint,
};

/// Cible par défaut de chaque statut (`STATUS[...].def`), quand la matrice n'en donne pas.
const Map<MuscleStatus, int> pwaDefaultTargets = {
  MuscleStatus.maintain: 6,
  MuscleStatus.progress: 12,
  MuscleStatus.weakPoint: 18,
};

/// `GOALS` ; un muscle sans objectif est en hypertrophie (`goalOf`).
const Map<String, TrainingGoal> pwaGoals = {
  'force': TrainingGoal.strength,
  'hypertrophie': TrainingGoal.hypertrophy,
  'endurance': TrainingGoal.endurance,
};
const TrainingGoal pwaDefaultGoal = TrainingGoal.hypertrophy;

/// `EQUIPS` ; un exercice sans matériel est à la barre (`migrate`).
const Map<String, Equipment> pwaEquipment = {
  'barre': Equipment.barbell,
  'halteres': Equipment.dumbbell,
  'poulie': Equipment.cable,
  'machine': Equipment.machine,
  'smith': Equipment.smith,
  'kettlebell': Equipment.kettlebell,
  'elastique': Equipment.band,
  'pdc': Equipment.bodyweight,
};
const Equipment pwaDefaultEquipment = Equipment.barbell;

/// `GEAR` : familles de matériel d'un lieu → matériel qu'elles couvrent. « machine » couvre machines, poulies et Smith.
const Map<String, List<Equipment>> pwaGearFamilies = {
  'machine': [Equipment.machine, Equipment.cable, Equipment.smith],
  'barre': [Equipment.barbell],
  'halteres': [Equipment.dumbbell],
  'kettlebell': [Equipment.kettlebell],
  'elastique': [Equipment.band],
  'pdc': [Equipment.bodyweight],
};

/// `EXTRAS` : matériel annexe d'un lieu. Les clés de la PWA sont déjà en anglais.
const Set<String> pwaExtras = {'bench', 'incline', 'pullup', 'dips', 'rings', 'chair'};

/// `PREFS`.
const Map<String, Preference> pwaPreferences = {
  'aime': Preference.favorite,
  'neutre': Preference.neutral,
  'evite': Preference.dislike,
  'douleur': Preference.pain,
};

/// `FORMATS` et AMRAP ; un élément sans format est en séries classiques.
const Map<String, ExerciseFormat> pwaFormats = {
  'series': ExerciseFormat.series,
  'emom': ExerciseFormat.emom,
  'tabata': ExerciseFormat.tabata,
  'amrap': ExerciseFormat.amrap,
};
const ExerciseFormat pwaDefaultFormat = ExerciseFormat.series;

/// `PLACES` ; une séance sans lieu s'est faite à la salle.
const Map<String, PlaceKind> pwaPlaces = {'gym': PlaceKind.gym, 'home': PlaceKind.home, 'street': PlaceKind.street};
const PlaceKind pwaDefaultPlace = PlaceKind.gym;

/// Ressenti de fin de séance (`FEELING`).
const Map<String, Feeling> pwaFeelings = {'dur': Feeling.hard, 'ok': Feeling.ok, 'top': Feeling.great};

/// Lieux par défaut de la PWA (`defaultPlaces`), quand l'export n'en a pas.
class PwaPlaceDefaults {
  const PwaPlaceDefaults({
    required this.gear,
    required this.dumbbells,
    required this.kettlebells,
    required this.barbellMax,
    required this.extras,
  });

  final List<String> gear;
  final List<double>? dumbbells;
  final List<double>? kettlebells;
  final double? barbellMax;
  final List<String> extras;
}

const Map<PlaceKind, PwaPlaceDefaults> pwaDefaultPlaces = {
  PlaceKind.gym: PwaPlaceDefaults(
    gear: ['machine', 'barre', 'halteres', 'kettlebell', 'elastique', 'pdc'],
    dumbbells: null,
    kettlebells: null,
    barbellMax: null,
    extras: ['bench', 'incline', 'pullup', 'dips', 'rings', 'chair'],
  ),
  PlaceKind.home: PwaPlaceDefaults(
    gear: ['halteres', 'pdc'],
    dumbbells: [5],
    kettlebells: [],
    barbellMax: null,
    extras: ['chair'],
  ),
  PlaceKind.street: PwaPlaceDefaults(
    gear: ['pdc'],
    dumbbells: [],
    kettlebells: [],
    barbellMax: null,
    extras: ['pullup', 'dips'],
  ),
};

/// Ta semaine au seed de la PWA : 4 séances ; 60 minutes quand le temps n'a jamais été réglé.
const int pwaDefaultSessionsPerWeek = 4;
const int pwaDefaultMinutesPerSession = 60;
