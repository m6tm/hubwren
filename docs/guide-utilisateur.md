# Hubwren : guide d'utilisation

*[English version](user-guide.md)*

Hubwren relie une IA (Claude, OpenAI ou Gemini) à vos serveurs MCP. Vous discutez, l'IA propose d'utiliser un outil, et vous décidez.

## 1. Ajouter une clé d'IA

Réglages → Fournisseurs d'IA → choisissez le vôtre.

1. Touchez « Ouvrir ce site », puis créez une clé dans votre compte.
2. Copiez-la et collez-la dans Hubwren.
3. Touchez « Enregistrer et tester ».

L'usage est facturé par le fournisseur, sur votre compte. Le test est gratuit et ne dit rien de votre solde.

## 2. Ajouter un serveur MCP

Serveurs → Ajouter un serveur. C'est facultatif : sans serveur, vous discutez seulement avec l'IA.

- **Adresse** : celle que donne le service, souvent terminée par `/mcp`.
- **En-têtes** : si le service demande une clé, souvent un en-tête `Authorization` de valeur `Bearer` suivie de la clé.
- **Compte** : si le serveur l'exige, touchez « Se connecter ». La connexion se fait dans votre navigateur.

Pour un serveur qui tourne sur votre ordinateur : [guide de la passerelle](passerelle.md).

## 3. Discuter

Chat → Nouvelle conversation. Le modèle et les outils proposés se choisissent sous la conversation.

Quand l'IA veut utiliser un outil, l'app montre ce qui sera envoyé :

| Choix | Effet |
|---|---|
| Autoriser une fois | Cet appel seulement |
| Refuser | Rien n'est envoyé, l'IA en est informée |
| Toujours autoriser | Plus de question pour cet outil, quels que soient les paramètres |
| Bloquer cet outil | Toujours refusé, sans question |

Lisez les paramètres avant d'accepter. « Toujours autoriser » convient aux outils sans conséquence.

## 4. Vérifier et revenir en arrière

Réglages → Autorisations : outils toujours autorisés, outils bloqués, et journal de tout ce qui a été demandé.

## Si un serveur est hors ligne

Hubwren réessaie seul. Vous pouvez continuer à discuter sans ses outils, ou ouvrir sa fiche et toucher « Réessayer ».

## Verrouiller l'app

Réglages → Verrouiller l'app. Hubwren demande alors l'empreinte, le visage ou le code du téléphone à l'ouverture, puis après une minute d'absence. C'est le téléphone qui vérifie : Hubwren ne reçoit jamais votre empreinte.

## Vos données

- Conversations et journal restent sur le téléphone. Vos clés sont dans son coffre.
- Vos messages et les résultats d'outils partent chez l'IA choisie.
- **Rien n'est sauvegardé ailleurs.** Désinstaller l'app ou changer de téléphone efface tout.

Un souci ? [Dépannage](depannage.md).
