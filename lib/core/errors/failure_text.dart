import '../l10n/l10n.dart';
import 'app_failure.dart';

enum FailureAction {
  retry,
  openSettings,
  checkUrl,
  signIn,
  changeModel,
  newConversation,
}

/// Message à montrer pour un échec, et ce que l'utilisateur peut faire.
class FailureText {
  const FailureText(this.message, [this.action]);

  final String message;
  final FailureAction? action;
}

/// Sans cas par défaut : un nouvel échec sans message ne compile pas.
FailureText describe(AppFailure failure, AppLocalizations l10n) {
  const retry = FailureAction.retry;
  const settings = FailureAction.openSettings;
  const url = FailureAction.checkUrl;
  const signIn = FailureAction.signIn;
  const changeModel = FailureAction.changeModel;
  const newConversation = FailureAction.newConversation;
  return switch (failure) {
    NetworkOffline() => FailureText(l10n.errorOffline, retry),
    RequestTimeout() => FailureText(l10n.errorTimeout, retry),
    HostUnreachable() => FailureText(l10n.errorUnreachable, url),
    ConnectionLost() => FailureText(l10n.errorConnectionLost, retry),
    TlsFailure() => FailureText(l10n.errorTls, url),
    UrlRefused() => FailureText(l10n.errorUrlRefused, url),
    RedirectRefused() => FailureText(l10n.errorRedirect, url),
    HttpFailure(:final status) => FailureText(l10n.errorHttp(status), url),
    ServiceUnavailable() => FailureText(l10n.errorUnavailable, retry),
    RateLimited(retryAfter: final delay?) => FailureText(
      l10n.errorRateLimitedFor(delay.inSeconds),
      retry,
    ),
    RateLimited() => FailureText(l10n.errorRateLimited, retry),
    AuthRequired() => FailureText(l10n.errorAuthRequired, signIn),
    AccessDenied() => FailureText(l10n.errorAccessDenied, signIn),
    OAuthHostUntrusted(:final host) => FailureText(
      l10n.errorOAuthHost(host),
      signIn,
    ),
    OAuthNotOffered() => FailureText(l10n.errorOAuthNotOffered, url),
    OAuthUnsafe() => FailureText(l10n.errorOAuthUnsafe),
    OAuthClientNeeded() => FailureText(l10n.errorOAuthClient, url),
    McpNotConnected() => FailureText(l10n.errorMcpNotConnected, retry),
    McpServerError(:final code) => FailureText(
      l10n.errorMcpServer(code),
      retry,
    ),
    McpProtocolError() => FailureText(l10n.errorMcpProtocol, url),
    McpTransportUnknown() => FailureText(l10n.errorMcpTransport, url),
    AiKeyInvalid() => FailureText(l10n.errorAiKey, settings),
    AiQuotaExceeded() => FailureText(l10n.errorAiQuota, changeModel),
    AiModelUnknown() => FailureText(l10n.errorAiModel, changeModel),
    AiContextTooLong() => FailureText(l10n.errorAiContext, newConversation),
    AiRequestInvalid() => FailureText(l10n.errorAiRequest, changeModel),
    VaultUnavailable() => FailureText(l10n.errorVaultUnavailable, retry),
    VaultUnreadable() => FailureText(l10n.errorVaultUnreadable, settings),
    DatabaseFailure() => FailureText(l10n.errorDatabase, retry),
    Cancelled() => FailureText(l10n.errorCancelled),
    UnknownFailure() => FailureText(l10n.errorUnknown, retry),
  };
}

extension FailureActionLabel on FailureAction {
  String label(AppLocalizations l10n) => switch (this) {
    FailureAction.retry => l10n.actionRetry,
    FailureAction.openSettings => l10n.actionOpenSettings,
    FailureAction.checkUrl => l10n.actionCheckUrl,
    FailureAction.signIn => l10n.actionSignIn,
    FailureAction.changeModel => l10n.actionChangeModel,
    FailureAction.newConversation => l10n.actionNewConversation,
  };
}
