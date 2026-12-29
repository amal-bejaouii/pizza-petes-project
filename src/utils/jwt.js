// Fichier : jwt.js
// Gère le token JWT du site, sans changer les composants :
//   - après une connexion réussie (/api/login...), garde le token reçu dans le localStorage ;
//   - ajoute "Authorization: Bearer <token>" à chaque appel vers le serveur ;
//   - après /api/logout, supprime le token.
// Ce fichier est importé une seule fois dans main.jsx.

// Adresse du serveur Spring Boot
const API = "http://localhost:8080";
// Clé du token dans le localStorage
const CLE_TOKEN = "token";

// Lit le token enregistré (null si personne n'est connecté)
export function lireToken() {
  return localStorage.getItem(CLE_TOKEN);
}

// Garde la fonction fetch d'origine du navigateur
const fetchOriginal = window.fetch.bind(window);

// Remplace fetch par une version qui ajoute le token
window.fetch = async (url, options = {}) => {
  // Adresse appelée (texte, URL ou objet Request)
  const adresse = typeof url === "string" ? url : url.url || String(url);

  // Appel vers un autre site : rien à ajouter
  if (!adresse.startsWith(API)) {
    return fetchOriginal(url, options);
  }

  // Copie des en-têtes déjà prévus par le composant
  const headers = new Headers(options.headers || {});
  // Token actuel
  const token = lireToken();
  // S'il existe, on l'ajoute dans l'en-tête Authorization
  if (token) {
    headers.set("Authorization", "Bearer " + token);
  }

  // Envoie la requête avec les en-têtes complétés
  const reponse = await fetchOriginal(url, { ...options, headers });

  // Connexion réussie (client, livreur ou admin) : on garde le nouveau token
  if (adresse.includes("/api/login") && reponse.ok) {
    try {
      // clone() : le composant pourra encore lire la réponse
      const data = await reponse.clone().json();
      if (data.token) {
        localStorage.setItem(CLE_TOKEN, data.token);
      }
    } catch {
      // Réponse sans JSON : rien à garder
    }
  }

  // Déconnexion : on supprime le token
  if (adresse.includes("/api/logout")) {
    localStorage.removeItem(CLE_TOKEN);
  }

  // Renvoie la réponse au composant, comme avant
  return reponse;
};
