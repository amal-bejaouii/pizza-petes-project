import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import "./EspaceAdmin.css";

function EspaceAdmin() {

  const navigate = useNavigate();

  const [administrateur, setAdministrateur] = useState(null);
  const [erreur, setErreur] = useState("");

  useEffect(() => {

    async function chargerProfil() {
      try {
        const response = await fetch(
          "http://localhost:8080/api/admin/me",
          {
            credentials: "include"
          }
        );

        if (!response.ok) {
          navigate("/login-admin", { replace: true });
          return;
        }

        const data = await response.json();
        setAdministrateur(data);

      } catch {
        setErreur("Impossible de contacter le serveur.");
      }
    }

    chargerProfil();

  }, [navigate]);

  async function deconnexion() {
    try {
      const response = await fetch(
        "http://localhost:8080/api/logout",
        {
          method: "POST",
          credentials: "include"
        }
      );

      if (!response.ok) {
        throw new Error();
      }

      navigate("/", { replace: true });

    } catch {
      setErreur("Erreur lors de la déconnexion.");
    }
  }

  if (erreur) {
    return <p className="admin-error">{erreur}</p>;
  }

  if (!administrateur) {
    return <p className="admin-loading">Chargement...</p>;
  }

  return (
    <div className="admin-dashboard">

      <div className="admin-dashboard-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Administration</h2>

        <div className="admin-welcome">
          Bienvenue {administrateur.prenom} {administrateur.nom} !
        </div>

        <p className="admin-description">
          Vous êtes connecté à votre espace d'administration.
        </p>

        <div className="admin-informations">

          <h3>Informations administrateur</h3>

          <p>
            <strong>Nom :</strong> {administrateur.nom}
          </p>

          <p>
            <strong>Prénom :</strong> {administrateur.prenom}
          </p>

          <p>
            <strong>Username :</strong> {administrateur.username}
          </p>

          <p>
            <strong>Téléphone :</strong> {administrateur.telephone}
          </p>

          <p>
            <strong>Rôle :</strong> {administrateur.role}
          </p>

        </div>

        <div className="admin-actions">

          <h3>Gestion de la plateforme</h3>

          <button
            onClick={() => navigate("/admin/utilisateurs")}
          >
            Gestion des utilisateurs
          </button>

          <button
            onClick={() => navigate("/admin/pizzas")}
          >
            Gestion des pizzas
          </button>

          <button
            onClick={() => navigate("/admin/parametres")}
          >
            Tailles et garnitures
          </button>

          <button
            onClick={() => navigate("/admin/commandes")}
          >
            Gestion des commandes
          </button>

          <button
            onClick={() => navigate("/admin/statistiques")}
          >
            Statistiques
          </button>

        </div>

        <button
          className="admin-logout"
          onClick={deconnexion}
        >
          Se déconnecter
        </button>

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

export default EspaceAdmin;