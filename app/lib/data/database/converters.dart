// Conversions entre les valeurs du domaine et les colonnes SQLite.
// Énumérations stockées par leur clé anglaise ; listes en JSON.

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:fluide_engine/fluide_engine.dart';

class EnumKeyConverter<T extends KeyedEnum> extends TypeConverter<T, String> {
  const EnumKeyConverter(this.values);
  final List<T> values;

  @override
  T fromSql(String fromDb) => values.firstWhere(
    (v) => v.key == fromDb,
    orElse: () => throw FormatException('Valeur inconnue en base : $fromDb'),
  );

  @override
  String toSql(T value) => value.key;
}

class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) => List.unmodifiable((jsonDecode(fromDb) as List).cast<String>());

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

class DoubleListConverter extends TypeConverter<List<double>, String> {
  const DoubleListConverter();

  @override
  List<double> fromSql(String fromDb) =>
      List.unmodifiable((jsonDecode(fromDb) as List).map((e) => (e as num).toDouble()));

  @override
  String toSql(List<double> value) => jsonEncode(value);
}

class EquipmentListConverter extends TypeConverter<List<Equipment>, String> {
  const EquipmentListConverter();

  @override
  List<Equipment> fromSql(String fromDb) => List.unmodifiable(
    (jsonDecode(fromDb) as List).map((key) => const EnumKeyConverter(Equipment.values).fromSql(key as String)),
  );

  @override
  String toSql(List<Equipment> value) => jsonEncode([for (final e in value) e.key]);
}
