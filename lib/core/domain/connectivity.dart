/// Présence d'un réseau, quel qu'il soit. Un réseau présent peut être sans
/// internet.
abstract interface class Connectivity {
  Future<bool> hasNetwork();

  /// Émet à chaque changement.
  Stream<bool> get changes;
}
