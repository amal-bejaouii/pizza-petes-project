import { useState } from "react";
import { useNavigate } from "react-router-dom";
import "./Login.css";

function Login() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [erreur, setErreur] = useState("");

  const navigate = useNavigate();

  async function handleLogin(e) {
    e.preventDefault();
    setErreur("");

    try {
      const response = await fetch(
        "http://localhost:8080/api/login",
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json"
          },
          body: JSON.stringify({
            email: email,
            password: password
          })
        }
      );

      if (response.ok) {
        const utilisateur = await response.json();

        navigate("/espace-personnel", {
          state: { utilisateur }
        });

      } else if (response.status === 401) {
        setErreur("Email ou mot de passe incorrect !");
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

        <label>Adresse e-mail</label>
        <input
          type="email"
          placeholder="Votre adresse e-mail"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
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