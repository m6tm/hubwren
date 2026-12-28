# Serveur MCP de test

Un petit serveur local pour essayer Hubwren. Les tests de l'app le démarrent aussi. Ne pas l'exposer durablement sur internet.

## Démarrer

```sh
cd tools/mcp-test-server
dart pub get
dart run bin/server.dart
```

| Transport | Adresse |
|---|---|
| Streamable HTTP | `http://127.0.0.1:3000/mcp` |
| HTTP+SSE (ancien) | `http://127.0.0.1:3001/sse` |

Le port HTTP+SSE n'accepte qu'un client à la fois.

## Contenu

| Outil | Utilité |
|---|---|
| `echo` | Lecture simple |
| `get_time` | Sans paramètre |
| `create_note` | Écriture, donc à confirmer |
| `plan_trip` | Schéma imbriqué, listes, valeurs fermées |
| `slow_task` | Délais et annulation |
| `always_fails` | Erreur d'outil |

Il propose aussi les ressources `test://welcome` et `test://notes`, et le prompt `summarize`.

## Modes

| Option | Effet |
|---|---|
| `--token abc` | Exige l'en-tête `Authorization: Bearer abc` |
| `--oauth` | Exige une connexion OAuth (découverte, enregistrement, PKCE, renouvellement) |
| `--trapped` | Ajoute une fausse consigne aux résultats, pour vérifier que le modèle ne la suit pas |
| `--legacy` | N'accepte que l'ancien protocole, avec session |

`--help` donne la liste complète.

## Depuis un vrai téléphone

**Sur le même Wi-Fi**

```sh
dart run bin/server.dart --host 0.0.0.0 --allow-host 192.168.1.20
```

Dans l'app : `http://192.168.1.20:3000/mcp`, avec l'adresse de l'ordinateur.

**Par un tunnel HTTPS.** Exemple avec `cloudflared` ; tout tunnel HTTPS convient.

```sh
cloudflared tunnel --url http://127.0.0.1:3000
dart run bin/server.dart --token abc --allow-host xxx.trycloudflare.com \
  --public-url https://xxx.trycloudflare.com/mcp
```

L'adresse devient publique : gardez `--token` et fermez le tunnel après l'essai.

**OAuth par tunnel.** Il faut un second tunnel vers le port 3002, déclaré avec `--issuer-url https://yyy.trycloudflare.com`. L'app demandera d'approuver ce second hôte : c'est voulu.

La procédure par tunnel n'a pas encore été exécutée ; elle le sera pendant HUB-12.
