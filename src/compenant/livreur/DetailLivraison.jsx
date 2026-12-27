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

// US23 : états de livraison proposés au livreur
const ETATS_LIVRAISON = {
  "EN_ROUTE": "En route",
  "PROCHE": "Bientôt arrivé",
  "ARRIVE": "Arrivé à l'adresse",
  "RETARD": "Retard",
  "CLIENT_INJOIGNABLE": "Client injoignable"
};

// US21 (T31) : page de détail d'une livraison
function DetailLivraison() {

  const navigate = useNavigate();
  const { id } = useParams();

  const [commande, setCommande] = useState(null);
  const [erreur, setErreur] = useState("");
  const [etatChoisi, setEtatChoisi] = useState("");
  const [messageEtat, setMessageEtat] = useState("");
  const [envoiEtat, setEnvoiEtat] = useState(false);
  const [messageLivraison, setMessageLivraison] = useState("");
  const [envoiLivraison, setEnvoiLivraison] = useState(false);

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

        const data = await response.json();
        setCommande(data);
        setEtatChoisi(data.etatLivraison || "EN_ROUTE");

      } catch {
        setErreur("Impossible de charger la livraison.");
      }
    }

    chargerDetail();

  }, [id, navigate]);

  // US23 (T38) : envoyer le nouvel état au serveur
  async function mettreAJourEtat() {
    setMessageEtat("");
    setEnvoiEtat(true);

    try {
      const response = await fetch(
        `http://localhost:8080/api/livreur/commandes/${id}/etat`,
        {
          method: "PUT",
          credentials: "include",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ etat: etatChoisi })
        }
      );

      if (response.status === 401) {
        navigate("/login-livreur", { replace: true });
        return;
      }

      const data = await response.json();

      if (!response.ok) {
        setMessageEtat(data.message || "Mise à jour impossible.");
        return;
      }

      setCommande((ancienne) => ({
        ...ancienne,
        etatLivraison: data.etatLivraison,
        dateEtatLivraison: data.dateEtatLivraison
      }));

      setMessageEtat("État mis à jour : le client est informé.");

    } catch {
      setMessageEtat("Impossible de contacter le serveur.");
    } finally {
      setEnvoiEtat(false);
    }
  }

  // US22 (T34) : prendre en charge la livraison
  async function prendreEnCharge() {
    setMessageLivraison("");
    setEnvoiLivraison(true);

    try {
      const response = await fetch(
        `http://localhost:8080/api/livreur/commandes/${id}/prise-en-charge`,
        {
          method: "PUT",
          credentials: "include"
        }
      );

      if (response.status === 401) {
        navigate("/login-livreur", { replace: true });
        return;
      }

      const data = await response.json();

      if (!response.ok) {
        setMessageLivraison(data.message || "Prise en charge impossible.");
        return;
      }

      setCommande((ancienne) => ({
        ...ancienne,
        statut: data.statut,
        etatLivraison: data.etatLivraison,
        dateEtatLivraison: new Date().toISOString()
      }));
      setEtatChoisi(data.etatLivraison);

    } catch {
      setMessageLivraison("Impossible de contacter le serveur.");
    } finally {
      setEnvoiLivraison(false);
    }
  }

  // US24 (T40) : confirmer que la commande a été remise au client
  async function confirmerLivraison() {
    if (!window.confirm("Confirmer que la commande a été remise au client ?")) {
      return;
    }

    setMessageLivraison("");
    setEnvoiLivraison(true);

    try {
      const response = await fetch(
        `http://localhost:8080/api/livreur/commandes/${id}/livree`,
        {
          method: "PUT",
          credentials: "include"
        }
      );

      if (response.status === 401) {
        navigate("/login-livreur", { replace: true });
        return;
      }

      const data = await response.json();

      if (!response.ok) {
        setMessageLivraison(data.message || "Confirmation impossible.");
        return;
      }

      setCommande((ancienne) => ({
        ...ancienne,
        statut: data.statut,
        dateLivraison: data.dateLivraison
      }));

    } catch {
      setMessageLivraison("Impossible de contacter le serveur.");
    } finally {
      setEnvoiLivraison(false);
    }
  }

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

  // Bonus : itinéraire Google Maps jusqu'à l'adresse du client
  const lienItineraire =
    "https://www.google.com/maps/dir/?api=1&travelmode=driving&destination=" +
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

          {/* Bonus : appeler le client en un clic */}
          {client.telephone && (
            <a className="detail-action" href={`tel:${client.telephone}`}>
              📞 Appeler le client
            </a>
          )}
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

          {commande.adresseLivraison && (
            <a
              className="detail-action"
              href={lienItineraire}
              target="_blank"
              rel="noreferrer"
            >
              🧭 Itinéraire
            </a>
          )}
        </section>

        {/* US23 (T37) : choix de l'état de la livraison */}
        <section className="detail-section">
          <h3>État de la livraison</h3>

          <p>
            <strong>État actuel :</strong>{" "}
            {commande.etatLivraison
              ? ETATS_LIVRAISON[commande.etatLivraison]
              : "Aucun état envoyé"}
            {commande.dateEtatLivraison && (
              <span className="detail-heure">
                {" "}(à{" "}
                {new Date(commande.dateEtatLivraison).toLocaleTimeString(
                  "fr-FR",
                  { hour: "2-digit", minute: "2-digit" }
                )}
                )
              </span>
            )}
          </p>

          {commande.statut === "Livree" ? (
            <p>Cette commande est déjà livrée.</p>
          ) : commande.statut !== "En livraison" ? (
            <p>Disponible après la prise en charge de la livraison.</p>
          ) : (
            <div className="detail-etat">
              <select
                value={etatChoisi}
                onChange={(e) => setEtatChoisi(e.target.value)}
              >
                {Object.entries(ETATS_LIVRAISON).map(([code, libelle]) => (
                  <option key={code} value={code}>
                    {libelle}
                  </option>
                ))}
              </select>

              <button
                onClick={mettreAJourEtat}
                disabled={envoiEtat}
              >
                {envoiEtat ? "Envoi..." : "Mettre à jour"}
              </button>
            </div>
          )}

          {messageEtat && (
            <p className="detail-message">{messageEtat}</p>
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

        {/* US24 : confirmation de la livraison */}
        <section className="detail-section">
          <h3>Livraison</h3>

          {commande.statut === "Livree" ? (
            <p className="detail-livree">
              ✅ Livrée
              {commande.dateLivraison && (
                <>
                  {" "}le{" "}
                  {new Date(commande.dateLivraison).toLocaleString("fr-FR", {
                    dateStyle: "short",
                    timeStyle: "short"
                  })}
                </>
              )}
            </p>
          ) : commande.statut === "En livraison" ? (
            <button
              className="detail-confirmer"
              onClick={confirmerLivraison}
              disabled={envoiLivraison}
            >
              {envoiLivraison ? "Confirmation..." : "Confirmer la livraison"}
            </button>
          ) : (
            <>
              <p>
                Prenez la livraison en charge au moment de partir avec
                la commande.
              </p>

              {/* US22 (T34) : bouton « Prendre en charge » */}
              <button
                className="detail-prendre"
                onClick={prendreEnCharge}
                disabled={envoiLivraison}
              >
                {envoiLivraison ? "Envoi..." : "Prendre en charge"}
              </button>
            </>
          )}

          {messageLivraison && (
            <p className="detail-error">{messageLivraison}</p>
          )}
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
