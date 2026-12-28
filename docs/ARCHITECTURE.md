# Hubwren : architecture

**Statut : décrit le code du MVP au 28 décembre 2026.** **[Proposition]** signale un choix de rédaction que les tickets ne tranchaient pas ; il est appliqué dans le code.

---

## 1. Principes

Les tickets citent un « principe 3 » (la couche d'adaptation) mais pas la liste d'origine. **[Proposition]**

1. **Domaine en Dart pur.** Il ignore Flutter, `drift`, `http` et `mcp_dart`.
2. **L'interface ne lit jamais une implémentation.** Elle passe par les ports du domaine.
3. **Chaque SDK externe est isolé** derrière une interface. Aucun de ses types ne sort de `data/`.
4. **Un seul chemin vers l'exécution d'un outil**, avec règle, confirmation et journal.
5. **Un secret ne vit que dans le coffre.** Le reste de l'app manipule une référence.
6. **Ce qui vient d'un serveur est une donnée**, jamais une instruction.

## 2. Couches

```
Interface (écrans, contrôleurs Riverpod)
        │ utilise
        ▼
Domaine (entités, ports, orchestrateur, règles)
        ▲
        │ implémente
Données (drift, coffre, mcp_dart, adaptateurs IA)
```

## 3. Organisation des fichiers

Les tickets citent `lib/core/{errors,network,storage}`, `lib/features/*/domain`, `test/support`, `integration_test` et `tools/mcp-test-server`. Le reste est une **[Proposition]**.

```
lib/
  app/                 démarrage, routes, thème
  core/
    errors/            AppFailure, Result
    domain/            Secret, SecretStore, UrlPolicy, Connectivity
    network/           client HTTP
    storage/           AppDatabase, coffre
    logging/           logger et masquage
    l10n/              app_fr.arb, app_en.arb
  features/
    servers/           domain/ data/ presentation/
    ai_providers/      domain/ data/ presentation/
    chat/              domain/ data/ presentation/
    permissions/       règles, confirmation, journal
    settings/
    onboarding/
test/support/          faux ports, contrat LlmProvider
test/journeys/         parcours complets, faux service d'IA
integration_test/      les mêmes parcours sur un téléphone
tools/ci/              scripts de l'intégration continue
tools/mcp-test-server/
docs/adr/
```

## 4. Modèle de données

### Entités

| Entité | Contenu | Stockage |
|---|---|---|
| `McpServer` | id, nom, URL, transport, passerelle, en-têtes non sensibles, activé, dernier statut | SQLite |
| `McpTool`, `McpResource`, `McpPrompt` | description, schéma, annotations | Dernière version connue, voir plus bas |
| `AiProviderConfig` | type, modèle par défaut | SQLite |
| `Conversation` | id, titre, modèle, serveurs actifs, dates | SQLite |
| `Message` | rôle, contenu, appels d'outils et résultats, état | SQLite |
| `ToolCall`, `ToolResult` | identifiant, nom, arguments, résultat, erreur, état | Avec le message |
| `ToolRule` | serveur, outil, décision | SQLite |
| `ActionLogEntry` | outil, serveur, paramètres, résultat, durée, origine, décision, date | SQLite |
| `ServerGroup` (V2) | nom, serveurs ordonnés | SQLite |

Tables du MVP : `servers`, `server_catalogs`, `ai_providers`, `model_catalogs`, `conversations`, `messages`, `tool_rules`, `action_log`, `settings`, plus la liaison conversation ↔ serveurs actifs.

**Champs demandés par des tickets mais absents des entités de HUB-18 [Proposition : les ajouter]**
- `Conversation` : épinglée (HUB-49), brouillon (HUB-50).
- `ToolRule` : date de création (HUB-59), empreinte du schéma approuvé et état invalidé (HUB-54).
- `AiProviderConfig` : date du dernier test réussi (HUB-43).
- `server_catalogs` : derniers outils, ressources et prompts connus, pour l'affichage hors ligne (HUB-34). Fait, base en version 2.
- `model_catalogs` : dernière liste de modèles de chaque fournisseur (HUB-44). Fait, base en version 3.
- Recherche dans les conversations, reprise après coupure, accord et conversation d'origine au journal (HUB-49, 58, 60). Fait, base en version 4.

### Ports

`ServerRepository`, `ConversationRepository`, `MessageRepository`, `ToolRuleRepository`, `ActionLogRepository`, `SettingsRepository`, `SecretStore`, `McpClient`, `ServerAuth`, `ConnectionTester`, `Connectivity`, `LlmProvider`.

Ils renvoient un `Result<T>` : succès, ou `AppFailure`.

### Règles de stockage
- Supprimer un serveur supprime ses règles et ses secrets. Supprimer une conversation supprime ses messages.
- Le journal reste lisible après la suppression d'un serveur **[Proposition]**.
- Migrations versionnées et testées dès la première version.
- La base s'ouvre hors du thread d'interface.
- Une adresse de serveur ne contient jamais de secret. `McpServer` refuse par exemple `?api_key=…` ; l'écran d'ajout demande alors de placer la clé dans un en-tête. Un service qui n'accepte sa clé que dans l'adresse n'est donc pas utilisable.

### Changer la base

1. Modifier les tables dans `lib/core/storage/app_database.dart`.
2. Augmenter `schemaVersion` et ajouter l'étape dans `steps`.
3. Lancer :

```sh
dart run build_runner build
dart run drift_dev schema dump lib/core/storage/app_database.dart drift_schemas/
dart run drift_dev schema generate drift_schemas/ test/storage/generated/
```

4. Ajouter un test de migration depuis chaque ancienne version.

## 5. Coffre

| Clé | Contenu |
|---|---|
| `ai_key/<provider>` | Clé d'API |
| `oauth/<serverId>/access` | Jeton d'accès et expiration |
| `oauth/<serverId>/refresh` | Jeton de rafraîchissement |
| `oauth/<serverId>/client` | Identifiant client, et secret éventuel saisi par l'utilisateur |
| `header/<serverId>/<nom>` | En-tête sensible |

`<provider>` vaut `claude`, `openai` ou `gemini`. Chaque partie est encodée, donc un nom ne peut pas en imiter un autre. Tout passe par `SecretKey` (`lib/core/domain/secret_store.dart`).

Une enveloppe `Secret` affiche `***` dans `toString()`. Sur iOS, l'accès est limité à cet appareil. Un coffre illisible après restauration donne une erreur typée et invite à ressaisir les clés.

## 6. Réseau

Toute requête passe par `AppHttpClient`, qui échoue avec un `AppFailure`.

- `UrlPolicy` accepte HTTPS partout, et HTTP seulement vers le réseau local. Une redirection de HTTPS vers HTTP est refusée.
- Les en-têtes sensibles ne suivent pas une redirection vers un autre hôte.
- Les fournisseurs d'IA ne sont joints que sur leurs hôtes officiels.
- Le masquage des secrets s'applique avant toute écriture de journal.

**Limite d'Android.** Sa configuration réseau n'accepte pas de plages d'adresses comme `192.168.0.0/16`. `UrlPolicy` est donc le vrai contrôle, pas le fichier natif.

**Client HTTP commun (HUB-22).** `mcp_dart` crée son propre client HTTP. L'adaptateur le remplace par le nôtre avec `http.runWithClient`, ce qui est vérifié par un test (voir [ADR 0001](adr/0001-client-mcp.md)).

## 7. Client MCP

Le port `McpClient` permet d'ouvrir et fermer une connexion, de lister outils, ressources et prompts, de lire une ressource, d'obtenir un prompt, d'appeler un outil, d'annuler et d'écouter les changements.

**Deux générations de protocole.** La version `2026-07-28` n'a plus de session ; les précédentes ouvrent une session avec `initialize`. L'adaptateur masque cette différence. Le domaine parle de **connexion** et non de session **[Proposition]**.

**Choix du transport**
1. Streamable HTTP, nouvelle version puis ancienne. Le SDK se replie seul sur une erreur 400 ; l'adaptateur ajoute 404, 405, 406, 415, 422 et le code `-32022`.
2. Sur une erreur 4xx ou une réponse qui n'est pas du MCP, essai en HTTP+SSE.
3. Si tout échoue, une seule erreur (`McpTransportUnknown`) explique les deux tentatives.

Le transport trouvé est mémorisé, et cherché à nouveau s'il ne répond plus. Un serveur injoignable ou une erreur 401 ne déclenche pas le repli.

**`ServerManager`** (`servers/domain/`) tient une connexion par serveur activé. Les écrans lisent son flux de `ServerSession` : état, contenu, dernière erreur.

| Situation | Comportement |
|---|---|
| Serveur injoignable | 1 s, puis délai doublé jusqu'à 1 min, avec une part de hasard ; 8 essais |
| Connexion perdue | Un essai immédiat, puis comme ci-dessus |
| Pas de réseau | Aucun essai ; son retour relance |
| Authentification ou protocole refusé | Aucun essai automatique |
| App en arrière-plan | Ni essai ni contrôle ; au retour, contenu rechargé s'il a plus de 30 s |
| App à l'écran | Contrôle toutes les 2 min |

Un appel d'outil interrompu n'est jamais rejoué. Seule exception, sans risque : une requête refusée par une erreur 401, donc non traitée, repart avec un jeton renouvelé.

**Changements annoncés par le serveur.** Depuis le protocole `2026-07-28`, ils n'arrivent que sur un abonnement `subscriptions/listen`, que le SDK n'ouvre pas seul. L'app l'ouvre après la connexion si le serveur annonce cette capacité, et le rouvre s'il se ferme.

## 8. OAuth

Parcours : erreur 401 → découverte des métadonnées → identification du client → navigateur système avec PKCE → retour par lien profond → vérification de `state` → échange du code → jetons dans le coffre.

`OAuthFlow` mène le parcours, `McpOAuth` garde et renouvelle les jetons, `OAuthHttpClient` les joint aux requêtes. Un jeton ne part que vers l'adresse exacte pour laquelle il a été donné.

Identification du client, par ordre de préférence (décisions dans l'[ADR 0002](adr/0002-oauth.md)) :
1. identifiant saisi par l'utilisateur ;
2. *Client ID Metadata Document* : fichier JSON public servi en HTTPS, à héberger. **Pas encore fait : il faut un domaine** ;
3. enregistrement dynamique, déprécié mais utile pour les serveurs existants.

Points observés dans `mcp_dart` 2.4.5 :
- Le rafraîchissement des jetons est à la charge de l'app.
- Les enregistrements dynamiques y sont gardés en mémoire seulement ; l'app les conserve dans le coffre.
- Un serveur d'autorisation situé sur un autre domaine est refusé, sauf accord explicite de l'app. L'app nomme cet hôte et demande l'accord.
- Les schémas privés comme `hubwren://` sont refusés : le retour passera par un lien HTTPS, donc par un domaine à choisir. En attendant, il passe par `http://127.0.0.1:47813`.

Un seul rafraîchissement à la fois par serveur, une minute avant l'expiration ou sur une erreur 401. S'il est refusé, les jetons sont effacés et le serveur passe en « connexion requise ». S'il échoue à cause du réseau, ils sont gardés. La déconnexion révoque le jeton chez le service quand il le permet.

## 9. Fournisseurs d'IA

Un port, `LlmProvider`, et trois adaptateurs qui parlent HTTP directement. Le flux d'événements est identique : `LlmTextDelta`, `LlmToolCallStarted`, `LlmToolCallArgumentsDelta`, `LlmToolCallComplete`, `LlmUsage`, `LlmRetrying`, puis un seul `LlmDone` ou `LlmFailed`. **Seuls les appels de `LlmDone` sont exécutables** ; les autres événements servent à l'affichage.

| Difficulté | Réponse |
|---|---|
| Arguments d'outil reçus en morceaux | Assemblage dans l'adaptateur |
| Gemini ne fournit pas toujours d'identifiant d'appel | Identifiant généré, gardé avec le message |
| Chaque fournisseur limite le schéma JSON | Simplification dans `tool_schema.dart` |
| Règles de nommage différentes | `ToolAliases` : `<serveur>__<outil>`, avec une empreinte si le nom a changé |
| Contenu à renvoyer tel quel (réflexion, signatures) | `LlmNativeContent`, relu seulement par le même modèle |

La clé est relue dans le coffre à chaque appel et ne part que vers l'hôte officiel. Si un service la recopie dans une erreur, elle est effacée du message.

**Changer de modèle en cours de conversation.** L'historique neutre est retraduit par `toLlmMessages`. Un appel resté sans résultat reçoit une explication, car les fournisseurs refusent un appel orphelin.

**Nouvelles tentatives** (`RetryingLlmProvider`). Trois essais au plus, pour les pannes passagères. Jamais une fois du texte reçu, après un refus de clé ou de crédit, après l'exécution d'un outil, ni si le service demande plus d'une minute d'attente.

**Interruption** (`Generation`). Le texte reçu est toujours gardé. Aucun appel d'une réponse coupée n'est exécuté.

**Contexte trop long** (`ContextWindow`). Dans l'ordre : résultats de plus de 40 000 caractères tronqués avec mention, anciens tours retirés, résultats restants réduits, premiers appels du tour en cours retirés. Le premier message est gardé, la base garde tout, et un appel n'est jamais séparé de son résultat. Les jetons sont estimés, puis l'estimation est corrigée avec ceux que le fournisseur a comptés.

**Modèles** (`AiAccounts`). Liste du fournisseur, valable 24 h, gardée en base ; à défaut, une petite liste de secours dans `llm_model.dart`. OpenAI ne dit rien des capacités et Gemini ne dit pas si un modèle accepte les outils : l'app l'affiche au lieu de le supposer.

**Ajouter un fournisseur** : une valeur dans `AiProviderType`, un adaptateur fondé sur `HttpLlmProvider`, un `Wire` de test à inscrire dans `test/ai_providers/contract_test.dart`.

## 10. Orchestrateur

```
en attente → génération → attente de confirmation → exécution → génération → terminé
                 │                  │                   │
                 └──────────────────┴───────────────────┴──→ interrompu / en erreur
```

L'annulation est possible à tout moment et chaque étape est enregistrée.

`ChatEngine` (`chat/domain/chat_engine.dart`) conduit un tour par conversation, même si l'écran est fermé :

- Outils proposés : ceux des serveurs activés, connectés et actifs dans la conversation. La liste est figée pour le tour.
- Les appels demandés ensemble sont confirmés et exécutés un par un.
- Arrêt après 25 réponses du modèle ou 15 minutes, sans compter l'attente des accords. Ces limites sont des constantes du code.
- « Régénérer », « Réessayer » et « Reprendre » appellent `retry` : la dernière réponse sans outil est remplacée, un appel d'outil n'est jamais rejoué.
- Pendant l'écriture, le message est enregistré environ chaque seconde, et quand l'app passe en arrière-plan. Il n'y a pas de tâche native en arrière-plan : le système peut couper la réponse.

### Point de passage unique (décision C2)
HUB-48 veut que seul l'orchestrateur appelle un outil, alors que HUB-57 prévoit l'exécution manuelle. Un composant `ToolExecutor` sert les deux :

```
Orchestrateur ───────┐
                     ├─→ ToolExecutor : règle → confirmation → journal → envoi → journal
Exécution manuelle ──┘
```

Un test d'architecture vérifie qu'aucun autre code n'appelle `McpClient.callTool`. Lister les outils ou lire une ressource reste possible sans confirmation.

## 11. Confirmation et règles

- Sans règle : **demander**, même si le serveur annonce un outil en lecture seule.
- Une règle vaut pour un couple serveur + outil. Elle est invalidée si l'outil (titre, description, schéma, annotations) ou l'adresse du serveur change.
- Si l'outil change pendant la confirmation, elle est montrée à nouveau.
- L'écran montre exactement ce qui sera envoyé : même objet sérialisé.
- Aucune acceptation automatique. Après un redémarrage, une confirmation en attente est à refaire.

### État d'un appel d'outil

`en attente de confirmation` → `autorisé` → `en cours` → `terminé` ou `en erreur`

- Sans exécution : `refusé`, `bloqué` ou `annulé`.
- L'entrée passe « en cours » **avant** l'envoi. Au redémarrage, un appel resté « en cours » devient `inconnu` et n'est jamais rejoué automatiquement.

## 12. Contenu non fiable

- Les contenus de serveurs sont encadrés par des marqueurs, neutralisés s'ils apparaissent dans le contenu.
- Affichage en texte brut : ni lien actif, ni image distante chargée automatiquement.
- Descriptions d'outils plafonnées en longueur.
- Les marqueurs réduisent le risque sans l'éliminer. La vraie protection est la confirmation.

Modèle de menace et limites : [SECURITE.md](SECURITE.md).

## 13. Démarrage et dépendances

Riverpod assemble tout dans `lib/app/di/` :

| Fichier | Contenu | Qui le lit |
|---|---|---|
| `data_providers.dart` | Base, réseau, journal | `domain_providers.dart` et le démarrage |
| `domain_providers.dart` | Les ports, reliés à leur implémentation | Les écrans et contrôleurs |

Un écran n'importe jamais un fichier de `data/` : `test/architecture_test.dart` le vérifie. En test, `Fakes().overrides` (`test/support/fakes.dart`) remplace tous les dépôts et le coffre.

À la destruction de l'app, la base et les connexions MCP sont fermées. La langue est chargée avant le premier affichage. Un échec d'initialisation montre un écran traduit avec « Réessayer ».

## 14. Tests et intégration continue

| Niveau | Cible |
|---|---|
| Unitaire | Domaine, `UrlPolicy`, masquage, moteur de règles |
| Contrat | Les trois adaptateurs d'IA |
| Base | Dépôts et migrations |
| Widget | États de chaque écran |
| Architecture | Imports interdits dans `domain/`, accès à `callTool` |
| Bout en bout | Les 8 parcours de HUB-65, avec faux service d'IA et serveur MCP de test |

**Parcours.** `test/journeys/journeys.dart` les décrit une fois. Ils tournent sur l'ordinateur, avec un coffre simulé, et sur un téléphone ou un émulateur, avec le vrai coffre. Les connexions sont réelles ; seule la destination de l'IA change.

**À chaque envoi** (`.github/workflows/ci.yml`) : format, code généré, analyse, textes et traductions, tests, couverture du domaine (85 % au moins), failles connues, APK, puis les parcours sur un émulateur Android. Pas de vérification iOS (décision Q5).

## 15. Hors ligne

`networkStateProvider` distingue trois états : en ligne, hors ligne, et « limité » quand plusieurs serveurs de sites différents sont tous injoignables. Ce dernier est une supposition : il informe sans rien bloquer.

Hors ligne, l'historique reste lisible et l'envoi est désactivé avec une explication. Les connexions passent aussitôt « hors ligne », et le retour du réseau les relance.

## 16. Accessibilité

`test/app/quality_test.dart` passe sur tous les écrans principaux : aucun débordement à 200 % en français et en anglais, cibles de 48 dp, boutons nommés, contrastes en clair et en sombre.

À vérifier à la main avec TalkBack, avant chaque version :
- [ ] Premiers pas et saisie d'une clé
- [ ] Ajout d'un serveur et test de connexion
- [ ] Envoi d'un message : la fin de la réponse est annoncée
- [ ] Demande d'accord : outil, serveur et paramètres lus avant les boutons
- [ ] Bandeau hors ligne annoncé

## 17. Ajouter une langue **[Proposition]**

1. Créer `app_<code>.arb` avec les mêmes clés que `app_fr.arb`.
2. Lancer `flutter gen-l10n`.
3. Ajouter la langue au choix de l'écran Réglages.
4. Vérifier les pluriels, les dates et l'affichage à 200 %.
5. Côté iOS, compléter `CFBundleLocalizations`.
