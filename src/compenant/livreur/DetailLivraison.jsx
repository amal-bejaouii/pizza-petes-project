// Fichier : livreur/DetailLivraison.jsx
// Détail d'une mission : client et adresse (US21), prise en charge (US22), état (US23), confirmation (US24),
// et en bonus les boutons Appeler et Itinéraire.
// Hooks React
import { useEffect, useState } from "react";
// Navigation et lecture de l'id dans l'adresse /missions-livreur/:id
import { useNavigate, useParams } from "react-router-dom";
// Styles de la page
import "./DetailLivraison.css";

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

// US23 : états de livraison proposés au livreur
// États proposés dans la liste déroulante
const ETATS_LIVRAISON = {
  // en route
  "EN_ROUTE": "En route",
  // proche
  "PROCHE": "Bientôt arrivé",
  // arrivé
  "ARRIVE": "Arrivé à l'adresse",
  // retard
  "RETARD": "Retard",
  // client injoignable
  "CLIENT_INJOIGNABLE": "Client injoignable"
};

// US21 (T31) : page de détail d'une livraison
// Composant du détail de livraison
function DetailLivraison() {

  // Fonction pour changer de page
  const navigate = useNavigate();
  // Identifiant de la commande dans l'adresse
  const { id } = useParams();

  // État : la commande (null avant le chargement)
  const [commande, setCommande] = useState(null);
  // État : erreur de chargement
  const [erreur, setErreur] = useState("");
  // État : état choisi dans la liste
  const [etatChoisi, setEtatChoisi] = useState("");
  // État : message après la mise à jour de l'état
  const [messageEtat, setMessageEtat] = useState("");
  // État : vrai pendant l'envoi de l'état
  const [envoiEtat, setEnvoiEtat] = useState(false);
  // État : message après prise en charge ou confirmation
  const [messageLivraison, setMessageLivraison] = useState("");
  // État : vrai pendant la prise en charge ou la confirmation
  const [envoiLivraison, setEnvoiLivraison] = useState(false);

  // Effet exécuté au chargement
  useEffect(() => {

    // Charge le détail
    async function chargerDetail() {
      // try : gestion des erreurs
      try {
        // Appelle...
        const response = await fetch(
          // ... GET /api/livreur/commandes/{id}...
          `http://localhost:8080/api/livreur/commandes/${id}`,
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

        // 404 : cette commande n'est pas à lui...
        if (response.status === 404) {
          // ... message
          setErreur("Cette livraison ne vous est pas attribuée.");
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
        // Enregistre la commande
        setCommande(data);
        // Présélectionne l'état actuel (en route par défaut)
        setEtatChoisi(data.etatLivraison || "EN_ROUTE");

      // Erreur...
      } catch {
        // ... message
        setErreur("Impossible de charger la livraison.");
      }
    }

    // Lance le chargement
    chargerDetail();

  // Relancé si l'id change
  }, [id, navigate]);

  // US23 (T38) : envoyer le nouvel état au serveur
  // Envoie le nouvel état
  async function mettreAJourEtat() {
    // Efface l'ancien message
    setMessageEtat("");
    // Désactive le bouton
    setEnvoiEtat(true);

    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... PUT /api/livreur/commandes/{id}/etat...
        `http://localhost:8080/api/livreur/commandes/${id}/etat`,
        {
          // ... en PUT...
          method: "PUT",
          // ... avec le cookie...
          credentials: "include",
          // ... corps JSON...
          headers: { "Content-Type": "application/json" },
          // ... contenant l'état choisi
          body: JSON.stringify({ etat: etatChoisi })
        }
      );

      // 401...
      if (response.status === 401) {
        // ... retour à la connexion
        navigate("/login-livreur", { replace: true });
        // Arrêt
        return;
      }

      // Lit la réponse
      const data = await response.json();

      // Erreur (400, 404, 409)...
      if (!response.ok) {
        // ... message du serveur...
        setMessageEtat(data.message || "Mise à jour impossible.");
        // ... arrêt
        return;
      }

      // Met à jour la commande affichée :
      setCommande((ancienne) => ({
        // garde l'ancienne commande...
        ...ancienne,
        // ... avec le nouvel état...
        etatLivraison: data.etatLivraison,
        // ... et sa date
        dateEtatLivraison: data.dateEtatLivraison
      }));

      // Message de succès
      setMessageEtat("État mis à jour : le client est informé.");

    // Serveur injoignable...
    } catch {
      // ... message
      setMessageEtat("Impossible de contacter le serveur.");
    // Dans tous les cas...
    } finally {
      // ... réactive le bouton
      setEnvoiEtat(false);
    }
  }

  // US22 (T34) : prendre en charge la livraison
  // Prise en charge de la livraison
  async function prendreEnCharge() {
    // Efface l'ancien message
    setMessageLivraison("");
    // Désactive le bouton
    setEnvoiLivraison(true);

    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... PUT /api/livreur/commandes/{id}/prise-en-charge...
        `http://localhost:8080/api/livreur/commandes/${id}/prise-en-charge`,
        {
          // ... en PUT...
          method: "PUT",
          // ... avec le cookie
          credentials: "include"
        }
      );

      // 401...
      if (response.status === 401) {
        // ... retour à la connexion
        navigate("/login-livreur", { replace: true });
        // Arrêt
        return;
      }

      // Lit la réponse
      const data = await response.json();

      // Erreur (404, 409)...
      if (!response.ok) {
        // ... message du serveur...
        setMessageLivraison(data.message || "Prise en charge impossible.");
        // ... arrêt
        return;
      }

      // Met à jour la commande affichée :
      setCommande((ancienne) => ({
        // ancienne commande...
        ...ancienne,
        // ... nouveau statut (En livraison)...
        statut: data.statut,
        // ... état EN_ROUTE...
        etatLivraison: data.etatLivraison,
        // ... date actuelle
        dateEtatLivraison: new Date().toISOString()
      }));
      // Présélectionne cet état dans la liste
      setEtatChoisi(data.etatLivraison);

    // Serveur injoignable...
    } catch {
      // ... message
      setMessageLivraison("Impossible de contacter le serveur.");
    // Dans tous les cas...
    } finally {
      // ... réactive le bouton
      setEnvoiLivraison(false);
    }
  }

  // US24 (T40) : confirmer que la commande a été remise au client
  // Confirmation de la remise
  async function confirmerLivraison() {
    // Demande une confirmation ; si le livreur annule...
    if (!window.confirm("Confirmer que la commande a été remise au client ?")) {
      // ... on arrête
      return;
    }

    // Efface l'ancien message
    setMessageLivraison("");
    // Désactive le bouton
    setEnvoiLivraison(true);

    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... PUT /api/livreur/commandes/{id}/livree...
        `http://localhost:8080/api/livreur/commandes/${id}/livree`,
        {
          // ... en PUT...
          method: "PUT",
          // ... avec le cookie
          credentials: "include"
        }
      );

      // 401...
      if (response.status === 401) {
        // ... retour à la connexion
        navigate("/login-livreur", { replace: true });
        // Arrêt
        return;
      }

      // Lit la réponse
      const data = await response.json();

      // Erreur (404, 409)...
      if (!response.ok) {
        // ... message du serveur...
        setMessageLivraison(data.message || "Confirmation impossible.");
        // ... arrêt
        return;
      }

      // Met à jour la commande affichée :
      setCommande((ancienne) => ({
        // ancienne commande...
        ...ancienne,
        // ... statut Livree...
        statut: data.statut,
        // ... date de livraison
        dateLivraison: data.dateLivraison
      }));

    // Serveur injoignable...
    } catch {
      // ... message
      setMessageLivraison("Impossible de contacter le serveur.");
    // Dans tous les cas...
    } finally {
      // ... réactive le bouton
      setEnvoiLivraison(false);
    }
  }

  // En cas d'erreur de chargement...
  if (erreur) {
    // ... on affiche le message et un bouton retour
    return (
      <div className="detail-page">
        <div className="detail-box">
          {/* Message d'erreur */}
          <p className="detail-error">{erreur}</p>
          {/* Bouton de retour */}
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

  // Pendant le chargement...
  if (!commande) {
    // ... message
    return <p className="detail-loading">Chargement...</p>;
  }

  // Récupère l'objet client de la commande
  const { client } = commande;

  // Lien vers la carte pour localiser l'adresse
  // Lien Google Maps qui recherche l'adresse :
  const lienCarte =
    // adresse de recherche...
    "https://www.google.com/maps/search/?api=1&query=" +
    // ... + adresse encodée pour l'URL
    encodeURIComponent(commande.adresseLivraison || "");

  // Bonus : itinéraire Google Maps jusqu'à l'adresse du client
  // Lien Google Maps de l'itinéraire en voiture :
  const lienItineraire =
    // adresse de l'itinéraire...
    "https://www.google.com/maps/dir/?api=1&travelmode=driving&destination=" +
    // ... + destination encodée
    encodeURIComponent(commande.adresseLivraison || "");

  // Renvoie le JSX
  return (
    <div className="detail-page">

      {/* Boîte principale */}
      <div className="detail-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Numéro de la livraison */}
        <h2>Livraison n° {commande.id}</h2>

        {/* Statut actuel */}
        <p className="detail-statut">
          {LIBELLES[commande.statut] || commande.statut}
        </p>

        {/* T32 : nom et téléphone du client */}
        {/* Section du client */}
        <section className="detail-section">
          {/* Titre */}
          <h3>Client</h3>

          {/* Nom complet */}
          <p>
            <strong>Nom :</strong> {client.prenom} {client.nom}
          </p>

          {/* Téléphone cliquable (lien tel:) */}
          <p>
            <strong>Téléphone :</strong>{" "}
            {client.telephone ? (
              <a href={`tel:${client.telephone}`}>{client.telephone}</a>
            ) : (
              "Non renseigné"
            )}
          </p>

          {/* Bonus : appeler le client en un clic */}
          {/* Bouton d'appel, seulement s'il y a un téléphone */}
          {client.telephone && (
            <a className="detail-action" href={`tel:${client.telephone}`}>
              📞 Appeler le client
            </a>
          )}
        </section>

        {/* T33 : adresse de livraison */}
        {/* Section de l'adresse */}
        <section className="detail-section">
          {/* Titre */}
          <h3>Adresse de livraison</h3>

          {/* Adresse ou « Non renseignée » */}
          <p>{commande.adresseLivraison || "Non renseignée"}</p>

          {/* Lien vers la carte, seulement s'il y a une adresse */}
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

          {/* Lien vers l'itinéraire */}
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
        {/* Section de l'état de la livraison */}
        <section className="detail-section">
          {/* Titre */}
          <h3>État de la livraison</h3>

          {/* État actuel et heure de mise à jour */}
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

          {/* Livrée : message ; pas encore prise en charge : message ; sinon la liste des états */}
          {commande.statut === "Livree" ? (
            <p>Cette commande est déjà livrée.</p>
          ) : commande.statut !== "En livraison" ? (
            <p>Disponible après la prise en charge de la livraison.</p>
          ) : (
            <div className="detail-etat">
              {/* Liste déroulante des états */}
              <select
                value={etatChoisi}
                onChange={(e) => setEtatChoisi(e.target.value)}
              >
                {/* Une option par état (Object.entries donne les paires code / texte) */}
                {Object.entries(ETATS_LIVRAISON).map(([code, libelle]) => (
                  <option key={code} value={code}>
                    {libelle}
                  </option>
                ))}
              </select>

              {/* Bouton d'envoi de l'état */}
              <button
                onClick={mettreAJourEtat}
                disabled={envoiEtat}
              >
                {envoiEtat ? "Envoi..." : "Mettre à jour"}
              </button>
            </div>
          )}

          {/* Message après la mise à jour */}
          {messageEtat && (
            <p className="detail-message">{messageEtat}</p>
          )}
        </section>

        {/* Section de la commande */}
        <section className="detail-section">
          {/* Titre */}
          <h3>Commande</h3>

          {/* Liste des pizzas */}
          <ul className="detail-articles">
            {/* Une ligne par pizza */}
            {commande.articles.map((article, index) => (
              <li key={index}>
                {article.quantite} × {article.pizzaNom}
                {" "}({article.taille}, pâte {article.pate})
              </li>
            ))}
          </ul>

          {/* Montant à encaisser */}
          <p>
            <strong>Montant à encaisser :</strong>{" "}
            {Number(commande.total).toFixed(3)} DT
          </p>
        </section>

        {/* US24 : confirmation de la livraison */}
        {/* Section de la livraison */}
        <section className="detail-section">
          {/* Titre */}
          <h3>Livraison</h3>

          {/* Livrée : date ; en livraison : bouton de confirmation ; sinon : bouton de prise en charge */}
          {commande.statut === "Livree" ? (
            <p className="detail-livree">
              ✅ Livrée
              {/* Date de livraison si elle existe */}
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
              {/* Conseil au livreur */}
              <p>
                Prenez la livraison en charge au moment de partir avec
                la commande.
              </p>

              {/* US22 (T34) : bouton « Prendre en charge » */}
              {/* Bouton de prise en charge */}
              <button
                className="detail-prendre"
                onClick={prendreEnCharge}
                disabled={envoiLivraison}
              >
                {envoiLivraison ? "Envoi..." : "Prendre en charge"}
              </button>
            </>
          )}

          {/* Message après prise en charge ou confirmation */}
          {messageLivraison && (
            <p className="detail-error">{messageLivraison}</p>
          )}
        </section>

        {/* Bouton de retour aux missions */}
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

// Exporte le composant
export default DetailLivraison;
