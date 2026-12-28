# Contribuer à Hubwren

Merci de votre aide. *English is welcome in issues and pull requests.*

## Signaler un problème ou proposer une idée

Ouvrez un [ticket](https://github.com/m6tm/hubwren/issues/new/choose). **Ne collez jamais une clé d'IA, un jeton ou l'adresse privée d'un serveur.** Une faille se signale en privé : [SECURITY.md](SECURITY.md).

Pour un changement important, ouvrez d'abord un ticket : on se met d'accord avant que vous y passiez du temps.

## Proposer du code

1. Créez une copie du dépôt et une branche à partir de `main`.
2. Installez le projet : voir « Développer » dans le [README](README.md).
3. Ajoutez un test pour tout comportement nouveau ou corrigé.
4. Lancez les vérifications, les mêmes que sur GitHub :

   ```sh
   dart format lib test integration_test tools
   flutter gen-l10n
   flutter analyze
   dart run tools/check_texts.dart
   flutter test
   ```

5. Ouvrez une pull request vers `main`.

## Règles du projet

- **Aucun outil ne part sans accord**, sauf règle créée par l'utilisateur. Un seul fichier peut appeler un outil, et un test le vérifie.
- **Aucun secret** hors du coffre du téléphone : ni base, ni journaux, ni messages d'erreur.
- **Pas de télémétrie**, ni de service obligatoire.
- **Aucun texte visible dans le code** : tout est dans `lib/core/l10n/app_fr.arb` et `app_en.arb`, dans les deux langues.
- Le domaine ne dépend ni de Flutter ni des SDK : voir [l'architecture](docs/ARCHITECTURE.md).
- Une nouvelle dépendance doit être utile, maintenue et sous licence compatible (MIT, BSD, Apache 2.0).
- L'interface suit [DESIGN.md](DESIGN.md).

## Licence des contributions

En proposant du code, vous acceptez qu'il soit distribué sous la [licence Apache 2.0](LICENSE) du projet, comme le prévoit sa section 5.
