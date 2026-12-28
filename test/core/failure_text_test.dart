import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hubwren/core/errors/failure_text.dart';
import 'package:hubwren/core/errors/result.dart';
import 'package:hubwren/core/l10n/l10n.dart';

void main() {
  // L'oubli d'un message ne compile pas (`switch` exhaustif). Cette liste
  // vérifie les textes eux-mêmes.
  const secret = 'token=S3cr3tValeur42';
  const failures = <AppFailure>[
    NetworkOffline(secret),
    RequestTimeout(),
    HostUnreachable(secret),
    ConnectionLost(secret),
    TlsFailure(secret),
    UrlRefused(secret),
    RedirectRefused(),
    HttpFailure(500, secret),
    ServiceUnavailable(secret),
    RateLimited(retryAfter: Duration(seconds: 30), detail: secret),
    RateLimited(retryAfter: Duration(seconds: 1)),
    RateLimited(detail: secret),
    AuthRequired(secret),
    AccessDenied(secret),
    OAuthHostUntrusted('auth.example.com'),
    OAuthNotOffered(secret),
    OAuthUnsafe(secret),
    OAuthClientNeeded(secret),
    McpNotConnected(),
    McpServerError(-32000, secret),
    McpProtocolError(secret),
    McpTransportUnknown(secret),
    AiKeyInvalid(secret),
    AiModelUnknown(secret),
    AiContextTooLong(secret),
    AiRequestInvalid(secret),
    VaultUnavailable(secret),
    VaultUnreadable(secret),
    DatabaseFailure(secret),
    Cancelled(),
    UnknownFailure(secret),
  ];

  test('chaque échec a un message en français et en anglais, sans secret', () {
    final fr = lookupAppLocalizations(const Locale('fr'));
    final en = lookupAppLocalizations(const Locale('en'));
    for (final failure in failures) {
      final french = describe(failure, fr);
      final english = describe(failure, en);
      expect(french.message, isNotEmpty);
      expect(french.message, isNot(english.message));
      expect(french.action, english.action);
      expect(
        '${french.message}${english.message}$failure',
        isNot(contains('S3cr3t')),
      );
    }
    for (final action in FailureAction.values) {
      expect(action.label(fr), isNot(action.label(en)));
    }
    expect(
      describe(failures[9], fr).message,
      'Trop de demandes. Réessayez dans 30 secondes.',
    );
  });
}
