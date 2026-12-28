# Journal des versions

## 0.2.1 (28 décembre 2026)

- Connexion à un serveur protégé (OAuth) : elle pouvait échouer avec « Serveur injoignable » au retour du navigateur, quand Android coupait le réseau de l'app en arrière-plan. L'app attend maintenant d'être revenue devant, et réessaie.

## 0.2.0 (28 décembre 2026)

Première version publique, pour Android 7 ou plus récent.

- Conversations avec Claude, OpenAI ou Gemini, avec sa propre clé.
- Serveurs MCP en Streamable HTTP ou HTTP+SSE, avec clé ou OAuth.
- Accord avant chaque outil, règles par outil et journal des actions.
- Interface « Nid de verre », en clair et en sombre, en français et en anglais.
- Verrouillage de l'app en option : empreinte, visage ou code du téléphone.
