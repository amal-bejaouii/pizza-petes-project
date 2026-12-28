// Fichier : Login/Login.jsx
// Page de connexion avec choix du statut : Client (US05), Livreur (US19) ou Administrateur (US25).

// Hook d'état
import { useState } from "react";
// Navigation et lecture de l'adresse actuelle
import { useNavigate, useLocation } from "react-router-dom";
// Styles de la page
import "./Login.css";

// Les trois statuts possibles, avec leur route d'API et leur espace :
const STATUTS = [
  {
    // valeur envoyée
    valeur: "CLIENT",
    // texte affiché
    libelle: "Client",
    // icône du bouton
    icone: "🙂",
    // route de connexion du client
    api: "http://localhost:8080/api/login",
    // page ouverte après la connexion
    espace: "/espace-personnel"
  },
  {
    // statut livreur
    valeur: "LIVREUR",
    libelle: "Livreur",
    icone: "🛵",
    // route de connexion du livreur
    api: "http://localhost:8080/api/login/livreur",
    // espace du livreur
    espace: "/espace-livreur"
  },
  {
    // statut administrateur
    valeur: "ADMIN",
    libelle: "Administrateur",
    icone: "🛠️",
    // route de connexion de l'administrateur
    api: "http://localhost:8080/api/login/admin",
    // espace de l'administrateur
    espace: "/espace-admin"
  }
];

// Composant de la page de connexion
function Login() {
  // État : statut choisi (Client par défaut)
  const [statut, setStatut] = useState("CLIENT");
  // État : téléphone saisi
  const [telephone, setTelephone] = useState("");
  // État : mot de passe saisi
  const [password, setPassword] = useState("");
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Fonction pour changer de page
  const navigate = useNavigate();
  // Adresse actuelle (peut contenir la page de retour)
  const location = useLocation();

  // Appelée à l'envoi du formulaire
  async function handleLogin(e) {
    // Empêche le rechargement de la page
    e.preventDefault();
    // Efface l'ancien message
    setErreur("");

    // Cherche les informations du statut choisi...
    const choix = STATUTS.find(
      // ... dans le tableau STATUTS
      (s) => s.valeur === statut
    );

    // try : gestion des erreurs réseau
    try {
      // Appelle la route de connexion du statut choisi...
      const response = await fetch(choix.api, {
        // ... en POST...
        method: "POST",
        // ... avec le cookie de session
        credentials: "include",
        // En-têtes :
        headers: {
          // le corps est du JSON
          "Content-Type": "application/json"
        },
        // Corps JSON :
        body: JSON.stringify({
          // téléphone
          telephone,
          // mot de passe
          password
        })
      });

      // Connexion réussie...
      if (response.ok) {
        // ... lit les informations de l'utilisateur
        const utilisateur = await response.json();

        // Livreur et administrateur
        // Pour un livreur ou un administrateur...
        if (statut !== "CLIENT") {
          // ... on va dans son espace...
          navigate(choix.espace, {
            // ... sans garder la page de connexion dans l'historique
            replace: true
          });
          // Arrêt
          return;
        }

        // Client : retourner à la page demandée
        // Page à laquelle revenir (si on venait du panier, par exemple)
        const retour = location.state?.retour;

        // S'il y en a une...
        if (retour) {
          // ... on y retourne...
          navigate(retour, {
            // ... sans garder la connexion dans l'historique...
            replace: true,
            // ... en passant l'utilisateur
            state: { utilisateur }
          });
        // Sinon...
        } else {
          // ... on va dans l'espace personnel...
          navigate("/espace-personnel", {
            // ... (remplace l'historique)...
            replace: true,
            // ... en passant l'utilisateur
            state: { utilisateur }
          });
        }

      // Sinon, si le serveur répond 403...
      } else if (
        // ... (compte qui n'est pas client)...
        response.status === 403 &&
        // ... alors que le statut Client est choisi
        statut === "CLIENT"
      ) {
        // Lit le message du serveur (objet vide si illisible)
        const data = await response.json().catch(() => ({}));

        // Affiche le message...
        setErreur(
          // ... du serveur...
          data.message ||
          // ... ou un message par défaut
          "Ce compte n'est pas un compte client."
        );

      // Sinon, si le serveur répond 401...
      } else if (
        // ... (identifiants faux)...
        response.status === 401 ||
        // ... ou 403
        response.status === 403
      ) {
        // Affiche un message...
        setErreur(
          // ... selon le statut :
          statut === "CLIENT"
            // pour un client...
            ? "Numéro de téléphone ou mot de passe incorrect !"
            // ... ou pour un livreur / administrateur
            : `Identifiants incorrects ou compte qui n'est pas ${choix.libelle.toLowerCase()} !`
        );

      // Autre erreur...
      } else {
        // ... message général
        setErreur("Une erreur est survenue.");
      }

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur !");
    }
  }

  // Renvoie le JSX
  return (
    <div className="login-container">
      {/* Formulaire de connexion */}
      <form
        className="login-form"
        onSubmit={handleLogin}
      >

        {/* Titre */}
        <h1>Connexion</h1>

        {/* Sous-titre */}
        <p>Bienvenue chez Pizza Pete's</p>

        {/* Texte au-dessus des boutons de statut */}
        <label>
          Je me connecte en tant que
        </label>

        {/* Boutons de choix du statut */}
        <div className="login-statuts">
          {/* Un bouton par statut */}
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
              {/* Icône */}
              <span>{s.icone}</span>
              {/* Nom du statut */}
              {s.libelle}
            </button>
          ))}
        </div>

        {/* Champ du téléphone */}
        <label>Numéro de téléphone</label>

        {/* Saisie du téléphone (pattern : 8 à 15 chiffres, espaces ou +) */}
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

        {/* Champ du mot de passe */}
        <label>Mot de passe</label>

        {/* Saisie masquée du mot de passe */}
        <input
          type="password"
          placeholder="Votre mot de passe"
          value={password}
          onChange={(e) =>
            setPassword(e.target.value)
          }
          required
        />

        {/* Message d'erreur en rouge s'il y en a un */}
        {erreur && (
          <p style={{ color: "red" }}>
            {erreur}
          </p>
        )}

        {/* Bouton d'envoi du formulaire */}
        <button type="submit">
          Se connecter
        </button>

      </form>
    </div>
  );
}

// Exporte le composant
export default Login;
