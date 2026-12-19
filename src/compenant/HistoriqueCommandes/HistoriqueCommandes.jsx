
import { useEffect, useState } from "react";
import { useLocation, useNavigate } from "react-router-dom";
import styles from "./HistoriqueCommandes.module.css";

function HistoriqueCommandes() {

  const [commandes, setCommandes] = useState([]);
  const [chargement, setChargement] = useState(true);
  const [erreur, setErreur] = useState("");

  const navigate = useNavigate();
  const location = useLocation();

  // Récupérer les informations de l'utilisateur connecté
  const utilisateur = location.state?.utilisateur;

  useEffect(() => {

    async function chargerCommandes() {
      try {
        const response = await fetch(
          "http://localhost:8080/api/commandes/mes-commandes",
          {
            method: "GET",
            credentials: "include",
          }
        );

        if (response.status === 401) {
          navigate("/login", { replace: true });
          return;
        }

        if (!response.ok) {
          throw new Error("Impossible de charger les commandes.");
        }

        const data = await response.json();
        setCommandes(data);

      } catch (error) {
        setErreur(error.message);

      } finally {
        setChargement(false);
      }
    }

    chargerCommandes();

  }, [navigate]);

  // US16 : remettre les pizzas d'une ancienne commande dans le panier
  async function recommander(commande) {
    try {
      // T19 : prix et disponibilités actuels
      const [pizzas, tailles, garnitures] = await Promise.all([
        fetch("http://localhost:8080/api/pizzas").then((r) => r.json()),
        fetch("http://localhost:8080/api/tailles").then((r) => r.json()),
        fetch("http://localhost:8080/api/garnitures").then((r) => r.json())
      ]);

      const indisponibles = [];
      const articles = [];

      (commande.details || []).forEach((detail, index) => {
        const pizza = pizzas.find((p) => p.id === detail.pizzaId);

        if (!pizza) {
          indisponibles.push(detail.pizzaNom);
          return;
        }

        const taille = tailles.find((t) => t.nom === detail.taille);

        const listeGarnitures = (detail.garnitures || "")
          .split(",")
          .map((g) => g.trim())
          .filter((g) => garnitures.some((x) => x.nom === g));

        const prixGarnitures = listeGarnitures.reduce(
          (somme, nom) =>
            somme + Number(garnitures.find((x) => x.nom === nom).prix),
          0
        );

        const prix =
          Number(pizza.prix)
          + (taille ? Number(taille.supplement) : 0)
          + (detail.pate === "Épaisse" ? 1.5 : 0)
          + prixGarnitures;

        articles.push({
          cartId: `${pizza.id}-${Date.now()}-${index}`,
          id: pizza.id,
          nom: pizza.nom,
          prix: Number(prix.toFixed(3)),
          quantite: detail.quantite,
          taille: taille ? taille.nom : "Moyenne",
          pate: detail.pate || "Fine",
          garnitures: listeGarnitures
        });
      });

      if (articles.length === 0) {
        alert("Les pizzas de cette commande ne sont plus disponibles.");
        return;
      }

      // T18 : copier les articles dans le panier
      let panier = [];

      try {
        panier = JSON.parse(localStorage.getItem("panier") || "[]");
        if (!Array.isArray(panier)) {
          panier = [];
        }
      } catch {
        panier = [];
      }

      localStorage.setItem(
        "panier",
        JSON.stringify([...panier, ...articles])
      );

      if (indisponibles.length > 0) {
        alert(
          "Ces pizzas ne sont plus disponibles et n'ont pas été ajoutées : "
          + indisponibles.join(", ")
        );
      }

      // T20 : le client confirme la nouvelle commande depuis le panier
      navigate("/validation-commande", { state: { utilisateur } });

    } catch {
      alert("Impossible de recommander pour le moment.");
    }
  }

  if (chargement) {
    return (
      <div className={styles.container}>
        Chargement des commandes...
      </div>
    );
  }

  if (erreur) {
    return (
      <div className={styles.container}>
        {erreur}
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

  return (
    <div className={styles.container}>

      <h1>Historique de mes commandes</h1>

      {commandes.length === 0 ? (

        <p>Vous n'avez pas encore effectué de commande.</p>

      ) : (

        <div className={styles.commandesList}>

          {commandes.map((commande) => (

            <div className={styles.commandeCard} key={commande.id}>

              <h2>Commande N° {commande.id}</h2>

              <p>
                <strong>Date :</strong>{" "}
                {commande.date
                  ? new Date(commande.date).toLocaleString("fr-FR")
                  : "Non disponible"}
              </p>

              <p>
                <strong>Statut :</strong> {commande.statut}
              </p>

              <p>
                <strong>Mode de réception :</strong>{" "}
                {commande.modeReception === "LIVRAISON"
                  ? "Livraison à domicile"
                  : "Retrait sur place"}
              </p>

              {commande.modeReception === "LIVRAISON" && (
                <p>
                  <strong>Adresse :</strong> {commande.adresseLivraison}
                </p>
              )}

              <h3>Détails de la commande</h3>

              {commande.details?.map((detail, index) => (

                <div key={index} className={styles.detail}>

                  <p>
                    {detail.pizzaNom} × {detail.quantite}
                  </p>

                  <p>Taille : {detail.taille}</p>

                  <p>Pâte : {detail.pate}</p>

                  <p>
                    Garnitures : {detail.garnitures || "Aucune"}
                  </p>

                  <p>
                    Prix unitaire :{" "}
                    {Number(detail.prixUnitaire).toFixed(3)} DT
                  </p>

                </div>

              ))}

              <div className={styles.total}>
                Total : {Number(commande.total).toFixed(3)} DT
              </div>

              {/* US16 (T17) : bouton « Recommander » */}
              <button onClick={() => recommander(commande)}>
                Recommander
              </button>

            </div>

          ))}

        </div>

      )}

      {/* RETOUR À L'ESPACE PERSONNEL */}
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

export default HistoriqueCommandes;
