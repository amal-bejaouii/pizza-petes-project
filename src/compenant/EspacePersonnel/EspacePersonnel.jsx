import { useLocation, useNavigate, Navigate } from "react-router-dom";
import "./EspacePersonnel.css";

function EspacePersonnel() {

  const location = useLocation();
  const navigate = useNavigate();

  const utilisateur = location.state?.utilisateur;

  if (!utilisateur) {
    return <Navigate to="/login" replace />;
  }

  // Deconnexion du client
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

      navigate("/login", { replace: true });

    } catch {
      alert("Impossible de se déconnecter.");
    }
  }

  return (
    <div className="espace-container">

      <div className="espace-box">

        <h1>Mon espace personnel</h1>

        <h2>
          Bienvenue {utilisateur.prenom} {utilisateur.nom} !
        </h2>

        <p>
          Vous êtes connecté à votre compte Pizza Pete's.
        </p>

        <div className="espace-infos">

          <p>
            <strong>Nom :</strong> {utilisateur.nom}
          </p>

          <p>
            <strong>Prénom :</strong> {utilisateur.prenom}
          </p>

          <p>
            <strong>Téléphone :</strong> {utilisateur.telephone}
          </p>

        </div>

        <button onClick={() => navigate("/")}>
          Retour à l'accueil
        </button>

        <button onClick={() => navigate("/menu")}>
          Commander une pizza
        </button>
        <button onClick={() => navigate("/historique-commandes")}>
          Historique de mes commandes
        </button>
        <button onClick={deconnexion}>
          Se déconnecter
        </button>

      </div>

    </div>
  );
}

export default EspacePersonnel;