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

/// Base des échecs typés. L'interface les traduit ; [detail] ne sert qu'au
/// diagnostic et ne doit jamais contenir de secret.
abstract class AppFailure {
  const AppFailure([this.detail]);

  final String? detail;

  @override
  String toString() =>
      detail == null ? '$runtimeType' : '$runtimeType: $detail';
}
