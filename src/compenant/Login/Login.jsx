import { useState } from "react";
import { useNavigate, useLocation } from "react-router-dom";
import "./Login.css";

function Login() {
  const [telephone, setTelephone] = useState("");
  const [password, setPassword] = useState("");
  const [erreur, setErreur] = useState("");

  const navigate = useNavigate();
  const location = useLocation();

  async function handleLogin(e) {
    e.preventDefault();
    setErreur("");

    try {
      const response = await fetch(
        "http://localhost:8080/api/login",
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

      if (response.ok) {
        const utilisateur = await response.json();

        if (location.state?.retour === "/validation-commande") {
          navigate("/validation-commande", { replace: true });
        } else {
          navigate("/espace-personnel", {
            state: { utilisateur },
            replace: true
          });
        }

      } else if (response.status === 401) {
        setErreur("Numéro de téléphone ou mot de passe incorrect !");
      } else {
        setErreur("Une erreur est survenue.");
      }

    } catch {
      setErreur("Impossible de contacter le serveur !");
    }
  }

  return (
    <div className="login-container">
      <form className="login-form" onSubmit={handleLogin}>

        <h1>Connexion</h1>
        <p>Bienvenue chez Pizza Pete's</p>

        <label>Numéro de téléphone</label>

        <input
          type="tel"
          inputMode="numeric"
          placeholder="Votre numéro de téléphone"
          value={telephone}
          onChange={(e) => setTelephone(e.target.value)}
          pattern="[0-9 +]{8,15}"
          title="Entrez un numéro de téléphone valide (8 chiffres au minimum)"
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
          <p style={{ color: "red" }}>{erreur}</p>
        )}

        <button type="submit">
          Se connecter
        </button>

      </form>
    </div>
  );
}

export default Login;