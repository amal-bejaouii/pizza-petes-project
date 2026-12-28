// Fichier : utils/session.js
// Petites fonctions partagées pour savoir si un client est connecté.
// Vérifie auprès du serveur si un client est connecté
// Fonction asynchrone exportée (utilisable dans les autres composants)
export async function clientConnecte() {
  // try : si le serveur ne répond pas, on passe dans le catch
  try {
    // Appelle GET /api/session sur le back-end
    const response = await fetch("http://localhost:8080/api/session", {
      // Envoie le cookie de session avec la requête
      credentials: "include"
    });

    // Réponse en erreur...
    if (!response.ok) {
      // ... on considère que personne n'est connecté
      return false;
    }

    // Lit le JSON renvoyé
    const data = await response.json();
    // Vrai seulement si quelqu'un est connecté avec le rôle CLIENT
    return data.connecte === true && data.role === "CLIENT";

  // Erreur réseau (serveur éteint)...
  } catch {
    // ... on renvoie faux
    return false;
  }
}

// Message affiché quand un visiteur veut commander sans compte...
export const MESSAGE_CONNEXION =
  // ... (texte du message)
  "Connectez-vous ou créez un compte client pour ajouter des pizzas au panier.";
