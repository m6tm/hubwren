/// Enveloppe d'un secret : l'afficher ou le journaliser ne révèle rien.
final class Secret {
  const Secret(this._value);

  final String _value;

  /// À n'appeler qu'au moment d'envoyer ou de ranger le secret.
  String reveal() => _value;

  @override
  String toString() => '***';

  @override
  bool operator ==(Object other) => other is Secret && other._value == _value;

  @override
  int get hashCode => _value.hashCode;
}
