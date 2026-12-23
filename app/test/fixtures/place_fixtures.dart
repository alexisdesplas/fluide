// Des lieux inventés pour les tests d'E05 : la maison et ses haltères, le street et sa barre de traction.

import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:fluide/data/catalogue/catalogue.dart';
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide/data/repositories/format_history_repository.dart';
import 'package:fluide/data/repositories/place_adaptation_repository.dart';
import 'package:fluide/data/repositories/places_repository.dart';
import 'package:fluide/data/repositories/program_repository.dart';
import 'package:fluide/data/repositories/session_plan_repository.dart';
import 'package:fluide/data/repositories/week_repository.dart';
import 'package:fluide/utils/clock.dart';
import 'package:fluide/utils/result.dart';
import 'package:fluide_engine/fluide_engine.dart';

/// Une maison avec des haltères de [dumbbells] kg et une chaise, sauf [extras].
PlaceDescription homeWith(List<double> dumbbells, {List<PlaceExtra> extras = const [PlaceExtra.chair]}) =>
    PlaceDescription(
      kind: PlaceKind.home,
      families: const [EquipmentFamily.dumbbell, EquipmentFamily.bodyweight],
      dumbbellsKg: dumbbells,
      extras: extras,
    );

/// Le street : barre de traction et barres à dips, au poids du corps.
final streetPark = PlaceDescription(
  kind: PlaceKind.street,
  families: const [EquipmentFamily.bodyweight],
  extras: const [PlaceExtra.pullup, PlaceExtra.dips],
);

/// Décrit le lieu, et le choisit si [chosen].
Future<void> describePlace(AppDatabase db, PlaceDescription place, {bool chosen = false}) async {
  final places = PlacesRepository(db);
  final results = [await places.save(place), if (chosen) await places.choose(place.kind)];
  for (final result in results) {
    if (result case Error(:final error)) throw StateError('Lieu pas enregistré : $error');
  }
}

/// Tous les exercices de [muscle] sont en douleur : rien n'y remplace l'exercice prévu.
Future<void> forbidReplacements(AppDatabase db, Catalogue catalogue, Muscle muscle) => db.batch((b) {
  for (final e in catalogue.exercises) {
    if (e.muscle == muscle) {
      b.insert(
        db.exerciseSettings,
        ExerciseSettingsCompanion.insert(exerciseId: e.id, preference: const Value(Preference.pain)),
        mode: InsertMode.insertOrReplace,
      );
    }
  }
});

/// La séance à lancer, face à la semaine, au lieu et à l'historique des formats, comme l'app la construit.
SessionPlanRepository sessionPlans(
  AppDatabase db,
  Catalogue catalogue,
  Now now, {
  PlaceAdaptationRepository? adaptations,
}) => SessionPlanRepository(
  ProgramRepository(db, catalogue),
  WeekRepository(db, catalogue, now: now),
  PlacesRepository(db, now: now),
  adaptations ?? placeAdaptations(db, catalogue, now),
  FormatHistoryRepository(db, now: now),
  catalogue,
);

/// Le dépôt des adaptations sur [db], comme l'app le construit.
PlaceAdaptationRepository placeAdaptations(AppDatabase db, Catalogue catalogue, Now now) => PlaceAdaptationRepository(
  db,
  catalogue,
  placesRepository: PlacesRepository(db, now: now),
  weekRepository: WeekRepository(db, catalogue, now: now),
);
