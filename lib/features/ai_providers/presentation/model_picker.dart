import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/glass.dart';
import '../../../core/presentation/common.dart';
import '../domain/ai_provider_config.dart';
import '../domain/llm_model.dart';
import 'ai_state.dart';

/// Fait choisir un modèle de [type]. `null` si l'utilisateur renonce.
Future<String?> pickModel(
  BuildContext context,
  AiProviderType type, {
  String? selected,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<String>(
    fullscreenDialog: true,
    builder: (_) => _ModelPicker(type: type, selected: selected),
  ),
);

class _ModelPicker extends ConsumerStatefulWidget {
  const _ModelPicker({required this.type, required this.selected});

  final AiProviderType type;
  final String? selected;

  @override
  ConsumerState<_ModelPicker> createState() => _ModelPickerState();
}

class _ModelPickerState extends ConsumerState<_ModelPicker> {
  String _search = '';

  Future<void> _refresh() async {
    await ref.read(aiAccountsProvider).models(widget.type, refresh: true);
    if (mounted) ref.invalidate(modelCatalogProvider(widget.type));
  }

  bool _matches(LlmModel model) =>
      '${model.name} ${model.id}'.toLowerCase().contains(_search.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final catalog = ref.watch(modelCatalogProvider(widget.type)).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aiModelsTitle(widget.type.label))),
      body: catalog == null
          ? const SkeletonList()
          : RefreshIndicator(onRefresh: _refresh, child: _list(catalog)),
    );
  }

  Widget _list(ModelCatalog catalog) {
    final l10n = context.l10n;
    final models = catalog.models.where(_matches).toList();
    final selected = widget.selected;
    final date = catalog.fetchedAt?.toLocal();
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: (id) => Navigator.pop(context, id),
      child: ListView(
        padding: listPadding(context),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              date == null
                  ? l10n.aiModelsBuiltIn
                  : l10n.aiModelsAt(
                      MaterialLocalizations.of(context).formatShortDate(date),
                    ),
            ),
          ),
          if (catalog.models.length > 8)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                onChanged: (text) => setState(() => _search = text.trim()),
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.aiModelSearch,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
          if (selected != null && catalog.find(selected) == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(l10n.aiModelGone(selected)),
            ),
          for (final model in models)
            RadioListTile<String>(
              value: model.id,
              // Revenir au modèle déjà choisi referme aussi l'écran.
              toggleable: true,
              title: Text(model.name),
              subtitle: Text(
                [
                  if (model.name != model.id) model.id,
                  if (model.supportsTools != true) l10n.aiToolsUnknown,
                ].join('\n'),
              ),
            ),
          if (models.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.aiModelNoMatch, textAlign: TextAlign.center),
            ),
        ],
      ),
    );
  }
}
