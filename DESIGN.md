# Direction : « Nid de verre »

Hubwren vient de *wren*, le troglodyte, et de *hub*. L'app est un nid : des
anneaux reliés, et un oiseau de verre qui s'allume quand il se passe quelque
chose. Le décor est une forêt à la tombée du jour, vue à travers du verre dépoli.

## Une seule lumière

L'ambre dit où l'on est ou ce qui agit : l'onglet choisi, l'oiseau qui répond,
l'action principale en sombre. Elle ne sert jamais de décoration. En clair,
l'action principale est vert forêt, pour rester lisible.

| Rôle | Sombre | Clair |
|---|---|---|
| Fond | `#08150F` | `#E9F1EC` |
| Texte | `#E8F2EB` | `#10211A` |
| Action | `#FFC670` | `#1A5440` |
| Goutte (onglets) | `#714C14` | `#FFD898` |
| Prudence | `#F7B892` | `#85430F` |

Source : `lib/app/theme.dart`. Contraste d'au moins 4,5:1, vérifié sur chaque
écran par `test/app/quality_test.dart`.

## Le verre

- `Glass` (`lib/core/presentation/glass.dart`) : teinte légère, chant éclairé en
  haut à gauche, comme sur les illustrations.
- Le vrai flou (`blur: true`) est réservé à ce qui flotte au-dessus d'un contenu
  qui défile : onglets, en-tête et saisie d'une conversation, feuille du bas.
  Jamais dans une liste : il coûte cher.
- Le fond est une petite image étirée, pas un dégradé recalculé à chaque instant.
- Un texte long, un secret ou les paramètres d'un outil reposent sur un fond
  presque plein.
- Une plaque n'en contient pas une autre.

## Lettres

Bricolage Grotesque (400 à 700, dans `assets/fonts`, licence OFL) pour les
titres, noms et boutons. Le texte à lire garde la police du téléphone.

## Illustrations

Faites dans Canva, détourées, puis accordées : verre froid un peu vert, cœur
ambre. Le verre a besoin de nuit : en clair, la scène est dans une vitrine sombre.

| Scène | Où |
|---|---|
| Nid allumé, nid éteint | démarrage, icône, chat vide, réponse en cours |
| Message | accueil 1, conversation vide |
| Coffre | accueil 2 |
| Accord | accueil 3, confirmation d'un outil |
| Vide | aucun serveur |
| Sommeil | hors ligne |

## Mouvement

- Signature : la goutte. Son bord avant part vite (ressort de 260 ms), son bord
  arrière suit (480 ms) ; en s'allongeant, elle s'amincit. Même geste pour les
  sous-onglets et les points de l'accueil, que le doigt étire.
- Démarrage : l'oiseau éteint du système s'allume au même endroit, 1,15 s, au
  lancement seulement.
- Le reste ne bouge pas : ni fond animé, ni entrée en cascade.
- Courbe d'entrée `cubic(.23, 1, .32, 1)`.
- « Réduire les animations » : la goutte change de place d'un coup, le démarrage
  se limite à un fondu, l'oiseau reste allumé.
