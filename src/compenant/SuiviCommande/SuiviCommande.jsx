import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import Header from "../header/header";
import Footer from "../footer/footer";
import "./SuiviCommande.css";

const LIBELLES = {
  "Confirmee": "Confirmée",
  "En preparation": "En préparation",
  "Prete": "Prête",
  "En livraison": "En livraison",
  "Livree": "Livrée",
  "Recuperee": "Récupérée",
  "Annulee": "Annulée"
};

// US23 (T39) : états de livraison envoyés par le livreur
const ETATS_LIVRAISON = {
  "EN_ROUTE": "Votre livreur est en route",
  "PROCHE": "Votre livreur arrive bientôt",
  "ARRIVE": "Votre livreur est arrivé à votre adresse",
  "RETARD": "Votre livraison a un peu de retard",
  "CLIENT_INJOIGNABLE": "Votre livreur n'arrive pas à vous joindre"
};

// Délai entre deux actualisations du statut
const INTERVALLE_MS = 5000;

function SuiviCommande() {

  const navigate = useNavigate();

  const [commandes, setCommandes] = useState(null);
  const [erreur, setErreur] = useState("");

  // US17 (T24) : charger puis actualiser automatiquement le statut
  useEffect(() => {
    let actif = true;
    let minuteur;

    async function chargerSuivi() {
      try {
        const response = await fetch(
          "http://localhost:8080/api/commandes/suivi",
          { credentials: "include" }
        );

        if (!actif) return;

        if (response.status === 401) {
          navigate("/login", { replace: true });
          return;
        }

        if (!response.ok) {
          throw new Error();
        }

        const data = await response.json();

        if (!actif) return;

        setCommandes(data);
        setErreur("");

      } catch {
        if (actif) setErreur("Impossible d'actualiser le suivi.");
      }

      // La requête suivante part seulement après la réponse précédente
      if (actif) minuteur = setTimeout(chargerSuivi, INTERVALLE_MS);
    }

    chargerSuivi();

    return () => {
      actif = false;
      clearTimeout(minuteur);
    };
  }, [navigate]);

  return (
    <div className="suivi-page">

      <Header />

      <main className="suivi-main">

        <h1>Suivi de mes commandes</h1>

        {erreur && <p className="suivi-erreur">{erreur}</p>}

        {!commandes && !erreur && <p>Chargement...</p>}

        {commandes?.length === 0 && <p>Vous n'avez aucune commande.</p>}

        {commandes?.map((commande) => {
          const etapeActuelle = commande.etapes.indexOf(commande.statut);

          return (
            <article className="suivi-carte" key={commande.id}>

              <h2>Commande n° {commande.id}</h2>

              <p>
                {new Date(commande.date).toLocaleString("fr-FR")}
                {" · "}
                {Number(commande.total).toFixed(3)} DT
                {" · "}
                {commande.modeReception === "RETRAIT"
                  ? "Retrait sur place"
                  : "Livraison"}
              </p>

              <p>
                Statut :{" "}
                <strong>{LIBELLES[commande.statut] || commande.statut}</strong>
              </p>

              {/* US23 (T39) : dernier état donné par le livreur */}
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
              {commande.statut === "Annulee" ? (
                <p className="suivi-annulee">
                  Cette commande a été annulée par la pizzeria.
                </p>
              ) : (
              /* US17 (T23) : avancement de la commande */
              <ol className="suivi-etapes">
                {commande.etapes.map((etape, index) => (
                  <li
                    key={etape}
                    className={index <= etapeActuelle ? "faite" : ""}
                    aria-current={index === etapeActuelle ? "step" : undefined}
                  >
                    {LIBELLES[etape]}
                  </li>
                ))}
              </ol>
              )}

            </article>
          );
        })}

        <button className="suivi-retour" onClick={() => navigate(-1)}>
          Retour
        </button>

      </main>

      <Footer />

    </div>
  );
}

export default SuiviCommande;
