# ADR 0003 : fournisseurs d'IA

- Statut : accepté
- Date : 28 décembre 2026
- Tickets : HUB-10, HUB-38 à HUB-46

## Décision

Un port `LlmProvider` rend un flux d'événements terminé par `LlmDone` ou `LlmFailed`. Les trois adaptateurs appellent les API directement en HTTP : il n'existe pas de SDK officiel en Dart pour Claude ni OpenAI, et une base commune garde un seul endroit pour la clé, les délais et l'annulation.

| | Claude | OpenAI | Gemini |
|---|---|---|---|
| API | Messages | Responses | `streamGenerateContent` |
| Contenu renvoyé tel quel | Blocs, réflexion comprise | Éléments, raisonnement compris | Parties, signatures comprises |
| Schéma des outils | Presque tout JSON Schema | Idem, `strict: false` | Sous-ensemble d'OpenAPI |
| Fin de réponse | Événement | Événement | Aucun : la raison d'arrêt, puis la fermeture |

## Points à connaître

- **Claude : historique modifié.** Les modèles récents rattachent leur réflexion à ce qui la précède, outils compris. Un serveur MCP qui se déconnecte suffirait à faire refuser la demande. L'app demande donc d'écarter ces réflexions (`prefix_mismatch_behavior: drop_block`). Cette option est en bêta.
- **Claude : filtre de sécurité.** L'API peut relancer une demande refusée sur un autre modèle Claude (`fallbacks`). Cette option est **activée**, sauf pour Haiku, qui la refuse.
- **Claude : conservation.** Le modèle par défaut demande que le compte API accepte 30 jours de conservation des données. Un autre modèle peut être choisi dans les réglages.
- **OpenAI : conservation.** Les demandes portent `store: false`. L'historique complet repart donc à chaque fois.
- **Gemini : API « legacy ».** Google recommande maintenant l'API Interactions pour les nouveaux projets. Aucune date d'arrêt trouvée pour `streamGenerateContent`, que le ticket demande. À surveiller.
- **Température.** Le ticket HUB-38 la prévoit. Elle est absente du port, car les modèles récents de Claude la refusent.
- **Test d'une clé.** Il lit la liste des modèles, ce qui est gratuit. Il ne dit donc rien du solde du compte.

## Pas encore vérifié

Le refus d'une clé fausse a été vérifié sur les vrais services de Claude et de Gemini. Aucune vraie réponse n'a été obtenue, faute de clé : les tests utilisent des réponses simulées, écrites d'après les SDK officiels et la documentation. Les pages de documentation d'OpenAI et de Google n'étaient pas lisibles depuis l'environnement de développement ; leurs résumés de recherche ont servi. À valider avec de vraies clés :

- une conversation avec outil sur chaque fournisseur, puis un changement de fournisseur en cours de route ;
- la signature de secours de Gemini pour un appel venu d'un autre modèle ;
- les codes d'erreur « crédit épuisé » et « contexte trop long ».
