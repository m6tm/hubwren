import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/logging/app_logger.dart';
import '../../core/network/app_http_client.dart';
import '../../core/network/logging_http_client.dart';
import '../../core/storage/app_database.dart';

// Briques techniques, une seule instance chacune. Seul `domain_providers.dart`
// et le démarrage les lisent ; un écran passe toujours par un port du domaine.

final loggerProvider = Provider<AppLogger>(
  (ref) => AppLogger(
    // `debugPrint` écrit dans le journal du téléphone et nulle part ailleurs.
    write: debugPrint,
    minimum: kReleaseMode ? LogLevel.error : LogLevel.debug,
  ),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.onDevice();
  ref.onDispose(database.close);
  return database;
});

typedef HttpClientFactory = http.Client Function({Duration? responseTimeout});

/// Crée un client HTTP commun ; qui le demande le ferme.
final httpClientFactoryProvider = Provider<HttpClientFactory>((ref) {
  final logger = ref.watch(loggerProvider);
  return ({responseTimeout = const Duration(seconds: 60)}) => LoggingHttpClient(
    logger.debug,
    inner: AppHttpClient(responseTimeout: responseTimeout),
  );
});
