import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/presentation/glass.dart';
import '../../../core/presentation/common.dart';
import '../domain/ai_accounts.dart';
import '../domain/ai_provider_config.dart';
import 'ai_state.dart';
import 'model_picker.dart';

/// Clé et modèle par défaut d'un fournisseur.
class AiProviderScreen extends ConsumerStatefulWidget {
  const AiProviderScreen({required this.type, super.key});

  final AiProviderType type;

  @override
  ConsumerState<AiProviderScreen> createState() => _AiProviderScreenState();
}

class _AiProviderScreenState extends ConsumerState<AiProviderScreen> {
  final _key = TextEditingController();
  bool _visible = false;

  /// Une clé est enregistrée et l'utilisateur veut la changer.
  bool _replacing = false;
  bool _saving = false;

  /// Test en cours ; le terminer l'annule.
  Completer<void>? _test;
  Result<void>? _outcome;

  AiProviderType get _type => widget.type;

  @override
  void dispose() {
    _test?.complete();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save({required bool test}) async {
    setState(() {
      _saving = true;
      _outcome = null;
    });
    final result = await ref.read(aiAccountsProvider).saveKey(_type, _key.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (result case Err(:final failure)) return showFailure(context, failure);
    ref
      ..invalidate(keyHintProvider(_type))
      ..invalidate(modelCatalogProvider(_type));
    setState(() {
      _key.clear();
      _visible = false;
      _replacing = false;
    });
    if (test) await _runTest();
  }

  Future<void> _runTest() async {
    final cancel = Completer<void>();
    setState(() {
      _test = cancel;
      _outcome = null;
    });
    final result = await ref
        .read(aiAccountsProvider)
        .testKey(_type, cancel: cancel.future);
    // Arrêté, ou remplacé par un autre test.
    if (!mounted || _test != cancel) return;
    ref.invalidate(modelCatalogProvider(_type));
    setState(() {
      _test = null;
      _outcome = result;
    });
  }

  void _stopTest() {
    _test?.complete();
    setState(() => _test = null);
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final sure = await confirm(
      context,
      title: l10n.aiKeyDeleteTitle(_type.label),
      body: l10n.aiKeyDeleteBody,
      action: l10n.aiKeyDelete,
    );
    if (!sure || !mounted) return;
    if (_test != null) _stopTest();
    final result = await ref.read(aiAccountsProvider).deleteKey(_type);
    if (!mounted) return;
    setState(() => _outcome = null);
    if (result case Err(:final failure)) return showFailure(context, failure);
    ref
      ..invalidate(keyHintProvider(_type))
      ..invalidate(modelCatalogProvider(_type));
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted || data?.text == null) return;
    setState(() => _key.text = AiAccounts.cleanKey(data!.text!));
  }

  Future<void> _chooseModel(String current) async {
    final model = await pickModel(context, _type, selected: current);
    if (model == null || !mounted) return;
    final result = await ref
        .read(aiAccountsProvider)
        .setDefaultModel(_type, model);
    if (result case Err(:final failure) when mounted) {
      showFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final configs = ref.watch(aiConfigsProvider);
    final config = configs.value?[_type];
    return Scaffold(
      appBar: AppBar(title: Text(_type.label)),
      body: configs.isLoading && !configs.hasValue
          ? const SkeletonList()
          : ListView(
              padding: listPadding(context, top: 8),
              children: [
                if (config == null || _replacing)
                  ..._keyForm(replacing: config != null)
                else
                  ..._savedKey(config),
                if (_test != null || _outcome != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: _TestOutcome(outcome: _outcome),
                  ),
                if (config != null) ...[
                  const SizedBox(height: 16),
                  GlassGroup(
                    children: [
                      _modelTile(config),
                      ListTile(
                        leading: const Icon(Icons.delete_outline),
                        title: Text(l10n.aiKeyDelete),
                        onTap: _delete,
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }

  List<Widget> _keyForm({required bool replacing}) {
    final l10n = context.l10n;
    final empty = _key.text.trim().isEmpty;
    final warning = empty ? null : AiAccounts.checkKey(_type, _key.text);
    final blocked = _saving || empty || warning == KeyWarning.unusable;
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.aiKeyWhere(_type.keySite)),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => openLink(context, 'https://${_type.keySite}'),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(l10n.aiKeySiteOpen),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _key,
              onChanged: (_) => setState(() {}),
              obscureText: !_visible,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(
                labelText: l10n.aiKeyField(_type.label),
                errorText: warning == KeyWarning.unusable
                    ? l10n.aiKeyUnusable
                    : null,
                helperText: switch (warning) {
                  KeyWarning.tooShort => l10n.aiKeyShort,
                  KeyWarning.unusualStart => l10n.aiKeyStart(_type.label),
                  _ => null,
                },
                errorMaxLines: 3,
                helperMaxLines: 3,
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _visible = !_visible),
                  icon: Icon(
                    _visible ? Icons.visibility_off : Icons.visibility,
                  ),
                  tooltip: _visible ? l10n.secretHide : l10n.secretShow,
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _paste,
                icon: const Icon(Icons.content_paste),
                label: Text(l10n.aiKeyPaste),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: blocked ? null : () => _save(test: true),
              child: Text(l10n.aiKeySaveTest),
            ),
            TextButton(
              onPressed: blocked ? null : () => _save(test: false),
              child: Text(l10n.aiKeySaveOnly),
            ),
            if (replacing)
              TextButton(
                onPressed: () => setState(() {
                  _key.clear();
                  _replacing = false;
                }),
                child: Text(l10n.actionCancel),
              ),
            Text(l10n.aiTestNotice),
          ],
        ),
      ),
    ];
  }

  List<Widget> _savedKey(AiProviderConfig config) {
    final l10n = context.l10n;
    final end = ref.watch(keyHintProvider(_type)).value ?? '';
    final tested = config.lastTestedAt?.toLocal();
    return [
      ListTile(
        leading: const Icon(Icons.key),
        title: Text(end.isEmpty ? l10n.aiKeySaved : l10n.aiKeyEnding(end)),
        subtitle: tested == null
            ? null
            : Text(
                l10n.aiKeyTested(
                  MaterialLocalizations.of(context).formatShortDate(tested),
                ),
              ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
              onPressed: _test == null ? _runTest : _stopTest,
              child: Text(_test == null ? l10n.aiTest : l10n.aiTestStop),
            ),
            TextButton(
              onPressed: _test == null
                  ? () => setState(() {
                      _replacing = true;
                      _outcome = null;
                    })
                  : null,
              child: Text(l10n.aiKeyReplace),
            ),
            Text(l10n.aiTestNotice),
          ],
        ),
      ),
    ];
  }

  Widget _modelTile(AiProviderConfig config) {
    final l10n = context.l10n;
    final id = config.defaultModel;
    final catalog = ref.watch(modelCatalogProvider(_type)).value;
    final model = catalog?.find(id);
    final gone = catalog != null && !catalog.isBuiltIn && model == null;
    return ListTile(
      leading: const Icon(Icons.auto_awesome),
      title: Text(l10n.aiDefaultModel),
      subtitle: Text(
        gone ? l10n.aiModelGone(id) : model?.name ?? id,
        style: gone
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _chooseModel(id),
    );
  }
}

/// Test en cours si [outcome] est `null`, sinon son résultat.
class _TestOutcome extends StatelessWidget {
  const _TestOutcome({required this.outcome});

  final Result<void>? outcome;

  static String? _hint(AppFailure failure, AppLocalizations l10n) =>
      switch (failure) {
        AiKeyInvalid() => l10n.aiHintKey,
        AiQuotaExceeded() || RateLimited() => l10n.aiHintQuota,
        NetworkOffline() ||
        HostUnreachable() ||
        ConnectionLost() ||
        RequestTimeout() ||
        TlsFailure() => l10n.aiHintNetwork,
        ServiceUnavailable() => l10n.aiHintDown,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (icon, title, hint) = switch (outcome) {
      null => (
        const Padding(
          padding: EdgeInsets.all(2),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        l10n.aiTestRunning,
        null,
      ),
      Ok() => (
        Icon(Icons.check, size: 20, color: theme.colorScheme.primary),
        l10n.aiTestOk,
        null,
      ),
      Err(:final failure) => (
        Icon(Icons.error, size: 20, color: theme.colorScheme.error),
        describe(failure, l10n).message,
        _hint(failure, l10n),
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox.square(dimension: 20, child: icon),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                if (hint != null) Text(hint),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
