import 'app_failure.dart';

export 'app_failure.dart';

/// Résultat d'une opération qui peut échouer de façon prévue.
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);

  final AppFailure failure;
}
