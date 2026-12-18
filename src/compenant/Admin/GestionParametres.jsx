import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
// Même présentation que la gestion des utilisateurs et des pizzas
import "./GestionUtilisateurs.css";

const API = "http://localhost:8080/api";

// Les deux onglets : même page, seul le nom du champ de prix change
const TYPES = {
  garnitures: { titre: "Garnitures", champ: "prix", libelle: "Prix (DT)" },
  tailles: { titre: "Tailles", champ: "supplement", libelle: "Supplément (DT)" }
};

// US28 : gestion des tailles et des garnitures par l'administrateur
function GestionParametres() {

  const navigate = useNavigate();

  const [type, setType] = useState("garnitures");
  const [listes, setListes] = useState(null);
  const [formulaire, setFormulaire] = useState(null);
  const [message, setMessage] = useState("");
  const [erreur, setErreur] = useState("");

  const { champ, libelle } = TYPES[type];

  // Charger les tailles et les garnitures au démarrage
  useEffect(() => {

    async function charger() {
      try {
        const [garnitures, tailles] = await Promise.all([
          fetch(`${API}/garnitures`).then((r) => r.json()),
          fetch(`${API}/tailles`).then((r) => r.json())
        ]);

        setListes({ garnitures, tailles });

      } catch {
        setErreur("Impossible de charger les données.");
      }
    }

    charger();

  }, []);

  // Lire le message d'erreur renvoyé par le serveur
  async function lireErreur(response, parDefaut) {
    try {
      const data = await response.json();
      return data.message || parDefaut;
    } catch {
      return parDefaut;
    }
  }

  function changerOnglet(nouveau) {
    setType(nouveau);
    setFormulaire(null);
    setMessage("");
    setErreur("");
  }

  // T50 et T51 : ajouter ou modifier
  async function enregistrer(e) {
    e.preventDefault();
    setMessage("");
    setErreur("");

    const modification = formulaire.id !== null;

    try {
      const response = await fetch(
        modification
          ? `${API}/admin/${type}/${formulaire.id}`
          : `${API}/admin/${type}`,
        {
          method: modification ? "PUT" : "POST",
          credentials: "include",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            nom: formulaire.nom,
            [champ]: Number(formulaire.valeur)
          })
        }
      );

      if (response.status === 401) {
        navigate("/login-admin", { replace: true });
        return;
      }

      if (!response.ok) {
        setErreur(await lireErreur(response, "Enregistrement impossible."));
        return;
      }

      const element = await response.json();

      setListes((anciennes) => ({
        ...anciennes,
        [type]: modification
          ? anciennes[type].map((x) => (x.id === element.id ? element : x))
          : [...anciennes[type], element]
      }));

      setFormulaire(null);
      setMessage(modification ? "Modification enregistrée." : "Élément ajouté.");

    } catch {
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // Supprimer
  async function supprimer(element) {
    if (!window.confirm(`Supprimer « ${element.nom} » ?`)) {
      return;
    }

    setMessage("");
    setErreur("");

    try {
      const response = await fetch(`${API}/admin/${type}/${element.id}`, {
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

      setListes((anciennes) => ({
        ...anciennes,
        [type]: anciennes[type].filter((x) => x.id !== element.id)
      }));

      setMessage("Élément supprimé.");

    } catch {
      setErreur("Impossible de contacter le serveur.");
    }
  }

  if (!listes) {
    return (
      <p className="gestion-loading">
        {erreur || "Chargement..."}
      </p>
    );
  }

  return (
    <div className="gestion-page">

      <div className="gestion-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Tailles et garnitures</h2>

        {/* Onglets */}
        <div className="gestion-filtres" style={{ justifyContent: "center" }}>
          {Object.entries(TYPES).map(([cle, t]) => (
            <button
              key={cle}
              className={type === cle ? "actif" : ""}
              onClick={() => changerOnglet(cle)}
            >
              {t.titre}
            </button>
          ))}
        </div>

        {message && <p className="gestion-message">{message}</p>}
        {erreur && <p className="gestion-erreur">{erreur}</p>}

        {/* Formulaire d'ajout et de modification */}
        {formulaire ? (
          <form className="gestion-form" onSubmit={enregistrer}>

            <h3>
              {formulaire.id === null ? "Ajouter" : "Modifier"} :{" "}
              {TYPES[type].titre}
            </h3>

            <div className="gestion-form-grille">
              <label>
                Nom
                <input
                  value={formulaire.nom}
                  maxLength={50}
                  onChange={(e) =>
                    setFormulaire({ ...formulaire, nom: e.target.value })
                  }
                  required
                />
              </label>

              <label>
                {libelle}
                <input
                  type="number"
                  step="0.001"
                  value={formulaire.valeur}
                  onChange={(e) =>
                    setFormulaire({ ...formulaire, valeur: e.target.value })
                  }
                  required
                />
              </label>
            </div>

            <div className="gestion-form-actions">
              <button type="submit">Enregistrer</button>
              <button
                type="button"
                className="secondaire"
                onClick={() => setFormulaire(null)}
              >
                Annuler
              </button>
            </div>

          </form>
        ) : (
          <div className="gestion-outils">
            <button
              className="gestion-ajouter"
              onClick={() => {
                setMessage("");
                setErreur("");
                setFormulaire({ id: null, nom: "", valeur: "" });
              }}
            >
              + Ajouter
            </button>
          </div>
        )}

        {/* Liste */}
        <div className="gestion-tableau">
          <table>
            <thead>
              <tr>
                <th>Nom</th>
                <th>{libelle}</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {listes[type].map((x) => (
                <tr key={x.id}>
                  <td>{x.nom}</td>
                  <td>{Number(x[champ]).toFixed(3)} DT</td>
                  <td className="gestion-actions">
                    <button
                      onClick={() => {
                        setMessage("");
                        setErreur("");
                        setFormulaire({
                          id: x.id,
                          nom: x.nom,
                          valeur: String(x[champ])
                        });
                      }}
                    >
                      Modifier
                    </button>
                    <button className="danger" onClick={() => supprimer(x)}>
                      Supprimer
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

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

export default GestionParametres;
