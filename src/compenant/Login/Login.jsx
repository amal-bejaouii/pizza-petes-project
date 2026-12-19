
import { useState } from "react";
import { useNavigate, useLocation } from "react-router-dom";
import "./Login.css";

const STATUTS = [
  {
    valeur: "CLIENT",
    libelle: "Client",
    icone: "🙂",
    api: "http://localhost:8080/api/login",
    espace: "/espace-personnel"
  },
  {
    valeur: "LIVREUR",
    libelle: "Livreur",
    icone: "🛵",
    api: "http://localhost:8080/api/login/livreur",
    espace: "/espace-livreur"
  },
  {
    valeur: "ADMIN",
    libelle: "Administrateur",
    icone: "🛠️",
    api: "http://localhost:8080/api/login/admin",
    espace: "/espace-admin"
  }
];

function Login() {
  const [statut, setStatut] = useState("CLIENT");
  const [telephone, setTelephone] = useState("");
  const [password, setPassword] = useState("");
  const [erreur, setErreur] = useState("");

  const navigate = useNavigate();
  const location = useLocation();

  async function handleLogin(e) {
    e.preventDefault();
    setErreur("");

    const choix = STATUTS.find(
      (s) => s.valeur === statut
    );

    try {
      const response = await fetch(choix.api, {
        method: "POST",
        credentials: "include",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          telephone,
          password
        })
      });

      if (response.ok) {
        const utilisateur = await response.json();

        // Livreur et administrateur
        if (statut !== "CLIENT") {
          navigate(choix.espace, {
            replace: true
          });
          return;
        }

        // Client : retourner à la page demandée
        const retour = location.state?.retour;

        if (retour) {
          navigate(retour, {
            replace: true,
            state: { utilisateur }
          });
        } else {
          navigate("/espace-personnel", {
            replace: true,
            state: { utilisateur }
          });
        }

      } else if (
        response.status === 403 &&
        statut === "CLIENT"
      ) {
        const data = await response.json().catch(() => ({}));

        setErreur(
          data.message ||
          "Ce compte n'est pas un compte client."
        );

      } else if (
        response.status === 401 ||
        response.status === 403
      ) {
        setErreur(
          statut === "CLIENT"
            ? "Numéro de téléphone ou mot de passe incorrect !"
            : `Identifiants incorrects ou compte qui n'est pas ${choix.libelle.toLowerCase()} !`
        );

      } else {
        setErreur("Une erreur est survenue.");
      }

    } catch {
      setErreur("Impossible de contacter le serveur !");
    }
  }

  return (
    <div className="login-container">
      <form
        className="login-form"
        onSubmit={handleLogin}
      >

        <h1>Connexion</h1>

        <p>Bienvenue chez Pizza Pete's</p>

        <label>
          Je me connecte en tant que
        </label>

        <div className="login-statuts">
          {STATUTS.map((s) => (
            <button
              key={s.valeur}
              type="button"
              className={
                "login-statut" +
                (statut === s.valeur ? " actif" : "")
              }
              onClick={() => {
                setStatut(s.valeur);
                setErreur("");
              }}
            >
              <span>{s.icone}</span>
              {s.libelle}
            </button>
          ))}
        </div>

        <label>Numéro de téléphone</label>

        <input
          type="tel"
          inputMode="numeric"
          placeholder="Votre numéro de téléphone"
          value={telephone}
          onChange={(e) =>
            setTelephone(e.target.value)
          }
          pattern="[0-9 +]{8,15}"
          title="Entrez un numéro de téléphone valide (8 chiffres au minimum)"
          required
        />

        <label>Mot de passe</label>

        <input
          type="password"
          placeholder="Votre mot de passe"
          value={password}
          onChange={(e) =>
            setPassword(e.target.value)
          }
          required
        />

        {erreur && (
          <p style={{ color: "red" }}>
            {erreur}
          </p>
        )}

        <button type="submit">
          Se connecter
        </button>

      </form>
    </div>
  );
}

export default Login;
