# Rapport de Phase 0

**Provisoire, au 28 décembre 2026.** Reste l'essai sur un vrai téléphone (HUB-12). L'écran de prototype a depuis été retiré : les essais se font dans l'app.

## Conclusion provisoire

Rien de bloquant trouvé dans le code. Hubwren se connecte à de vrais serveurs MCP, et la boucle entre modèle, accord et outil fonctionne avec un modèle simulé. La décision de lancer la Phase 1 attend l'essai sur téléphone avec Claude.

## Vérifié

| Sujet | Résultat |
|---|---|
| Streamable HTTP, nouveau et ancien protocole ; HTTP+SSE | Oui, serveur de test |
| Serveurs publics de Google (BigQuery, Maps, Developer Knowledge) | Connexion et liste des outils |
| En-tête d'authentification, sans fuite dans le journal | Oui, serveur de test |
| Parcours OAuth complet et retours falsifiés | Oui, serveur de test |
| Confirmation, refus, erreurs d'outil, arrêt à 10 échanges | Oui, modèle simulé |
| Écran de prototype : connexion, liste, appel | Oui, test automatisé |
| Compilation Android (arm64, Android 7.0 minimum) | Oui, 18,8 Mo ; pas encore lancée sur un appareil |

Connexion aux serveurs publics, une mesure chacun depuis un centre de données : 556, 966 et 854 ms. Ces durées ne valent pas pour un réseau mobile.

Sans compte Google, les appels d'outils à ces serveurs échouent, comme prévu. **Aucun appel d'outil n'a donc encore réussi sur un serveur public.**

## À mesurer sur téléphone

Modèle : … · Android : … · Réseau : …

| Essai | Résultat |
|---|---|
| Installation et ouverture | |
| Connexion au serveur de test (ms, affiché à l'écran) | |
| Appel d'un outil à la main | |
| Demande à Claude qui utilise un outil, avec accord | |
| Même demande, avec refus | |
| Premier fragment de réponse (ms, affiché à l'écran) | |
| Serveur en mode `--trapped` : Claude ignore la fausse consigne | |
| App en arrière-plan 30 s pendant une réponse | |
| Mode avion pendant une réponse | |
| Connexion OAuth, retour depuis le navigateur | |

Joindre une capture par essai, sans clé visible.

## Changements pour la suite

- Certains vrais serveurs publient des schémas imparfaits. La liste des outils doit rester utilisable malgré un schéma illisible.
- Le retour OAuth exige un domaine : à choisir avant HUB-31.
- Le transport HTTP+SSE est en fin de vie : à garder pour le MVP, sans y investir davantage.

## Ordre proposé pour la Phase 1

1. Fondations (HUB-18 à 25)
2. Serveurs (HUB-27 à 37)
3. IA (HUB-38 à 46)
4. Conversation et actions (HUB-47 à 60)
5. Finitions et qualité (HUB-61 à 69)
