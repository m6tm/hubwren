# Hubwren

**Your AI and your tools, from your Android phone.** · [Français](README.md)

Hubwren connects the AI of your choice (Claude, OpenAI or Gemini) to your [MCP](https://modelcontextprotocol.io) servers: notes, calendar, code… You chat, the AI suggests using a tool, the app shows exactly what will be sent, and you decide.

### [Download the latest version](https://github.com/m6tm/hubwren/releases/latest)

![Hubwren splash and welcome screens, in French](docs/images/accueil.png)

> **Young project.** All journeys pass on an Android emulator, but the app has not been validated on a range of real phones yet. The code stays iOS-compatible but has never been built for it.

## What it does

- **Chat** with Claude, OpenAI or Gemini, using your own key.
- **Use your tools**: MCP servers over Streamable HTTP or HTTP+SSE, open, with a key or with OAuth. A `stdio` server needs [a gateway](docs/passerelle.md) (in French).
- **Stay in control**: the app asks before every tool, unless you created a rule. A log keeps track of everything.
- **Lock the app**, optionally, with your fingerprint, face or phone passcode.

In French and English, in light and dark themes.

## Install

On Android 7 or later, download the `.apk` from the [latest release](https://github.com/m6tm/hubwren/releases/latest), open it, and allow the installation if asked. Then follow the [user guide](docs/user-guide.md).

## Your data

No Hubwren account, no analytics, no server in between. Keys stay in the phone's secure storage and conversations stay on the phone. Your messages and tool results go to the AI provider and the servers you chose.

## Build

You need Flutter 3.50.4 and the Android SDK.

```sh
flutter pub get
flutter gen-l10n
flutter run
flutter test
```

Code comments and technical documents are in French. Issues and pull requests are welcome in English or French: see [CONTRIBUTING.md](CONTRIBUTING.md). Report security issues [privately](SECURITY.md).

## License

[Apache 2.0](LICENSE). The Bricolage Grotesque font keeps its own [Open Font License](assets/fonts/BricolageGrotesque-OFL.txt). The license grants no right to the Hubwren name. Hubwren is an independent project, not affiliated with Anthropic, OpenAI or Google.
