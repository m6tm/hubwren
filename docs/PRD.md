# Hubwren : cahier des charges (PRD)

**Statut : décisions Q1 à Q5 et C1 à C11 validées le 28 décembre 2026.** Reste à fournir : l'appareil de test et les versions minimales. Reconstitué le 28 décembre 2026 à partir des 91 tickets du projet Jira HUB. Aucun PRD d'origine n'a été retrouvé.

**Comment lire ce document**
- Sans mention particulière, le contenu vient des tickets.
- **[Proposition]** : complément de rédaction, à valider.
- **[À trancher]** : information absente ou contradictoire dans les tickets.
- La numérotation des sections suit les renvois des tickets (« PRD, section 7 »), pour qu'ils restent justes.

---

## 1. Vision

Hubwren est une application mobile qui relie une IA (Claude, OpenAI ou Gemini) aux serveurs MCP de l'utilisateur. On discute avec l'IA, elle propose d'utiliser des outils, et rien ne s'exécute sans l'accord de l'utilisateur ou une règle qu'il a créée.

Principes :
- **Tout reste sur le téléphone.** Pas de compte, pas de télémétrie, pas de serveur Hubwren obligatoire.
- **Chacun apporte sa clé d'IA** et ses propres serveurs MCP.
- **Confirmation avant action**, avec les paramètres exacts à l'écran.
- Les serveurs stdio passent par une passerelle choisie par l'utilisateur, sans lien avec MCPHub.

Le nom vient du troglodyte (*wren*), petit oiseau agile, et de « hub » pour la passerelle d'outils. Identifiant d'application prévu : `ink.microminds.hubwren`, à valider définitivement avant publication (HUB-80).

## 2. Utilisateurs visés

**[À trancher]** Aucun ticket ne cite cette section ; son contenu d'origine est inconnu.

**[Proposition]** Public de niche, à l'aise avec les clés d'API et les serveurs MCP (HUB-82) : développeurs, indépendants et petites équipes techniques. Hubwren n'est pas un assistant prêt à l'emploi pour le grand public. Langues : français et anglais.

## 3. Fonctionnement

1. L'utilisateur envoie un message. L'orchestrateur y joint la liste des outils des serveurs actifs.
2. L'IA répond par du texte ou demande un ou plusieurs outils.
3. Pour chaque demande, l'app applique la règle de l'outil (demander, toujours autoriser, bloquer), attend l'accord si nécessaire, exécute, puis journalise.
4. Le résultat repart vers l'IA, qui enchaîne jusqu'à une réponse finale.

Les appels multiples sont confirmés un par un et exécutés l'un après l'autre. Le nombre d'itérations par tour est limité (10 cité en exemple pour le prototype).

## 4. Contexte technique MCP

### 4.1 Ce que supposent les tickets
- Transports : Streamable HTTP, avec repli sur l'ancien HTTP+SSE.
- Session ouverte par `initialize`, reprise par `Mcp-Session-Id`.
- OAuth 2.1 avec PKCE, découverte des métadonnées et enregistrement dynamique du client.

### 4.2 Ce qui a changé
Constaté dans le code et la documentation de `mcp_dart` 2.4.5, publié le 3 décembre 2026 :

| Sujet | Hypothèse des tickets | Situation constatée | Tickets touchés |
|---|---|---|---|
| Version du protocole | Session avec `initialize` | La version stable `2026-07-28` est **sans session** et commence par `server/discover`. Les versions antérieures gardent `initialize`. | HUB-7, 8, 26, 28, 36 |
| Reprise de session | `Mcp-Session-Id` | Ne concerne que les versions `2025-11-25` et antérieures. | HUB-37 |
| Notifications de changement | `list_changed` | Passent par `subscriptions/listen` dans la nouvelle version. | HUB-26, 35 |
| HTTP+SSE | Repli automatique | Transport déprécié, fourni par une classe séparée. Le repli est à écrire dans l'app. | HUB-28 |
| Enregistrement OAuth dynamique | Voie principale | Déprécié. La voie privilégiée est un *Client ID Metadata Document* : un petit fichier JSON public servi en HTTPS. | HUB-9, 30 |

