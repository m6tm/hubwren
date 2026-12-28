import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  // Ferme la base et les connexions MCP quand l'app est détruite. L'objet reste
  // actif : il s'inscrit lui-même auprès de Flutter.
  AppLifecycleListener(onDetach: container.dispose);
  runApp(
    UncontrolledProviderScope(container: container, child: const HubwrenApp()),
  );
}
