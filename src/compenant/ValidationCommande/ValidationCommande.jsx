import { useState } from "react";
import "./ValidationCommande.css";

function ValidationCommande({ panier = [], onRetour, onValider }) {

  const [erreur, setErreur] = useState("");
  const [chargement, setChargement] = useState(false);

  // Calculer le montant total
  const total = panier.reduce(
    (somme, pizza) =>
      somme + Number(pizza.prix) * pizza.quantite,
    0
  );

  // Valider la commande
  async function validerCommande() {
    setErreur("");

    if (panier.length === 0) {
      setErreur("Votre panier est vide !");
      return;
    }

    if (!onValider) {
      setErreur("Le service de commande n'est pas encore connecté.");
      return;
    }

    try {
      setChargement(true);
      await onValider(panier);
    } catch {
      setErreur("Impossible de valider la commande.");
    } finally {
      setChargement(false);
    }
  }

  return (
    <div className="commande-container">

      <div className="commande-box">

        <h1>Validation de la commande</h1>

        <h2>Récapitulatif de votre commande</h2>

        {panier.length === 0 ? (
          <p>Votre panier est vide.</p>
        ) : (
          <table className="commande-table">

            <thead>
              <tr>
                <th>Pizza</th>
                <th>Prix</th>
                <th>Quantité</th>
                <th>Sous-total</th>
              </tr>
            </thead>

            <tbody>
              {panier.map((pizza) => (
                <tr key={pizza.id}>
                  <td>{pizza.nom}</td>

                  <td>
                    {Number(pizza.prix).toFixed(3)} DT
                  </td>

                  <td>{pizza.quantite}</td>

                  <td>
                    {(Number(pizza.prix) *
                      pizza.quantite).toFixed(3)} DT
                  </td>
                </tr>
              ))}
            </tbody>

          </table>
        )}

        <div className="commande-total">
          Montant total : {total.toFixed(3)} DT
        </div>

        {erreur && (
          <p className="commande-erreur">{erreur}</p>
        )}

        <button
          className="btn-valider"
          onClick={validerCommande}
          disabled={chargement || panier.length === 0}
        >
          {chargement
            ? "Validation en cours..."
            : "Valider ma commande"}
        </button>

        <button
          className="btn-retour"
          onClick={onRetour}
        >
          Retour au panier
        </button>

      </div>

    </div>
  );
}

export default ValidationCommande;