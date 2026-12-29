// Fichier : main.jsx
// Point d'entrée du site React : affiche le composant App dans la page index.html.

// StrictMode : mode de développement qui signale les erreurs courantes
import { StrictMode } from "react";
// createRoot : crée la racine React dans la page
import { createRoot } from "react-dom/client";
// BrowserRouter : active la navigation entre les pages (React Router)
import { BrowserRouter } from "react-router-dom";

// Ajoute le token JWT à chaque appel vers le serveur (doit être importé en premier)
import "./utils/jwt.js";

// Composant principal qui contient toutes les routes
import App from "./App.jsx";

// Affiche l'application dans la balise <div id="root"> de index.html
createRoot(document.getElementById("root")).render(
  <StrictMode>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </StrictMode>
);
