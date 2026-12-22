// Énumérations du domaine, partagées par tous les epics.
// Chaque valeur a une clé stable en anglais, en snake_case : c'est elle qui est stockée en base et dans les fichiers.

/// Une valeur d'énumération stockée par sa clé.
abstract interface class KeyedEnum {
  String get key;
}

T? _fromKey<T extends KeyedEnum>(List<T> values, String? key) {
  for (final value in values) {
    if (value.key == key) return value;
  }
  return null;
}

/// Groupe musculaire d'un exercice. Les dix premiers forment la matrice Fluide ;
/// avant-bras, échauffement et mobilité sont des groupes du catalogue hors objectif.
enum Muscle implements KeyedEnum {
  chest('chest'),
  back('back'),
  shoulders('shoulders'),
  biceps('biceps'),
  triceps('triceps'),
  quads('quads'),
  hamstrings('hamstrings'),
  glutes('glutes'),
  calves('calves'),
  abs('abs'),
  forearms('forearms'),
  warmup('warmup'),
  mobility('mobility');

  const Muscle(this.key);
  @override
  final String key;

  /// Les muscles dont les séries comptent dans l'objectif de la semaine.
  static const tracked = [chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, abs];

  bool get isTracked => tracked.contains(this);

  static Muscle? fromKey(String? key) => _fromKey(values, key);
}

/// Matériel requis par un exercice.
enum Equipment implements KeyedEnum {
  barbell('barbell'),
  dumbbell('dumbbell'),
  cable('cable'),
  machine('machine'),
  smith('smith'),
  kettlebell('kettlebell'),
  band('band'),
  bodyweight('bodyweight');

  const Equipment(this.key);
  @override
  final String key;

  /// Machines et poulies se lisent en lbs, comme sur la pile.
  bool get readsInLbs => this == machine || this == cable;

  static Equipment? fromKey(String? key) => _fromKey(values, key);
}

/// Statut d'un muscle dans les réglages Fluide : il fixe le volume de la semaine.
enum MuscleStatus implements KeyedEnum {
  maintain('maintain'),
  progress('progress'),
  weakPoint('weak_point');

  const MuscleStatus(this.key);
  @override
  final String key;

  static MuscleStatus? fromKey(String? key) => _fromKey(values, key);
}

/// Objectif d'un muscle : il fixe les reps et le repos de ses séries.
enum TrainingGoal implements KeyedEnum {
  strength('strength'),
  hypertrophy('hypertrophy'),
  endurance('endurance');

  const TrainingGoal(this.key);
  @override
  final String key;

  static TrainingGoal? fromKey(String? key) => _fromKey(values, key);
}

/// Format d'un exercice dans une séance type ou une séance.
enum ExerciseFormat implements KeyedEnum {
  series('series'),
  emom('emom'),
  tabata('tabata'),
  amrap('amrap');

  const ExerciseFormat(this.key);
  @override
  final String key;

  static ExerciseFormat? fromKey(String? key) => _fromKey(values, key);
}

/// Préférence de l'utilisateur pour un exercice.
enum Preference implements KeyedEnum {
  favorite('favorite'),
  neutral('neutral'),
  dislike('dislike'),
  pain('pain');

  const Preference(this.key);
  @override
  final String key;

  static Preference? fromKey(String? key) => _fromKey(values, key);
}

/// Raison d'un remplacement en séance (E02-REQ-15) : « machine prise » ne touche que la Séance (INV-2),
/// « je préfère celui-ci » remplace l'exercice dans sa séance type à la fin de la séance (INV-9). « lieu » est posé par
/// l'app quand l'exercice prévu ne se fait pas au lieu du jour (E05) : il ne touche jamais la séance type.
enum SwapReason implements KeyedEnum {
  machineTaken('machine_taken'),
  preferred('preferred'),
  place('place');

  const SwapReason(this.key);
  @override
  final String key;

  static SwapReason? fromKey(String? key) => _fromKey(values, key);
}

/// Lieu d'une séance.
enum PlaceKind implements KeyedEnum {
  gym('gym'),
  home('home'),
  street('street');

  const PlaceKind(this.key);
  @override
  final String key;

  static PlaceKind? fromKey(String? key) => _fromKey(values, key);
}

/// Ressenti noté à la fin d'une séance.
enum Feeling implements KeyedEnum {
  hard('hard'),
  ok('ok'),
  great('great');

  const Feeling(this.key);
  @override
  final String key;

  static Feeling? fromKey(String? key) => _fromKey(values, key);
}
