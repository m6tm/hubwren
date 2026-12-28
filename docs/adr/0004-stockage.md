# ADR 0004 : stockage local et sauvegardes

- Statut : accepté
- Date : 28 décembre 2026
- Tickets : HUB-19, HUB-20, HUB-61

## Décision

- **Données** (conversations, serveurs, règles, journal) : SQLite avec `drift`, dans le dossier privé de l'app.
- **Secrets** (clés, en-têtes sensibles, jetons) : coffre du système, Keystore ou Keychain, avec `flutter_secure_storage`. La base n'en garde qu'une référence.
- **Aucune sauvegarde automatique**, ni des unes ni des autres : une conversation peut contenir autant de données privées qu'une clé.

| | Android | iOS |
|---|---|---|
| Base | `allowBackup="false"` et règles d'exclusion pour le nuage et le transfert entre téléphones | Dossiers marqués « exclus de la sauvegarde » au démarrage |
| Secrets | Exclus aussi | Rattachés à cet appareil, jamais dans iCloud |
| Désinstallation | Tout disparaît | La base disparaît. **Le Keychain peut survivre** : supprimer les clés dans l'app avant |

## Si la base revient sans le coffre

Cela reste possible avec un outil de copie. L'app démarre, montre les conversations et oublie les fournisseurs sans clé, donc les redemande. Un serveur dont l'en-tête secret manque n'est pas contacté : sa fiche demande de le ressaisir.

## Vérifié, et ce qui ne l'est pas

- Le manifeste de l'APK construit porte bien `allowBackup=false` et les règles d'exclusion.
- Un test efface le coffre et garde la base.
- **Pas encore vérifié** : une vraie sauvegarde de téléphone, et tout ce qui touche iOS, faute de Mac.

Contrôle sur Android, avec un ordinateur : `adb shell bmgr backupnow ink.microminds.hubwren` doit répondre que la sauvegarde n'est pas autorisée.

## Conséquence

Changer de téléphone, c'est repartir de zéro. L'export de la configuration, sans secrets, est prévu en V2 (CONF-1).
