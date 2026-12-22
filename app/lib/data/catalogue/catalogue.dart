// Catalogue d'exercices livré avec l'app (AD-9, E01-REQ-15) : lecture seule, versionné.
// Les données de l'utilisateur citent un exercice par son identifiant stable, jamais par son nom.

import 'dart:collection';
import 'dart:convert';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/services.dart';

const catalogueAsset = 'assets/catalogue/exercises.json';
const catalogueFormat = 'fluide-catalogue';

/// Photos du mouvement livrées avec l'app (E02-REQ-27) : `<dossier>-0.jpg` (départ) et `<dossier>-1.jpg` (arrivée).
const photoAssetDirectory = 'assets/photos';

/// Fiche d'un exercice du catalogue. Immuable.
class CatalogueExercise {
  const CatalogueExercise({
    required this.id,
    required this.name,
    required this.pwaName,
    required this.muscle,
    required this.equipment,
    required this.rank,
    this.photo,
  });

  final String id;

  /// Nom affiché, en anglais.
  final String name;

  /// Nom français de la PWA, jamais affiché : l'import le cherche, et les règles qui lisent le nom d'un exercice
  /// (`typicalLoad`, `movementKey`) sont écrites pour lui.
  final String pwaName;
  final Muscle muscle;
  final Equipment equipment;

  /// Popularité dans son muscle : 0 est le plus courant.
  final int rank;

  /// Dossier free-exercise-db de ses photos ; null sans photo.
  final String? photo;

  /// Les photos du mouvement dans les assets (départ, arrivée) ; liste vide sans photo (E02-REQ-28).
  List<String> get photoAssets =>
      photo == null ? const [] : ['$photoAssetDirectory/$photo-0.jpg', '$photoAssetDirectory/$photo-1.jpg'];

  @override
  String toString() => 'CatalogueExercise($id)';
}

class CatalogueFormatException implements Exception {
  const CatalogueFormatException(this.message);
  final String message;

  @override
  String toString() => 'CatalogueFormatException: $message';
}

/// Le catalogue : aucune méthode n'ajoute, ne change ni ne retire un exercice (E01-REQ-15.3).
class Catalogue {
  Catalogue._(this.version, List<CatalogueExercise> exercises)
    : exercises = UnmodifiableListView(exercises),
      _byId = {for (final e in exercises) e.id: e},
      _byPwaName = {for (final e in exercises.reversed) e.pwaName: e},
      _byLowerPwaName = _uniqueLowerPwaNames(exercises);

  /// Lit le fichier du catalogue.
  factory Catalogue.fromJson(String source) {
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException catch (e) {
      throw CatalogueFormatException('JSON illisible : ${e.message}');
    }
    if (json is! Map<String, Object?> || json['format'] != catalogueFormat) {
      throw const CatalogueFormatException('format inattendu');
    }
    final version = json['version'];
    final list = json['exercises'];
    if (version is! int || list is! List) {
      throw const CatalogueFormatException('version ou exercices absents');
    }
    final exercises = <CatalogueExercise>[];
    final ids = <String>{};
    for (final raw in list) {
      if (raw is! Map<String, Object?>) throw const CatalogueFormatException('fiche illisible');
      final id = raw['id'], name = raw['name'], pwaName = raw['pwaName'], rank = raw['rank'], photo = raw['photo'];
      final muscle = Muscle.fromKey(raw['muscle'] as String?);
      final equipment = Equipment.fromKey(raw['equipment'] as String?);
      if (id is! String ||
          name is! String ||
          pwaName is! String ||
          rank is! int ||
          muscle == null ||
          equipment == null) {
        throw CatalogueFormatException('fiche incomplète : $raw');
      }
      if (photo != null && (photo is! String || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(photo))) {
        throw CatalogueFormatException('photo illisible : $raw');
      }
      if (!ids.add(id)) throw CatalogueFormatException('identifiant en double : $id');
      exercises.add(
        CatalogueExercise(
          id: id,
          name: name,
          pwaName: pwaName,
          muscle: muscle,
          equipment: equipment,
          rank: rank,
          photo: photo as String?,
        ),
      );
    }
    return Catalogue._(version, exercises);
  }

  /// Charge le catalogue livré dans les assets de l'app (lisible sans connexion, E01-REQ-15.1).
  static Future<Catalogue> load([AssetBundle? bundle]) async {
    final source = await (bundle ?? rootBundle).loadString(catalogueAsset);
    return Catalogue.fromJson(source);
  }

  final int version;

  /// Liste non modifiable : `add`, `remove` ou une affectation lèvent une erreur.
  final List<CatalogueExercise> exercises;

  final Map<String, CatalogueExercise> _byId;
  final Map<String, CatalogueExercise> _byPwaName;
  final Map<String, CatalogueExercise> _byLowerPwaName;

  CatalogueExercise? byId(String id) => _byId[id];

  /// Recherche par nom français de la PWA : le nom exact d'abord, puis le nom sans tenir compte de la casse
  /// quand un seul exercice y répond.
  CatalogueExercise? byPwaName(String name) {
    final trimmed = name.trim();
    return _byPwaName[trimmed] ?? _byLowerPwaName[trimmed.toLowerCase()];
  }

  static Map<String, CatalogueExercise> _uniqueLowerPwaNames(List<CatalogueExercise> exercises) {
    final out = <String, CatalogueExercise>{};
    final ambiguous = <String>{};
    for (final e in exercises) {
      final key = e.pwaName.toLowerCase();
      if (out.containsKey(key)) ambiguous.add(key);
      out[key] = e;
    }
    out.removeWhere((key, _) => ambiguous.contains(key));
    return out;
  }
}
