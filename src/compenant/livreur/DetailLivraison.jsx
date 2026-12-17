import { useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";
import "./DetailLivraison.css";

const LIBELLES = {
  "Confirmee": "Confirmée",
  "En preparation": "En préparation",
  "Prete": "Prête",
  "En livraison": "En livraison",
  "Livree": "Livrée"
};

// US21 (T31) : page de détail d'une livraison
function DetailLivraison() {

  const navigate = useNavigate();
  const { id } = useParams();

  const [commande, setCommande] = useState(null);
  const [erreur, setErreur] = useState("");

  useEffect(() => {

    async function chargerDetail() {
      try {
        const response = await fetch(
          `http://localhost:8080/api/livreur/commandes/${id}`,
          { credentials: "include" }
        );

        if (response.status === 401) {
          navigate("/login-livreur", { replace: true });
          return;
        }

        if (response.status === 404) {
          setErreur("Cette livraison ne vous est pas attribuée.");
          return;
        }

        if (!response.ok) {
          throw new Error();
        }

        setCommande(await response.json());

      } catch {
        setErreur("Impossible de charger la livraison.");
      }
    }

    chargerDetail();

  }, [id, navigate]);

  if (erreur) {
    return (
      <div className="detail-page">
        <div className="detail-box">
          <p className="detail-error">{erreur}</p>
          <button
            className="detail-retour"
            onClick={() => navigate("/missions-livreur")}
          >
            Retour à mes missions
          </button>
        </div>
      </div>
    );
  }

  if (!commande) {
    return <p className="detail-loading">Chargement...</p>;
  }

  const { client } = commande;

  // Lien vers la carte pour localiser l'adresse
  const lienCarte =
    "https://www.google.com/maps/search/?api=1&query=" +
    encodeURIComponent(commande.adresseLivraison || "");

  return (
    <div className="detail-page">

      <div className="detail-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Livraison n° {commande.id}</h2>

        <p className="detail-statut">
          {LIBELLES[commande.statut] || commande.statut}
        </p>

        {/* T32 : nom et téléphone du client */}
        <section className="detail-section">
          <h3>Client</h3>

          <p>
            <strong>Nom :</strong> {client.prenom} {client.nom}
          </p>

          <p>
            <strong>Téléphone :</strong>{" "}
            {client.telephone ? (
              <a href={`tel:${client.telephone}`}>{client.telephone}</a>
            ) : (
              "Non renseigné"
            )}
          </p>
        </section>

        {/* T33 : adresse de livraison */}
        <section className="detail-section">
          <h3>Adresse de livraison</h3>

          <p>{commande.adresseLivraison || "Non renseignée"}</p>

          {commande.adresseLivraison && (
            <a
              className="detail-carte"
              href={lienCarte}
              target="_blank"
              rel="noreferrer"
            >
              Voir sur la carte
            </a>
          )}
        </section>

        <section className="detail-section">
          <h3>Commande</h3>

          <ul className="detail-articles">
            {commande.articles.map((article, index) => (
              <li key={index}>
                {article.quantite} × {article.pizzaNom}
                {" "}({article.taille}, pâte {article.pate})
              </li>
            ))}
          </ul>

          <p>
            <strong>Montant à encaisser :</strong>{" "}
            {Number(commande.total).toFixed(3)} DT
          </p>
        </section>

        <button
          className="detail-retour"
          onClick={() => navigate("/missions-livreur")}
        >
          Retour à mes missions
        </button>

      </div>

    </div>
  );
}

export default DetailLivraison;
