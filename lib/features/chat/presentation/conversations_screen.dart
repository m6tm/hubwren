import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.tabChat)),
    body: Center(child: Text(context.l10n.conversationsEmpty)),
  );
}
