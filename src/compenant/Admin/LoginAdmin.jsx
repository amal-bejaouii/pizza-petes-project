// Fichier : Admin/LoginAdmin.jsx
// US25 : page de connexion dédiée à l'administrateur.

// Hook d'état
import { useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Styles de la page
import "./LoginAdmin.css";

// Composant de connexion administrateur
function LoginAdmin() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : téléphone saisi
  const [telephone, setTelephone] = useState("");
  // État : mot de passe saisi
  const [password, setPassword] = useState("");
  // État : message d'erreur
  const [erreur, setErreur] = useState("");
  // État : vrai pendant l'envoi
  const [chargement, setChargement] = useState(false);

  // Appelée à l'envoi du formulaire
  async function handleLogin(e) {
    // Empêche le rechargement
    e.preventDefault();

    // Efface l'ancien message
    setErreur("");
    // Affiche « Connexion... »
    setChargement(true);

    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... POST /api/login/admin...
        "http://localhost:8080/api/login/admin",
        {
          // ... en POST...
          method: "POST",
          // ... avec le cookie de session...
          credentials: "include",
          // ... en-têtes :
          headers: {
            // corps en JSON
            "Content-Type": "application/json"
          },
          // Corps :
          body: JSON.stringify({
            // téléphone
            telephone,
            // mot de passe
            password
          })
        }
      );

      // Lit la réponse JSON
      const data = await response.json();

      // Erreur (401)...
      if (!response.ok) {
        // ... message du serveur...
        setErreur(data.message || "Identifiants incorrects !");
        // ... arrêt
        return;
      }

      // Connexion réussie : va dans l'espace administrateur...
      navigate("/espace-admin", {
        // ... sans garder la connexion dans l'historique
        replace: true
      });

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur !");
    // Dans tous les cas...
    } finally {
      // ... fin de l'envoi
      setChargement(false);
    }
  }

  // Renvoie le JSX
  return (
    <div className="admin-login-page">

      {/* Formulaire */}
      <form className="admin-login-box" onSubmit={handleLogin}>

        {/* Logo */}
        <div className="admin-logo">🍕</div>

        {/* Nom du site */}
        <h1>Pizza Pete's</h1>

        {/* Titre */}
        <h2>Connexion Administrateur</h2>

        {/* Sous-titre */}
        <p>Accédez à votre espace d'administration</p>

        {/* Champ téléphone */}
        <label>Numéro de téléphone</label>

        {/* Saisie du téléphone */}
        <input
          type="tel"
          placeholder="Votre numéro de téléphone"
          value={telephone}
          onChange={(e) => setTelephone(e.target.value)}
          required
        />

        {/* Champ mot de passe */}
        <label>Mot de passe</label>

        {/* Saisie masquée */}
        <input
          type="password"
          placeholder="Votre mot de passe"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          required
        />

        {/* Message d'erreur s'il y en a un */}
        {erreur && (
          <p className="admin-login-error">{erreur}</p>
        )}

        {/* Bouton d'envoi (désactivé pendant l'envoi) */}
        <button type="submit" disabled={chargement}>
          {chargement ? "Connexion..." : "Se connecter"}
        </button>

        {/* Bouton de retour à l'accueil */}
        <button
          type="button"
          className="admin-login-back"
          onClick={() => navigate("/")}
        >
          Retour à l'accueil
        </button>

      </form>

    </div>
  );
}

// Exporte le composant
export default LoginAdmin;
