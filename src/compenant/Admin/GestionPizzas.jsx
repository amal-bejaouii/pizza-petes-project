// Fichier : Admin/GestionPizzas.jsx
// US27 : l'administrateur ajoute, modifie et supprime les pizzas du menu.
// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Même présentation que la gestion des utilisateurs
// Réutilise les styles de la gestion des comptes
import "./GestionUtilisateurs.css";

// Adresse de l'API d'administration des pizzas
const API = "http://localhost:8080/api/admin/pizzas";

// Formulaire vide pour une nouvelle pizza (id null = ajout)
const PIZZA_VIDE = { id: null, nom: "", description: "", prix: "" };

// US27 : gestion des pizzas par l'administrateur
// Composant de gestion des pizzas
function GestionPizzas() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : pizzas du menu (null avant la réponse)
  const [pizzas, setPizzas] = useState(null);
  // État : pizza du formulaire (null si le formulaire est fermé)
  const [formulaire, setFormulaire] = useState(null);
  // État : message de succès
  const [message, setMessage] = useState("");
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Effet exécuté au chargement
  useEffect(() => {

    // Charge le menu
    async function chargerPizzas() {
      // try : gestion des erreurs
      try {
        // Appelle GET /api/pizzas (route publique)
        const response = await fetch("http://localhost:8080/api/pizzas");

        // Réponse en erreur...
        if (!response.ok) {
          // ... on passe dans le catch
          throw new Error();
        }

        // Lit le JSON et enregistre les pizzas
        setPizzas(await response.json());

      // Erreur...
      } catch {
        // ... message
        setErreur("Impossible de charger les pizzas.");
      }
    }

    // Lance le chargement
    chargerPizzas();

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

  // T46 et T47 : ajouter ou modifier une pizza
  // Appelée à l'envoi du formulaire
  async function enregistrer(e) {
    // Empêche le rechargement
    e.preventDefault();
    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // Vrai si on modifie une pizza existante (elle a un id)
    const modification = formulaire.id !== null;

    // try : gestion des erreurs
    try {
      // Appelle l'API :
      const response = await fetch(
        // /api/admin/pizzas/{id} pour une modification, /api/admin/pizzas pour un ajout
        modification ? `${API}/${formulaire.id}` : API,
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
            // description
            description: formulaire.description,
            // prix converti en nombre
            prix: Number(formulaire.prix)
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

      // Erreur (400 nom ou prix invalide, 404)...
      if (!response.ok) {
        // ... message du serveur...
        setErreur(await lireErreur(response, "Enregistrement impossible."));
        // ... arrêt
        return;
      }

      // Pizza renvoyée par le serveur
      const pizza = await response.json();

      // Met à jour la liste :
      setPizzas((liste) =>
        // pour une modification...
        modification
          // ... on remplace la pizza...
          ? liste.map((p) => (p.id === pizza.id ? pizza : p))
          // ... pour un ajout, on l'ajoute à la fin
          : [...liste, pizza]
      );
      // Ferme le formulaire
      setFormulaire(null);
      // Message de succès selon le cas
      setMessage(modification ? "Pizza modifiée." : "Pizza ajoutée.");

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // T48 : supprimer une pizza
  // Supprime une pizza
  async function supprimer(pizza) {
    // Demande une confirmation ; si l'administrateur annule...
    if (!window.confirm(`Supprimer la pizza « ${pizza.nom} » ?`)) {
      // ... on arrête
      return;
    }

    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // try : gestion des erreurs
    try {
      // Appelle DELETE /api/admin/pizzas/{id}...
      const response = await fetch(`${API}/${pizza.id}`, {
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

      // Erreur (409 : la pizza figure dans des commandes)...
      if (!response.ok) {
        // ... message du serveur...
        setErreur(await lireErreur(response, "Suppression impossible."));
        // ... arrêt
        return;
      }

      // Retire la pizza de la liste
      setPizzas((liste) => liste.filter((p) => p.id !== pizza.id));

      // Si elle était dans le formulaire...
      if (formulaire?.id === pizza.id) {
        // ... on ferme le formulaire
        setFormulaire(null);
      }

      // Message de succès
      setMessage("Pizza supprimée.");

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // Change un champ du formulaire
  function changerChamp(champ, valeur) {
    // Copie de la pizza avec ce champ modifié
    setFormulaire((pizza) => ({ ...pizza, [champ]: valeur }));
  }

  // Liste pas encore chargée...
  if (!pizzas) {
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
        <h2>Gestion des pizzas</h2>

        {/* Nombre de pizzas au menu */}
        <p className="gestion-resume">{pizzas.length} pizza(s) au menu</p>

        {/* Message de succès */}
        {message && <p className="gestion-message">{message}</p>}
        {/* Message d'erreur */}
        {erreur && <p className="gestion-erreur">{erreur}</p>}

        {/* T46 et T47 : formulaire d'ajout et de modification */}
        {/* Formulaire ouvert : on l'affiche ; sinon le bouton d'ajout */}
        {formulaire ? (
          <form className="gestion-form" onSubmit={enregistrer}>

            {/* Titre selon le cas (ajout ou modification) */}
            <h3>
              {formulaire.id === null
                ? "Ajouter une pizza"
                : "Modifier la pizza"}
            </h3>

            {/* Grille des champs */}
            <div className="gestion-form-grille">
              {/* Champ nom (100 caractères max) */}
              <label>
                Nom
                <input
                  value={formulaire.nom}
                  maxLength={100}
                  onChange={(e) => changerChamp("nom", e.target.value)}
                  required
                />
              </label>

              {/* Champ prix (nombre positif, au millime près) */}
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

              {/* Champ description (500 caractères max) */}
              <label>
                Description
                <input
                  value={formulaire.description || ""}
                  maxLength={500}
                  onChange={(e) => changerChamp("description", e.target.value)}
                />
              </label>
            </div>

            {/* Boutons du formulaire */}
            <div className="gestion-form-actions">
              {/* Enregistrer */}
              <button type="submit">Enregistrer</button>
              {/* Annuler (ferme le formulaire) */}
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
                setFormulaire({ ...PIZZA_VIDE });
              }}
            >
              + Ajouter une pizza
            </button>
          </div>
        )}

        {/* Aucune pizza : message ; sinon le tableau */}
        {pizzas.length === 0 ? (
          <p className="gestion-vide">Aucune pizza au menu.</p>
        ) : (
          <div className="gestion-tableau">
            {/* Tableau du menu */}
            <table>
              {/* En-tête */}
              <thead>
                <tr>
                  {/* Colonne nom */}
                  <th>Nom</th>
                  {/* Colonne description */}
                  <th>Description</th>
                  {/* Colonne prix */}
                  <th>Prix</th>
                  {/* Colonne actions */}
                  <th>Actions</th>
                </tr>
              </thead>
              {/* Corps du tableau */}
              <tbody>
                {/* Une ligne par pizza */}
                {pizzas.map((p) => (
                  <tr key={p.id}>
                    {/* Nom */}
                    <td>{p.nom}</td>
                    {/* Description ou tiret */}
                    <td>{p.description || "-"}</td>
                    {/* Prix avec 3 décimales */}
                    <td>{Number(p.prix).toFixed(3)} DT</td>
                    {/* Boutons d'action */}
                    <td className="gestion-actions">
                      {/* Modifier : ouvre le formulaire avec une copie de la pizza */}
                      <button
                        onClick={() => {
                          setMessage("");
                          setErreur("");
                          setFormulaire({ ...p, prix: String(p.prix) });
                        }}
                      >
                        Modifier
                      </button>
                      {/* Supprimer */}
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
export default GestionPizzas;
