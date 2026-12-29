// Fichier : HistoriqueCommandes/HistoriqueCommandes.jsx
// US14 : historique des commandes du client ; US16 : recommander ; bonus : noter une commande terminée.

// Hooks React
import { useEffect, useState } from "react";
// Navigation et données de la page précédente
import { useLocation, useNavigate } from "react-router-dom";
// Styles de la page (CSS module)
import styles from "./HistoriqueCommandes.module.css";

// Composant de l'historique
function HistoriqueCommandes() {

  // État : commandes reçues du serveur
  const [commandes, setCommandes] = useState([]);
  // État : vrai pendant le chargement
  const [chargement, setChargement] = useState(true);
  // État : message d'erreur
  const [erreur, setErreur] = useState("");

  // Bonus : avis du client sur ses commandes terminées
  // État : avis déjà donnés, rangés par numéro de commande
  const [avis, setAvis] = useState({});
  // État : notes et commentaires en cours de saisie, par commande
  const [brouillons, setBrouillons] = useState({});

  // Fonction pour changer de page
  const navigate = useNavigate();
  // Adresse actuelle
  const location = useLocation();

  // Récupérer les informations de l'utilisateur connecté
  // Client transmis par l'espace personnel
  const utilisateur = location.state?.utilisateur;

  // Effet exécuté au chargement de la page
  useEffect(() => {

    // Fonction qui charge les commandes
    async function chargerCommandes() {
      // try : gestion des erreurs
      try {
        // Appelle...
        const response = await fetch(
          // ... GET /api/commandes/mes-commandes...
          "http://localhost:8080/api/commandes/mes-commandes",
          {
            // ... en GET...
            method: "GET",
            // ... avec le cookie de session
            credentials: "include",
          }
        );

        // 401 : pas connecté...
        if (response.status === 401) {
          // ... retour à la connexion
          navigate("/login", { replace: true });
          // Arrêt
          return;
        }

        // Autre erreur...
        if (!response.ok) {
          // ... on passe dans le catch avec ce message
          throw new Error("Impossible de charger les commandes.");
        }

        // Lit le JSON
        const data = await response.json();
        // Enregistre les commandes
        setCommandes(data);

        // Charger les avis déjà donnés
        // Appelle GET /api/avis/mes-avis...
        const reponseAvis = await fetch(
          // ... (route)...
          "http://localhost:8080/api/avis/mes-avis",
          // ... avec le cookie de session
          { credentials: "include" }
        );
        // Si la réponse est bonne...
        if (reponseAvis.ok) {
          // ... lit la liste des avis
          const liste = await reponseAvis.json();
          // Objet vide pour les ranger
          const parCommande = {};
          // Pour chaque avis...
          liste.forEach((a) => {
            // ... on le range sous son numéro de commande
            parCommande[a.commandeId] = a;
          });
          // Enregistre les avis
          setAvis(parCommande);
        }

      // En cas d'erreur...
      } catch (error) {
        // ... on affiche son message
        setErreur(error.message);

      // Dans tous les cas...
      } finally {
        // ... fin du chargement
        setChargement(false);
      }
    }

    // Lance le chargement
    chargerCommandes();

  // Relancé seulement si navigate change
  }, [navigate]);

  // US16 : remettre les pizzas d'une ancienne commande dans le panier
  // Remet une ancienne commande dans le panier
  async function recommander(commande) {
    // try : gestion des erreurs
    try {
      // T19 : prix et disponibilités actuels
      // Charge en même temps (Promise.all) :
      const [pizzas, tailles, garnitures] = await Promise.all([
        // les pizzas actuelles
        fetch("http://localhost:8080/api/pizzas").then((r) => r.json()),
        // les tailles actuelles
        fetch("http://localhost:8080/api/tailles").then((r) => r.json()),
        // les garnitures actuelles
        fetch("http://localhost:8080/api/garnitures").then((r) => r.json())
      ]);

      // Pizzas qui n'existent plus
      const indisponibles = [];
      // Articles à remettre dans le panier
      const articles = [];

      // Pour chaque ligne de l'ancienne commande :
      (commande.details || []).forEach((detail, index) => {
        // cherche la pizza dans le menu actuel
        const pizza = pizzas.find((p) => p.id === detail.pizzaId);

        // Si elle n'existe plus...
        if (!pizza) {
          // ... on note son nom...
          indisponibles.push(detail.pizzaNom);
          // ... et on passe à la suivante
          return;
        }

        // Cherche la taille actuelle
        const taille = tailles.find((t) => t.nom === detail.taille);

        // Garnitures de l'ancienne commande (texte)...
        const listeGarnitures = (detail.garnitures || "")
          // ... découpées à chaque virgule...
          .split(",")
          // ... sans espaces autour...
          .map((g) => g.trim())
          // ... en gardant seulement celles qui existent encore
          .filter((g) => garnitures.some((x) => x.nom === g));

        // Prix actuel des garnitures :
        const prixGarnitures = listeGarnitures.reduce(
          // pour chaque garniture...
          (somme, nom) =>
            // ... on ajoute son prix actuel
            somme + Number(garnitures.find((x) => x.nom === nom).prix),
          // La somme commence à 0
          0
        );

        // Prix actuel de la pizza :
        const prix =
          // prix de base actuel
          Number(pizza.prix)
          // + supplément de taille
          + (taille ? Number(taille.supplement) : 0)
          // + 1,5 DT si pâte épaisse
          + (detail.pate === "Épaisse" ? 1.5 : 0)
          // + garnitures
          + prixGarnitures;

        // Ajoute l'article :
        articles.push({
          // identifiant unique dans le panier
          cartId: `${pizza.id}-${Date.now()}-${index}`,
          // identifiant de la pizza
          id: pizza.id,
          // nom
          nom: pizza.nom,
          // prix actuel arrondi
          prix: Number(prix.toFixed(3)),
          // même quantité qu'avant
          quantite: detail.quantite,
          // taille (Moyenne si elle n'existe plus)
          taille: taille ? taille.nom : "Moyenne",
          // pâte (Fine par défaut)
          pate: detail.pate || "Fine",
          // garnitures encore disponibles
          garnitures: listeGarnitures
        });
      });

      // Aucun article disponible...
      if (articles.length === 0) {
        // ... message...
        alert("Les pizzas de cette commande ne sont plus disponibles.");
        // ... arrêt
        return;
      }

      // T18 : copier les articles dans le panier
      // Panier vide par défaut
      let panier = [];

      // try : le JSON pourrait être abîmé
      try {
        // Lit le panier actuel
        panier = JSON.parse(localStorage.getItem("panier") || "[]");
        // Si ce n'est pas un tableau...
        if (!Array.isArray(panier)) {
          // ... panier vide
          panier = [];
        }
      // JSON invalide...
      } catch {
        // ... panier vide
        panier = [];
      }

      // Sauvegarde le panier...
      localStorage.setItem(
        // ... clé panier...
        "panier",
        // ... ancien panier + nouveaux articles
        JSON.stringify([...panier, ...articles])
      );

      // S'il y avait des pizzas indisponibles...
      if (indisponibles.length > 0) {
        // ... message...
        alert(
          // ... (texte)...
          "Ces pizzas ne sont plus disponibles et n'ont pas été ajoutées : "
          // ... avec leurs noms
          + indisponibles.join(", ")
        );
      }

      // T20 : le client confirme la nouvelle commande depuis le panier
      // Va à la page de commande pour confirmer
      navigate("/validation-commande", { state: { utilisateur } });

    // Erreur réseau...
    } catch {
      // ... message
      alert("Impossible de recommander pour le moment.");
    }
  }

  // Bonus : envoyer la note (1 à 5 étoiles) d'une commande terminée
  // Envoie la note d'une commande
  async function envoyerAvis(commandeId) {
    // Saisie en cours pour cette commande
    const brouillon = brouillons[commandeId] || {};

    // Aucune étoile choisie...
    if (!brouillon.note) {
      // ... message...
      alert("Choisissez une note de 1 à 5 étoiles.");
      // ... arrêt
      return;
    }

    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... POST /api/commandes/{id}/avis...
        `http://localhost:8080/api/commandes/${commandeId}/avis`,
        {
          // ... en POST...
          method: "POST",
          // ... avec le cookie de session...
          credentials: "include",
          // ... corps JSON
          headers: { "Content-Type": "application/json" },
          // Corps :
          body: JSON.stringify({
            // note
            note: brouillon.note,
            // commentaire (vide si absent)
            commentaire: brouillon.commentaire || ""
          })
        }
      );

      // Lit la réponse (objet vide si illisible)
      const data = await response.json().catch(() => ({}));

      // Erreur (400, 409...)...
      if (!response.ok) {
        // ... message du serveur...
        alert(data.message || "Impossible d'enregistrer votre avis.");
        // ... arrêt
        return;
      }

      // Enregistre l'avis : la commande affiche maintenant ses étoiles
      setAvis({ ...avis, [commandeId]: data });

    // Serveur injoignable...
    } catch {
      // ... message
      alert("Impossible de contacter le serveur.");
    }
  }

  // Met à jour une valeur saisie (note ou commentaire) pour une commande
  function modifierBrouillon(commandeId, champ, valeur) {
    // Nouvel objet des brouillons :
    setBrouillons({
      // garde les autres commandes...
      ...brouillons,
      // ... et change le champ de cette commande
      [commandeId]: { ...brouillons[commandeId], [champ]: valeur }
    });
  }

  // Transforme une note en étoiles pleines et vides
  function afficherEtoiles(note) {
    // Exemple : 3 donne ★★★☆☆
    return "★".repeat(note) + "☆".repeat(5 - note);
  }

  // Pendant le chargement...
  if (chargement) {
    // ... on affiche un message
    return (
      <div className={styles.container}>
        Chargement des commandes...
      </div>
    );
  }

  // En cas d'erreur...
  if (erreur) {
    // ... on affiche l'erreur
    return (
      <div className={styles.container}>
        {erreur}
        {/* Bouton de retour */}
        <button
          onClick={() =>
            navigate("/espace-personnel", {
              state: { utilisateur }
            })
          }
        >
          Retour à mon espace
        </button>
      </div>
    );
  }

  // Page normale
  return (
    <div className={styles.container}>

      {/* Titre */}
      <h1>Historique de mes commandes</h1>

      {/* Aucune commande : message ; sinon la liste */}
      {commandes.length === 0 ? (

        <p>Vous n'avez pas encore effectué de commande.</p>

      ) : (

        <div className={styles.commandesList}>

          {/* Une carte par commande */}
          {commandes.map((commande) => (

            <div className={styles.commandeCard} key={commande.id}>

              {/* Numéro de la commande */}
              <h2>Commande N° {commande.id}</h2>

              {/* Date au format français */}
              <p>
                <strong>Date :</strong>{" "}
                {commande.date
                  ? new Date(commande.date).toLocaleString("fr-FR")
                  : "Non disponible"}
              </p>

              {/* Statut */}
              <p>
                <strong>Statut :</strong> {commande.statut}
              </p>

              {/* Mode de réception */}
              <p>
                <strong>Mode de réception :</strong>{" "}
                {commande.modeReception === "LIVRAISON"
                  ? "Livraison à domicile"
                  : "Retrait sur place"}
              </p>

              {/* Adresse seulement pour une livraison */}
              {commande.modeReception === "LIVRAISON" && (
                <p>
                  <strong>Adresse :</strong> {commande.adresseLivraison}
                </p>
              )}

              {/* Sous-titre des détails */}
              <h3>Détails de la commande</h3>

              {/* Une ligne par pizza (?. si details est absent) */}
              {commande.details?.map((detail, index) => (

                <div key={index} className={styles.detail}>

                  {/* Nom et quantité */}
                  <p>
                    {detail.pizzaNom} × {detail.quantite}
                  </p>

                  {/* Taille */}
                  <p>Taille : {detail.taille}</p>

                  {/* Pâte */}
                  <p>Pâte : {detail.pate}</p>

                  {/* Garnitures ou « Aucune » */}
                  <p>
                    Garnitures : {detail.garnitures || "Aucune"}
                  </p>

                  {/* Prix unitaire */}
                  <p>
                    Prix unitaire :{" "}
                    {Number(detail.prixUnitaire).toFixed(3)} DT
                  </p>

                </div>

              ))}

              {/* Total de la commande */}
              <div className={styles.total}>
                Total : {Number(commande.total).toFixed(3)} DT
              </div>

              {/* Bonus : noter une commande livrée ou récupérée */}
              {/* Bloc de notation, seulement pour une commande livrée ou récupérée */}
              {(commande.statut === "Livree" || commande.statut === "Recuperee") && (
                <div className={styles.avis}>
                  {/* Titre */}
                  <h3>Votre avis</h3>

                  {/* Déjà notée : on affiche l'avis ; sinon le formulaire */}
                  {avis[commande.id] ? (
                    <>
                      {/* Étoiles données */}
                      <p className={styles.etoilesDonnees}>
                        {afficherEtoiles(avis[commande.id].note)}
                      </p>
                      {/* Commentaire s'il existe */}
                      {avis[commande.id].commentaire && (
                        <p>« {avis[commande.id].commentaire} »</p>
                      )}
                    </>
                  ) : (
                    <>
                      {/* Les 5 boutons étoile */}
                      <div>
                        {/* Un bouton par note de 1 à 5 */}
                        {[1, 2, 3, 4, 5].map((n) => (
                          <button
                            key={n}
                            type="button"
                            className={styles.etoile}
                            onClick={() => modifierBrouillon(commande.id, "note", n)}
                            aria-label={`${n} étoile(s)`}
                          >
                            {n <= (brouillons[commande.id]?.note || 0) ? "★" : "☆"}
                          </button>
                        ))}
                      </div>

                      {/* Zone de commentaire */}
                      <textarea
                        className={styles.commentaire}
                        placeholder="Un commentaire (facultatif)"
                        maxLength={500}
                        value={brouillons[commande.id]?.commentaire || ""}
                        onChange={(e) =>
                          modifierBrouillon(commande.id, "commentaire", e.target.value)
                        }
                      />

                      {/* Bouton d'envoi de l'avis */}
                      <button onClick={() => envoyerAvis(commande.id)}>
                        Envoyer mon avis
                      </button>
                    </>
                  )}
                </div>
              )}

              {/* US16 (T17) : bouton « Recommander » */}
              {/* Bouton qui remet la commande dans le panier */}
              <button onClick={() => recommander(commande)}>
                Recommander
              </button>

            </div>

          ))}

        </div>

      )}

      {/* RETOUR À L'ESPACE PERSONNEL */}
      {/* Bouton de retour à l'espace personnel */}
      <button
        onClick={() =>
          navigate("/espace-personnel", {
            state: { utilisateur }
          })
        }
      >
        Retour à mon espace
      </button>

    </div>
  );
}

// Exporte le composant
export default HistoriqueCommandes;
