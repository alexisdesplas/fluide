// Résultat d'un appel aux données, selon le guide d'architecture de Flutter (AD-2).

sealed class Result<T> {
  const Result();

  const factory Result.ok(T value) = Ok._;
  const factory Result.error(Object error) = Error._;
}

final class Ok<T> extends Result<T> {
  const Ok._(this.value);
  final T value;

  @override
  String toString() => 'Result<$T>.ok($value)';
}

final class Error<T> extends Result<T> {
  const Error._(this.error);
  final Object error;

  @override
  String toString() => 'Result<$T>.error($error)';
}
