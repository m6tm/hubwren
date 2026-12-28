# Hubwren

Application mobile qui relie une IA (Claude, OpenAI ou Gemini) à vos serveurs MCP. Vous apportez votre clé d'IA et vos serveurs ; tout reste sur le téléphone, et chaque outil demande votre accord par défaut.

**État : chat et actions du MVP écrits, pas encore validés sur téléphone.** On discute avec Claude, OpenAI ou Gemini, qui peuvent utiliser les outils de vos serveurs MCP après votre accord. Les outils se lancent aussi à la main. Règles et journal des actions sont dans Réglages > Autorisations.

## Prérequis

- Flutter 3.50.4 (Dart 3.14.4)
- Pour Android : le SDK Android et un téléphone ou un émulateur
- Pour iOS : un Mac avec Xcode

## Commandes

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```

Quelques tests visent de vrais services : serveurs MCP publics, et fournisseurs d'IA avec une clé fausse. Ils ne tournent que sur demande :

```sh
flutter test --dart-define=LIVE=true
```

Pour essayer l'app sans serveur à soi : [serveur MCP de test](tools/mcp-test-server/README.md).

Pour un serveur MCP qui tourne sur un ordinateur : [guide de la passerelle](docs/passerelle.md).

Après un changement de la base : voir « Changer la base » dans [l'architecture](docs/ARCHITECTURE.md).

## Textes affichés

Aucun texte visible n'est écrit dans le code. Ils sont dans `lib/core/l10n/app_fr.arb` et `app_en.arb`. Après une modification : `flutter gen-l10n`.

## Documents

- [Cahier des charges (PRD)](docs/PRD.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Sécurité](docs/SECURITE.md)
- [ADR 0001 : client MCP](docs/adr/0001-client-mcp.md)
- [ADR 0002 : OAuth](docs/adr/0002-oauth.md)
- [ADR 0003 : fournisseurs d'IA](docs/adr/0003-fournisseurs-ia.md)
- [Guide de la passerelle](docs/passerelle.md)
- [Rapport de Phase 0](docs/phase-0-report.md)

Le suivi se fait dans Jira, projet HUB.