**[Proposition]** Prendre en charge les deux générations, ce que fait le profil par défaut de `mcp_dart`, et adapter les tickets concernés pendant HUB-6 et HUB-9. Le fichier d'identité OAuth demande un hébergement statique, mais pas de serveur applicatif : la promesse « sans serveur » tient.

## 5. Phases et critères de sortie

| Phase | Contenu | Critère de sortie |
|---|---|---|
| 0. Prototype | Valider la stack, trancher Q1 à Q5 | Un aller-retour message → outil → réponse sur un **vrai téléphone** |
| 1. MVP | Serveurs, trois IA, conversation, confirmations, journal | Une **journée d'usage réel** sans clé ni jeton hors du coffre |
| 2. V2 | Groupes, recherche d'outils, import/export, notifications | **10 serveurs ou plus** sans noyer le modèle d'outils |
| 3. V3 | Partage, identité visuelle, publication | Partage et finitions **prêts pour les stores** |
| Option | Serveur compagnon | **Écarté pour la 1.0** (Q1) |

## 6. Exigences fonctionnelles

HUB-85 mentionne des priorités P0, P1 et P2 sans les définir. **[Proposition]** MVP = P0, V2 = P1, V3 = P2.

### 6.1 Serveurs MCP

| Réf. | Exigence | Phase | Tickets |
|---|---|---|---|
| SRV-1 | Ajouter et modifier un serveur par URL, avec en-têtes personnalisés | MVP | HUB-27 |
| SRV-2 | Détecter le transport automatiquement, ou le choisir à la main | MVP | HUB-28 |
| SRV-3 | Atteindre un serveur stdio via une passerelle fournie par l'utilisateur | MVP | HUB-29 |
| SRV-4 | OAuth 2.1 avec PKCE, navigateur système et retour par lien profond ; secret client saisi par l'utilisateur en option avancée | MVP | HUB-30, 31, 32 |
| SRV-5 | Lister les serveurs : statut, nombre d'outils, activation, rafraîchissement, suppression | MVP | HUB-33 |
| SRV-6 | Parcourir les outils, ressources et prompts d'un serveur | MVP | HUB-34, 35 |
| SRV-7 | Tester la connexion et expliquer un échec | MVP | HUB-36 |
| SRV-8 | Grouper les serveurs et activer un groupe par conversation | V2 | HUB-70 |
| SRV-9 | Chercher des outils parmi tous les serveurs, et n'exposer au modèle que les outils utiles | V2 | HUB-71, 72 |

### 6.2 Fournisseurs d'IA

| Réf. | Exigence | Phase | Tickets |
|---|---|---|---|
| IA-1 | Brancher Claude, OpenAI et Gemini avec sa propre clé | MVP | HUB-39, 40, 41, 42 |
| IA-2 | Modèle par défaut par fournisseur, choix par conversation | MVP | HUB-42, 44 |
| IA-3 | Tester une clé depuis les réglages | MVP | HUB-43 |
| IA-4 | Interface commune et mêmes tests de conformité pour les trois | MVP | HUB-38 |

### 6.3 Conversation

| Réf. | Exigence | Phase | Tickets |
|---|---|---|---|
| CHAT-1 | Chat en streaming avec historique local | MVP | HUB-48, 50, 51 |
| CHAT-2 | Cartes d'appel d'outil repliables dans le fil | MVP | HUB-52 |
| CHAT-3 | Liste des conversations : recherche, création, renommage, suppression | MVP | HUB-49 |
| CHAT-4 | Choix du modèle et des serveurs actifs dans la conversation | MVP | HUB-53 |
| CHAT-5 | Partage avec aperçu et masquage des données sensibles | V3 | HUB-77 |

### 6.4 Actions et confirmation

