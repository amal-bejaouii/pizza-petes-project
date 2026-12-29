// Fichier : Admin/EspaceAdmin.jsx
// Tableau de bord de l'administrateur : ses informations et les accès à chaque gestion.
// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Styles de la page
import "./EspaceAdmin.css";

// Composant de l'espace administrateur
function EspaceAdmin() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : l'administrateur connecté (null avant le chargement)
  const [administrateur, setAdministrateur] = useState(null);
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Effet exécuté au chargement
  useEffect(() => {

    // Charge le profil
    async function chargerProfil() {
      // try : gestion des erreurs
      try {
        // Appelle...
        const response = await fetch(
          // ... GET /api/admin/me...
          "http://localhost:8080/api/admin/me",
          {
            // ... avec le cookie de session
            credentials: "include"
          }
        );

        // Pas connecté comme administrateur...
        if (!response.ok) {
          // ... retour à la connexion admin
          navigate("/login-admin", { replace: true });
          // Arrêt
          return;
        }

        // Lit le JSON
        const data = await response.json();
        // Enregistre l'administrateur
        setAdministrateur(data);

      // Serveur injoignable...
      } catch {
        // ... message
        setErreur("Impossible de contacter le serveur.");
      }
    }

    // Lance le chargement
    chargerProfil();

  // Effet lié à navigate
  }, [navigate]);

  // Déconnexion
  async function deconnexion() {
    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... POST /api/logout...
        "http://localhost:8080/api/logout",
        {
          // ... en POST...
          method: "POST",
          // ... avec le cookie
          credentials: "include"
        }
      );

      // Réponse en erreur...
      if (!response.ok) {
        // ... on passe dans le catch
        throw new Error();
      }

      // Retour à l'accueil
      navigate("/", { replace: true });

    // Erreur...
    } catch {
      // ... message
      setErreur("Erreur lors de la déconnexion.");
    }
  }

  // En cas d'erreur...
  if (erreur) {
    // ... message seul
    return <p className="admin-error">{erreur}</p>;
  }

  // Pendant le chargement...
  if (!administrateur) {
    // ... « Chargement... »
    return <p className="admin-loading">Chargement...</p>;
  }

  // Renvoie le JSX
  return (
    <div className="admin-dashboard">

      {/* Boîte principale */}
      <div className="admin-dashboard-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Titre */}
        <h2>Administration</h2>

        {/* Bienvenue avec le nom */}
        <div className="admin-welcome">
          Bienvenue {administrateur.prenom} {administrateur.nom} !
        </div>

        {/* Description */}
        <p className="admin-description">
          Vous êtes connecté à votre espace d'administration.
        </p>

        {/* Bloc des informations */}
        <div className="admin-informations">

          {/* Titre du bloc */}
          <h3>Informations administrateur</h3>

          {/* Nom */}
          <p>
            <strong>Nom :</strong> {administrateur.nom}
          </p>

          {/* Prénom */}
          <p>
            <strong>Prénom :</strong> {administrateur.prenom}
          </p>

          {/* Username */}
          <p>
            <strong>Username :</strong> {administrateur.username}
          </p>

          {/* Téléphone */}
          <p>
            <strong>Téléphone :</strong> {administrateur.telephone}
          </p>

          {/* Rôle */}
          <p>
            <strong>Rôle :</strong> {administrateur.role}
          </p>

        </div>

        {/* Boutons de gestion */}
        <div className="admin-actions">

          {/* Titre */}
          <h3>Gestion de la plateforme</h3>

          {/* Gestion des comptes (US26) */}
          <button
            onClick={() => navigate("/admin/utilisateurs")}
          >
            Gestion des utilisateurs
          </button>

          {/* Gestion des pizzas (US27) */}
          <button
            onClick={() => navigate("/admin/pizzas")}
          >
            Gestion des pizzas
          </button>

          {/* Tailles et garnitures (US28) */}
          <button
            onClick={() => navigate("/admin/parametres")}
          >
            Tailles et garnitures
          </button>

          {/* Gestion des commandes (US29, US30) */}
          <button
            onClick={() => navigate("/admin/commandes")}
          >
            Gestion des commandes
          </button>

          {/* Statistiques (US31) */}
          <button
            onClick={() => navigate("/admin/statistiques")}
          >
            Statistiques
          </button>

        </div>

        {/* Bouton de déconnexion */}
        <button
          className="admin-logout"
          onClick={deconnexion}
        >
          Se déconnecter
        </button>

        {/* Bouton de retour à l'accueil */}
        <button
          className="admin-home"
          onClick={() => navigate("/")}
        >
          Retour à l'accueil
        </button>

      </div>

    </div>
  );
}

// Exporte le composant
export default EspaceAdmin;