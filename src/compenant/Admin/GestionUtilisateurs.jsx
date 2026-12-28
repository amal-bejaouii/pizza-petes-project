// Fichier : Admin/GestionUtilisateurs.jsx
// US26 : l'administrateur consulte, filtre, modifie et supprime les comptes clients et livreurs.
// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Styles de la page
import "./GestionUtilisateurs.css";

// Adresse de l'API des comptes
const API = "http://localhost:8080/api/admin/utilisateurs";

// Boutons de filtre par rôle :
const FILTRES = [
  // tous les comptes
  { valeur: "TOUS", libelle: "Tous" },
  // seulement les clients
  { valeur: "CLIENT", libelle: "Clients" },
  // seulement les livreurs
  { valeur: "LIVREUR", libelle: "Livreurs" }
];

// Texte affiché pour chaque rôle
const LIBELLES_ROLE = {
  // CLIENT
  CLIENT: "Client",
  // LIVREUR
  LIVREUR: "Livreur"
};

// US26 : gestion des comptes clients et livreurs
// Composant de gestion des comptes
function GestionUtilisateurs() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : comptes reçus (null avant la réponse)
  const [utilisateurs, setUtilisateurs] = useState(null);
  // État : filtre choisi
  const [filtre, setFiltre] = useState("TOUS");
  // État : texte de recherche
  const [recherche, setRecherche] = useState("");
  // État : compte en cours de modification (null si aucun)
  const [enEdition, setEnEdition] = useState(null);
  // État : message de succès
  const [message, setMessage] = useState("");
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Effet exécuté au chargement
  useEffect(() => {

    // T43 : charger la liste des comptes
    // Charge les comptes
    async function chargerUtilisateurs() {
      // try : gestion des erreurs
      try {
        // Appelle GET /api/admin/utilisateurs avec le cookie
        const response = await fetch(API, { credentials: "include" });

        // 401 : pas connecté comme administrateur...
        if (response.status === 401) {
          // ... retour à la connexion admin
          navigate("/login-admin", { replace: true });
          // Arrêt
          return;
        }

        // Autre erreur...
        if (!response.ok) {
          // ... on passe dans le catch
          throw new Error();
        }

        // Lit le JSON et enregistre les comptes
        setUtilisateurs(await response.json());

      // Erreur...
      } catch {
        // ... message
        setErreur("Impossible de charger les comptes.");
      }
    }

    // Lance le chargement
    chargerUtilisateurs();

  // Effet lié à navigate
  }, [navigate]);

  // Lire le message d'erreur renvoyé par le serveur
  // Renvoie le message d'erreur du serveur, ou un message par défaut
  async function lireErreur(response, parDefaut) {
    // try : le corps peut ne pas être du JSON
    try {
      // Lit le JSON
      const data = await response.json();
      // Message du serveur ou message par défaut
      return data.message || parDefaut;
    // JSON illisible...
    } catch {
      // ... message par défaut
      return parDefaut;
    }
  }

  // T44 : enregistrer les modifications d'un compte
  // Appelée à l'envoi du formulaire de modification
  async function enregistrer(e) {
    // Empêche le rechargement
    e.preventDefault();
    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // try : gestion des erreurs
    try {
      // Appelle PUT /api/admin/utilisateurs/{id}...
      const response = await fetch(`${API}/${enEdition.id}`, {
        // ... en PUT...
        method: "PUT",
        // ... avec le cookie...
        credentials: "include",
        // ... corps JSON...
        headers: { "Content-Type": "application/json" },
        // ... contenant le compte modifié
        body: JSON.stringify(enEdition)
      });

      // 401...
      if (response.status === 401) {
        // ... retour à la connexion admin
        navigate("/login-admin", { replace: true });
        // Arrêt
        return;
      }

      // Erreur (400, 404, 409)...
      if (!response.ok) {
        // ... message du serveur...
        setErreur(await lireErreur(response, "Modification impossible."));
        // ... arrêt
        return;
      }

      // Compte renvoyé par le serveur
      const compte = await response.json();

      // Remplace ce compte dans la liste...
      setUtilisateurs((liste) =>
        // ... (les autres ne changent pas)
        liste.map((u) => (u.id === compte.id ? compte : u))
      );
      // Ferme le formulaire
      setEnEdition(null);
      // Message de succès
      setMessage("Compte modifié.");

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // T45 : supprimer un compte
  // Supprime un compte
  async function supprimer(utilisateur) {
    // Demande une confirmation...
    const confirme = window.confirm(
      // ... avec le nom du compte
      `Supprimer le compte de ${utilisateur.prenom} ${utilisateur.nom} ?`
    );

    // Si l'administrateur annule...
    if (!confirme) {
      // ... on arrête
      return;
    }

    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // try : gestion des erreurs
    try {
      // Appelle DELETE /api/admin/utilisateurs/{id}...
      const response = await fetch(`${API}/${utilisateur.id}`, {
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

      // Erreur (409 : client avec commandes, livreur avec livraisons)...
      if (!response.ok) {
        // ... message du serveur...
        setErreur(await lireErreur(response, "Suppression impossible."));
        // ... arrêt
        return;
      }

      // Retire le compte de la liste...
      setUtilisateurs((liste) =>
        // ... affichée
        liste.filter((u) => u.id !== utilisateur.id)
      );

      // Si ce compte était en cours de modification...
      if (enEdition?.id === utilisateur.id) {
        // ... on ferme le formulaire
        setEnEdition(null);
      }

      // Message de succès
      setMessage("Compte supprimé.");

    // Serveur injoignable...
    } catch {
      // ... message
      setErreur("Impossible de contacter le serveur.");
    }
  }

  // Change un champ du compte en cours de modification
  function changerChamp(champ, valeur) {
    // Copie du compte avec ce champ modifié
    setEnEdition((compte) => ({ ...compte, [champ]: valeur }));
  }

  // Liste pas encore chargée...
  if (!utilisateurs) {
    // ... on affiche...
    return (
      // ... l'erreur ou « Chargement... »
      <p className="gestion-loading">
        {erreur || "Chargement..."}
      </p>
    );
  }

  // Texte de recherche en minuscules sans espaces autour
  const texte = recherche.trim().toLowerCase();

  // Comptes à afficher :
  const utilisateursAffiches = utilisateurs.filter((u) => {
    // si un rôle est filtré et ne correspond pas...
    if (filtre !== "TOUS" && u.role !== filtre) {
      // ... on cache le compte
      return false;
    }

    // Sans recherche...
    if (!texte) {
      // ... on garde le compte
      return true;
    }

    // Sinon on cherche le texte dans le nom, le prénom, le username et le téléphone
    return [u.nom, u.prenom, u.username, u.telephone]
      // some : vrai si au moins un champ contient le texte
      .some((v) => (v || "").toLowerCase().includes(texte));
  });

  // Nombre de clients...
  const nombreClients =
    // ... compté avec length
    utilisateurs.filter((u) => u.role === "CLIENT").length;
  // Nombre de livreurs...
  const nombreLivreurs =
    // ... compté avec length
    utilisateurs.filter((u) => u.role === "LIVREUR").length;

  // Renvoie le JSX
  return (
    <div className="gestion-page">

      {/* Boîte principale */}
      <div className="gestion-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Titre */}
        <h2>Gestion des utilisateurs</h2>

        {/* Nombre de clients et de livreurs */}
        <p className="gestion-resume">
          {nombreClients} client(s) · {nombreLivreurs} livreur(s)
        </p>

        {/* Message de succès */}
        {message && <p className="gestion-message">{message}</p>}
        {/* Message d'erreur */}
        {erreur && <p className="gestion-erreur">{erreur}</p>}

        {/* T44 : formulaire de modification */}
        {/* Formulaire de modification, seulement si un compte est en cours de modification */}
        {enEdition && (
          <form className="gestion-form" onSubmit={enregistrer}>

            {/* Titre du formulaire */}
            <h3>Modifier le compte</h3>

            {/* Grille des champs */}
            <div className="gestion-form-grille">
              {/* Champ nom */}
              <label>
                Nom
                <input
                  value={enEdition.nom || ""}
                  onChange={(e) => changerChamp("nom", e.target.value)}
                  required
                />
              </label>

              {/* Champ prénom */}
              <label>
                Prénom
                <input
                  value={enEdition.prenom || ""}
                  onChange={(e) => changerChamp("prenom", e.target.value)}
                  required
                />
              </label>

              {/* Champ nom d'utilisateur */}
              <label>
                Nom d'utilisateur
                <input
                  value={enEdition.username || ""}
                  onChange={(e) => changerChamp("username", e.target.value)}
                  required
                />
              </label>

              {/* Champ téléphone */}
              <label>
                Téléphone
                <input
                  value={enEdition.telephone || ""}
                  onChange={(e) => changerChamp("telephone", e.target.value)}
                  required
                />
              </label>

              {/* Choix du rôle */}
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

            {/* Boutons du formulaire */}
            <div className="gestion-form-actions">
              {/* Bouton d'enregistrement */}
              <button type="submit">Enregistrer</button>
              {/* Bouton d'annulation (ferme le formulaire) */}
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

        {/* Barre d'outils */}
        <div className="gestion-outils">
          {/* Boutons de filtre */}
          <div className="gestion-filtres">
            {/* Un bouton par filtre */}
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

          {/* Champ de recherche */}
          <input
            className="gestion-recherche"
            placeholder="Rechercher (nom, téléphone...)"
            value={recherche}
            onChange={(e) => setRecherche(e.target.value)}
          />
        </div>

        {/* T43 : liste des comptes */}
        {/* Aucun compte : message ; sinon le tableau */}
        {utilisateursAffiches.length === 0 ? (
          <p className="gestion-vide">Aucun compte trouvé.</p>
        ) : (
          <div className="gestion-tableau">
            {/* Tableau des comptes */}
            <table>
              {/* En-tête */}
              <thead>
                <tr>
                  {/* Colonne nom */}
                  <th>Nom</th>
                  {/* Colonne username */}
                  <th>Utilisateur</th>
                  {/* Colonne téléphone */}
                  <th>Téléphone</th>
                  {/* Colonne rôle */}
                  <th>Rôle</th>
                  {/* Colonne actions */}
                  <th>Actions</th>
                </tr>
              </thead>
              {/* Corps du tableau */}
              <tbody>
                {/* Une ligne par compte */}
                {utilisateursAffiches.map((u) => (
                  <tr key={u.id}>
                    {/* Nom complet */}
                    <td>{u.prenom} {u.nom}</td>
                    {/* Username */}
                    <td>{u.username}</td>
                    {/* Téléphone ou tiret */}
                    <td>{u.telephone || "-"}</td>
                    {/* Badge du rôle */}
                    <td>
                      <span className={`role role-${u.role.toLowerCase()}`}>
                        {LIBELLES_ROLE[u.role]}
                      </span>
                    </td>
                    {/* Boutons d'action */}
                    <td className="gestion-actions">
                      {/* Bouton Modifier : ouvre le formulaire avec une copie du compte */}
                      <button
                        onClick={() => {
                          setMessage("");
                          setErreur("");
                          setEnEdition({ ...u });
                        }}
                      >
                        Modifier
                      </button>
                      {/* Bouton Supprimer */}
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
export default GestionUtilisateurs;