| Réf. | Exigence | Phase | Tickets |
|---|---|---|---|
| ACT-1 | Écran de confirmation : outil, serveur d'origine, paramètres exacts | MVP | HUB-55 |
| ACT-2 | Règle par outil : demander, toujours autoriser, bloquer | MVP | HUB-54, 59 |
| ACT-3 | Exécuter un outil à la main, depuis un formulaire généré | MVP | HUB-57 |
| ACT-4 | Journal des actions exécutées | MVP | HUB-58, 59 |

### 6.5 Configuration et confort

| Réf. | Exigence | Phase | Tickets |
|---|---|---|---|
| CONF-1 | Exporter et importer la configuration en JSON versionné, sans aucun secret | V2 | HUB-73, 74 |
| CONF-2 | Notifications locales de fin de tâche longue ou d'attente de confirmation | V2 | HUB-75 |

### 6.6 Ajouts hors PRD d'origine

Les tickets les présentent comme des ajouts nécessaires : erreurs et nouvelles tentatives (HUB-45), taille du contexte (HUB-46), premiers pas (HUB-63), intégration continue (HUB-66). L'expérience hors ligne (HUB-62) complète REL-1.

## 7. Exigences non fonctionnelles

### Sécurité et données

| Réf. | Exigence | Tickets |
|---|---|---|
| SEC-1 | Aucune clé ni jeton hors du coffre : ni base, ni journaux, ni sauvegardes | HUB-20, 23, 61 |
| SEC-2 | Confirmation par défaut pour **tout** outil, assouplie seulement par une règle explicite | HUB-48, 54 |
| SEC-3 | Tout contenu venu d'un serveur est non fiable et ne déclenche rien sans la même confirmation | HUB-56 |
| SEC-4 | HTTPS obligatoire hors réseau local | HUB-22 |
| SEC-5 | Les clés d'IA vont directement du téléphone au fournisseur choisi | HUB-22, 39, 40, 41 |
| DAT-1 | Toutes les données restent sur l'appareil | HUB-19, 51 |

### Fiabilité

| Réf. | Exigence | Tickets |
|---|---|---|
| REL-1 | Reconnexion automatique, avec délai croissant et plafonné | HUB-37 |
| REL-2 | État des serveurs rafraîchi à l'ouverture et au retour au premier plan | HUB-37 |
| REL-3 | Une coupure ne laisse jamais un appel d'outil sans trace, et rien n'est rejoué automatiquement | HUB-60 |

### Qualité
- Français et anglais, sans texte en dur. Police système jusqu'à 200 %, TalkBack, cibles tactiles d'au moins 48 dp (HUB-64).
- Recherche parmi 1 000 outils en moins de 100 ms (HUB-71).
- Choix du bon outil dans au moins 90 % des cas, seuil à valider (HUB-72, 76).
- Démarrage à froid : moins de 2 s donné en exemple, objectif à fixer (HUB-83).

### Notifications et serveur compagnon
Sans serveur, les notifications sont locales et n'arrivent que si l'app est encore vivante. Un serveur compagnon optionnel pourrait ajouter le push, les secrets OAuth, les tâches longues, la synchronisation et une passerelle stdio (HUB-86 à 91).

## 8. Stack et modèle de données

| Besoin | Choix des tickets | Dernière version au 28/12/2026 |
|---|---|---|
| Application | Flutter / Dart | 3.50.4 / 3.14.4 |
| Client MCP | `mcp_dart`, version épinglée | 2.4.5 |
| État et injection | `flutter_riverpod` | 3.5.0 |
| Navigation | `go_router` | 18.2.1 |
| Base locale | `drift` (SQLite) | 2.36.0 |
| Coffre | `flutter_secure_storage` | 11.2.0 |
| Réseau | `http` | 1.7.0 |
| OAuth | `flutter_appauth` ou le mécanisme de `mcp_dart` (HUB-9) | 13.3.0 / 2.4.5 |
| Connectivité | `connectivity_plus` (exemple cité) | 7.3.2 |
| Notifications | `flutter_local_notifications` (exemple cité) | 23.2.0 |

La compatibilité de l'ensemble n'a pas été testée. L'architecture et le modèle de données sont détaillés dans `ARCHITECTURE.md`.

