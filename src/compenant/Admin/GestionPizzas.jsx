import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
// Même présentation que la gestion des utilisateurs
import "./GestionUtilisateurs.css";

const API = "http://localhost:8080/api/admin/pizzas";

const PIZZA_VIDE = { id: null, nom: "", description: "", prix: "" };

// US27 : gestion des pizzas par l'administrateur
function GestionPizzas() {

  const navigate = useNavigate();

  const [pizzas, setPizzas] = useState(null);
  const [formulaire, setFormulaire] = useState(null);
  const [message, setMessage] = useState("");
  const [erreur, setErreur] = useState("");

  useEffect(() => {

    async function chargerPizzas() {
      try {
        const response = await fetch("http://localhost:8080/api/pizzas");

        if (!response.ok) {
          throw new Error();
        }

        setPizzas(await response.json());

      } catch {
        setErreur("Impossible de charger les pizzas.");
      }
    }

    chargerPizzas();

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

  // T46 et T47 : ajouter ou modifier une pizza
  async function enregistrer(e) {
    e.preventDefault();
    setMessage("");
    setErreur("");

    const modification = formulaire.id !== null;

    try {
      const response = await fetch(
        modification ? `${API}/${formulaire.id}` : API,
        {
          method: modification ? "PUT" : "POST",
          credentials: "include",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            nom: formulaire.nom,
            description: formulaire.description,
            prix: Number(formulaire.prix)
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

      const pizza = await response.json();

      setPizzas((liste) =>
        modification
          ? liste.map((p) => (p.id === pizza.id ? pizza : p))
          : [...liste, pizza]
      );
      setFormulaire(null);
      setMessage(modification ? "Pizza modifiée." : "Pizza ajoutée.");

    } catch {
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // T48 : supprimer une pizza
  async function supprimer(pizza) {
    if (!window.confirm(`Supprimer la pizza « ${pizza.nom} » ?`)) {
      return;
    }

    setMessage("");
    setErreur("");

    try {
      const response = await fetch(`${API}/${pizza.id}`, {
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

      setPizzas((liste) => liste.filter((p) => p.id !== pizza.id));

      if (formulaire?.id === pizza.id) {
        setFormulaire(null);
      }

      setMessage("Pizza supprimée.");

    } catch {
      setErreur("Impossible de contacter le serveur.");
    }
  }

  function changerChamp(champ, valeur) {
    setFormulaire((pizza) => ({ ...pizza, [champ]: valeur }));
  }

  if (!pizzas) {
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

        <h2>Gestion des pizzas</h2>

        <p className="gestion-resume">{pizzas.length} pizza(s) au menu</p>

        {message && <p className="gestion-message">{message}</p>}
        {erreur && <p className="gestion-erreur">{erreur}</p>}

        {/* T46 et T47 : formulaire d'ajout et de modification */}
        {formulaire ? (
          <form className="gestion-form" onSubmit={enregistrer}>

            <h3>
              {formulaire.id === null
                ? "Ajouter une pizza"
                : "Modifier la pizza"}
            </h3>

            <div className="gestion-form-grille">
              <label>
                Nom
                <input
                  value={formulaire.nom}
                  maxLength={100}
                  onChange={(e) => changerChamp("nom", e.target.value)}
                  required
                />
              </label>

              <label>
                Prix (DT)
                <input
                  type="number"
                  min="0.001"
                  step="0.001"
                  value={formulaire.prix}
                  onChange={(e) => changerChamp("prix", e.target.value)}
                  required
                />
              </label>

              <label>
                Description
                <input
                  value={formulaire.description || ""}
                  maxLength={500}
                  onChange={(e) => changerChamp("description", e.target.value)}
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
                setFormulaire({ ...PIZZA_VIDE });
              }}
            >
              + Ajouter une pizza
            </button>
          </div>
        )}

        {pizzas.length === 0 ? (
          <p className="gestion-vide">Aucune pizza au menu.</p>
        ) : (
          <div className="gestion-tableau">
            <table>
              <thead>
                <tr>
                  <th>Nom</th>
                  <th>Description</th>
                  <th>Prix</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                {pizzas.map((p) => (
                  <tr key={p.id}>
                    <td>{p.nom}</td>
                    <td>{p.description || "-"}</td>
                    <td>{Number(p.prix).toFixed(3)} DT</td>
                    <td className="gestion-actions">
                      <button
                        onClick={() => {
                          setMessage("");
                          setErreur("");
                          setFormulaire({ ...p, prix: String(p.prix) });
                        }}
                      >
                        Modifier
                      </button>
                      <button
                        className="danger"
                        onClick={() => supprimer(p)}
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

export default GestionPizzas;
