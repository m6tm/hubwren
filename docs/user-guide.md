# Hubwren: user guide

*[Version française](guide-utilisateur.md)*

Hubwren connects an AI (Claude, OpenAI or Gemini) to your MCP servers. You chat, the AI asks to use a tool, and you decide.

## 1. Add an AI key

Settings → AI providers → pick yours.

1. Tap “Open this site” and create a key in your account.
2. Copy it and paste it into Hubwren.
3. Save and test it.

The provider bills usage to your account. The test is free and says nothing about your balance.

## 2. Add an MCP server

Servers → add a server. This is optional: without a server, you simply chat with the AI.

- **Address**: given by the service, often ending in `/mcp`.
- **Headers**: if the service needs a key, usually an `Authorization` header set to `Bearer` followed by the key.
- **Account**: if the server requires one, sign in when asked. This happens in your browser.

For a server running on your computer, see the [gateway guide](passerelle.md) (in French).

## 3. Chat

Start a new conversation from the Chat tab. The model and the tools on offer can be changed inside the conversation.

When the AI wants to use a tool, the app shows what will be sent:

| Choice | Effect |
|---|---|
| Allow once | This call only |
| Refuse | Nothing is sent, and the AI is told |
| Always allow | No more questions for this tool, whatever the parameters |
| Block this tool | Always refused, without asking |

Read the parameters before you accept. Keep “always allow” for harmless tools.

## 4. Check and undo

Settings → Permissions: tools always allowed, blocked tools, and a log of everything that was requested.

## If a server is offline

Hubwren retries by itself. You can keep chatting without its tools, or open its page and try again.

## Lock the app

Settings → Lock the app. Hubwren then asks for the fingerprint, face or phone code when it opens, and again after a minute away. The phone does the checking: Hubwren never receives your fingerprint.

## Your data

- Conversations and the log stay on the phone. Your keys are in its secure storage.
- Your messages and tool results go to the AI you chose.
- **Nothing is backed up elsewhere.** Uninstalling the app or changing phones erases everything.