## 9. Écrans

Trois onglets : **Chat**, **Serveurs**, **Réglages**.

| Onglet | Écrans |
|---|---|
| Chat | Liste des conversations ; conversation ; choix du modèle et des serveurs ; confirmation d'un outil |
| Serveurs | Liste ; ajout et édition ; détail (Outils, Ressources, Prompts) ; exécution manuelle |
| Réglages | Fournisseurs IA ; Autorisations (toujours autorisés, bloqués, journal) ; Langue ; À propos |
| Hors onglets | Premiers pas ; démarrage ; erreur d'initialisation |

**[À trancher]** Aucune maquette n'est jointe aux tickets que j'ai pu contrôler. La couleur `0xFF4F46E5` citée par HUB-78 est provisoire.

## 10. Plan de réalisation

| Étape | Tickets |
|---|---|
| **Base du projet (ticket absent)** | À créer, voir ci-dessous |
| Phase 0 | HUB-6 à 17 |
| Phase 1, fondations | HUB-18 à 25 |
| Phase 1, serveurs | HUB-26 à 37 |
| Phase 1, IA | HUB-38 à 46 |
| Phase 1, conversation et actions | HUB-47 à 60 |
| Phase 1, finitions et qualité | HUB-61 à 69 |
| Phase 2 | HUB-70 à 76 |
| Phase 3 | HUB-77 à 85 |
| Option, écartée pour la 1.0 | HUB-86 à 91 |

### Ticket manquant
Plusieurs tickets supposent un projet existant (HUB-6, 24, 25, 49, 66, 78). **[Proposition]** Créer un ticket « Base du projet » : app Flutter, trois onglets vides, thème clair et sombre, traductions FR/EN, choix de langue, règles d'analyse strictes, README et documents.

### Dépendances à corriger

| Problème | Proposition |
|---|---|
| **Boucle** : HUB-44 attend la conversation, HUB-49 attend HUB-44, HUB-50 attend HUB-49 | HUB-49 démarre avec le modèle par défaut (HUB-42) ; HUB-44 vient après |
| **Boucle** : HUB-48 doit journaliser, mais HUB-58 attend HUB-48 | Créer l'entité et le dépôt du journal avant HUB-48 |
| **Ordre inversé** : HUB-37 a besoin de la connectivité, construite dans HUB-62 qui attend HUB-37 | Sortir le service de connectivité de HUB-62 et le faire avant HUB-37 |
| HUB-66 (intégration continue) arrive tard | La faire juste après la base du projet |

## 11. Risques

| Risque | Réponse prévue |
|---|---|
| Injection de prompt par un résultat d'outil (élevé) | SEC-2, SEC-3, serveur de test piégé (HUB-7, 56) |
| Évolution rapide de MCP et du SDK (**déjà constatée**, section 4.2) | Version épinglée, couche d'adaptation, plan de repli (HUB-6) |
| Différences entre les trois IA (moyen) | Contrat commun et tests de conformité (HUB-38) |
| Trop d'outils dégradent les réponses | Serveurs par conversation, groupes, exposition dynamique (HUB-53, 70, 72) |
| Serveur stdio inaccessible ou protocole non reconnu | Passerelle, repli, test explicatif (HUB-28, 29, 36) |
| Boucle coupée en arrière-plan | États persistés, aucun rejeu automatique (HUB-60) |
| Serveur qui modifie un outil déjà approuvé | Règle invalidée si le schéma change (HUB-54) |
| iOS impossible à compiler sans Mac | Android d'abord, code gardé compatible iOS (Q5) |

## 12. Limites du mode sans serveur

- Pas de vrai push : app tuée, pas de notification.
- L'app est un client OAuth public et ne peut pas garder de secret propre à Hubwren.
- Une tâche longue peut être coupée en arrière-plan.
- Pas de serveur stdio sans passerelle.
- Une désinstallation efface tout ; l'export (CONF-1) sert de sauvegarde de la configuration.

## 13. Décisions

### Les cinq décisions des tickets

