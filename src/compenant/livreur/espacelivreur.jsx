// Fichier : livreur/espacelivreur.jsx
// Espace personnel du livreur : ses informations et l'accès à ses missions.

// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Styles de la page
import "./EspaceLivreur.css";

// Composant de l'espace livreur
function EspaceLivreur() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : le livreur connecté (null avant le chargement)
  const [utilisateur, setUtilisateur] = useState(null);
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Effet exécuté au chargement
  useEffect(() => {

    // Charge le profil du livreur
    async function chargerProfil() {
      // try : gestion des erreurs
      try {
        // Appelle...
        const response = await fetch(
          // ... GET /api/livreur/me...
          "http://localhost:8080/api/livreur/me",
          {
            // ... avec le cookie de session
            credentials: "include"
          }
        );

        // Pas connecté comme livreur...
        if (!response.ok) {
          // ... retour à la connexion livreur
          navigate("/login-livreur", { replace: true });
          // Arrêt
          return;
        }

        // Lit le JSON
        const data = await response.json();
        // Enregistre le livreur
        setUtilisateur(data);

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
          // ... avec le cookie de session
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
    // ... on affiche seulement le message
    return <p className="livreur-error">{erreur}</p>;
  }

  // Pendant le chargement...
  if (!utilisateur) {
    // ... on affiche « Chargement... »
    return <p className="livreur-loading">Chargement...</p>;
  }

  // Renvoie le JSX
  return (
    <div className="livreur-dashboard">

      {/* Boîte principale */}
      <div className="livreur-dashboard-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Titre */}
        <h2>Mon espace Livreur</h2>

        {/* Message de bienvenue avec le nom */}
        <div className="livreur-welcome">
          Bienvenue {utilisateur.prenom} {utilisateur.nom} !
        </div>

        {/* Description */}
        <p className="livreur-description">
          Bienvenue dans votre espace personnel.
          Vous êtes connecté en tant que livreur.
        </p>

        {/* Bloc des informations */}
        <div className="livreur-informations">

          {/* Titre du bloc */}
          <h3>Mes informations personnelles</h3>

          {/* Nom */}
          <p>
            <strong>Nom :</strong> {utilisateur.nom}
          </p>

          {/* Prénom */}
          <p>
            <strong>Prénom :</strong> {utilisateur.prenom}
          </p>

          {/* Username */}
          <p>
            <strong>Username :</strong> {utilisateur.username}
          </p>

          {/* Téléphone */}
          <p>
            <strong>Téléphone :</strong> {utilisateur.telephone}
          </p>

          {/* Rôle */}
          <p>
            <strong>Rôle :</strong> {utilisateur.role}
          </p>

        </div>

        {/* Bouton vers les missions */}
        <button
          className="livreur-missions"
          onClick={() => navigate("/missions-livreur")}
        >
          Voir mes missions
        </button>

        {/* Bouton de déconnexion */}
        <button
          className="livreur-logout"
          onClick={deconnexion}
        >
          Se déconnecter
        </button>

        {/* Bouton de retour à l'accueil */}
        <button
          className="livreur-home"
          onClick={() => navigate("/")}
        >
          Retour à l'accueil
        </button>

      </div>

    </div>
  );
}

// Exporte le composant
export default EspaceLivreur;
