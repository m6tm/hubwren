enum DeviceAuthOutcome {
  granted,

  /// Annulé, ou non reconnu.
  refused,

  /// Trop d'essais : le téléphone impose une attente.
  tooManyTries,

  /// Le téléphone n'a ni empreinte, ni visage, ni code.
  notSetUp,
  failed,
}

/// Le propriétaire du téléphone est-il là ? C'est le téléphone qui vérifie et
/// répond : l'app ne voit jamais l'empreinte, le visage ni le code.
abstract interface class DeviceAuth {
  /// [title] et [reason] s'affichent dans la fenêtre du système.
  Future<DeviceAuthOutcome> ask({
    required String title,
    required String reason,
    required String cancel,
  });
}