Validées par le propriétaire du projet le 28 décembre 2026.

| Question | Décision | Pourquoi |
|---|---|---|
| **Q1.** Serveur compagnon ? (HUB-13) | **Non pour la 1.0** | C'est l'orientation des tickets. Il ferait transiter des clés et ajouterait de l'hébergement. À réévaluer après usage réel. |
| **Q2.** Serveurs stdio ? (HUB-14) | **Oui, via la passerelle de l'utilisateur** | Peu de code en plus, car elle se comporte comme un serveur HTTP. La passerelle de référence reste à choisir et à tester. |
| **Q3.** OAuth avec secret client ? (HUB-15) | **Oui, saisie par l'utilisateur**, en option avancée | Le coffre sait le stocker et `mcp_dart` accepte un secret client. Faisabilité à vérifier dans HUB-9. |
| **Q4.** Secrets dans l'export ? (HUB-16) | **Non, exclus** | Évite une cryptographie à maintenir et un risque de fuite. L'import liste ce qu'il faut ressaisir. |
| **Q5.** Appareils et plateformes ? (HUB-17) | **Android d'abord**, code gardé compatible iOS | Les tickets indiquent un développement sous Linux, sans Mac. **Reste à fournir :** modèle du téléphone et versions minimales. |

### Contradictions et choix relevés à la lecture

Propositions validées le 28 décembre 2026.

| N° | Point | Décision |
|---|---|---|
| C1 | ACT-1 confirme les outils « qui modifient des données », SEC-2 confirme **tous** les outils | SEC-2 l'emporte, comme le précise HUB-54 |
| C2 | HUB-48 réserve l'accès aux outils à l'orchestrateur, mais HUB-57 permet l'exécution manuelle | Un point de passage unique, utilisé par les deux, applique règle, confirmation et journal |
| C3 | Le journal garde les « paramètres exacts » **et** masque les secrets (HUB-58) | Exact à l'écran de confirmation et à l'envoi ; masqué dans le journal |
| C4 | L'historique garde les paramètres tels quels mais « aucun secret » (HUB-51) | Masquer aussi dans l'historique. Contrepartie : la carte rechargée montre la version masquée |
| C5 | Outil modifié après approbation : invalider la règle, ou seulement le signaler (HUB-54) | Invalider |
| C6 | HTTP en clair limité aux réseaux privés dans la configuration Android (HUB-22) | Android n'accepte pas de plages d'adresses dans ce fichier. Le contrôle se fait dans l'app (`UrlPolicy`) ; critère à reformuler |
| C7 | La base de conversations est-elle incluse dans les sauvegardes du téléphone ? (HUB-61) | Non par défaut, par cohérence avec DAT-1 |
| C8 | Durée de conservation du journal (HUB-58) | Illimitée par défaut, purge automatique en option |
| C9 | API OpenAI : Chat Completions ou Responses (HUB-40) | À décider au moment de HUB-40, documentation à l'appui |
| C10 | Conversations et journal dans l'export ? (HUB-73) | Non |
| C11 | Langage du serveur MCP de test, non précisé (HUB-7) | Dart, avec `mcp_dart`, plus au moins un serveur réel écrit avec un autre SDK |

## 14. Livrables et suite

**[À trancher]** Section citée par HUB-68 et HUB-85 sans que son contenu soit décrit.

**[Proposition]** Documents attendus d'après les tickets :
- `docs/PRD.md`, `docs/ARCHITECTURE.md`
- `docs/adr/0001-client-mcp.md` (HUB-6), `docs/adr/0002-oauth.md` (HUB-9)
- `docs/phase-0-report.md` (HUB-12)
- `docs/SECURITE.md` et `SECURITY.md` (HUB-56, 67, 84)
- `docs/PERFORMANCE.md` (HUB-83)
- Guide utilisateur FR/EN et fiche de dépannage (HUB-68)
- Politique de confidentialité et conditions d'utilisation FR/EN (HUB-79)
- `CHANGELOG` FR/EN et tableau exigence → ticket → test (HUB-85)
