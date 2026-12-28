import 'dart:async';

import '../errors/result.dart';

/// Convertit toute erreur de la base en [DatabaseFailure]. Seul le type de
/// l'erreur est gardé : son texte peut citer des données de l'utilisateur.
Future<Result<T>> guardDatabase<T>(Future<T> Function() action) async {
  try {
    return Ok(await action());
  } catch (error) {
    return Err(DatabaseFailure('${error.runtimeType}'));
  }
}

extension GuardedStream<T> on Stream<T> {
  Stream<T> guarded() => handleError(
    (Object error) => throw DatabaseFailure('${error.runtimeType}'),
  );
}
