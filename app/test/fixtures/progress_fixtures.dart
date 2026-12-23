// Séances de test pour Progress (E06, story 2) : des exercices faits à une date, avec leurs charges et leurs reps.

import 'package:drift/drift.dart' show Value;
import 'package:fluide/data/database/app_database.dart';
import 'package:fluide_engine/fluide_engine.dart';

import 'week_fixtures.dart';
import 'workout_fixtures.dart';

/// Un exercice fait : ses séries (charge affichée en kg, reps).
class DoneLift {
  const DoneLift(
    this.exerciseId,
    this.sets, {
    this.format = ExerciseFormat.series,
    this.isTempo = false,
    this.equipment,
    this.copiedEquipment,
    this.pulleyRatio,
    this.plannedKg,
    this.rpe,
  });

  final String exerciseId;
  final List<(double, int)> sets;
  final ExerciseFormat format;
  final bool isTempo;

  /// Fait avec un autre matériel que le sien, noté par la PWA (`equipment_override`).
  final Equipment? equipment;

  /// Le matériel en vigueur copié au lancement (schéma 13, E06-REQ-51.2).
  final Equipment? copiedEquipment;
  final double? pulleyRatio;

  /// Charge proposée au lancement.
  final double? plannedKg;

  /// RPE noté sur chaque série.
  final double? rpe;
}

/// Une séance finie commencée à [at] ; [isRunning] : elle est encore en cours.
Future<void> insertLifts(
  AppDatabase db,
  DateTime at,
  List<DoneLift> lifts, {
  bool isDeload = false,
  bool isRunning = false,
  String? programId,
}) async {
  await db
      .into(db.places)
      .insertOnConflictUpdate(
        PlacesCompanion.insert(id: 'gym', kind: PlaceKind.gym, equipmentFamilies: const [], extras: const []),
      );
  final id = 'lifts-${at.toIso8601String()}';
  await db
      .into(db.sessions)
      .insert(
        SessionsCompanion.insert(
          id: id,
          name: 'Haut',
          placeId: 'gym',
          startedAt: at.millisecondsSinceEpoch,
          endedAt: Value(isRunning ? null : at.add(const Duration(hours: 1)).millisecondsSinceEpoch),
          isDeload: Value(isDeload),
          programId: Value(programId),
        ),
      );
  if (isRunning) {
    await db.into(db.activeWorkouts).insert(ActiveWorkoutsCompanion.insert(sessionId: id));
  }
  for (final (i, lift) in lifts.indexed) {
    await db
        .into(db.sessionEntries)
        .insert(
          SessionEntriesCompanion.insert(
            id: '$id-$i',
            sessionId: id,
            position: i,
            exerciseId: Value(lift.exerciseId),
            format: lift.format,
            isTempo: Value(lift.isTempo),
            equipmentOverride: Value(lift.equipment),
            equipment: Value(lift.copiedEquipment),
            plannedWeightKg: Value(lift.plannedKg),
          ),
        );
    for (final (s, (kg, reps)) in lift.sets.indexed) {
      await db
          .into(db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              id: '$id-$i-$s',
              entryId: '$id-$i',
              position: s,
              weightKg: kg,
              reps: reps,
              pulleyRatio: Value(lift.pulleyRatio),
              rpe: Value(lift.rpe),
            ),
          );
    }
  }
}

/// Choisit [exerciseId] comme mouvement à faire progresser, le [order]-ième.
Future<void> chooseFocus(AppDatabase db, String exerciseId, int order) => db
    .into(db.exerciseSettings)
    .insertOnConflictUpdate(ExerciseSettingsCompanion.insert(exerciseId: exerciseId, focusedAt: Value(order)));

/// Un bloc commencé le lundi [start] (`2026-12-07`).
Future<void> startBlock(AppDatabase db, String start, {String? deload}) =>
    db.into(db.blocks).insert(BlocksCompanion.insert(startWeek: start, deloadWeek: Value(deload)));

const barbellCurl = 'curl-a-la-barre';

/// Les autres exercices de [seedSixWeeks], du plus récent au plus ancien.
const otherLifts = [
  squat,
  legCurl,
  row,
  barbellCurl,
  'souleve-de-terre',
  'extension-des-jambes',
  'curl-prise-marteau',
  'crunchs-abdominaux',
];

/// Six semaines jusqu'au mercredi 23 décembre 2026, bloc commencé le 7 : le développé couché monte de 35 à 40 kg, les
/// tractions de 5 à 8 reps ; en dernière semaine, un Tabata et un tempo lent bien plus lourds, qui ne comptent pas.
/// Développé puis tractions choisis pour progresser ; huit autres exercices, faits une fois.
Future<void> seedSixWeeks(AppDatabase db) async {
  await startBlock(db, '2026-12-07');
  await chooseFocus(db, bench, 1);
  await chooseFocus(db, pullUp, 2);
  for (final (at, kg, reps) in [
    (DateTime(2026, 11, 17, 18), 35.0, 5),
    (DateTime(2026, 11, 24, 18), 35.0, 5),
    (DateTime(2026, 12, 1, 18), 37.5, 6),
    (december(8), 37.5, 6),
    (december(15), 40.0, 7),
    (december(22), 40.0, 8),
  ]) {
    await insertLifts(db, at, [
      DoneLift(bench, [(kg, 8), (kg, 7), (kg, 6)]),
      DoneLift(pullUp, [(0, reps), (0, reps - 1)]),
    ]);
  }
  await insertLifts(db, december(22, 7), [
    const DoneLift(bench, [(80, 8)], isTempo: true),
    const DoneLift(bench, [(90, 20)], format: ExerciseFormat.tabata),
  ]);
  for (final (i, id) in otherLifts.indexed) {
    await insertLifts(db, december(16 - i, 12), [
      DoneLift(id, const [(20, 10)]),
    ]);
  }
}
