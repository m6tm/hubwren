# ADR 0003 : fournisseurs d'IA

- Statut : accepté pour Claude, à confirmer pour les deux autres
- Date : 28 décembre 2026
- Ticket : HUB-10

## Décision

Un port `LlmProvider` rend un flux d'événements terminé par `LlmDone` ou `LlmFailed`. L'adaptateur Claude appelle l'API Messages directement en HTTP, car il n'existe pas de SDK officiel en Dart.

## Règles de l'adaptateur Claude

- La clé reste en mémoire. Le journal réseau ne note que le nom des en-têtes.
- Le contenu rendu par Claude est gardé et renvoyé tel quel : l'API refuse un historique modifié.
- Un appel d'outil n'est exécutable que si la réponse s'arrête pour cette raison. Un appel coupé est écarté ; un JSON invalide est signalé au modèle.
- En cas de refus par un filtre de sécurité, l'API peut relancer la demande sur un autre modèle Claude (`fallbacks`). Cette option est **activée**.
- Le modèle par défaut demande que le compte API accepte 30 jours de conservation des données. Le choix du modèle viendra avec HUB-42.

## Noms d'outils

Claude n'accepte que lettres, chiffres, `_` et `-`. MCP permet d'autres caractères. Chaque outil reçoit un alias unique, retraduit avant l'appel.

## Écarts à prévoir (HUB-40, HUB-41)

Points à vérifier dans les documentations officielles ; aucun de ces adaptateurs n'est écrit.

| Sujet | Claude | OpenAI | Gemini |
|---|---|---|---|
| Appel d'outil | Bloc dans le message | Élément séparé de la réponse | Partie du message |
| Paramètres en streaming | Fragments de JSON | Fragments de JSON | En général d'un seul tenant |
| Lien appel et résultat | Identifiant | Identifiant | Identifiant pas toujours présent : en créer un |
| Schéma des paramètres | JSON Schema | JSON Schema, plus restreint en mode strict | Sous-ensemble : schéma à simplifier |
| Contenu à renvoyer tel quel | Blocs de réflexion | Éléments de raisonnement | Signatures de réflexion |

Le port couvre ces cas avec `LlmNativeContent` : du contenu opaque, propre à chaque fournisseur.

## Pas encore vérifié

Aucun appel réel à l'API : les tests utilisent des réponses simulées. À faire avec une vraie clé pendant HUB-12.
