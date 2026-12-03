
import { useState } from "react";
import { useNavigate } from "react-router-dom";
import "./LoginLivreur.css";

function LoginLivreur() {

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
        "http://localhost:8080/api/login/livreur",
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

      navigate("/espace-livreur", {
        replace: true
      });

    } catch {
      setErreur("Impossible de contacter le serveur !");
    } finally {
      setChargement(false);
    }
  }

  return (
    <div className="livreur-login-page">

      <form className="livreur-login-box" onSubmit={handleLogin}>

        <div className="livreur-logo">🍕</div>

        <h1>Pizza Pete's</h1>

        <h2>Connexion Livreur</h2>

        <p>Bienvenue dans votre espace professionnel</p>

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
          <p className="livreur-login-error">{erreur}</p>
        )}

        <button type="submit" disabled={chargement}>
          {chargement ? "Connexion..." : "Se connecter"}
        </button>

        <button
          type="button"
          className="livreur-login-back"
          onClick={() => navigate("/")}
        >
          Retour à l'accueil
        </button>

      </form>

    </div>
  );
}

export default LoginLivreur;
