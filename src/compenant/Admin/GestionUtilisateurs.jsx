import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import "./GestionUtilisateurs.css";

const API = "http://localhost:8080/api/admin/utilisateurs";

const FILTRES = [
  { valeur: "TOUS", libelle: "Tous" },
  { valeur: "CLIENT", libelle: "Clients" },
  { valeur: "LIVREUR", libelle: "Livreurs" }
];

const LIBELLES_ROLE = {
  CLIENT: "Client",
  LIVREUR: "Livreur"
};

// US26 : gestion des comptes clients et livreurs
function GestionUtilisateurs() {

  const navigate = useNavigate();

  const [utilisateurs, setUtilisateurs] = useState(null);
  const [filtre, setFiltre] = useState("TOUS");
  const [recherche, setRecherche] = useState("");
  const [enEdition, setEnEdition] = useState(null);
  const [message, setMessage] = useState("");
  const [erreur, setErreur] = useState("");

  useEffect(() => {

    // T43 : charger la liste des comptes
    async function chargerUtilisateurs() {
      try {
        const response = await fetch(API, { credentials: "include" });

        if (response.status === 401) {
          navigate("/login-admin", { replace: true });
          return;
        }

        if (!response.ok) {
          throw new Error();
        }

        setUtilisateurs(await response.json());

      } catch {
        setErreur("Impossible de charger les comptes.");
      }
    }

    chargerUtilisateurs();

  }, [navigate]);

  // Lire le message d'erreur renvoyé par le serveur
  async function lireErreur(response, parDefaut) {
    try {
      const data = await response.json();
      return data.message || parDefaut;
    } catch {
      return parDefaut;
    }
  }

  // T44 : enregistrer les modifications d'un compte
  async function enregistrer(e) {
    e.preventDefault();
    setMessage("");
    setErreur("");

    try {
      const response = await fetch(`${API}/${enEdition.id}`, {
        method: "PUT",
        credentials: "include",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(enEdition)
      });

      if (response.status === 401) {
        navigate("/login-admin", { replace: true });
        return;
      }

      if (!response.ok) {
        setErreur(await lireErreur(response, "Modification impossible."));
        return;
      }

      const compte = await response.json();

      setUtilisateurs((liste) =>
        liste.map((u) => (u.id === compte.id ? compte : u))
      );
      setEnEdition(null);
      setMessage("Compte modifié.");

    } catch {
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // T45 : supprimer un compte
  async function supprimer(utilisateur) {
    const confirme = window.confirm(
      `Supprimer le compte de ${utilisateur.prenom} ${utilisateur.nom} ?`
    );

    if (!confirme) {
      return;
    }

    setMessage("");
    setErreur("");

    try {
      const response = await fetch(`${API}/${utilisateur.id}`, {
        method: "DELETE",
        credentials: "include"
      });

      if (response.status === 401) {
        navigate("/login-admin", { replace: true });
        return;
      }

      if (!response.ok) {
        setErreur(await lireErreur(response, "Suppression impossible."));
        return;
      }

      setUtilisateurs((liste) =>
        liste.filter((u) => u.id !== utilisateur.id)
      );

      if (enEdition?.id === utilisateur.id) {
        setEnEdition(null);
      }

      setMessage("Compte supprimé.");

    } catch {
      setErreur("Impossible de contacter le serveur.");
    }
  }

  function changerChamp(champ, valeur) {
    setEnEdition((compte) => ({ ...compte, [champ]: valeur }));
  }

  if (!utilisateurs) {
    return (
      <p className="gestion-loading">
        {erreur || "Chargement..."}
      </p>
    );
  }

  const texte = recherche.trim().toLowerCase();

  const utilisateursAffiches = utilisateurs.filter((u) => {
    if (filtre !== "TOUS" && u.role !== filtre) {
      return false;
    }

    if (!texte) {
      return true;
    }

    return [u.nom, u.prenom, u.username, u.telephone]
      .some((v) => (v || "").toLowerCase().includes(texte));
  });

  const nombreClients =
    utilisateurs.filter((u) => u.role === "CLIENT").length;
  const nombreLivreurs =
    utilisateurs.filter((u) => u.role === "LIVREUR").length;

  return (
    <div className="gestion-page">

      <div className="gestion-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Gestion des utilisateurs</h2>

        <p className="gestion-resume">
          {nombreClients} client(s) · {nombreLivreurs} livreur(s)
        </p>

        {message && <p className="gestion-message">{message}</p>}
        {erreur && <p className="gestion-erreur">{erreur}</p>}

        {/* T44 : formulaire de modification */}
        {enEdition && (
          <form className="gestion-form" onSubmit={enregistrer}>

            <h3>Modifier le compte</h3>

            <div className="gestion-form-grille">
              <label>
                Nom
                <input
                  value={enEdition.nom || ""}
                  onChange={(e) => changerChamp("nom", e.target.value)}
                  required
                />
              </label>

              <label>
                Prénom
                <input
                  value={enEdition.prenom || ""}
                  onChange={(e) => changerChamp("prenom", e.target.value)}
                  required
                />
              </label>

              <label>
                Nom d'utilisateur
                <input
                  value={enEdition.username || ""}
                  onChange={(e) => changerChamp("username", e.target.value)}
                  required
                />
              </label>

              <label>
                Téléphone
                <input
                  value={enEdition.telephone || ""}
                  onChange={(e) => changerChamp("telephone", e.target.value)}
                  required
                />
              </label>

              <label>
                Rôle
                <select
                  value={enEdition.role}
                  onChange={(e) => changerChamp("role", e.target.value)}
                >
                  <option value="CLIENT">Client</option>
                  <option value="LIVREUR">Livreur</option>
                </select>
              </label>
            </div>

            <div className="gestion-form-actions">
              <button type="submit">Enregistrer</button>
              <button
                type="button"
                className="secondaire"
                onClick={() => setEnEdition(null)}
              >
                Annuler
              </button>
            </div>

          </form>
        )}

        <div className="gestion-outils">
          <div className="gestion-filtres">
            {FILTRES.map((f) => (
              <button
                key={f.valeur}
                className={filtre === f.valeur ? "actif" : ""}
                onClick={() => setFiltre(f.valeur)}
              >
                {f.libelle}
              </button>
            ))}
          </div>

          <input
            className="gestion-recherche"
            placeholder="Rechercher (nom, téléphone...)"
            value={recherche}
            onChange={(e) => setRecherche(e.target.value)}
          />
        </div>

        {/* T43 : liste des comptes */}
        {utilisateursAffiches.length === 0 ? (
          <p className="gestion-vide">Aucun compte trouvé.</p>
        ) : (
          <div className="gestion-tableau">
            <table>
              <thead>
                <tr>
                  <th>Nom</th>
                  <th>Utilisateur</th>
                  <th>Téléphone</th>
                  <th>Rôle</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {utilisateursAffiches.map((u) => (
                  <tr key={u.id}>
                    <td>{u.prenom} {u.nom}</td>
                    <td>{u.username}</td>
                    <td>{u.telephone || "-"}</td>
                    <td>
                      <span className={`role role-${u.role.toLowerCase()}`}>
                        {LIBELLES_ROLE[u.role]}
                      </span>
                    </td>
                    <td className="gestion-actions">
                      <button
                        onClick={() => {
                          setMessage("");
                          setErreur("");
                          setEnEdition({ ...u });
                        }}
                      >
                        Modifier
                      </button>
                      <button
                        className="danger"
                        onClick={() => supprimer(u)}
                      >
                        Supprimer
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        <button
          className="gestion-retour"
          onClick={() => navigate("/espace-admin")}
        >
          Retour à l'espace administrateur
        </button>

      </div>

    </div>
  );
}

export default GestionUtilisateurs;
