// Fichier : Admin/GestionParametres.jsx
// US28 : l'administrateur gère les tailles (supplément) et les garnitures (prix) dans deux onglets.
// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Même présentation que la gestion des utilisateurs et des pizzas
// Réutilise les styles de la gestion des comptes
import "./GestionUtilisateurs.css";

// Début des adresses de l'API
const API = "http://localhost:8080/api";

// Les deux onglets : même page, seul le nom du champ de prix change
// Description des deux onglets :
const TYPES = {
  // garnitures : la valeur s'appelle prix
  garnitures: { titre: "Garnitures", champ: "prix", libelle: "Prix (DT)" },
  // tailles : la valeur s'appelle supplement
  tailles: { titre: "Tailles", champ: "supplement", libelle: "Supplément (DT)" }
};

// US28 : gestion des tailles et des garnitures par l'administrateur
// Composant de gestion des paramètres
function GestionParametres() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : onglet choisi (garnitures ou tailles)
  const [type, setType] = useState("garnitures");
  // État : les deux listes (null avant le chargement)
  const [listes, setListes] = useState(null);
  // État : élément du formulaire (null si fermé)
  const [formulaire, setFormulaire] = useState(null);
  // État : message de succès
  const [message, setMessage] = useState("");
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Nom du champ de prix et son libellé pour l'onglet actuel
  const { champ, libelle } = TYPES[type];

  // Charger les tailles et les garnitures au démarrage
  // Effet exécuté au chargement
  useEffect(() => {

    // Charge les deux listes
    async function charger() {
      // try : gestion des erreurs
      try {
        // Charge en même temps (Promise.all) :
        const [garnitures, tailles] = await Promise.all([
          // les garnitures
          fetch(`${API}/garnitures`).then((r) => r.json()),
          // les tailles
          fetch(`${API}/tailles`).then((r) => r.json())
        ]);

        // Enregistre les deux listes dans un objet
        setListes({ garnitures, tailles });

      // Erreur...
      } catch {
        // ... message
        setErreur("Impossible de charger les données.");
      }
    }

    // Lance le chargement
    charger();

  // Une seule fois
  }, []);

  // Lire le message d'erreur renvoyé par le serveur
  // Renvoie le message d'erreur du serveur ou un message par défaut
  async function lireErreur(response, parDefaut) {
    // try : le corps peut ne pas être du JSON
    try {
      // Lit le JSON
      const data = await response.json();
      // Message du serveur ou par défaut
      return data.message || parDefaut;
    // JSON illisible...
    } catch {
      // ... message par défaut
      return parDefaut;
    }
  }

  // Change d'onglet
  function changerOnglet(nouveau) {
    // Nouvel onglet
    setType(nouveau);
    // Ferme le formulaire
    setFormulaire(null);
    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");
  }

  // T50 et T51 : ajouter ou modifier
  // Appelée à l'envoi du formulaire
  async function enregistrer(e) {
    // Empêche le rechargement
    e.preventDefault();
    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // Vrai si l'élément existe déjà (modification)
    const modification = formulaire.id !== null;

    // try : gestion des erreurs
    try {
      // Appelle l'API :
      const response = await fetch(
        // en modification...
        modification
          // ... /api/admin/{type}/{id}
          ? `${API}/admin/${type}/${formulaire.id}`
          // ... sinon /api/admin/{type}
          : `${API}/admin/${type}`,
        {
          // PUT pour modifier, POST pour ajouter
          method: modification ? "PUT" : "POST",
          // Cookie de session
          credentials: "include",
          // Corps en JSON
          headers: { "Content-Type": "application/json" },
          // Corps :
          body: JSON.stringify({
            // nom
            nom: formulaire.nom,
            // prix ou supplement selon l'onglet ([champ] = clé dynamique)
            [champ]: Number(formulaire.valeur)
          })
        }
      );

      // 401...
      if (response.status === 401) {
        // ... retour à la connexion admin
        navigate("/login-admin", { replace: true });
        // Arrêt
        return;
      }

      // Erreur (400, 404, 409 nom déjà utilisé)...
      if (!response.ok) {
        // ... message du serveur...
        setErreur(await lireErreur(response, "Enregistrement impossible."));
        // ... arrêt
        return;
      }

      // Élément renvoyé par le serveur
      const element = await response.json();

      // Met à jour la liste de l'onglet actuel :
      setListes((anciennes) => ({
        // garde l'autre liste...
        ...anciennes,
        // ... et pour celle-ci :
        [type]: modification
          // en modification, on remplace l'élément...
          ? anciennes[type].map((x) => (x.id === element.id ? element : x))
          // ... sinon on l'ajoute à la fin
          : [...anciennes[type], element]
      }));

      // Ferme le formulaire
      setFormulaire(null);
      // Message de succès
      setMessage(modification ? "Modification enregistrée." : "Élément ajouté.");

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // Supprimer
  // Supprime un élément
  async function supprimer(element) {
    // Demande une confirmation ; si l'administrateur annule...
    if (!window.confirm(`Supprimer « ${element.nom} » ?`)) {
      // ... on arrête
      return;
    }

    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // try : gestion des erreurs
    try {
      // Appelle DELETE /api/admin/{type}/{id}...
      const response = await fetch(`${API}/admin/${type}/${element.id}`, {
        // ... en DELETE...
        method: "DELETE",
        // ... avec le cookie
        credentials: "include"
      });

      // 401...
      if (response.status === 401) {
        // ... retour à la connexion admin
        navigate("/login-admin", { replace: true });
        // Arrêt
        return;
      }

      // Erreur...
      if (!response.ok) {
        // ... message du serveur...
        setErreur(await lireErreur(response, "Suppression impossible."));
        // ... arrêt
        return;
      }

      // Retire l'élément de la liste :
      setListes((anciennes) => ({
        // garde l'autre liste...
        ...anciennes,
        // ... et filtre celle-ci
        [type]: anciennes[type].filter((x) => x.id !== element.id)
      }));

      // Message de succès
      setMessage("Élément supprimé.");

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // Listes pas encore chargées...
  if (!listes) {
    // ... on affiche...
    return (
      // ... l'erreur ou « Chargement... »
      <p className="gestion-loading">
        {erreur || "Chargement..."}
      </p>
    );
  }

  // Renvoie le JSX
  return (
    <div className="gestion-page">

      {/* Boîte principale */}
      <div className="gestion-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Titre */}
        <h2>Tailles et garnitures</h2>

        {/* Onglets */}
        {/* Boutons des deux onglets */}
        <div className="gestion-filtres" style={{ justifyContent: "center" }}>
          {/* Un bouton par onglet */}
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

        {/* Message de succès */}
        {message && <p className="gestion-message">{message}</p>}
        {/* Message d'erreur */}
        {erreur && <p className="gestion-erreur">{erreur}</p>}

        {/* Formulaire d'ajout et de modification */}
        {/* Formulaire ouvert : on l'affiche ; sinon le bouton d'ajout */}
        {formulaire ? (
          <form className="gestion-form" onSubmit={enregistrer}>

            {/* Titre selon le cas */}
            <h3>
              {formulaire.id === null ? "Ajouter" : "Modifier"} :{" "}
              {TYPES[type].titre}
            </h3>

            {/* Grille des champs */}
            <div className="gestion-form-grille">
              {/* Champ nom */}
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

              {/* Champ prix ou supplément (peut être négatif pour une taille) */}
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

            {/* Boutons du formulaire */}
            <div className="gestion-form-actions">
              {/* Enregistrer */}
              <button type="submit">Enregistrer</button>
              {/* Annuler */}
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
            {/* Bouton qui ouvre un formulaire vide */}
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
        {/* Tableau de l'onglet actuel */}
        <div className="gestion-tableau">
          <table>
            {/* En-tête */}
            <thead>
              <tr>
                {/* Colonne nom */}
                <th>Nom</th>
                {/* Colonne prix ou supplément */}
                <th>{libelle}</th>
                {/* Colonne actions */}
                <th>Actions</th>
              </tr>
            </thead>
            {/* Corps du tableau */}
            <tbody>
              {/* Une ligne par élément */}
              {listes[type].map((x) => (
                <tr key={x.id}>
                  {/* Nom */}
                  <td>{x.nom}</td>
                  {/* Valeur avec 3 décimales */}
                  <td>{Number(x[champ]).toFixed(3)} DT</td>
                  {/* Boutons d'action */}
                  <td className="gestion-actions">
                    {/* Modifier : ouvre le formulaire rempli */}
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
                    {/* Supprimer */}
                    <button className="danger" onClick={() => supprimer(x)}>
                      Supprimer
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        {/* Bouton de retour à l'espace administrateur */}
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

// Exporte le composant
export default GestionParametres;
