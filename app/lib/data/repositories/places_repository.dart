// Lieux d'entraînement, dans la table `places` d'E01 (INV-6 : base locale seulement, propriétaire : E05).
// Un lieu sans ligne n'a jamais été décrit ; la salle est toujours complète, quelle que soit sa ligne.

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';
import 'package:uuid/uuid.dart';

import '../../utils/clock.dart';
import '../../utils/features.dart';
import '../../utils/result.dart';
import '../database/app_database.dart';

/// Un lieu jamais décrit : on ne le choisit pas et on n'y lance pas de séance.
class PlaceNotDescribed implements Exception {
  const PlaceNotDescribed(this.kind);
  final PlaceKind kind;

  @override
  String toString() => 'PlaceNotDescribed(${kind.key})';
}

class PlacesRepository {
  PlacesRepository(this._db, {String Function()? newId, Now? now})
    : _newId = newId ?? const Uuid().v4,
      _now = now ?? DateTime.now;
  final AppDatabase _db;
  final String Function() _newId;
  final Now _now;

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

  // ——— Le lieu du jour (E05-REQ-06)

  /// Le dernier lieu choisi ; la salle si aucun ne l'a été. Lieux éteints ([placesEnabled]) : toujours la salle, sans
  /// lire la base (E05-REQ-25, 27, 29) ; le `last_chosen_at` des lignes reste tel quel.
  Future<Result<PlaceKind>> loadChosen() async {
    if (!placesEnabled) return const Result.ok(PlaceKind.gym);
    try {
      return Result.ok(_chosen(await _db.select(_db.places).get()));
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  /// Le dernier lieu choisi, relu à chaque changement de la table. Une ligne illisible arrive en [Error], comme dans
  /// [watchPlaces] : on ne sait plus ce qu'il y a au lieu.
  Stream<Result<PlaceKind>> watchChosen() async* {
    yield await loadChosen();
    await for (final _ in _db.tableUpdates(TableUpdateQuery.onTable(_db.places))) {
      yield await loadChosen();
    }
  }

  /// Retient [kind] comme dernier lieu choisi : il reste présélectionné à la prochaine ouverture. La salle reçoit sa
  /// ligne si elle n'en a pas ; un lieu jamais décrit est refusé.
  Future<Result<void>> choose(PlaceKind kind) async {
    try {
      await _db.transaction(() async {
        final id = await placeIdOf(_db, kind, newId: _newId);
        final latest = _db.places.lastChosenAt.max();
        final before = await (_db.selectOnly(
          _db.places,
        )..addColumns([latest])).map((row) => row.read(latest)).getSingle();
        // Toujours après le choix d'avant, même si l'horloge du téléphone a reculé.
        final now = _now().millisecondsSinceEpoch;
        final at = before != null && before >= now ? before + 1 : now;
        await (_db.update(_db.places)..where((p) => p.id.equals(id))).write(PlacesCompanion(lastChosenAt: Value(at)));
      });
      return const Result.ok(null);
    } on Object catch (e) {
      return Result.error(e);
    }
  }

  PlaceKind _chosen(List<Place> rows) {
    Place? last;
    for (final row in rows) {
      final at = row.lastChosenAt;
      if (at != null && (last == null || at > last.lastChosenAt!)) last = row;
    }
    return last?.kind ?? PlaceKind.gym;
  }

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

/// L'id de la ligne du lieu [kind], que la séance cite. Celle de la salle est créée si elle manque : la salle est
/// complète et ne se décrit pas ; un autre lieu sans ligne n'a jamais été décrit ([PlaceNotDescribed]). À appeler dans
/// une transaction.
Future<String> placeIdOf(AppDatabase db, PlaceKind kind, {required String Function() newId}) async {
  final id =
      await (db.selectOnly(db.places)
            ..addColumns([db.places.id])
            ..where(db.places.kind.equalsValue(kind)))
          .map((row) => row.read(db.places.id))
          .getSingleOrNull();
  if (id != null) return id;
  if (kind != PlaceKind.gym) throw PlaceNotDescribed(kind);
  final gymId = newId();
  await db
      .into(db.places)
      .insert(
        PlacesCompanion.insert(
          id: gymId,
          kind: PlaceKind.gym,
          equipmentFamilies: Equipment.values,
          extras: const ['bench', 'incline', 'pullup', 'dips'],
        ),
      );
  return gymId;
}
