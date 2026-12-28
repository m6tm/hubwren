# ADR 0002 : OAuth

- Statut : accepté, sauf le domaine de retour, à choisir
- Date : 28 décembre 2026
- Ticket : HUB-9

## Décision

1. Le parcours OAuth est celui de **`mcp_dart`** : découverte, enregistrement, PKCE, paramètre `resource`, contrôle de `state` et de l'émetteur.
2. La page de connexion s'ouvre dans le **navigateur système**, par `url_launcher`.
3. Le retour se fait par un **lien HTTPS** (App Link sur Android, Universal Link sur iOS) vers `https://<domaine>/oauth/callback`.

## Pourquoi pas `flutter_appauth`

Il gère bien l'échange de code, mais pas ce qui est propre à MCP : découverte depuis le serveur, enregistrement, paramètre `resource`. Il faudrait l'écrire nous-mêmes. Comparaison faite sur ses fonctions documentées ; il n'a pas été exécuté.

## Adresse de retour

`mcp_dart` **refuse les schémas privés** comme `hubwren://`. Il n'accepte que HTTPS ou `http://127.0.0.1`.

| | Prototype | MVP |
|---|---|---|
| Android et iOS | `http://127.0.0.1:<port libre>/oauth/callback`, écouté par l'app | `https://<domaine>/oauth/callback` |
| Limite | iOS peut suspendre l'app pendant que le navigateur est devant | Demande un domaine |

Le domaine sert trois fichiers statiques : `assetlinks.json`, `apple-app-site-association` et le *Client ID Metadata Document*. Aucun serveur applicatif.

**À faire dès que le domaine est connu** (HUB-31) : la route go_router `/oauth/callback`, le filtre Android et le domaine associé iOS. Rien n'est déclaré avant, pour ne pas viser un domaine qui ne nous appartient pas.

## Vérifié

Contre notre serveur de test, de bout en bout : découverte, enregistrement, autorisation, échange, appel d'outil, jeton expiré, `state` et émetteur falsifiés, hôte d'autorisation étranger. La réception du retour sur `127.0.0.1` est testée à part.

**Pas encore vérifié** : le parcours sur un vrai téléphone et avec un fournisseur OAuth réel (HUB-12).

## Règles

- Si l'autorisation se fait sur un autre hôte que le serveur, l'app nomme cet hôte et demande l'accord.
- Le SDK ferme son transport quand une connexion échoue, ce qui perdrait le parcours en cours. L'autorisation a donc son propre transport.

## Limites

- **Secret client** : le SDK l'accepte, mais l'adaptateur ne le propose pas encore (HUB-31, option avancée).
- **Serveur sans enregistrement dynamique** : il faut le *Client ID Metadata Document*, donc le domaine, ou un identifiant saisi à la main.
- **App tuée pendant la connexion** : le parcours est perdu et doit être recommencé.
- **Renouvellement du jeton** : à la charge de l'app (HUB-32). Aujourd'hui, un jeton expiré relance la connexion.
