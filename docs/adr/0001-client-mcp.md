# ADR 0001 : client MCP

- Statut : accepté
- Date : 28 décembre 2026
- Ticket : HUB-6

## Décision

Hubwren utilise **`mcp_dart`**, figé à la version exacte **2.4.5**, derrière le port `McpClient` (`lib/features/servers/domain/mcp_client.dart`). Aucun type du SDK ne sort de `data/`.

## Comparaison

Relevé du 28 décembre 2026. « Présent » signifie trouvé dans le code du paquet ; seul `mcp_dart` a été exécuté.

| Critère | `mcp_dart` 2.4.5 | `mcp_client` 3.0.3 | `dart_mcp` 0.5.2 | `adk_mcp` 2026.12.26 |
|---|---|---|---|---|
| Streamable HTTP (SRV-1) | Testé | Présent | Absent | Présent |
| HTTP+SSE (SRV-2) | Testé, déprécié | Présent | Absent | Absent |
| Protocole `2026-07-28` | Testé | Présent | Absent | Présent |
| Ancien protocole | Testé | Présent | Présent | Présent |
| OAuth avec PKCE et découverte (SRV-4) | Testé | Présent | Absent | Absent |
| Outils, ressources, prompts (SRV-5, 6) | Testé | Présent | Présent | Non vérifié |
| Android et iOS | Annoncé | Annoncé | Annoncé | Annoncé |
| Licence | MIT | MIT | BSD-3 | Apache 2.0 |
| Points pub.dev | 160/160 | 150/160 | 150/160 | 150/160 |
| Téléchargements sur 30 jours | environ 329 000 | environ 2 400 | environ 709 000 | environ 3 900 |

SRV-3 (stdio par une passerelle) revient à une URL ordinaire. SRV-7 (expliquer un échec) dépend de notre adaptateur.

`dart_mcp`, de l'équipe Dart, est le plus téléchargé, mais il se dit expérimental et n'a pas de transport HTTP.

## Écarts trouvés, et réponse

| Constat sur `mcp_dart` 2.4.5 | Réponse |
|---|---|
| Le transport crée son propre client HTTP | `http.runWithClient` au moment de le construire. Vérifié. |
| Pas de repli si le serveur répond « version non prise en charge » (-32022) | L'adaptateur réessaie avec l'ancien protocole |
| **Un seul schéma d'outil inattendu fait rejeter toute la liste.** Vu sur le serveur public de BigQuery, avec `"default": "false"` sur un booléen | L'adaptateur relit la liste sans l'interpréter |
| Avec un fournisseur OAuth, exige une connexion même d'un serveur ouvert | OAuth n'est branché qu'une fois un jeton obtenu |
| Le code HTTP d'une erreur n'existe que dans le texte du message | Lu par une expression régulière. Fragile : couvert par des tests |
| `callTool` rejette un résultat non conforme au schéma de sortie déclaré | Accepté : erreur affichée |
| Les redirections ne sont pas suivies | Accepté : plus sûr. L'erreur devra l'expliquer (HUB-36) |

Le port ne couvre pas encore l'écoute des changements de liste. Elle sera ajoutée avec HUB-33.

## Risques

- **HTTP+SSE peut disparaître du SDK** : son retrait est permis depuis le 18 août 2026. La version figée nous protège. Si besoin, ce transport sera copié dans l'app.
- Le SDK change vite : cinq mois séparent la 2.4.0 de la 2.4.5. Toute mise à jour passe par `test/servers/`, y compris les tests `LIVE`.

## Plan de repli

Remplacer l'adaptateur par `mcp_client`. Seuls `mcp_dart_client.dart`, `oauth_session.dart` et le prototype sont touchés ; les tests du port restent valables.
