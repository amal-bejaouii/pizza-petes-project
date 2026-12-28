// Fichier : livreur/MissionsLivreur.jsx
// US20 : liste des commandes attribuées au livreur, avec un filtre par statut.
// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Styles de la page
import "./MissionsLivreur.css";

// Texte affiché pour chaque statut
const LIBELLES = {
  // Confirmee
  "Confirmee": "Confirmée",
  // En preparation
  "En preparation": "En préparation",
  // Prete
  "Prete": "Prête",
  // En livraison
  "En livraison": "En livraison",
  // Livree
  "Livree": "Livrée"
};

// Boutons de filtre :
const FILTRES = [
  // commandes pas encore livrées
  { valeur: "A_LIVRER", libelle: "À livrer" },
  // commandes livrées
  { valeur: "LIVREES", libelle: "Livrées" },
  // toutes les commandes
  { valeur: "TOUTES", libelle: "Toutes" }
];

// US20 (T28) : page des missions du livreur
// Composant des missions
function MissionsLivreur() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : commandes reçues (null avant la réponse)
  const [commandes, setCommandes] = useState(null);
  // État : filtre choisi (À livrer par défaut)
  const [filtre, setFiltre] = useState("A_LIVRER");
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Effet exécuté au chargement
  useEffect(() => {

    // Charge les missions
    async function chargerMissions() {
      // try : gestion des erreurs
      try {
        // Appelle...
        const response = await fetch(
          // ... GET /api/livreur/commandes...
          "http://localhost:8080/api/livreur/commandes",
          // ... avec le cookie de session
          { credentials: "include" }
        );

        // 401 : pas connecté comme livreur...
        if (response.status === 401) {
          // ... retour à la connexion livreur
          navigate("/login-livreur", { replace: true });
          // Arrêt
          return;
        }

        // Autre erreur...
        if (!response.ok) {
          // ... on passe dans le catch
          throw new Error();
        }

        // Lit le JSON et enregistre les commandes
        setCommandes(await response.json());

      // Erreur...
      } catch {
        // ... message
        setErreur("Impossible de charger vos missions.");
      }
    }

    // Lance le chargement
    chargerMissions();

  // Effet lié à navigate
  }, [navigate]);

  // En cas d'erreur...
  if (erreur) {
    // ... on affiche le message
    return <p className="missions-error">{erreur}</p>;
  }

  // Pendant le chargement...
  if (!commandes) {
    // ... on affiche « Chargement... »
    return <p className="missions-loading">Chargement...</p>;
  }

  // US20 (T30) : filtrer la liste selon le statut
  // Commandes à afficher selon le filtre :
  const commandesAffichees = commandes.filter((commande) => {
    // À livrer : celles qui ne sont pas livrées
    if (filtre === "A_LIVRER") return commande.statut !== "Livree";
    // Livrées : celles qui sont livrées
    if (filtre === "LIVREES") return commande.statut === "Livree";
    // Toutes : on garde tout
    return true;
  });

  // Nombre de commandes à livrer...
  const nombreALivrer = commandes.filter(
    // ... (pas encore livrées)...
    (commande) => commande.statut !== "Livree"
  // ... compté avec length
  ).length;

  // Renvoie le JSX
  return (
    <div className="missions-page">

      {/* Boîte principale */}
      <div className="missions-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Titre */}
        <h2>Mes missions de livraison</h2>

        {/* Résumé : nombre de livraisons à faire */}
        <p className="missions-resume">
          {nombreALivrer === 0
            ? "Aucune livraison en attente."
            : `${nombreALivrer} livraison(s) à effectuer.`}
        </p>

        {/* Boutons de filtre */}
        <div className="missions-filtres">
          {/* Un bouton par filtre (classe actif sur le filtre choisi) */}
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

        {/* Liste vide : message ; sinon la liste des missions */}
        {commandesAffichees.length === 0 ? (
          <p className="missions-vide">
            Aucune commande dans cette liste.
          </p>
        ) : (
          <ul className="missions-liste">
            {/* Une carte par commande */}
            {commandesAffichees.map((commande) => (
              <li key={commande.id} className="mission-carte">

                {/* En-tête de la carte */}
                <div className="mission-entete">
                  {/* Numéro de la commande */}
                  <strong>Commande n° {commande.id}</strong>

                  {/* Badge du statut (la classe CSS dépend du statut) */}
                  <span
                    className={
                      "mission-statut statut-" +
                      commande.statut.replace(/\s+/g, "-").toLowerCase()
                    }
                  >
                    {LIBELLES[commande.statut] || commande.statut}
                  </span>
                </div>

                {/* Date de la commande */}
                <p>
                  Date :{" "}
                  {commande.date
                    ? new Date(commande.date).toLocaleString("fr-FR")
                    : "-"}
                </p>

                {/* Nombre de pizzas */}
                <p>Pizzas : {commande.nombrePizzas}</p>

                {/* Date de livraison si elle existe */}
                {commande.dateLivraison && (
                  <p>
                    Livrée le :{" "}
                    {new Date(commande.dateLivraison).toLocaleString("fr-FR")}
                  </p>
                )}

                {/* Montant */}
                <p>
                  Montant : {Number(commande.total).toFixed(3)} DT
                </p>

                {/* Bouton vers le détail de la mission */}
                <button
                  className="mission-detail"
                  onClick={() =>
                    navigate(`/missions-livreur/${commande.id}`)
                  }
                >
                  Voir le client et l'adresse
                </button>

              </li>
            ))}
          </ul>
        )}

        {/* Bouton de retour à l'espace livreur */}
        <button
          className="missions-retour"
          onClick={() => navigate("/espace-livreur")}
        >
          Retour à mon espace
        </button>

      </div>

    </div>
  );
}

// Exporte le composant
export default MissionsLivreur;
