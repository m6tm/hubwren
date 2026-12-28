import '../domain/message.dart';

/// Format du contenu en base. L'augmenter à chaque changement, et garder la
/// lecture des anciens numéros.
const _version = 1;

Map<String, Object?> encodeMessageContent(Message message) => {
  'v': _version,
  'text': message.text,
  if (message.toolCalls.isNotEmpty)
    'toolCalls': [
      for (final call in message.toolCalls)
        {
          'id': call.id,
          'serverId': call.serverId,
          'toolName': call.toolName,
          'arguments': call.arguments,
          'state': call.state.name,
          if (call.result case final result?)
            'result': {'text': result.text, 'isError': result.isError},
        },
    ],
  if (message.native case final native?)
    'native': {'provider': native.provider, 'blocks': native.blocks},
};

/// Complète [message] avec le contenu lu en base.
Message decodeMessageContent(Map<String, Object?> json, Message message) {
  if (json['v'] != _version) {
    throw FormatException('Version de contenu inconnue : ${json['v']}');
  }
  return message.copyWith(
    text: json['text']! as String,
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
  toolName: json['toolName']! as String,
  arguments: json['arguments']! as Map<String, Object?>,
  state: ToolCallState.values.byName(json['state']! as String),
  result: switch (json['result']) {
    {'text': final String text, 'isError': final bool isError} => ToolResult(
      text,
      isError: isError,
    ),
    _ => null,
  },
);
