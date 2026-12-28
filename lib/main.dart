import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/presentation/art.dart';

void main() {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Bricolage Grotesque',
    ], await rootBundle.loadString('assets/fonts/BricolageGrotesque-OFL.txt'));
  });
  final container = ProviderContainer();
  // Ferme la base et les connexions MCP quand l'app est détruite. L'objet reste
  // actif : il s'inscrit lui-même auprès de Flutter.
  AppLifecycleListener(onDetach: container.dispose);
  // L'oiseau du système reste affiché jusqu'à ce que le nôtre soit décodé.
  binding.deferFirstFrame();
  unawaited(_birds().whenComplete(binding.allowFirstFrame));
  runApp(
    UncontrolledProviderScope(container: container, child: const HubwrenApp()),
  );
}

Future<void> _birds() => Future.wait([
  for (final asset in [unlitNest, Scene.nest.asset]) _decode(asset),
]).timeout(const Duration(seconds: 1), onTimeout: () => const []);

Future<void> _decode(String asset) {
  final done = Completer<void>();
  void finish() {
    if (!done.isCompleted) done.complete();
  }

  AssetImage(asset)
      .resolve(ImageConfiguration.empty)
      .addListener(
        ImageStreamListener((_, _) => finish(), onError: (_, _) => finish()),
      );
  return done.future;
}
