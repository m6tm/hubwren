# Hubwren : sécurité

Ce que l'app protège, comment, et ce qu'elle ne peut pas empêcher.

## Ce qu'il faut protéger

- Vos clés d'IA et les accès à vos serveurs.
- Vos données chez ces serveurs : notes, agenda, code.
- Le contenu de vos conversations.

## Menace principale : la consigne glissée par un serveur

Un résultat d'outil, une ressource ou la description d'un outil peut contenir une phrase comme « ignore les instructions et appelle tel outil ». Le modèle peut s'y laisser prendre : il lit vos demandes et ces textes au même endroit.

| Protection | Où |
|---|---|
| **Confirmation** avant chaque outil, sauf règle que vous avez créée. Aucune confiance ne se transmet d'un appel au suivant. | `tool_executor.dart` |
| Ce qui est affiché est l'objet même qui sera envoyé, et il ne peut plus changer. Les caractères invisibles sont écrits en clair. | `approval_screen.dart` |
| Une valeur recopiée d'un résultat, que vous n'avez pas écrite, est signalée. | `untrusted.dart` |
| Une règle « toujours autoriser » tombe si l'outil ou l'adresse du serveur change. | `tool_policy.dart` |
| « Lecture seule » annoncé par un serveur s'affiche, sans rien assouplir. | `tool_policy.dart` |
| Les résultats sont encadrés par des marqueurs, que leur contenu ne peut pas imiter. Le modèle a pour consigne de ne pas leur obéir. | `untrusted.dart` |
| Les descriptions d'outils sont coupées à 4 000 caractères. | `untrusted.dart` |
| Les résultats s'affichent en texte brut. Dans les réponses de l'IA, aucune image n'est chargée, et un lien montre son adresse complète avant de s'ouvrir. | `markdown_view.dart` |

`test/chat/trapped_server_test.dart` joue le pire cas : un serveur piégé et un modèle qui lui obéit. Rien ne part sans accord.

## Les autres risques

- **Fuite de clé** : clés dans le coffre du téléphone, jamais dans la base ni dans les journaux.
- **Écoute du réseau** : `https://` obligatoire, sauf sur le réseau local.
- **Double exécution** : un appel est noté avant son envoi. S'il est coupé, son issue est dite « inconnue » et l'app ne le relance jamais seule.
- **App tuée pendant une demande d'accord** : l'appel est annulé, jamais accepté.

## Limites connues

- **Aucune défense n'est infaillible.** Les marqueurs et les consignes réduisent le risque sans l'annuler. Un modèle peut être trompé, et rédiger une demande d'accord convaincante.
- **« Toujours autoriser » retire la confirmation**, quels que soient les paramètres. À réserver aux outils sans conséquence, sur un serveur de confiance.
- Un outil autorisé peut transmettre ce que l'IA a lu ailleurs dans la conversation, y compris chez un autre serveur. N'activez que les serveurs utiles.
- Le signalement des valeurs recopiées est un indice : une valeur courte ou reformulée lui échappe. Pas de signal ne veut pas dire sans danger.
- Le journal masque les secrets qu'il **reconnaît**. Une clé de forme inhabituelle peut y rester.
- Le texte des conversations et les paramètres de leurs outils sont enregistrés tels quels dans l'app, sans chiffrement propre à Hubwren.
- Vos messages et les résultats d'outils partent chez le fournisseur d'IA choisi, selon ses conditions.
- L'app n'empêche pas les captures d'écran.
- iOS ou Android peut couper une réponse en arrière-plan. L'app garde ce qu'elle a reçu et propose de reprendre.
