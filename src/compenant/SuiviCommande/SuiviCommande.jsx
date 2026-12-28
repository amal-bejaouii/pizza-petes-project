// Fichier : SuiviCommande/SuiviCommande.jsx
// US17 : suivi des commandes du client, actualisé toutes les 5 secondes, avec l'état du livreur (US23).
// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// En-tête
import Header from "../header/header";
// Pied de page
import Footer from "../footer/footer";
// Styles de la page
import "./SuiviCommande.css";

// Texte affiché pour chaque statut de la base (avec les accents)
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
  "Livree": "Livrée",
  // Recuperee
  "Recuperee": "Récupérée",
  // Annulee
  "Annulee": "Annulée"
};

// US23 (T39) : états de livraison envoyés par le livreur
// Phrase affichée au client pour chaque état du livreur
const ETATS_LIVRAISON = {
  // en route
  "EN_ROUTE": "Votre livreur est en route",
  // proche
  "PROCHE": "Votre livreur arrive bientôt",
  // arrivé
  "ARRIVE": "Votre livreur est arrivé à votre adresse",
  // retard
  "RETARD": "Votre livraison a un peu de retard",
  // client injoignable
  "CLIENT_INJOIGNABLE": "Votre livreur n'arrive pas à vous joindre"
};

// Délai entre deux actualisations du statut
// 5000 millisecondes = 5 secondes
const INTERVALLE_MS = 5000;

// Composant de suivi
function SuiviCommande() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : commandes reçues (null avant la première réponse)
  const [commandes, setCommandes] = useState(null);
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // US17 (T24) : charger puis actualiser automatiquement le statut
  // Effet exécuté à l'arrivée sur la page
  useEffect(() => {
    // Devient faux quand on quitte la page (pour arrêter les requêtes)
    let actif = true;
    // Identifiant du minuteur
    let minuteur;

    // Fonction qui charge le suivi
    async function chargerSuivi() {
      // try : gestion des erreurs
      try {
        // Appelle...
        const response = await fetch(
          // ... GET /api/commandes/suivi...
          "http://localhost:8080/api/commandes/suivi",
          // ... avec le cookie de session
          { credentials: "include" }
        );

        // Page quittée entre-temps : on arrête
        if (!actif) return;

        // 401 : pas connecté...
        if (response.status === 401) {
          // ... retour à la connexion
          navigate("/login", { replace: true });
          // Arrêt
          return;
        }

        // Autre erreur...
        if (!response.ok) {
          // ... on passe dans le catch
          throw new Error();
        }

        // Lit le JSON
        const data = await response.json();

        // Page quittée : on arrête
        if (!actif) return;

        // Enregistre les commandes
        setCommandes(data);
        // Efface l'erreur précédente
        setErreur("");

      // Erreur...
      } catch {
        // ... message (si la page est encore ouverte)
        if (actif) setErreur("Impossible d'actualiser le suivi.");
      }

      // La requête suivante part seulement après la réponse précédente
      // Relance la fonction dans 5 secondes
      if (actif) minuteur = setTimeout(chargerSuivi, INTERVALLE_MS);
    }

    // Premier chargement
    chargerSuivi();

    // Fonction de nettoyage, appelée quand on quitte la page :
    return () => {
      // on note que la page n'est plus active...
      actif = false;
      // ... et on annule le prochain appel
      clearTimeout(minuteur);
    };
  // Effet lié à navigate
  }, [navigate]);

  // Renvoie le JSX
  return (
    <div className="suivi-page">

      {/* En-tête */}
      <Header />

      {/* Contenu principal */}
      <main className="suivi-main">

        {/* Titre */}
        <h1>Suivi de mes commandes</h1>

        {/* Message d'erreur s'il y en a un */}
        {erreur && <p className="suivi-erreur">{erreur}</p>}

        {/* Message pendant le premier chargement */}
        {!commandes && !erreur && <p>Chargement...</p>}

        {/* Aucune commande */}
        {commandes?.length === 0 && <p>Vous n'avez aucune commande.</p>}

        {/* Une carte par commande */}
        {commandes?.map((commande) => {
          // Position du statut actuel dans la liste des étapes
          const etapeActuelle = commande.etapes.indexOf(commande.statut);

          // Renvoie la carte
          return (
            <article className="suivi-carte" key={commande.id}>

              {/* Numéro de la commande */}
              <h2>Commande n° {commande.id}</h2>

              {/* Date, total et mode */}
              <p>
                {new Date(commande.date).toLocaleString("fr-FR")}
                {" · "}
                {Number(commande.total).toFixed(3)} DT
                {" · "}
                {commande.modeReception === "RETRAIT"
                  ? "Retrait sur place"
                  : "Livraison"}
              </p>

              {/* Statut actuel en gras */}
              <p>
                Statut :{" "}
                <strong>{LIBELLES[commande.statut] || commande.statut}</strong>
              </p>

              {/* US23 (T39) : dernier état donné par le livreur */}
              {/* Phrase du livreur, seulement pour une livraison en cours avec un état */}
              {commande.modeReception === "LIVRAISON"
                && commande.etatLivraison
                && commande.statut !== "Livree" && (
                <p className="suivi-info-livreur">
                  🛵 {ETATS_LIVRAISON[commande.etatLivraison]}
                  {commande.dateEtatLivraison && (
                    <span>
                      {" "}(
                      {new Date(commande.dateEtatLivraison)
                        .toLocaleTimeString("fr-FR", {
                          hour: "2-digit",
                          minute: "2-digit"
                        })}
                      )
                    </span>
                  )}
                </p>
              )}

              {/* US24 (T42) : date de remise au client */}
              {/* Date de livraison pour une commande livrée */}
              {commande.statut === "Livree" && commande.dateLivraison && (
                <p className="suivi-date-livraison">
                  ✅ Livrée le{" "}
                  {new Date(commande.dateLivraison).toLocaleString("fr-FR", {
                    dateStyle: "short",
                    timeStyle: "short"
                  })}
                </p>
              )}

              {/* US29 (T54) : une commande annulée n'avance plus */}
              {/* Commande annulée : message ; sinon les étapes */}
              {commande.statut === "Annulee" ? (
                <p className="suivi-annulee">
                  Cette commande a été annulée par la pizzeria.
                </p>
              ) : (
              /* US17 (T23) : avancement de la commande */
              <ol className="suivi-etapes">
                {/* Une étape par élément de la liste (classe « faite » si elle est atteinte) */}
                {commande.etapes.map((etape, index) => (
                  <li
                    key={etape}
                    className={index <= etapeActuelle ? "faite" : ""}
                    aria-current={index === etapeActuelle ? "step" : undefined}
                  >
                    {/* Nom de l'étape */}
                    {LIBELLES[etape]}
                  </li>
                ))}
              </ol>
              )}

            </article>
          );
        })}

        {/* Bouton qui revient à la page précédente */}
        <button className="suivi-retour" onClick={() => navigate(-1)}>
          Retour
        </button>

      </main>

      {/* Pied de page */}
      <Footer />

    </div>
  );
}

// Exporte le composant
export default SuiviCommande;
