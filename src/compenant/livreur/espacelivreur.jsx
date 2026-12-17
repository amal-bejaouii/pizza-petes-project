
import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import "./EspaceLivreur.css";

function EspaceLivreur() {

  const navigate = useNavigate();

  const [utilisateur, setUtilisateur] = useState(null);
  const [erreur, setErreur] = useState("");

  useEffect(() => {

    async function chargerProfil() {
      try {
        const response = await fetch(
          "http://localhost:8080/api/livreur/me",
          {
            credentials: "include"
          }
        );

        if (!response.ok) {
          navigate("/login-livreur", { replace: true });
          return;
        }

        const data = await response.json();
        setUtilisateur(data);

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
    return <p className="livreur-error">{erreur}</p>;
  }

  if (!utilisateur) {
    return <p className="livreur-loading">Chargement...</p>;
  }

  return (
    <div className="livreur-dashboard">

      <div className="livreur-dashboard-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Mon espace Livreur</h2>

        <div className="livreur-welcome">
          Bienvenue {utilisateur.prenom} {utilisateur.nom} !
        </div>

        <p className="livreur-description">
          Bienvenue dans votre espace personnel.
          Vous êtes connecté en tant que livreur.
        </p>

        <div className="livreur-informations">

          <h3>Mes informations personnelles</h3>

          <p>
            <strong>Nom :</strong> {utilisateur.nom}
          </p>

          <p>
            <strong>Prénom :</strong> {utilisateur.prenom}
          </p>

          <p>
            <strong>Username :</strong> {utilisateur.username}
          </p>

          <p>
            <strong>Téléphone :</strong> {utilisateur.telephone}
          </p>

          <p>
            <strong>Rôle :</strong> {utilisateur.role}
          </p>

        </div>

        <button
          className="livreur-missions"
          onClick={() => navigate("/missions-livreur")}
        >
          Voir mes missions
        </button>

        <button
          className="livreur-logout"
          onClick={deconnexion}
        >
          Se déconnecter
        </button>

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

export default EspaceLivreur;
