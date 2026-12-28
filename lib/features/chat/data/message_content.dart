import '../domain/message.dart';

/// Format du contenu en base. L'augmenter à chaque changement, et garder la
/// lecture des anciens numéros.
const _version = 2;

Map<String, Object?> encodeMessageContent(Message message) => {
  'v': _version,
  'text': message.text,
  if (message.notice case final notice?) 'notice': notice.name,
  if (message.omittedMessages > 0) 'omitted': message.omittedMessages,
  if (message.toolCalls.isNotEmpty)
    'toolCalls': [
      for (final call in message.toolCalls)
        {
          'id': call.id,
          'serverId': call.serverId,
          'serverName': call.serverName,
          'toolName': call.toolName,
          'arguments': call.arguments,
          'state': call.state.name,
          if (call.problem case final problem?) 'problem': problem.name,
          if (call.duration case final duration?) 'ms': duration.inMilliseconds,
          if (call.result case final result?)
            'result': {'text': result.text, 'isError': result.isError},
        },
    ],
  if (message.native case final native?)
    'native': {'provider': native.provider, 'blocks': native.blocks},
};

/// Complète [message] avec le contenu lu en base.
Message decodeMessageContent(Map<String, Object?> json, Message message) {
  // La version 1 ignorait seulement des champs facultatifs.
  if (json['v'] != _version && json['v'] != 1) {
    throw FormatException('Version de contenu inconnue : ${json['v']}');
  }
  return message.copyWith(
    text: json['text']! as String,
    notice: switch (json['notice']) {
      final String name => MessageNotice.values.byName(name),
      _ => null,
    },
    omittedMessages: json['omitted'] as int? ?? 0,
    toolCalls: [
      for (final call in (json['toolCalls'] as List<Object?>? ?? []))
        _toolCall(call! as Map<String, Object?>),
    ],
    native: switch (json['native']) {
      {
        'provider': final String provider,
        'blocks': final List<Object?> blocks,
      } =>
        NativeContent(provider, blocks.cast()),
      _ => null,
    },
  );
}

ToolCall _toolCall(Map<String, Object?> json) => ToolCall(
  id: json['id']! as String,
  serverId: json['serverId']! as String,
  serverName: json['serverName'] as String? ?? '',
  toolName: json['toolName']! as String,
  arguments: json['arguments']! as Map<String, Object?>,
  state: ToolCallState.values.byName(json['state']! as String),
  problem: switch (json['problem']) {
    final String name => ToolProblem.values.byName(name),
    _ => null,
  },
  duration: switch (json['ms']) {
    final int ms => Duration(milliseconds: ms),
    _ => null,
  },
  result: switch (json['result']) {
    {'text': final String text, 'isError': final bool isError} => ToolResult(
      text,
      isError: isError,
    ),
    _ => null,
  },
);
