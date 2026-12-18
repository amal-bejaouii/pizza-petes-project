import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import styles from "./HistoriqueCommandes.module.css";

const API = "http://localhost:8080/api";

const LIBELLES_STATUT = {
  "Confirmee": "Confirmée",
  "En preparation": "En préparation",
  "Prete": "Prête",
  "En livraison": "En livraison",
  "Livree": "Livrée",
  "Recuperee": "Récupérée",
  "Annulee": "Annulée"
};

const PRIX_PATE_EPAISSE = 1.5;

// US14 : historique des commandes du client
function HistoriqueCommandes() {

  const navigate = useNavigate();

  const [commandes, setCommandes] = useState(null);
  const [ouverte, setOuverte] = useState(null);
  const [erreur, setErreur] = useState("");
  const [message, setMessage] = useState("");

  useEffect(() => {

    // T10 : commandes du client connecté (T12 : les plus récentes d'abord)
    async function chargerCommandes() {
      try {
        const response = await fetch(`${API}/commandes/mes-commandes`, {
          credentials: "include"
        });

        if (response.status === 401) {
          navigate("/login", { replace: true });
          return;
        }

        if (!response.ok) {
          throw new Error();
        }

        setCommandes(await response.json());

      } catch {
        setErreur("Impossible de charger vos commandes.");
      }
    }

    chargerCommandes();

  }, [navigate]);

  // US16 : remettre les pizzas d'une ancienne commande dans le panier
  async function recommander(commande) {
    setMessage("");

    try {
      // T19 : prix et disponibilités actuels
      const [pizzas, tailles, garnitures] = await Promise.all([
        fetch(`${API}/pizzas`).then((r) => r.json()),
        fetch(`${API}/tailles`).then((r) => r.json()),
        fetch(`${API}/garnitures`).then((r) => r.json())
      ]);

      const indisponibles = [];
      const articles = [];

      commande.details.forEach((detail, index) => {
        const pizza = pizzas.find((p) => p.id === detail.pizzaId);

        if (!pizza) {
          indisponibles.push(detail.pizzaNom);
          return;
        }

        const taille = tailles.find((t) => t.nom === detail.taille);

        const listeGarnitures = (detail.garnitures || "")
          .split(",")
          .map((g) => g.trim())
          .filter(Boolean)
          .filter((g) => garnitures.some((x) => x.nom === g));

        const prixGarnitures = listeGarnitures.reduce(
          (somme, nom) =>
            somme + Number(garnitures.find((x) => x.nom === nom).prix),
          0
        );

        const prix =
          Number(pizza.prix)
          + (taille ? Number(taille.supplement) : 0)
          + (detail.pate === "Épaisse" ? PRIX_PATE_EPAISSE : 0)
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
        setMessage("Les pizzas de cette commande ne sont plus disponibles.");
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
      navigate("/validation-commande");

    } catch {
      setMessage("Impossible de recommander pour le moment.");
    }
  }

  if (erreur) {
    return <p className={styles.info}>{erreur}</p>;
  }

  if (!commandes) {
    return <p className={styles.info}>Chargement...</p>;
  }

  return (
    <div className={styles.page}>

      <div className={styles.box}>

        <h1>🍕 Historique de mes commandes</h1>

        {message && <p className={styles.message}>{message}</p>}

        {commandes.length === 0 ? (
          <p className={styles.info}>
            Vous n'avez pas encore passé de commande.
          </p>
        ) : (
          <ul className={styles.liste}>
            {commandes.map((commande) => (
              <li key={commande.id} className={styles.carte}>

                <div className={styles.entete}>
                  <div>
                    <strong>Commande n° {commande.id}</strong>
                    <p className={styles.date}>
                      {new Date(commande.date).toLocaleString("fr-FR", {
                        dateStyle: "long",
                        timeStyle: "short"
                      })}
                    </p>
                  </div>

                  <span className={styles.statut}>
                    {LIBELLES_STATUT[commande.statut] || commande.statut}
                  </span>
                </div>

                <p>
                  {commande.modeReception === "RETRAIT"
                    ? "Retrait sur place"
                    : "Livraison"}
                  {" · "}
                  <strong>{Number(commande.total).toFixed(3)} DT</strong>
                </p>

                <div className={styles.actions}>
                  <button
                    className={styles.secondaire}
                    onClick={() =>
                      setOuverte(ouverte === commande.id ? null : commande.id)
                    }
                  >
                    {ouverte === commande.id
                      ? "Masquer le détail"
                      : "Voir le détail"}
                  </button>

                  <button onClick={() => recommander(commande)}>
                    Recommander
                  </button>
                </div>

                {/* T11 : détail d'une commande */}
                {ouverte === commande.id && (
                  <div className={styles.detail}>

                    {commande.modeReception === "LIVRAISON"
                      && commande.adresseLivraison && (
                      <p>
                        <strong>Adresse :</strong> {commande.adresseLivraison}
                      </p>
                    )}

                    <table>
                      <thead>
                        <tr>
                          <th>Pizza</th>
                          <th>Personnalisation</th>
                          <th>Qté</th>
                          <th>Prix</th>
                        </tr>
                      </thead>
                      <tbody>
                        {commande.details.map((detail, index) => (
                          <tr key={index}>
                            <td>{detail.pizzaNom}</td>
                            <td>
                              {detail.taille}, pâte {detail.pate}
                              {detail.garnitures && (
                                <> · {detail.garnitures}</>
                              )}
                            </td>
                            <td>{detail.quantite}</td>
                            <td>
                              {(Number(detail.prixUnitaire)
                                * detail.quantite).toFixed(3)} DT
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>

                    <p className={styles.total}>
                      Total : {Number(commande.total).toFixed(3)} DT
                    </p>
                  </div>
                )}

              </li>
            ))}
          </ul>
        )}

        <button
          className={styles.retour}
          onClick={() => navigate("/espace-personnel")}
        >
          Retour à mon espace
        </button>

      </div>

    </div>
  );
}

export default HistoriqueCommandes;
