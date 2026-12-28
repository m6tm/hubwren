import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/di/domain_providers.dart';
import '../../../core/errors/failure_text.dart';
import '../../../core/errors/result.dart';
import '../../../core/l10n/l10n.dart';
import '../domain/connection_tester.dart';
import '../domain/mcp_client.dart';
import '../domain/server_draft.dart';

/// Bouton « Tester la connexion » et déroulé du test.
class ConnectionTestPanel extends ConsumerStatefulWidget {
  const ConnectionTestPanel({
    required this.draft,
    required this.onInvalid,
    this.serverId,
    super.key,
  });

  final ServerDraft draft;
  final String? serverId;

  /// La saisie ne permet pas de lancer le test.
  final VoidCallback onInvalid;

  @override
  ConsumerState<ConnectionTestPanel> createState() =>
      _ConnectionTestPanelState();
}

class _ConnectionTestPanelState extends ConsumerState<ConnectionTestPanel> {
  StreamSubscription<TestEvent>? _running;
  final List<TestStep> _steps = [];
  TestEvent? _outcome;

  @override
  void dispose() {
    unawaited(_running?.cancel());
    super.dispose();
  }

  Future<void> _start() async {
    // Une adresse HTTP publique est un diagnostic utile, pas une saisie
    // invalide : le test l'explique.
    final insecure = widget.draft.urlError == DraftError.urlInsecure;
    if (!widget.draft.canConnect && !insecure) return widget.onInvalid();
    final tester = ref.read(connectionTesterProvider);
    final prepared = await widget.draft.toEndpoint(
      ref.read(secretStoreProvider),
      serverId: widget.serverId,
    );
    if (!mounted) return;
    setState(() {
      _steps.clear();
      _outcome = null;
    });
    if (prepared case Err(:final failure)) {
      setState(() => _outcome = TestFailed(TestStep.address, failure));
      return;
    }
    final endpoint = (prepared as Ok<McpEndpoint>).value;
    setState(() {
      _running = tester
          .run(endpoint, serverId: widget.serverId)
          .listen(
            (event) => setState(() {
              if (event is TestStarted) {
                _steps.add(event.step);
              } else {
                _outcome = event;
                _running = null;
              }
            }),
            onDone: () {
              if (mounted) setState(() => _running = null);
            },
          );
    });
  }

  void _stop() {
    unawaited(_running?.cancel());
    setState(() {
      _running = null;
      _steps.clear();
    });
  }

  String _label(TestStep step) {
    final l10n = context.l10n;
    return switch (step) {
      TestStep.address => l10n.testAddress,
      TestStep.network => l10n.testNetwork,
      TestStep.security => l10n.testSecurity,
      TestStep.protocol => l10n.testProtocol,
      TestStep.auth => l10n.testAuth,
      TestStep.content => l10n.testContent,
    };
  }

  String? _hint(AppFailure failure) {
    final l10n = context.l10n;
    return switch (failure) {
      HostUnreachable() || ConnectionLost() => l10n.testHintUnreachable,
      UrlRefused() => l10n.testHintSecure,
      TlsFailure() => l10n.testHintCertificate,
      AuthRequired() || AccessDenied() => l10n.testHintAuth,
      RequestTimeout() =>
        _steps.contains(TestStep.protocol)
            ? l10n.testHintSlow
            : l10n.testHintUnreachable,
      McpTransportUnknown() || McpProtocolError() || HttpFailure() =>
        widget.draft.isGateway ? l10n.gatewayWrongUrl : l10n.testHintProtocol,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final outcome = _outcome;
    final failedStep = outcome is TestFailed ? outcome.step : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: _running == null ? _start : _stop,
          child: Text(_running == null ? l10n.testRun : l10n.testStop),
        ),
        for (final step in {..._steps, ?failedStep})
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 20,
                  child: step == failedStep
                      ? Icon(
                          Icons.error,
                          size: 20,
                          color: theme.colorScheme.error,
                        )
                      : outcome == null && step == _steps.last
                      ? const Padding(
                          padding: EdgeInsets.all(2),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.check,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(_label(step))),
              ],
            ),
          ),
        if (outcome case TestFailed(:final failure)) ...[
          const SizedBox(height: 12),
          Text(
            describe(failure, l10n).message,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
          if (_hint(failure) case final hint?) Text(hint),
        ],
        if (outcome case TestSucceeded(
          :final server,
          :final tools,
          :final resources,
          :final prompts,
        )) ...[
          const SizedBox(height: 12),
          Text(
            l10n.testSuccess(server.name, server.version).trim(),
            style: theme.textTheme.titleSmall,
          ),
          Text(
            [
              server.transport == McpTransport.sse
                  ? l10n.transportSse
                  : l10n.transportHttp,
              l10n.serverToolCount(tools),
              l10n.serverResourceCount(resources),
              l10n.serverPromptCount(prompts),
            ].join(' · '),
          ),
        ],
      ],
    );
  }
}
