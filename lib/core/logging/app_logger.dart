import 'redactor.dart';

enum LogLevel { debug, info, warning, error }

/// Seule porte vers les journaux. Tout message est masqué avant d'être écrit,
/// quel que soit l'appelant. Rien n'est envoyé hors du téléphone.
class AppLogger {
  const AppLogger({required this._write, this.minimum = LogLevel.debug});

  final void Function(String line) _write;
  final LogLevel minimum;

  void debug(String message) => _log(LogLevel.debug, message);
  void info(String message) => _log(LogLevel.info, message);
  void warning(String message) => _log(LogLevel.warning, message);
  void error(String message, [Object? cause]) =>
      _log(LogLevel.error, cause == null ? message : '$message : $cause');

  void _log(LogLevel level, String message) {
    if (level.index < minimum.index) return;
    _write('[${level.name}] ${Redactor.text(message)}');
  }
}
