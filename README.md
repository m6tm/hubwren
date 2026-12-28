# Hubwren

**Votre IA et vos outils, depuis votre téléphone Android.** · [English](README.en.md)

[![Vérifications](https://github.com/m6tm/hubwren/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/m6tm/hubwren/actions/workflows/ci.yml)
[![Licence Apache 2.0](https://img.shields.io/badge/licence-Apache%202.0-1A5440)](LICENSE)

Hubwren relie l'IA de votre choix (Claude, OpenAI ou Gemini) à vos serveurs [MCP](https://modelcontextprotocol.io) : notes, agenda, code… Vous discutez, l'IA propose d'utiliser un outil, l'app montre exactement ce qui sera envoyé, et vous décidez.

### [Télécharger la dernière version](https://github.com/m6tm/hubwren/releases/latest)

![Écran de démarrage et pages d'accueil de Hubwren](docs/images/accueil.png)

> **Projet jeune.** Tous les parcours passent sur émulateur Android, mais l'app n'a pas encore été validée sur un éventail de vrais téléphones. Le code reste compatible iOS, sans y avoir été compilé.

## Ce que fait l'app

- **Discuter** avec Claude, OpenAI ou Gemini, avec votre propre clé.
- **Utiliser vos outils** : serveurs MCP en Streamable HTTP ou HTTP+SSE, ouverts, avec clé ou avec OAuth. Un serveur `stdio` passe par [une passerelle](docs/passerelle.md).
- **Garder la main** : votre accord est demandé avant chaque outil, sauf règle que vous avez créée. Un journal garde tout.
- **Verrouiller l'app**, en option, par empreinte, visage ou code du téléphone.

En français et en anglais, en thème clair ou sombre.

![Conversation, demande d'accord, serveurs et réglages](docs/images/ecrans.png)

## Installer

1. Depuis votre téléphone (Android 7 ou plus récent), téléchargez le fichier `.apk` de la [dernière version](https://github.com/m6tm/hubwren/releases/latest).
2. Ouvrez-le. Android peut demander d'autoriser l'installation depuis votre navigateur : acceptez.
3. Au premier lancement, ajoutez une clé d'IA. Elle se crée chez le fournisseur choisi, qui facture son usage selon ses tarifs.

Pour mettre à jour, installez la nouvelle version par-dessus l'ancienne : vos données restent en place.

Chaque version indique l'empreinte SHA-256 de son APK. Les APK officiels sont signés avec ce certificat :

```
FF:2A:5D:E0:30:9D:55:25:1F:16:8B:ED:26:4E:F3:DC:7C:D3:C6:31:B7:1C:26:B4:2D:A3:56:C6:FD:E5:59:9D
```

## Vos données

- Pas de compte Hubwren, pas de mesure d'audience, pas de serveur intermédiaire.
- Vos clés sont dans le coffre sécurisé du téléphone. Vos conversations restent sur le téléphone.
- Vos messages et les résultats d'outils partent chez le fournisseur d'IA choisi et chez les serveurs que vous ajoutez.
- Rien n'est sauvegardé ailleurs : désinstaller l'app efface tout.

Détails et limites connues : [sécurité](docs/SECURITE.md).

## Développer

### Prérequis

- Flutter 3.50.4 (Dart 3.14.4)
- Pour Android : le SDK Android et un téléphone ou un émulateur
- Pour iOS : un Mac avec Xcode

### Commandes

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

### Textes affichés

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
- [Journal des versions](CHANGELOG.md)

Les références `HUB-12` renvoient au suivi interne du projet, qui n'est pas public. Pour en parler, ouvrez un ticket ici.

## Publier une version

1. Même numéro dans `pubspec.yaml` et `lib/core/app_info.dart`.
2. Recréer `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) à partir de la clé de publication. Elle n'est pas dans le dépôt : **perdue, plus aucune mise à jour ne s'installe par-dessus l'app**.
3. `flutter build apk --release --target-platform android-arm,android-arm64`
4. Ajouter la version dans `CHANGELOG.md`, puis créer la release `vX.Y.Z` avec l'APK et son empreinte SHA-256.

Sans cette clé, l'APK est signé avec la clé d'essai : il marche, mais ne remplace pas l'app officielle.

## Contribuer

Les signalements, idées, traductions et corrections sont bienvenus : voir [CONTRIBUTING.md](CONTRIBUTING.md) et le [code de conduite](CODE_OF_CONDUCT.md). **Une faille de sécurité se signale en privé**, voir [SECURITY.md](SECURITY.md).

## Licence

Code et illustrations sous [licence Apache 2.0](LICENSE). La police Bricolage Grotesque garde la sienne, l'[Open Font License](assets/fonts/BricolageGrotesque-OFL.txt). La licence n'accorde aucun droit sur le nom Hubwren : si vous distribuez une version modifiée, merci de choisir un autre nom et un autre identifiant d'application.

Hubwren est un projet indépendant, sans lien avec Anthropic, OpenAI ou Google.
