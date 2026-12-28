# Utiliser un serveur MCP « stdio » par une passerelle

Certains serveurs MCP sont des programmes qui tournent sur un ordinateur (« stdio »). Un téléphone ne peut pas les lancer. Une passerelle, lancée sur cet ordinateur, les rend joignables par une adresse web.

Hubwren accepte toute passerelle qui parle Streamable HTTP ou HTTP+SSE. Celle décrite ici, [supergateway](https://www.npmjs.com/package/supergateway) 4.5.0, a été essayée avec le client de l'app : connexion, liste des outils et appel d'un outil, dans ses modes `streamableHttp` (avec et sans `--stateful`) et `sse`.

## Avant de commencer

**Cette passerelle n'a pas de mot de passe.** Toute personne qui atteint son adresse peut utiliser vos outils. Lancez-la seulement sur un réseau de confiance, jamais sur un Wi-Fi public, et arrêtez-la après usage. Pour y accéder de l'extérieur, passez par un VPN privé, ou placez-la derrière un proxy HTTPS qui exige un en-tête.

En `http://`, ce qui circule est lisible par les autres appareils du même réseau.

## Sur l'ordinateur

Il faut Node.js. Remplacez la commande entre guillemets par celle de votre serveur :

```sh
npx supergateway@4.5.0 \
  --stdio "npx -y @modelcontextprotocol/server-everything stdio" \
  --outputTransport streamableHttp --stateful \
  --port 8000
```

Trouvez ensuite l'adresse de l'ordinateur sur votre réseau, par exemple `192.168.1.20`. Son pare-feu doit accepter le port 8000.

## Dans Hubwren

1. Serveurs → Ajouter un serveur.
2. Adresse : `http://192.168.1.20:8000/mcp`. N'oubliez pas `/mcp` (`/sse` si vous avez choisi `--outputTransport sse`).
3. Activez « Via une passerelle », puis touchez « Tester la connexion ».

Hubwren n'accepte `http://` que pour une adresse du réseau local. Ailleurs, il faut `https://`.

## Si le test échoue

| Étape en erreur | À vérifier |
|---|---|
| Recherche du serveur | Même Wi-Fi, passerelle lancée, pare-feu, adresse de l'ordinateur |
| Dialogue MCP | Le chemin `/mcp` ou `/sse` à la fin de l'adresse |
| Lecture des outils | La commande du serveur : regardez les messages de la passerelle |
