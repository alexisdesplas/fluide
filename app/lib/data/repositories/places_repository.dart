// Lieux d'entraînement, dans la table `places` d'E01 (INV-6 : base locale seulement, propriétaire : E05).
// Un lieu sans ligne n'a jamais été décrit ; la salle est toujours complète, quelle que soit sa ligne.

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:uuid/uuid.dart';

import '../../utils/result.dart';
import '../database/app_database.dart';

class PlacesRepository {
  PlacesRepository(this._db, {String Function()? newId}) : _newId = newId ?? const Uuid().v4;
  final AppDatabase _db;
  final String Function() _newId;

  /// Les trois lieux, dans l'ordre de [PlaceKind] ; `null` : jamais décrit. La salle est toujours [PlaceDescription.gym].
  Future<Result<Map<PlaceKind, PlaceDescription?>>> loadAll() async {
    try {
      return Result.ok(_describeAll(await _db.select(_db.places).get()));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Les lieux, relus à chaque changement de la table (un import, un enregistrement).
  /// Annuler l'abonnement arrête l'écoute aussitôt ; une lecture en échec arrive en [Error].
  Stream<Result<Map<PlaceKind, PlaceDescription?>>> watchPlaces() => _db
      .select(_db.places)
      .watch()
      .map<Result<Map<PlaceKind, PlaceDescription?>>>((rows) => Result.ok(_describeAll(rows)))
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (Object e, StackTrace _, EventSink<Result<Map<PlaceKind, PlaceDescription?>>> sink) =>
              sink.add(Result.error(e)),
        ),
      );

  /// Un lieu ; `null` s'il n'a jamais été décrit.
  Future<Result<PlaceDescription?>> load(PlaceKind kind) async {
    try {
      final row = await (_db.select(_db.places)..where((p) => p.kind.equalsValue(kind))).getSingleOrNull();
      return Result.ok(_describe(kind, row));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Le lieu a-t-il déjà été décrit ? La salle, toujours.
  Future<Result<bool>> isDescribed(PlaceKind kind) async => switch (await load(kind)) {
    Ok(:final value) => Result.ok(value != null),
    Error(:final error) => Result.error(error),
  };

  /// Enregistre la description du lieu, une famille décochée sans ses charges. La ligne du lieu garde son id
  /// (les séances passées la citent) ; un lieu jamais décrit reçoit une ligne neuve.
  Future<Result<void>> save(PlaceDescription description) async {
    if (description.isGym) return Result.error(ArgumentError('La salle est complète : elle ne se décrit pas.'));
    final problem = description.validate();
    if (problem != null) return Result.error(ArgumentError('Lieu incomplet : ${problem.name}'));
    final place = description.normalized();
    try {
      await _db.transaction(() async {
        final existing = await (_db.select(_db.places)..where((p) => p.kind.equalsValue(place.kind))).getSingleOrNull();
        final companion = PlacesCompanion(
          equipmentFamilies: Value(place.equipment),
          dumbbellsKg: Value(place.dumbbellsKg),
          kettlebellsKg: Value(place.kettlebellsKg),
          barbellMaxKg: Value(place.barbellMaxKg),
          extras: Value([for (final x in place.extras) x.key]),
        );
        if (existing == null) {
          await _db.into(_db.places).insert(companion.copyWith(id: Value(_newId()), kind: Value(place.kind)));
        } else {
          await (_db.update(_db.places)..where((p) => p.id.equals(existing.id))).write(companion);
        }
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  Map<PlaceKind, PlaceDescription?> _describeAll(List<Place> rows) {
    final byKind = {for (final row in rows) row.kind: row};
    return {for (final kind in PlaceKind.values) kind: _describe(kind, byKind[kind])};
  }

  PlaceDescription? _describe(PlaceKind kind, Place? row) {
    if (kind == PlaceKind.gym) return PlaceDescription.gym;
    if (row == null) return null;
    return PlaceDescription(
      kind: kind,
      families: EquipmentFamily.fromEquipment(row.equipmentFamilies),
      dumbbellsKg: row.dumbbellsKg,
      kettlebellsKg: row.kettlebellsKg,
      barbellMaxKg: row.barbellMaxKg,
      // Un matériel autour inconnu (base plus récente que l'app) est ignoré.
      extras: [for (final key in row.extras) ?PlaceExtra.fromKey(key)],
    );
  }
}
