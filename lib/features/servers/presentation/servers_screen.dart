import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';

class ServersScreen extends StatelessWidget {
  const ServersScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.tabServers)),
    body: Center(child: Text(context.l10n.serversEmpty)),
  );
}
