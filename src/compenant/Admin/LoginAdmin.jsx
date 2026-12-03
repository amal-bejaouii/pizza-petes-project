
import { useState } from "react";
import { useNavigate } from "react-router-dom";
import "./LoginAdmin.css";

function LoginAdmin() {

  const navigate = useNavigate();

  const [telephone, setTelephone] = useState("");
  const [password, setPassword] = useState("");
  const [erreur, setErreur] = useState("");
  const [chargement, setChargement] = useState(false);

  async function handleLogin(e) {
    e.preventDefault();

    setErreur("");
    setChargement(true);

    try {
      const response = await fetch(
        "http://localhost:8080/api/login/admin",
        {
          method: "POST",
          credentials: "include",
          headers: {
            "Content-Type": "application/json"
          },
          body: JSON.stringify({
            telephone,
            password
          })
        }
      );

      const data = await response.json();

      if (!response.ok) {
        setErreur(data.message || "Identifiants incorrects !");
        return;
      }

      navigate("/espace-admin", {
        replace: true
      });

    } catch {
      setErreur("Impossible de contacter le serveur !");
    } finally {
      setChargement(false);
    }
  }

  return (
    <div className="admin-login-page">

      <form className="admin-login-box" onSubmit={handleLogin}>

        <div className="admin-logo">🍕</div>

        <h1>Pizza Pete's</h1>

        <h2>Connexion Administrateur</h2>

        <p>Accédez à votre espace d'administration</p>

        <label>Numéro de téléphone</label>

        <input
          type="tel"
          placeholder="Votre numéro de téléphone"
          value={telephone}
          onChange={(e) => setTelephone(e.target.value)}
          required
        />

        <label>Mot de passe</label>

        <input
          type="password"
          placeholder="Votre mot de passe"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          required
        />

        {erreur && (
          <p className="admin-login-error">{erreur}</p>
        )}

        <button type="submit" disabled={chargement}>
          {chargement ? "Connexion..." : "Se connecter"}
        </button>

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

export default LoginAdmin;
