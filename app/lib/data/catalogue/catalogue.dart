// Catalogue d'exercices livré avec l'app (AD-9, E01-REQ-15) : lecture seule, versionné.
// Les données de l'utilisateur citent un exercice par son identifiant stable, jamais par son nom.

import 'dart:collection';
import 'dart:convert';

import 'package:fluide_engine/fluide_engine.dart';
import 'package:flutter/services.dart';

const catalogueAsset = 'assets/catalogue/exercises.json';
const catalogueFormat = 'fluide-catalogue';

/// Fiche d'un exercice du catalogue. Immuable.
class CatalogueExercise {
  const CatalogueExercise({
    required this.id,
    required this.name,
    required this.muscle,
    required this.equipment,
    required this.rank,
  });

  final String id;

  /// Nom affiché (en français).
  final String name;
  final Muscle muscle;
  final Equipment equipment;

  /// Popularité dans son muscle : 0 est le plus courant.
  final int rank;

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
      _byName = {for (final e in exercises.reversed) e.name: e},
      _byLowerName = _uniqueLowerNames(exercises);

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
      final id = raw['id'], name = raw['name'], rank = raw['rank'];
      final muscle = Muscle.fromKey(raw['muscle'] as String?);
      final equipment = Equipment.fromKey(raw['equipment'] as String?);
      if (id is! String || name is! String || rank is! int || muscle == null || equipment == null) {
        throw CatalogueFormatException('fiche incomplète : $raw');
      }
      if (!ids.add(id)) throw CatalogueFormatException('identifiant en double : $id');
      exercises.add(CatalogueExercise(id: id, name: name, muscle: muscle, equipment: equipment, rank: rank));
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
  final Map<String, CatalogueExercise> _byName;
  final Map<String, CatalogueExercise> _byLowerName;

  CatalogueExercise? byId(String id) => _byId[id];

  /// Recherche par nom : le nom exact d'abord, puis le nom sans tenir compte de la casse
  /// quand un seul exercice y répond.
  CatalogueExercise? byName(String name) {
    final trimmed = name.trim();
    return _byName[trimmed] ?? _byLowerName[trimmed.toLowerCase()];
  }

  static Map<String, CatalogueExercise> _uniqueLowerNames(List<CatalogueExercise> exercises) {
    final out = <String, CatalogueExercise>{};
    final ambiguous = <String>{};
    for (final e in exercises) {
      final key = e.name.toLowerCase();
      if (out.containsKey(key)) ambiguous.add(key);
      out[key] = e;
    }
    out.removeWhere((key, _) => ambiguous.contains(key));
    return out;
  }
}
