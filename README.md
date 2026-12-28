# Hubwren

Application mobile qui relie une IA (Claude, OpenAI ou Gemini) à vos serveurs MCP. Vous apportez votre clé d'IA et vos serveurs ; tout reste sur le téléphone, et chaque outil demande votre accord par défaut.

**État : MVP écrit, pas encore validé sur téléphone.** On discute avec Claude, OpenAI ou Gemini, qui peuvent utiliser les outils de vos serveurs MCP après votre accord. Les outils se lancent aussi à la main. Règles et journal des actions sont dans Réglages > Autorisations.

## Prérequis

- Flutter 3.50.4 (Dart 3.14.4)
- Pour Android : le SDK Android et un téléphone ou un émulateur
- Pour iOS : un Mac avec Xcode

## Commandes

```sh
flutter pub get
flutter gen-l10n
flutter run
flutter analyze
flutter test
```

Quelques tests visent de vrais services : serveurs MCP publics, et fournisseurs d'IA avec une clé fausse. Ils ne tournent que sur demande :

```sh
flutter test --dart-define=LIVE=true
```

Les parcours principaux tournent avec les autres tests. Pour les rejouer sur un téléphone ou un émulateur, l'app désinstallée au préalable :

```sh
flutter test integration_test
```

Pour essayer l'app sans serveur à soi : [serveur MCP de test](tools/mcp-test-server/README.md).

Pour un serveur MCP qui tourne sur un ordinateur : [guide de la passerelle](docs/passerelle.md).

Après un changement de la base : voir « Changer la base » dans [l'architecture](docs/ARCHITECTURE.md).

## Textes affichés

Aucun texte visible n'est écrit dans le code. Ils sont dans `lib/core/l10n/app_fr.arb` et `app_en.arb`. Après une modification : `flutter gen-l10n`, puis `dart run tools/check_texts.dart`, qui repère les textes en dur et les traductions manquantes.

## Documents

- Guide d'utilisation : [français](docs/guide-utilisateur.md), [anglais](docs/user-guide.md)
- [Dépannage](docs/depannage.md)
- [Cahier des charges (PRD)](docs/PRD.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Sécurité](docs/SECURITE.md)
- [ADR 0001 : client MCP](docs/adr/0001-client-mcp.md)
- [ADR 0002 : OAuth](docs/adr/0002-oauth.md)
- [ADR 0003 : fournisseurs d'IA](docs/adr/0003-fournisseurs-ia.md)
- [ADR 0004 : stockage et sauvegardes](docs/adr/0004-stockage.md)
- [Guide de la passerelle](docs/passerelle.md)
- [Rapport de Phase 0](docs/phase-0-report.md)
- [Essai réel d'une journée](docs/essai-reel.md)

Le suivi se fait dans Jira, projet HUB.

## Publier une version

1. Même numéro dans `pubspec.yaml` et `lib/core/app_info.dart`.
2. Recréer `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) à partir de la clé de publication. Elle n'est pas dans le dépôt : **perdue, plus aucune mise à jour ne s'installe par-dessus l'app**.
3. `flutter build apk --release --target-platform android-arm,android-arm64`
