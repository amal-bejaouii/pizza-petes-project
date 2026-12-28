// Fichier : Admin/GestionCommandes.jsx
// US29 : liste, filtres, détail et statut des commandes ; US30 : affectation des livraisons aux livreurs.
// Hooks React ; useCallback garde la même fonction entre deux affichages
import { useCallback, useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Styles de la page
import "./GestionCommandes.css";

// Début des adresses de l'API d'administration
const API = "http://localhost:8080/api/admin";

// Texte affiché pour chaque statut
const LIBELLES_STATUT = {
  // Confirmee
  "Confirmee": "Confirmée",
  // En preparation
  "En preparation": "En préparation",
  // Prete
  "Prete": "Prête",
  // En livraison
  "En livraison": "En livraison",
  // Livree
  "Livree": "Livrée",
  // Recuperee
  "Recuperee": "Récupérée",
  // Annulee
  "Annulee": "Annulée"
};

// Statuts d'une commande terminée (elle ne change plus)
const TERMINES = ["Livree", "Recuperee", "Annulee"];

// T53 : filtres de la liste
// Boutons de filtre :
const FILTRES = [
  // toutes les commandes
  { valeur: "TOUTES", libelle: "Toutes" },
  // livraisons sans livreur
  { valeur: "A_AFFECTER", libelle: "À affecter" },
  // commandes pas terminées
  { valeur: "EN_COURS", libelle: "En cours" },
  // livrées ou récupérées
  { valeur: "TERMINEES", libelle: "Terminées" },
  // annulées
  { valeur: "ANNULEES", libelle: "Annulées" }
];

// Vrai si la commande attend un livreur :
function aAffecter(c) {
  // c'est une livraison...
  return c.modeReception === "LIVRAISON"
    // ... sans livreur...
    && !c.livreurId
    // ... et pas terminée
    && !TERMINES.includes(c.statut);
}

// Classe CSS du badge de statut
function classeStatut(statut) {
  // Exemple : « En livraison » donne « statut statut-en-livraison »
  return "statut statut-" + statut.replace(/\s+/g, "-").toLowerCase();
}

// US29 : gestion des commandes ; US30 : affectation aux livreurs
// Composant de gestion des commandes
function GestionCommandes() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : commandes (null avant le chargement)
  const [commandes, setCommandes] = useState(null);
  // État : livreurs et leur charge
  const [livreurs, setLivreurs] = useState([]);
  // État : filtre de statut choisi
  const [filtre, setFiltre] = useState("TOUTES");
  // État : filtre de mode (tous, livraison, retrait)
  const [mode, setMode] = useState("TOUS");
  // État : texte de recherche
  const [recherche, setRecherche] = useState("");
  // État : commande ouverte dans le détail (null si aucune)
  const [detail, setDetail] = useState(null);
  // État : statut choisi dans la liste déroulante
  const [nouveauStatut, setNouveauStatut] = useState("");
  // État : livreur choisi dans la liste déroulante
  const [livreurChoisi, setLivreurChoisi] = useState("");
  // État : message de succès
  const [message, setMessage] = useState("");
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Fonction commune pour appeler l'API (cookie inclus)
  const appeler = useCallback(async (url, options = {}) => {
    // Lance la requête avec les options reçues
    const response = await fetch(url, { credentials: "include", ...options });

    // 401 : pas connecté comme administrateur...
    if (response.status === 401) {
      // ... retour à la connexion admin
      navigate("/login-admin", { replace: true });
      // ... rien à renvoyer
      return null;
    }

    // Lit le JSON (null s'il est illisible)
    const data = await response.json().catch(() => null);

    // Erreur (400, 404, 409)...
    if (!response.ok) {
      // ... on lève une erreur avec le message du serveur
      throw new Error(data?.message || "Opération impossible.");
    }

    // Renvoie les données
    return data;
  // Recréée seulement si navigate change
  }, [navigate]);

  // Charge les commandes et les livreurs
  const charger = useCallback(async () => {
    // try : gestion des erreurs
    try {
      // Charge en même temps :
      const [listeCommandes, listeLivreurs] = await Promise.all([
        // les commandes
        appeler(`${API}/commandes`),
        // les livreurs
        appeler(`${API}/livreurs`)
      ]);

      // Si on a reçu les commandes...
      if (listeCommandes) {
        // ... on les enregistre
        setCommandes(listeCommandes);
      }
      // Si on a reçu les livreurs...
      if (listeLivreurs) {
        // ... on les enregistre
        setLivreurs(listeLivreurs);
      }
    // Erreur...
    } catch (e) {
      // ... message
      setErreur(e.message);
    }
  // Recréée seulement si appeler change
  }, [appeler]);

  // Effet exécuté au chargement
  useEffect(() => {
    // Fonction de démarrage
    async function chargerAuDemarrage() {
      // Charge les données
      await charger();
    }

    // Lance le chargement
    chargerAuDemarrage();
  // Effet lié à charger
  }, [charger]);

  // T53 : consulter le détail d'une commande
  // Ouvre le détail d'une commande
  async function ouvrirDetail(id) {
    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // try : gestion des erreurs
    try {
      // Appelle GET /api/admin/commandes/{id}
      const commande = await appeler(`${API}/commandes/${id}`);
      // Si la commande est reçue...
      if (commande) {
        // ... on l'affiche
        setDetail(commande);
        // ... la liste des statuts part du statut actuel
        setNouveauStatut(commande.statut);
        // ... et celle des livreurs du livreur actuel
        setLivreurChoisi(commande.livreurId ? String(commande.livreurId) : "");
      }
    // Erreur...
    } catch (e) {
      // ... message
      setErreur(e.message);
    }
  }

  // T54 : modifier le statut ou annuler
  // Change le statut (ou annule)
  async function changerStatut(statut) {
    // Pour une annulation...
    if (statut === "Annulee"
      // ... on demande une confirmation ; si l'administrateur refuse...
      && !window.confirm(`Annuler la commande n° ${detail.id} ?`)) {
      // ... on arrête
      return;
    }

    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // try : gestion des erreurs
    try {
      // Appelle PUT /api/admin/commandes/{id}/statut...
      const data = await appeler(`${API}/commandes/${detail.id}/statut`, {
        // ... en PUT...
        method: "PUT",
        // ... corps JSON...
        headers: { "Content-Type": "application/json" },
        // ... avec le nouveau statut
        body: JSON.stringify({ statut })
      });

      // Si c'est réussi...
      if (data) {
        // ... message du serveur
        setMessage(data.message);
        // ... recharge la liste
        await charger();
        // ... recharge le détail
        await ouvrirDetail(detail.id);
        // ... remet le message (effacé par ouvrirDetail)
        setMessage(data.message);
      }
    // Erreur (409 commande terminée, 400 statut invalide)...
    } catch (e) {
      // ... message
      setErreur(e.message);
    }
  }

  // US30 (T56, T57) : affecter la commande à un livreur
  // Affecte (ou retire) le livreur de la commande
  async function affecter() {
    // Efface le message de succès
    setMessage("");
    // Efface le message d'erreur
    setErreur("");

    // try : gestion des erreurs
    try {
      // Appelle PUT /api/admin/commandes/{id}/livreur...
      const data = await appeler(`${API}/commandes/${detail.id}/livreur`, {
        // ... en PUT...
        method: "PUT",
        // ... corps JSON...
        headers: { "Content-Type": "application/json" },
        // ... contenant :
        body: JSON.stringify({
          // l'id du livreur choisi, ou null pour retirer l'affectation
          livreurId: livreurChoisi ? Number(livreurChoisi) : null
        })
      });

      // Si c'est réussi...
      if (data) {
        // ... recharge la liste
        await charger();
        // ... recharge le détail
        await ouvrirDetail(detail.id);
        // ... message du serveur
        setMessage(data.message);
      }
    // Erreur...
    } catch (e) {
      // ... message
      setErreur(e.message);
    }
  }

  // Liste pas encore chargée...
  if (!commandes) {
    // ... on affiche...
    return (
      // ... l'erreur ou « Chargement... »
      <p className="cmd-loading">{erreur || "Chargement..."}</p>
    );
  }

  // Texte de recherche en minuscules
  const texte = recherche.trim().toLowerCase();

  // Commandes à afficher selon les filtres :
  const commandesAffichees = commandes.filter((c) => {
    // filtre « À affecter »
    if (filtre === "A_AFFECTER" && !aAffecter(c)) return false;
    // filtre « En cours »
    if (filtre === "EN_COURS" && TERMINES.includes(c.statut)) return false;
    // filtre « Terminées »...
    if (filtre === "TERMINEES"
      // ... (livrées ou récupérées)
      && !["Livree", "Recuperee"].includes(c.statut)) return false;
    // filtre « Annulées »
    if (filtre === "ANNULEES" && c.statut !== "Annulee") return false;
    // filtre par mode de réception
    if (mode !== "TOUS" && c.modeReception !== mode) return false;

    // Sans recherche : on garde la commande
    if (!texte) return true;

    // Sinon on cherche dans le numéro, le client, son téléphone et le livreur
    return [String(c.id), c.client, c.clientTelephone, c.livreur]
      // some : vrai si un champ contient le texte
      .some((v) => (v || "").toLowerCase().includes(texte));
  });

  // Nombre de livraisons sans livreur
  const nombreAAffecter = commandes.filter(aAffecter).length;
  // Vrai si la commande ouverte est terminée
  const termine = detail && TERMINES.includes(detail.statut);

  // Renvoie le JSX
  return (
    <div className="cmd-page">

      {/* Boîte principale */}
      <div className="cmd-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Titre */}
        <h2>Gestion des commandes</h2>

        {/* Nombre de commandes et nombre à affecter */}
        <p className="cmd-resume">
          {commandes.length} commande(s) · {nombreAAffecter} à affecter
        </p>

        {/* Message de succès */}
        {message && <p className="cmd-message">{message}</p>}
        {/* Message d'erreur */}
        {erreur && <p className="cmd-erreur">{erreur}</p>}

        {/* T53 : détail d'une commande */}
        {/* Panneau de détail, seulement si une commande est ouverte */}
        {detail && (
          <div className="cmd-detail">

            {/* En-tête du panneau */}
            <div className="cmd-detail-entete">
              {/* Numéro */}
              <h3>Commande n° {detail.id}</h3>
              {/* Bouton de fermeture */}
              <button
                className="cmd-fermer"
                onClick={() => setDetail(null)}
              >
                ✕
              </button>
            </div>

            {/* Informations principales */}
            <div className="cmd-detail-grille">
              {/* Client et téléphone */}
              <p>
                <strong>Client :</strong> {detail.client}
                {detail.clientTelephone && ` (${detail.clientTelephone})`}
              </p>
              {/* Date */}
              <p>
                <strong>Date :</strong>{" "}
                {new Date(detail.date).toLocaleString("fr-FR")}
              </p>
              {/* Mode et adresse */}
              <p>
                <strong>Mode :</strong>{" "}
                {detail.modeReception === "RETRAIT"
                  ? "Retrait sur place"
                  : `Livraison — ${detail.adresseLivraison || "adresse non renseignée"}`}
              </p>
              {/* Statut */}
              <p>
                <strong>Statut :</strong>{" "}
                <span className={classeStatut(detail.statut)}>
                  {LIBELLES_STATUT[detail.statut] || detail.statut}
                </span>
              </p>
            </div>

            {/* Tableau des pizzas */}
            <table className="cmd-articles">
              {/* En-tête */}
              <thead>
                <tr>
                  {/* Colonne pizza */}
                  <th>Pizza</th>
                  {/* Colonne personnalisation */}
                  <th>Personnalisation</th>
                  {/* Colonne quantité */}
                  <th>Qté</th>
                  {/* Colonne prix */}
                  <th>Prix</th>
                </tr>
              </thead>
              {/* Corps du tableau */}
              <tbody>
                {/* Une ligne par pizza */}
                {detail.articles.map((a, i) => (
                  <tr key={i}>
                    {/* Nom */}
                    <td>{a.pizzaNom}</td>
                    {/* Taille, pâte et garnitures */}
                    <td>
                      {a.taille}, pâte {a.pate}
                      {a.garnitures && <> · {a.garnitures}</>}
                    </td>
                    {/* Quantité */}
                    <td>{a.quantite}</td>
                    {/* Prix x quantité */}
                    <td>
                      {(Number(a.prixUnitaire) * a.quantite).toFixed(3)} DT
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>

            {/* Total */}
            <p className="cmd-total">
              Total : {Number(detail.total).toFixed(3)} DT
            </p>

            {/* Terminée : message ; sinon les outils de gestion */}
            {termine ? (
              <p className="cmd-note">
                Cette commande est terminée : elle ne peut plus être modifiée.
              </p>
            ) : (
              <div className="cmd-gestion">

                {/* T54 : modifier le statut ou annuler */}
                {/* Bloc du statut */}
                <div className="cmd-bloc">
                  {/* Titre */}
                  <h4>Statut</h4>
                  {/* Ligne : liste + bouton */}
                  <div className="cmd-ligne">
                    {/* Liste des étapes du mode de la commande */}
                    <select
                      value={nouveauStatut}
                      onChange={(e) => setNouveauStatut(e.target.value)}
                    >
                      {/* Une option par étape */}
                      {detail.etapes.map((s) => (
                        <option key={s} value={s}>
                          {LIBELLES_STATUT[s] || s}
                        </option>
                      ))}
                    </select>
                    {/* Bouton de mise à jour (désactivé si rien n'a changé) */}
                    <button
                      onClick={() => changerStatut(nouveauStatut)}
                      disabled={nouveauStatut === detail.statut}
                    >
                      Mettre à jour
                    </button>
                  </div>
                  {/* Bouton d'annulation */}
                  <button
                    className="cmd-annuler"
                    onClick={() => changerStatut("Annulee")}
                  >
                    Annuler la commande
                  </button>
                </div>

                {/* US30 : affectation à un livreur */}
                {/* Bloc du livreur, seulement pour une livraison */}
                {detail.modeReception === "LIVRAISON" && (
                  <div className="cmd-bloc">
                    {/* Titre */}
                    <h4>Livreur</h4>
                    {/* Ligne : liste + bouton */}
                    <div className="cmd-ligne">
                      {/* Liste déroulante des livreurs */}
                      <select
                        value={livreurChoisi}
                        onChange={(e) => setLivreurChoisi(e.target.value)}
                      >
                        {/* Option vide : aucun livreur */}
                        <option value="">— Aucun livreur —</option>
                        {/* Une option par livreur avec ses livraisons en cours */}
                        {livreurs.map((l) => (
                          <option key={l.id} value={l.id}>
                            {l.prenom} {l.nom} ({l.livraisons_en_cours} en cours)
                          </option>
                        ))}
                      </select>
                      {/* Bouton d'affectation (désactivé si rien n'a changé) */}
                      <button
                        onClick={affecter}
                        disabled={
                          livreurChoisi === (detail.livreurId
                            ? String(detail.livreurId)
                            : "")
                        }
                      >
                        Affecter
                      </button>
                    </div>
                    {/* Message s'il n'existe aucun livreur */}
                    {livreurs.length === 0 && (
                      <p className="cmd-note">
                        Aucun compte livreur : créez-en un dans la gestion
                        des utilisateurs.
                      </p>
                    )}
                  </div>
                )}

              </div>
            )}
          </div>
        )}

        {/* Barre d'outils */}
        <div className="cmd-outils">
          {/* Boutons de filtre */}
          <div className="cmd-filtres">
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

          {/* Filtres de droite */}
          <div className="cmd-filtres-droite">
            {/* Liste du mode de réception */}
            <select value={mode} onChange={(e) => setMode(e.target.value)}>
              {/* Tous les modes */}
              <option value="TOUS">Livraison et retrait</option>
              {/* Livraison */}
              <option value="LIVRAISON">Livraison</option>
              {/* Retrait */}
              <option value="RETRAIT">Retrait</option>
            </select>

            {/* Champ de recherche */}
            <input
              placeholder="N°, client, téléphone, livreur..."
              value={recherche}
              onChange={(e) => setRecherche(e.target.value)}
            />
          </div>
        </div>

        {/* T52 et T55 : liste des commandes */}
        {/* Aucune commande : message ; sinon le tableau */}
        {commandesAffichees.length === 0 ? (
          <p className="cmd-vide">Aucune commande.</p>
        ) : (
          <div className="cmd-tableau">
            {/* Tableau des commandes */}
            <table>
              {/* En-tête */}
              <thead>
                <tr>
                  {/* Numéro */}
                  <th>N°</th>
                  {/* Date */}
                  <th>Date</th>
                  {/* Client */}
                  <th>Client</th>
                  {/* Mode */}
                  <th>Mode</th>
                  {/* Total */}
                  <th>Total</th>
                  {/* Statut */}
                  <th>Statut</th>
                  {/* Livreur */}
                  <th>Livreur</th>
                  {/* Colonne du bouton */}
                  <th></th>
                </tr>
              </thead>
              {/* Corps du tableau */}
              <tbody>
                {/* Une ligne par commande (surlignée si elle est ouverte) */}
                {commandesAffichees.map((c) => (
                  <tr
                    key={c.id}
                    className={detail?.id === c.id ? "selection" : ""}
                  >
                    {/* Numéro */}
                    <td>{c.id}</td>
                    {/* Date courte */}
                    <td>
                      {new Date(c.date).toLocaleString("fr-FR", {
                        dateStyle: "short",
                        timeStyle: "short"
                      })}
                    </td>
                    {/* Client */}
                    <td>{c.client}</td>
                    {/* Mode */}
                    <td>
                      {c.modeReception === "RETRAIT" ? "Retrait" : "Livraison"}
                    </td>
                    {/* Total */}
                    <td>{Number(c.total).toFixed(3)} DT</td>
                    {/* Badge du statut */}
                    <td>
                      <span className={classeStatut(c.statut)}>
                        {LIBELLES_STATUT[c.statut] || c.statut}
                      </span>
                    </td>
                    {/* Livreur : tiret pour un retrait, nom, ou « À affecter » */}
                    <td>
                      {c.modeReception === "RETRAIT"
                        ? "—"
                        : c.livreur || (
                          aAffecter(c)
                            ? <span className="a-affecter">À affecter</span>
                            : "—"
                        )}
                    </td>
                    {/* Bouton d'ouverture du détail */}
                    <td>
                      <button
                        className="cmd-voir"
                        onClick={() => ouvrirDetail(c.id)}
                      >
                        Gérer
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
          className="cmd-retour"
          onClick={() => navigate("/espace-admin")}
        >
          Retour à l'espace administrateur
        </button>

      </div>

    </div>
  );
}

// Exporte le composant
export default GestionCommandes;
