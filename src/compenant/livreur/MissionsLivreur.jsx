import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import "./MissionsLivreur.css";

const LIBELLES = {
  "Confirmee": "Confirmée",
  "En preparation": "En préparation",
  "Prete": "Prête",
  "En livraison": "En livraison",
  "Livree": "Livrée"
};

const FILTRES = [
  { valeur: "A_LIVRER", libelle: "À livrer" },
  { valeur: "LIVREES", libelle: "Livrées" },
  { valeur: "TOUTES", libelle: "Toutes" }
];

// US20 (T28) : page des missions du livreur
function MissionsLivreur() {

  const navigate = useNavigate();

  const [commandes, setCommandes] = useState(null);
  const [filtre, setFiltre] = useState("A_LIVRER");
  const [erreur, setErreur] = useState("");

  useEffect(() => {

    async function chargerMissions() {
      try {
        const response = await fetch(
          "http://localhost:8080/api/livreur/commandes",
          { credentials: "include" }
        );

        if (response.status === 401) {
          navigate("/login-livreur", { replace: true });
          return;
        }

        if (!response.ok) {
          throw new Error();
        }

        setCommandes(await response.json());

      } catch {
        setErreur("Impossible de charger vos missions.");
      }
    }

    chargerMissions();

  }, [navigate]);

  if (erreur) {
    return <p className="missions-error">{erreur}</p>;
  }

  if (!commandes) {
    return <p className="missions-loading">Chargement...</p>;
  }

  // US20 (T30) : filtrer la liste selon le statut
  const commandesAffichees = commandes.filter((commande) => {
    if (filtre === "A_LIVRER") return commande.statut !== "Livree";
    if (filtre === "LIVREES") return commande.statut === "Livree";
    return true;
  });

  const nombreALivrer = commandes.filter(
    (commande) => commande.statut !== "Livree"
  ).length;

  return (
    <div className="missions-page">

      <div className="missions-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Mes missions de livraison</h2>

        <p className="missions-resume">
          {nombreALivrer === 0
            ? "Aucune livraison en attente."
            : `${nombreALivrer} livraison(s) à effectuer.`}
        </p>

        <div className="missions-filtres">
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

        {commandesAffichees.length === 0 ? (
          <p className="missions-vide">
            Aucune commande dans cette liste.
          </p>
        ) : (
          <ul className="missions-liste">
            {commandesAffichees.map((commande) => (
              <li key={commande.id} className="mission-carte">

                <div className="mission-entete">
                  <strong>Commande n° {commande.id}</strong>

                  <span
                    className={
                      "mission-statut statut-" +
                      commande.statut.replace(/\s+/g, "-").toLowerCase()
                    }
                  >
                    {LIBELLES[commande.statut] || commande.statut}
                  </span>
                </div>

                <p>
                  Date :{" "}
                  {commande.date
                    ? new Date(commande.date).toLocaleString("fr-FR")
                    : "-"}
                </p>

                <p>Pizzas : {commande.nombrePizzas}</p>

                {commande.dateLivraison && (
                  <p>
                    Livrée le :{" "}
                    {new Date(commande.dateLivraison).toLocaleString("fr-FR")}
                  </p>
                )}

                <p>
                  Montant : {Number(commande.total).toFixed(3)} DT
                </p>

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

export default MissionsLivreur;
